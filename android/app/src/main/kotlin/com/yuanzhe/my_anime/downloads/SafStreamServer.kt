package com.yuanzhe.my_anime.downloads

import android.content.ContentResolver
import android.net.Uri
import java.io.BufferedOutputStream
import java.io.BufferedReader
import java.io.FileInputStream
import java.io.InputStreamReader
import java.net.InetAddress
import java.net.ServerSocket
import java.net.Socket
import java.security.SecureRandom
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Loopback-only (`127.0.0.1`) HTTP Range server streaming Android SAF `content://`
 * video documents directly to `media_kit` (libmpv) with instant seeking and zero
 * extra storage duplication.
 */
class SafStreamServer(private val contentResolver: ContentResolver) {
    private data class RegisteredMedia(
        val uri: Uri,
        val mimeType: String,
        val sizeBytes: Long
    )

    private var serverSocket: ServerSocket? = null
    private var acceptThread: Thread? = null
    private var workerPool: ExecutorService? = null
    private val entries = ConcurrentHashMap<String, RegisteredMedia>()
    private val random = SecureRandom()

    /**
     * Purpose: Register a SAF video document URI and return an ephemeral loopback playback URL.
     * Inputs: `documentUri`, `mimeType` and known `sizeBytes`.
     * Returns: Loopback HTTP URL (`http://127.0.0.1:<port>/media/<token>`).
     * Side effects: Starts the loopback server lazily on first registration.
     * Notes: Token is unguessable, session-only, and never persisted.
     */
    @Synchronized
    fun register(documentUri: Uri, mimeType: String, sizeBytes: Long): String {
        ensureStarted()
        val tokenBytes = ByteArray(16)
        random.nextBytes(tokenBytes)
        val token = tokenBytes.joinToString("") { "%02x".format(it) }
        entries[token] = RegisteredMedia(documentUri, mimeType, sizeBytes)
        val port = serverSocket!!.localPort
        return "http://127.0.0.1:$port/media/$token"
    }

    /**
     * Purpose: Stop the loopback server and clear all registered playback tokens.
     * Inputs: None.
     * Returns: None.
     * Side effects: Closes listening socket and terminates worker threads.
     * Notes: Safe to call repeatedly on activity teardown.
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
            name = "MyAnime-SafStream"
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
                if (!rawPath.startsWith("/media/")) {
                    writeSimpleError(out, 404, "Not Found")
                    return
                }
                val token = rawPath.removePrefix("/media/")
                val media = entries[token]
                if (media == null) {
                    writeSimpleError(out, 404, "Not Found")
                    return
                }

                val afd = contentResolver.openAssetFileDescriptor(media.uri, "r")
                if (afd == null) {
                    writeSimpleError(out, 404, "Unavailable")
                    return
                }
                afd.use { descriptor ->
                    val fileSize = when {
                        descriptor.length > 0 -> descriptor.length
                        media.sizeBytes > 0 -> media.sizeBytes
                        else -> descriptor.parcelFileDescriptor.statSize
                    }
                    if (fileSize <= 0) {
                        writeSimpleError(out, 500, "Unknown Size")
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

                    FileInputStream(descriptor.fileDescriptor).use { fis ->
                        val channel = fis.channel
                        val baseOffset = descriptor.startOffset.coerceAtLeast(0L)
                        channel.position(baseOffset + start)
                        val buffer = ByteArray(64 * 1024)
                        var remaining = contentLength
                        while (remaining > 0L) {
                            val toRead = minOf(buffer.size.toLong(), remaining).toInt()
                            val read = fis.read(buffer, 0, toRead)
                            if (read <= 0) break
                            out.write(buffer, 0, read)
                            remaining -= read.toLong()
                        }
                        out.flush()
                    }
                }
            } catch (_: Throwable) {
                // Client (libmpv) commonly closes sockets early during seek; ignore silently.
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
