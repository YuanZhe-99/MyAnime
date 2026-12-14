package com.yuanzhe.my_anime.downloads

import com.hierynomus.msdtyp.AccessMask
import com.hierynomus.mssmb2.SMB2CreateDisposition
import com.hierynomus.mssmb2.SMB2Dialect
import com.hierynomus.mssmb2.SMB2ShareAccess
import com.hierynomus.security.bc.BCSecurityProvider
import com.hierynomus.smbj.SMBClient
import com.hierynomus.smbj.SmbConfig
import com.hierynomus.smbj.share.DiskShare
import java.io.BufferedOutputStream
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.InetAddress
import java.net.ServerSocket
import java.net.Socket
import java.security.SecureRandom
import java.util.EnumSet
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/**
 * Loopback-only (`127.0.0.1`) HTTP Range server streaming SMB2/SMB3 video files
 * directly into `media_kit` (libmpv) using random-access SMB reads with zero
 * local video copying.
 */
class SmbStreamServer {
    private data class RegisteredSmbMedia(
        val target: SmbTarget,
        val smbPath: String,
        val mimeType: String
    )

    private val authSmbConfig = SmbConfig.builder()
        .withSecurityProvider(BCSecurityProvider())
        .withTimeout(15, TimeUnit.SECONDS)
        .withSoTimeout(30, TimeUnit.SECONDS)
        .withMultiProtocolNegotiate(true)
        .withDialects(
            SMB2Dialect.SMB_3_1_1,
            SMB2Dialect.SMB_3_0_2,
            SMB2Dialect.SMB_3_0,
            SMB2Dialect.SMB_2_1,
            SMB2Dialect.SMB_2_0_2
        )
        .build()

    private val guestSmbConfig = SmbConfig.builder()
        .withSecurityProvider(BCSecurityProvider())
        .withTimeout(15, TimeUnit.SECONDS)
        .withSoTimeout(30, TimeUnit.SECONDS)
        .withMultiProtocolNegotiate(true)
        .withDialects(SMB2Dialect.SMB_2_1, SMB2Dialect.SMB_2_0_2)
        .build()

    private val authSmbClient = SMBClient(authSmbConfig)
    private val guestSmbClient = SMBClient(guestSmbConfig)
    private var serverSocket: ServerSocket? = null
    private var acceptThread: Thread? = null
    private var workerPool: ExecutorService? = null
    private val entries = ConcurrentHashMap<String, RegisteredSmbMedia>()
    private val random = SecureRandom()

    /**
     * Purpose: Register an SMB video path and return an ephemeral loopback HTTP playback URL.
     * Inputs: `target`, forward-slash `relativePath` and `mimeType`.
     * Returns: `http://127.0.0.1:<port>/smb/<token>`.
     * Side effects: Starts the loopback server lazily on first registration.
     * Notes: Token lives strictly in memory and is never persisted.
     */
    @Synchronized
    fun register(target: SmbTarget, relativePath: String, mimeType: String): String {
        ensureStarted()
        val tokenBytes = ByteArray(16)
        random.nextBytes(tokenBytes)
        val token = tokenBytes.joinToString("") { "%02x".format(it) }
        entries[token] = RegisteredSmbMedia(
            target = target,
            smbPath = target.resolveSmbPath(relativePath),
            mimeType = mimeType
        )
        val port = serverSocket!!.localPort
        return "http://127.0.0.1:$port/smb/$token"
    }

    /**
     * Purpose: Stop the loopback SMB stream server and release pooled connections.
     * Inputs: None.
     * Returns: None.
     * Side effects: Closes listening socket, SMB client, and worker pool.
     * Notes: Call from `DownloadsChannel.dispose`.
     */
    @Synchronized
    fun stop() {
        entries.clear()
        try {
            serverSocket?.close()
        } catch (_: Throwable) {
        }
        serverSocket = null
        acceptThread?.interrupt()
        acceptThread = null
        workerPool?.shutdownNow()
        workerPool = null
        try {
            authSmbClient.close()
        } catch (_: Throwable) {
        }
        try {
            guestSmbClient.close()
        } catch (_: Throwable) {
        }
    }

    private fun ensureStarted() {
        if (serverSocket != null && !serverSocket!!.isClosed) return
        val sock = ServerSocket(0, 16, InetAddress.getByName("127.0.0.1"))
        val pool = Executors.newCachedThreadPool()
        serverSocket = sock
        workerPool = pool
        acceptThread = Thread {
            while (!sock.isClosed) {
                try {
                    val client = sock.accept()
                    pool.execute { handleClient(client) }
                } catch (_: Throwable) {
                    if (sock.isClosed) break
                }
            }
        }.apply {
            isDaemon = true
            name = "MyAnime-SmbStream"
            start()
        }
    }

    private fun handleClient(socket: Socket) {
        socket.use { client ->
            try {
                client.soTimeout = 30_000
                val reader = BufferedReader(InputStreamReader(client.getInputStream()))
                val requestLine = reader.readLine() ?: return
                val parts = requestLine.split(" ")
                if (parts.size < 2) return
                val method = parts[0].uppercase()
                val rawPath = parts[1].substringBefore("?")
                var rangeHeader: String? = null
                while (true) {
                    val line = reader.readLine() ?: break
                    if (line.isEmpty()) break
                    if (line.startsWith("Range:", ignoreCase = true)) {
                        rangeHeader = line.substringAfter(":").trim()
                    }
                }

                val out = BufferedOutputStream(client.getOutputStream())
                if (method != "GET" && method != "HEAD") {
                    writeSimpleError(out, 405, "Method Not Allowed")
                    return
                }
                if (!rawPath.startsWith("/smb/")) {
                    writeSimpleError(out, 404, "Not Found")
                    return
                }
                val token = rawPath.removePrefix("/smb/")
                val media = entries[token]
                if (media == null) {
                    writeSimpleError(out, 404, "Not Found")
                    return
                }

                val clientToUse = if (media.target.isAnonymousOrGuest) guestSmbClient else authSmbClient
                clientToUse.connect(media.target.host, media.target.port).use { conn ->
                    conn.authenticate(media.target.authContext()).use { session ->
                        val share = session.connectShare(media.target.share) as? DiskShare
                        if (share == null) {
                            writeSimpleError(out, 502, "Invalid SMB Share")
                            return
                        }
                        share.use { diskShare ->
                            diskShare.openFile(
                                media.smbPath,
                                EnumSet.of(AccessMask.GENERIC_READ),
                                null,
                                SMB2ShareAccess.ALL,
                                SMB2CreateDisposition.FILE_OPEN,
                                null
                            ).use { smbFile ->
                                val fileSize = smbFile.fileInformation.standardInformation.endOfFile
                                if (fileSize <= 0L) {
                                    writeSimpleError(out, 404, "Empty File")
                                    return
                                }

                                var start = 0L
                                var end = fileSize - 1L
                                var isPartial = false
                                if (rangeHeader != null && rangeHeader.startsWith("bytes=")) {
                                    val spec = rangeHeader.removePrefix("bytes=").substringBefore(",").trim()
                                    val dash = spec.indexOf('-')
                                    if (dash >= 0) {
                                        val sPart = spec.substring(0, dash).trim()
                                        val ePart = spec.substring(dash + 1).trim()
                                        if (sPart.isEmpty() && ePart.isNotEmpty()) {
                                            val suffix = ePart.toLongOrNull() ?: 0L
                                            start = (fileSize - suffix).coerceAtLeast(0L)
                                        } else {
                                            start = sPart.toLongOrNull() ?: 0L
                                            if (ePart.isNotEmpty()) {
                                                end = (ePart.toLongOrNull() ?: end).coerceAtMost(fileSize - 1L)
                                            }
                                        }
                                        if (start > end || start >= fileSize) {
                                            out.write(
                                                "HTTP/1.1 416 Range Not Satisfiable\r\nContent-Range: bytes */$fileSize\r\nConnection: close\r\n\r\n"
                                                    .toByteArray()
                                            )
                                            out.flush()
                                            return
                                        }
                                        isPartial = true
                                    }
                                }

                                val contentLength = (end - start) + 1L
                                val statusLine = if (isPartial) {
                                    "HTTP/1.1 206 Partial Content\r\n"
                                } else {
                                    "HTTP/1.1 200 OK\r\n"
                                }
                                val headers = StringBuilder()
                                    .append(statusLine)
                                    .append("Content-Type: ${media.mimeType}\r\n")
                                    .append("Accept-Ranges: bytes\r\n")
                                    .append("Content-Length: $contentLength\r\n")
                                if (isPartial) {
                                    headers.append("Content-Range: bytes $start-$end/$fileSize\r\n")
                                }
                                headers.append("Connection: close\r\n\r\n")
                                out.write(headers.toString().toByteArray())
                                out.flush()

                                if (method == "HEAD") return

                                val buf = ByteArray(128 * 1024)
                                var offset = start
                                var remaining = contentLength
                                while (remaining > 0L) {
                                    val toRead = minOf(buf.size.toLong(), remaining).toInt()
                                    val read = smbFile.read(buf, offset, 0, toRead)
                                    if (read <= 0) break
                                    out.write(buf, 0, read)
                                    offset += read.toLong()
                                    remaining -= read.toLong()
                                }
                                out.flush()
                            }
                        }
                    }
                }
            } catch (_: Throwable) {
                // libmpv closes HTTP range sockets frequently while seeking; ignore silently.
            }
        }
    }

    private fun writeSimpleError(out: BufferedOutputStream, code: Int, text: String) {
        out.write(
            "HTTP/1.1 $code $text\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".toByteArray()
        )
        out.flush()
    }
}
