package com.yuanzhe.my_anime.downloads

import com.hierynomus.msdtyp.AccessMask
import com.hierynomus.msfscc.FileAttributes
import com.hierynomus.mssmb2.SMB2CreateDisposition
import com.hierynomus.mssmb2.SMB2Dialect
import com.hierynomus.mssmb2.SMB2ShareAccess
import com.hierynomus.security.bc.BCSecurityProvider
import com.hierynomus.smbj.SMBClient
import com.hierynomus.smbj.SmbConfig
import com.hierynomus.smbj.auth.AuthenticationContext
import com.hierynomus.smbj.share.DiskShare
import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.charset.StandardCharsets
import java.util.EnumSet
import java.util.concurrent.TimeUnit

/**
 * SMB2/SMB3 connection parameters passed per call from Flutter (passwords live in
 * memory/device-local storage only and are never logged).
 */
data class SmbTarget(
    val host: String,
    val port: Int,
    val share: String,
    val basePath: String,
    val username: String?,
    val password: String?,
    val domain: String?
) {
    fun normalizedBase(): String = basePath
        .replace('\\', '/')
        .split('/')
        .filter { it.isNotEmpty() && it != "." && it != ".." }
        .joinToString("\\")

    fun resolveSmbPath(relativePath: String): String {
        val parts = relativePath
            .replace('\\', '/')
            .split('/')
            .filter { it.isNotEmpty() && it != "." }
        if (parts.any { it == ".." }) {
            throw IllegalArgumentException("Invalid SMB relative path: $relativePath")
        }
        val base = normalizedBase()
        val rel = parts.joinToString("\\")
        return when {
            base.isEmpty() -> rel
            rel.isEmpty() -> base
            else -> "$base\\$rel"
        }
    }

    val isAnonymousOrGuest: Boolean
        get() = username?.trim().isNullOrEmpty()

    fun authContext(): AuthenticationContext {
        val user = username?.trim().orEmpty()
        return if (user.isEmpty()) {
            AuthenticationContext.guest()
        } else {
            AuthenticationContext(
                user,
                (password ?: "").toCharArray(),
                domain?.trim().orEmpty()
            )
        }
    }
}

/**
 * Thrown when an in-flight SMB upload/download is canceled by the user.
 */
class SmbTransferCancelledException : RuntimeException("SMB transfer canceled")

/**
 * Pure-JVM SMB2/SMB3 helper backed by `smbj`, implementing all `DownloadFilesystem`
 * operations plus `.myanime_index.json` portable DB reads/writes.
 */
class SmbManager {
    private val authConfig = SmbConfig.builder()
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

    // Guest/anonymous sessions lack an SMB3 session base key; negotiate SMB2 to avoid null KDF key crashes.
    private val guestConfig = SmbConfig.builder()
        .withSecurityProvider(BCSecurityProvider())
        .withTimeout(15, TimeUnit.SECONDS)
        .withSoTimeout(30, TimeUnit.SECONDS)
        .withMultiProtocolNegotiate(true)
        .withDialects(SMB2Dialect.SMB_2_1, SMB2Dialect.SMB_2_0_2)
        .build()

    private val authClient = SMBClient(authConfig)
    private val guestClient = SMBClient(guestConfig)

    /**
     * Purpose: Close the underlying SMBClient instances on teardown.
     * Inputs: None.
     * Returns: None.
     * Side effects: Closes pooled SMB connections.
     * Notes: None.
     */
    fun close() {
        try {
            authClient.close()
        } catch (_: Throwable) {
        }
        try {
            guestClient.close()
        } catch (_: Throwable) {
        }
    }

    private fun <T> withShare(target: SmbTarget, block: (DiskShare) -> T): T {
        val client = if (target.isAnonymousOrGuest) guestClient else authClient
        client.connect(target.host, target.port).use { conn ->
            conn.authenticate(target.authContext()).use { session ->
                val share = session.connectShare(target.share) as? DiskShare
                    ?: throw IllegalStateException("Share is not a DiskShare: ${target.share}")
                share.use { diskShare ->
                    return block(diskShare)
                }
            }
        }
    }

    /**
     * Purpose: Verify SMB connectivity, authentication, and base folder reachability.
     * Inputs: `target`.
     * Returns: Human-readable server summary string.
     * Side effects: Connects and disconnects cleanly.
     * Notes: Throws on auth/network failure.
     */
    fun testConnection(target: SmbTarget): String = withShare(target) { share ->
        val base = target.normalizedBase()
        if (base.isNotEmpty() && !share.folderExists(base)) {
            throw IllegalStateException("Subfolder not found on share: $base")
        }
        val list = share.list(base)
        "Connected (${list.size} items)"
    }

    /**
     * Purpose: Recursively list non-hidden regular files under the SMB share (or a subfolder).
     * Inputs: `target` and optional `underRelativeDir`.
     * Returns: List of maps `{relativePath, sizeBytes, modifiedAtMs}`.
     * Side effects: Queries SMB directory metadata.
     * Notes: Ignores dot-prefixed entries (`.myanime_index.json`, `.DS_Store`, etc.).
     */
    fun listFilesRecursive(
        target: SmbTarget,
        underRelativeDir: String?
    ): List<Map<String, Any>> = withShare(target) { share ->
        val startRel = underRelativeDir
            ?.replace('\\', '/')
            ?.split('/')
            ?.filter { it.isNotEmpty() && it != "." && it != ".." }
            ?.joinToString("/")
            .orEmpty()
        val results = mutableListOf<Map<String, Any>>()

        fun walk(relDir: String) {
            val smbDir = target.resolveSmbPath(relDir)
            if (smbDir.isNotEmpty() && !share.folderExists(smbDir)) return
            for (info in share.list(smbDir)) {
                val name = info.fileName ?: continue
                if (name == "." || name == ".." || name.startsWith(".")) continue
                val childRel = if (relDir.isEmpty()) name else "$relDir/$name"
                val isDir = (info.fileAttributes and FileAttributes.FILE_ATTRIBUTE_DIRECTORY.value) != 0L
                if (isDir) {
                    walk(childRel)
                } else {
                    results.add(
                        mapOf(
                            "relativePath" to childRel,
                            "sizeBytes" to info.endOfFile,
                            "modifiedAtMs" to info.lastWriteTime.toEpochMillis()
                        )
                    )
                }
            }
        }

        walk(startRel)
        results
    }

    fun exists(target: SmbTarget, relativePath: String): Boolean = withShare(target) { share ->
        share.fileExists(target.resolveSmbPath(relativePath))
    }

    fun fileSize(target: SmbTarget, relativePath: String): Long = withShare(target) { share ->
        val path = target.resolveSmbPath(relativePath)
        if (!share.fileExists(path)) return@withShare 0L
        share.getFileInformation(path).standardInformation.endOfFile
    }

    /**
     * Purpose: Coordinate index publication with desktop and mobile SMB writers.
     * Inputs: Share target, shared lock name, and optional UTF-8 lease metadata payload.
     * Returns: Whether a new lock was acquired.
     * Side effects: Creates the lock file exclusively and writes optional payload bytes before closing.
     * Notes: FILE_CREATE fails if a competing writer already holds the lock; cleans up if payload write fails.
     */
    fun tryLockIndex(target: SmbTarget, fileName: String, payload: String? = null): Boolean = withShare(target) { share ->
        validateSidecarName(fileName)
        val base = target.normalizedBase()
        if (base.isNotEmpty()) ensureDirs(share, base)
        val path = target.resolveSmbPath(fileName)
        val file = try {
            share.openFile(
                path, EnumSet.of(AccessMask.GENERIC_WRITE),
                EnumSet.of(FileAttributes.FILE_ATTRIBUTE_NORMAL), SMB2ShareAccess.ALL,
                SMB2CreateDisposition.FILE_CREATE, null
            )
        } catch (error: Exception) {
            if (!share.fileExists(path)) throw error
            return@withShare false
        }
        try {
            file.use { opened ->
                if (!payload.isNullOrEmpty()) {
                    opened.outputStream.use { out ->
                        out.write(payload.toByteArray(StandardCharsets.UTF_8))
                        out.flush()
                    }
                }
            }
            true
        } catch (error: Throwable) {
            try {
                if (share.fileExists(path)) share.rm(path)
            } catch (_: Throwable) {
            }
            throw error
        }
    }

    /**
     * Purpose: Query the UTC modification timestamp (epoch milliseconds) of a root-level sidecar file over SMB.
     * Inputs: Share target and root `fileName`.
     * Returns: Epoch milliseconds, or null if absent or timestamp is unavailable.
     * Side effects: Queries SMB file metadata.
     * Notes: Used by `LibraryIndexDb` to expire stale `.myanime_index.lock` files.
     */
    fun sidecarModifiedAt(target: SmbTarget, fileName: String): Long? = withShare(target) { share ->
        validateSidecarName(fileName)
        val path = target.resolveSmbPath(fileName)
        if (!share.fileExists(path)) return@withShare null
        val basic = share.getFileInformation(path).basicInformation
        val writeMs = basic.lastWriteTime.toEpochMillis()
        if (writeMs > 0L) return@withShare writeMs
        val createMs = basic.creationTime.toEpochMillis()
        if (createMs > 0L) createMs else null
    }

    /**
     * Purpose: Read raw bytes of a root-level sidecar file (e.g. `.myanime_index.db`) from the SMB root.
     * Inputs: `target` and root `fileName`.
     * Returns: File bytes or null if absent.
     * Side effects: Reads one file over SMB.
     * Notes: Rejects path separators in `fileName`.
     */
    fun readSidecarBytes(target: SmbTarget, fileName: String): ByteArray? = withShare(target) { share ->
        validateSidecarName(fileName)
        val path = target.resolveSmbPath(fileName)
        if (!share.fileExists(path)) return@withShare null
        share.openFile(
            path,
            EnumSet.of(AccessMask.GENERIC_READ),
            null,
            SMB2ShareAccess.ALL,
            SMB2CreateDisposition.FILE_OPEN,
            null
        ).use { file ->
            val baos = ByteArrayOutputStream()
            file.inputStream.use { input ->
                val buf = ByteArray(16 * 1024)
                while (true) {
                    val n = input.read(buf)
                    if (n <= 0) break
                    baos.write(buf, 0, n)
                }
            }
            baos.toByteArray()
        }
    }

    /**
     * Purpose: Atomically write raw bytes of a root-level sidecar file (`.myanime_index.db`) in the SMB root.
     * Inputs: `target`, root `fileName` and binary `bytes`.
     * Returns: `true` if written, `false` if share is read-only or write failed.
     * Side effects: Writes temp file and atomically replaces target over SMB.
     * Notes: Never throws so read-only NAS shares fall back cleanly to local mirror cache.
     */
    fun writeSidecarBytes(target: SmbTarget, fileName: String, bytes: ByteArray): Boolean {
        return try {
            validateSidecarName(fileName)
            withShare(target) { share ->
                val base = target.normalizedBase()
                if (base.isNotEmpty()) ensureDirs(share, base)
                val destPath = target.resolveSmbPath(fileName)
                val tmpPath = target.resolveSmbPath("$fileName.${System.currentTimeMillis()}.tmp")
                var renamed = false
                try {
                    share.openFile(
                        tmpPath,
                        EnumSet.of(AccessMask.GENERIC_WRITE, AccessMask.DELETE),
                        EnumSet.of(FileAttributes.FILE_ATTRIBUTE_NORMAL),
                        SMB2ShareAccess.ALL,
                        SMB2CreateDisposition.FILE_OVERWRITE_IF,
                        null
                    ).use { tmpFile ->
                        tmpFile.outputStream.use { out ->
                            out.write(bytes)
                            out.flush()
                        }
                        tmpFile.rename(destPath, true)
                        renamed = true
                    }
                } catch (error: Throwable) {
                    if (!renamed) {
                        try {
                            if (share.fileExists(tmpPath)) share.rm(tmpPath)
                        } catch (_: Throwable) {
                        }
                    }
                    throw error
                }
                true
            }
        } catch (_: Throwable) {
            false
        }
    }

    /**
     * Purpose: Delete a root-level sidecar file (e.g. legacy `.myanime_index.json` after verified SQLite migration).
     * Inputs: `target` and root `fileName`.
     * Returns: `true` if deleted, `false` if absent, read-only, or failed.
     * Side effects: Removes the file over SMB when present and writable.
     * Notes: Never throws on read-only shares.
     */
    fun deleteSidecarFile(target: SmbTarget, fileName: String): Boolean {
        return try {
            validateSidecarName(fileName)
            withShare(target) { share ->
                val path = target.resolveSmbPath(fileName)
                if (!share.fileExists(path)) return@withShare false
                share.rm(path)
                true
            }
        } catch (_: Throwable) {
            false
        }
    }

    /**
     * Purpose: Read a small UTF-8 sidecar file (e.g. legacy `.myanime_index.json`) from the SMB root.
     * Inputs: `target` and root `fileName`.
     * Returns: UTF-8 string or null if absent.
     * Side effects: Reads one file over SMB.
     * Notes: Rejects path separators in `fileName`.
     */
    fun readSidecarFile(target: SmbTarget, fileName: String): String? =
        readSidecarBytes(target, fileName)?.toString(StandardCharsets.UTF_8)

    /**
     * Purpose: Atomically write a small UTF-8 sidecar file in the SMB root.
     * Inputs: `target`, root `fileName` and UTF-8 `content`.
     * Returns: `true` if written, `false` if share is read-only or write failed.
     * Side effects: Writes temp file and replaces target over SMB.
     * Notes: Never throws so read-only NAS shares fall back cleanly to local mirror cache.
     */
    fun writeSidecarFile(target: SmbTarget, fileName: String, content: String): Boolean =
        writeSidecarBytes(target, fileName, content.toByteArray(StandardCharsets.UTF_8))

    /**
     * Purpose: Upload a local file into the SMB share atomically via a hidden `.importing` temp file and verify the final remote size.
     * Inputs: `target`, `localSourcePath`, `targetRelativeDir`, `targetFileName`, `moveSource`, optional `onProgress`, and optional `isCancelled`.
     * Returns: Final forward-slash relative path written inside the share.
     * Side effects: Removes stale `.importing` temp files for `targetFileName`, streams to a hidden temp file, renames to the final name, verifies remote `endOfFile`, removes partial/mismatched files on failure, and optionally deletes `localSourcePath`.
     * Notes: Uses a leading dot on the temp filename so `listFilesRecursive` ignores it even after an abrupt process kill; never deletes `localSourcePath` before remote size verification passes.
     */
    fun importLocalFile(
        target: SmbTarget,
        localSourcePath: String,
        targetRelativeDir: String,
        targetFileName: String,
        moveSource: Boolean,
        onProgress: ((Long, Long) -> Unit)? = null,
        isCancelled: (() -> Boolean)? = null
    ): String = withShare(target) { share ->
        val srcFile = File(localSourcePath)
        if (!srcFile.exists()) {
            throw IllegalStateException("Local source file missing: $localSourcePath")
        }
        val expectedLen = srcFile.length()
        val cleanDir = targetRelativeDir
            .replace('\\', '/')
            .split('/')
            .filter { it.isNotEmpty() && it != "." && it != ".." }
            .joinToString("/")
        val smbDir = target.resolveSmbPath(cleanDir)
        if (smbDir.isNotEmpty()) ensureDirs(share, smbDir)

        cleanupStaleImportingFiles(share, target, cleanDir, smbDir, targetFileName)

        val existing = share.list(smbDir).mapNotNull { it.fileName }.toSet()
        val uniqueName = resolveUniqueName(targetFileName, existing)
        val finalRel = if (cleanDir.isEmpty()) uniqueName else "$cleanDir/$uniqueName"
        val smbDest = target.resolveSmbPath(finalRel)
        val tmpName = ".$uniqueName.${System.currentTimeMillis()}.importing"
        val tmpRel = if (cleanDir.isEmpty()) tmpName else "$cleanDir/$tmpName"
        val smbTmp = target.resolveSmbPath(tmpRel)

        var copied = 0L
        var renamed = false
        try {
            onProgress?.invoke(0L, expectedLen)
            share.openFile(
                smbTmp,
                EnumSet.of(AccessMask.GENERIC_WRITE, AccessMask.DELETE),
                EnumSet.of(FileAttributes.FILE_ATTRIBUTE_NORMAL),
                SMB2ShareAccess.ALL,
                SMB2CreateDisposition.FILE_OVERWRITE_IF,
                null
            ).use { tmpFile ->
                tmpFile.outputStream.use { out ->
                    srcFile.inputStream().use { input ->
                        val buf = ByteArray(256 * 1024)
                        var lastEmit = 0L
                        while (true) {
                            if (isCancelled?.invoke() == true) {
                                throw SmbTransferCancelledException()
                            }
                            val n = input.read(buf)
                            if (n <= 0) break
                            out.write(buf, 0, n)
                            copied += n
                            if (onProgress != null) {
                                val now = System.nanoTime()
                                if (now - lastEmit >= 100_000_000L || copied >= expectedLen) {
                                    lastEmit = now
                                    onProgress(copied, expectedLen)
                                }
                            }
                        }
                        out.flush()
                    }
                }
                if (copied != expectedLen) {
                    throw IllegalStateException("SMB upload size mismatch ($copied != $expectedLen)")
                }
                if (isCancelled?.invoke() == true) {
                    throw SmbTransferCancelledException()
                }
                tmpFile.rename(smbDest, false)
                renamed = true
            }
            val remoteLen = share.getFileInformation(smbDest).standardInformation.endOfFile
            if (remoteLen != expectedLen) {
                throw IllegalStateException("SMB remote size mismatch ($remoteLen != $expectedLen)")
            }
        } catch (t: Throwable) {
            if (!renamed) {
                try {
                    if (share.fileExists(smbTmp)) share.rm(smbTmp)
                } catch (_: Throwable) {
                }
            } else {
                try {
                    if (share.fileExists(smbDest)) share.rm(smbDest)
                } catch (_: Throwable) {
                }
            }
            throw t
        }

        if (moveSource) srcFile.delete()
        finalRel
    }

    private fun cleanupStaleImportingFiles(
        share: DiskShare,
        target: SmbTarget,
        cleanDir: String,
        smbDir: String,
        targetFileName: String
    ) {
        try {
            val lower = targetFileName.lowercase()
            val legacyName = "$lower.importing"
            val dotPrefix = ".$lower."
            for (info in share.list(smbDir)) {
                val name = info.fileName ?: continue
                if ((info.fileAttributes and FileAttributes.FILE_ATTRIBUTE_DIRECTORY.value) != 0L) {
                    continue
                }
                val nameLower = name.lowercase()
                if (nameLower == legacyName ||
                    (nameLower.startsWith(dotPrefix) && nameLower.endsWith(".importing"))
                ) {
                    val rel = if (cleanDir.isEmpty()) name else "$cleanDir/$name"
                    try {
                        share.rm(target.resolveSmbPath(rel))
                    } catch (_: Throwable) {
                    }
                }
            }
        } catch (_: Throwable) {
        }
    }

    fun moveFile(
        target: SmbTarget,
        fromRelativePath: String,
        toRelativeDir: String,
        toFileName: String
    ): String = withShare(target) { share ->
        val cleanFrom = fromRelativePath
            .replace('\\', '/')
            .split('/')
            .filter { it.isNotEmpty() && it != "." && it != ".." }
            .joinToString("/")
        val cleanDir = toRelativeDir
            .replace('\\', '/')
            .split('/')
            .filter { it.isNotEmpty() && it != "." && it != ".." }
            .joinToString("/")
        val desiredRel = if (cleanDir.isEmpty()) toFileName else "$cleanDir/$toFileName"
        if (cleanFrom.equals(desiredRel, ignoreCase = true)) return@withShare cleanFrom

        val smbFrom = target.resolveSmbPath(cleanFrom)
        val smbToDir = target.resolveSmbPath(cleanDir)
        if (smbToDir.isNotEmpty()) ensureDirs(share, smbToDir)
        val existing = share.list(smbToDir).mapNotNull { it.fileName }.toSet()
        val uniqueName = resolveUniqueName(toFileName, existing)
        val finalRel = if (cleanDir.isEmpty()) uniqueName else "$cleanDir/$uniqueName"
        val smbDest = target.resolveSmbPath(finalRel)

        share.openFile(
            smbFrom,
            EnumSet.of(AccessMask.DELETE, AccessMask.GENERIC_WRITE),
            null,
            SMB2ShareAccess.ALL,
            SMB2CreateDisposition.FILE_OPEN,
            null
        ).use { file ->
            file.rename(smbDest, false)
        }
        finalRel
    }

    fun copyOut(
        target: SmbTarget,
        relativePath: String,
        destinationLocalPath: String,
        onProgress: ((Long, Long) -> Unit)? = null,
        isCancelled: (() -> Boolean)? = null
    ) = withShare(target) { share ->
        val smbPath = target.resolveSmbPath(relativePath)
        val destFile = File(destinationLocalPath)
        destFile.parentFile?.mkdirs()
        try {
            share.openFile(
                smbPath,
                EnumSet.of(AccessMask.GENERIC_READ),
                null,
                SMB2ShareAccess.ALL,
                SMB2CreateDisposition.FILE_OPEN,
                null
            ).use { file ->
                val totalLen = file.fileInformation.standardInformation.endOfFile
                onProgress?.invoke(0L, totalLen)
                var copied = 0L
                var lastEmit = 0L
                file.inputStream.use { input ->
                    destFile.outputStream().use { out ->
                        val buf = ByteArray(256 * 1024)
                        while (true) {
                            if (isCancelled?.invoke() == true) {
                                throw SmbTransferCancelledException()
                            }
                            val n = input.read(buf)
                            if (n <= 0) break
                            out.write(buf, 0, n)
                            copied += n
                            if (onProgress != null) {
                                val now = System.nanoTime()
                                if (now - lastEmit >= 100_000_000L || (totalLen > 0L && copied >= totalLen)) {
                                    lastEmit = now
                                    onProgress(copied, totalLen)
                                }
                            }
                        }
                        out.flush()
                    }
                }
            }
        } catch (t: Throwable) {
            try {
                if (destFile.exists()) destFile.delete()
            } catch (_: Throwable) {
            }
            throw t
        }
    }

    fun deleteFile(target: SmbTarget, relativePath: String): Boolean = withShare(target) { share ->
        val smbPath = target.resolveSmbPath(relativePath)
        if (!share.fileExists(smbPath)) return@withShare false
        share.rm(smbPath)
        true
    }

    private fun ensureDirs(share: DiskShare, smbDirPath: String) {
        val parts = smbDirPath.split('\\').filter { it.isNotEmpty() }
        var cur = ""
        for (part in parts) {
            cur = if (cur.isEmpty()) part else "$cur\\$part"
            if (!share.folderExists(cur)) {
                share.mkdir(cur)
            }
        }
    }

    private fun validateSidecarName(fileName: String) {
        if (fileName.isEmpty() ||
            fileName.contains('/') ||
            fileName.contains('\\') ||
            fileName == "." ||
            fileName == ".."
        ) {
            throw IllegalArgumentException("Invalid sidecar name: $fileName")
        }
    }

    private fun resolveUniqueName(desired: String, existing: Set<String>): String {
        val lower = existing.map { it.lowercase() }.toSet()
        if (!lower.contains(desired.lowercase())) return desired
        val dot = desired.lastIndexOf('.')
        val hasExt = dot > 0 && dot < desired.length - 1
        val stem = if (hasExt) desired.substring(0, dot) else desired
        val ext = if (hasExt) desired.substring(dot) else ""
        var i = 2
        while (true) {
            val cand = "$stem ($i)$ext"
            if (!lower.contains(cand.lowercase())) return cand
            i++
        }
    }
}
