package com.yuanzhe.my_anime.downloads

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors

/**
 * Android MethodChannel bridging Phase 2 downloads to SAF (`ACTION_OPEN_DOCUMENT_TREE`),
 * loopback Range streaming for `media_kit`, foreground-service notifications, and
 * full-flavor-only `libaria2c.so` discovery.
 */
class DownloadsChannel(
    private val activity: Activity,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL_NAME = "com.yuanzhe.my_anime/downloads"
        const val REQUEST_PICK_TREE = 42081
    }

    private val channel = MethodChannel(messenger, CHANNEL_NAME)
    private val executor = Executors.newCachedThreadPool()
    private val streamServer = SafStreamServer(activity.contentResolver)
    private val smbManager = SmbManager()
    private val smbStreamServer = SmbStreamServer()
    private val cancelledTransfers = ConcurrentHashMap.newKeySet<String>()
    private var pendingPickResult: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler(this)
    }

    /**
     * Purpose: Release channel handlers, background workers and any active loopback stream server.
     * Inputs: None.
     * Returns: None.
     * Side effects: Detaches MethodChannel, stops `SafStreamServer` and shuts down worker pool.
     * Notes: Call from `MainActivity.onDestroy`.
     */
    fun dispose() {
        channel.setMethodCallHandler(null)
        streamServer.stop()
        smbStreamServer.stop()
        smbManager.close()
        executor.shutdownNow()
        pendingPickResult = null
    }

    /**
     * Purpose: Handle the system SAF directory picker result forwarded from `MainActivity.onActivityResult`.
     * Inputs: `requestCode`, `resultCode`, `data`.
     * Returns: `true` if handled by this channel, else `false`.
     * Side effects: Persists read/write URI permission and completes the pending Flutter call.
     * Notes: None.
     */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_PICK_TREE) return false
        val result = pendingPickResult ?: return true
        pendingPickResult = null

        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return true
        }
        try {
            val flags = Intent.FLAG_GRANT_READ_URI_PERMISSION or
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            activity.contentResolver.takePersistableUriPermission(uri, flags)
            result.success(
                mapOf(
                    "treeUri" to uri.toString(),
                    "label" to friendlyTreeLabel(uri)
                )
            )
        } catch (t: Throwable) {
            result.error("SAF_PERMISSION", t.message, null)
        }
        return true
    }

    /**
     * Purpose: Dispatch Flutter MethodChannel calls for SAF file operations, streaming, and service status.
     * Inputs: `call`, `result`.
     * Returns: None (replies via `result`).
     * Side effects: Performs SAF ContentResolver I/O on a background pool or launches the SAF picker on UI thread.
     * Notes: Keeps heavy I/O off the Android main thread.
     */
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pickDirectory" -> launchDirectoryPicker(result)
            "hasPersistedPermission" -> {
                val uriStr = call.argument<String>("treeUri").orEmpty()
                result.success(hasPersistedPermission(uriStr))
            }
            "getNativeAria2Path" -> {
                val nativeDir = activity.applicationInfo.nativeLibraryDir
                val binary = File(nativeDir, "libaria2c.so")
                result.success(if (binary.exists() && binary.canExecute()) binary.absolutePath else null)
            }
            "updateForegroundService" -> {
                val activeCount = call.argument<Int>("activeCount") ?: 0
                val title = call.argument<String>("title").orEmpty()
                val progress = call.argument<Int>("progress") ?: -1
                val contentTitle = call.argument<String>("contentTitle")
                DownloadForegroundService.update(activity, activeCount, title, progress, contentTitle)
                result.success(null)
            }
            "cancelTransfer" -> {
                val transferId = call.argument<String>("transferId")
                if (!transferId.isNullOrEmpty()) {
                    cancelledTransfers.add(transferId)
                }
                result.success(null)
            }
            "listFilesRecursive" -> runIo(result) {
                val treeUri = Uri.parse(call.argument<String>("treeUri")!!)
                val under = call.argument<String>("underRelativeDir")
                listFilesRecursive(treeUri, under)
            }
            "exists" -> runIo(result) {
                val treeUri = Uri.parse(call.argument<String>("treeUri")!!)
                val rel = call.argument<String>("relativePath")!!
                findDocument(treeUri, rel) != null
            }
            "fileSize" -> runIo(result) {
                val treeUri = Uri.parse(call.argument<String>("treeUri")!!)
                val rel = call.argument<String>("relativePath")!!
                findDocument(treeUri, rel)?.sizeBytes ?: 0L
            }
            "importLocalFile" -> runIo(result) {
                val treeUri = Uri.parse(call.argument<String>("treeUri")!!)
                val localSourcePath = call.argument<String>("localSourcePath")!!
                val targetRelativeDir = call.argument<String>("targetRelativeDir").orEmpty()
                val targetFileName = call.argument<String>("targetFileName")!!
                val moveSource = call.argument<Boolean>("moveSource") ?: true
                val transferId = call.argument<String>("transferId")
                try {
                    importLocalFile(
                        treeUri,
                        localSourcePath,
                        targetRelativeDir,
                        targetFileName,
                        moveSource,
                        onProgress = makeProgressEmitter(transferId),
                        isCancelled = makeCancelChecker(transferId)
                    )
                } finally {
                    if (transferId != null) cancelledTransfers.remove(transferId)
                }
            }
            "moveFile" -> runIo(result) {
                val treeUri = Uri.parse(call.argument<String>("treeUri")!!)
                val fromRel = call.argument<String>("fromRelativePath")!!
                val toDir = call.argument<String>("toRelativeDir").orEmpty()
                val toName = call.argument<String>("toFileName")!!
                moveFile(treeUri, fromRel, toDir, toName)
            }
            "copyOut" -> runIo(result) {
                val treeUri = Uri.parse(call.argument<String>("treeUri")!!)
                val rel = call.argument<String>("relativePath")!!
                val destPath = call.argument<String>("destinationLocalPath")!!
                val transferId = call.argument<String>("transferId")
                try {
                    copyOut(
                        treeUri,
                        rel,
                        destPath,
                        onProgress = makeProgressEmitter(transferId),
                        isCancelled = makeCancelChecker(transferId)
                    )
                } finally {
                    if (transferId != null) cancelledTransfers.remove(transferId)
                }
                null
            }
            "deleteFile" -> runIo(result) {
                val treeUri = Uri.parse(call.argument<String>("treeUri")!!)
                val rel = call.argument<String>("relativePath")!!
                deleteFile(treeUri, rel)
            }
            "registerStream" -> runIo(result) {
                val treeUri = Uri.parse(call.argument<String>("treeUri")!!)
                val rel = call.argument<String>("relativePath")!!
                val info = findDocument(treeUri, rel)
                    ?: throw IllegalStateException("File not found in SAF folder: $rel")
                val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, info.documentId)
                streamServer.register(docUri, mimeTypeFor(info.name), info.sizeBytes)
            }
            "readSidecarFile" -> runIo(result) {
                val treeUri = Uri.parse(call.argument<String>("treeUri")!!)
                val fileName = call.argument<String>("fileName")!!
                readSafSidecarFile(treeUri, fileName)
            }
            "writeSidecarFile" -> runIo(result) {
                val treeUri = Uri.parse(call.argument<String>("treeUri")!!)
                val fileName = call.argument<String>("fileName")!!
                val content = call.argument<String>("content")!!
                writeSafSidecarFile(treeUri, fileName, content)
            }
            "readSidecarBytes" -> runIo(result) {
                val treeUri = Uri.parse(call.argument<String>("treeUri")!!)
                val fileName = call.argument<String>("fileName")!!
                readSafSidecarBytes(treeUri, fileName)
            }
            "writeSidecarBytes" -> runIo(result) {
                val treeUri = Uri.parse(call.argument<String>("treeUri")!!)
                val fileName = call.argument<String>("fileName")!!
                val bytes = call.argument<ByteArray>("bytes")!!
                writeSafSidecarBytes(treeUri, fileName, bytes)
            }
            "deleteSidecarFile" -> runIo(result) {
                val treeUri = Uri.parse(call.argument<String>("treeUri")!!)
                val fileName = call.argument<String>("fileName")!!
                deleteSafSidecarFile(treeUri, fileName)
            }
            // ── SMB2/SMB3 operations ──
            "smbTestConnection" -> runIo(result) {
                smbManager.testConnection(parseSmbTarget(call))
            }
            "smbListFilesRecursive" -> runIo(result) {
                val under = call.argument<String>("underRelativeDir")
                smbManager.listFilesRecursive(parseSmbTarget(call), under)
            }
            "smbExists" -> runIo(result) {
                val rel = call.argument<String>("relativePath")!!
                smbManager.exists(parseSmbTarget(call), rel)
            }
            "smbFileSize" -> runIo(result) {
                val rel = call.argument<String>("relativePath")!!
                smbManager.fileSize(parseSmbTarget(call), rel)
            }
            "smbReadSidecarFile" -> runIo(result) {
                val fileName = call.argument<String>("fileName")!!
                smbManager.readSidecarFile(parseSmbTarget(call), fileName)
            }
            "smbWriteSidecarFile" -> runIo(result) {
                val fileName = call.argument<String>("fileName")!!
                val content = call.argument<String>("content")!!
                smbManager.writeSidecarFile(parseSmbTarget(call), fileName, content)
            }
            "smbTryLockIndex" -> runIo(result) {
                smbManager.tryLockIndex(
                    parseSmbTarget(call),
                    call.argument<String>("fileName")!!,
                    call.argument<String>("payload")
                )
            }
            "smbSidecarModifiedAt" -> runIo(result) {
                smbManager.sidecarModifiedAt(
                    parseSmbTarget(call),
                    call.argument<String>("fileName")!!
                )
            }
            "smbReadSidecarBytes" -> runIo(result) {
                val fileName = call.argument<String>("fileName")!!
                smbManager.readSidecarBytes(parseSmbTarget(call), fileName)
            }
            "smbWriteSidecarBytes" -> runIo(result) {
                val fileName = call.argument<String>("fileName")!!
                val bytes = call.argument<ByteArray>("bytes")!!
                smbManager.writeSidecarBytes(parseSmbTarget(call), fileName, bytes)
            }
            "smbDeleteSidecarFile" -> runIo(result) {
                val fileName = call.argument<String>("fileName")!!
                smbManager.deleteSidecarFile(parseSmbTarget(call), fileName)
            }
            "smbImportLocalFile" -> runIo(result) {
                val localSourcePath = call.argument<String>("localSourcePath")!!
                val targetRelativeDir = call.argument<String>("targetRelativeDir").orEmpty()
                val targetFileName = call.argument<String>("targetFileName")!!
                val moveSource = call.argument<Boolean>("moveSource") ?: true
                val transferId = call.argument<String>("transferId")
                try {
                    smbManager.importLocalFile(
                        parseSmbTarget(call),
                        localSourcePath,
                        targetRelativeDir,
                        targetFileName,
                        moveSource,
                        onProgress = makeProgressEmitter(transferId),
                        isCancelled = makeCancelChecker(transferId)
                    )
                } finally {
                    if (transferId != null) cancelledTransfers.remove(transferId)
                }
            }
            "smbMoveFile" -> runIo(result) {
                val fromRel = call.argument<String>("fromRelativePath")!!
                val toDir = call.argument<String>("toRelativeDir").orEmpty()
                val toName = call.argument<String>("toFileName")!!
                smbManager.moveFile(parseSmbTarget(call), fromRel, toDir, toName)
            }
            "smbCopyOut" -> runIo(result) {
                val rel = call.argument<String>("relativePath")!!
                val destPath = call.argument<String>("destinationLocalPath")!!
                val transferId = call.argument<String>("transferId")
                try {
                    smbManager.copyOut(
                        parseSmbTarget(call),
                        rel,
                        destPath,
                        onProgress = makeProgressEmitter(transferId),
                        isCancelled = makeCancelChecker(transferId)
                    )
                } finally {
                    if (transferId != null) cancelledTransfers.remove(transferId)
                }
                null
            }
            "smbDeleteFile" -> runIo(result) {
                val rel = call.argument<String>("relativePath")!!
                smbManager.deleteFile(parseSmbTarget(call), rel)
            }
            "smbRegisterStream" -> runIo(result) {
                val rel = call.argument<String>("relativePath")!!
                val name = rel.substringAfterLast('/')
                smbStreamServer.register(parseSmbTarget(call), rel, mimeTypeFor(name))
            }
            else -> result.notImplemented()
        }
    }

    private fun makeProgressEmitter(transferId: String?): ((Long, Long) -> Unit)? {
        if (transferId.isNullOrEmpty()) return null
        return { transferred, total ->
            activity.runOnUiThread {
                try {
                    channel.invokeMethod(
                        "onTransferProgress",
                        mapOf(
                            "transferId" to transferId,
                            "transferredBytes" to transferred,
                            "totalBytes" to total
                        )
                    )
                } catch (_: Throwable) {
                }
            }
        }
    }

    private fun makeCancelChecker(transferId: String?): (() -> Boolean)? {
        if (transferId.isNullOrEmpty()) return null
        return { cancelledTransfers.contains(transferId) }
    }

    private fun runIo(result: MethodChannel.Result, block: () -> Any?) {
        executor.execute {
            try {
                val value = block()
                activity.runOnUiThread { result.success(value) }
            } catch (t: SmbTransferCancelledException) {
                activity.runOnUiThread {
                    result.error("TRANSFER_CANCELLED", t.message ?: "Transfer canceled", null)
                }
            } catch (t: Throwable) {
                activity.runOnUiThread {
                    result.error("DOWNLOADS_IO", t.message ?: t.toString(), null)
                }
            }
        }
    }

    private fun launchDirectoryPicker(result: MethodChannel.Result) {
        if (pendingPickResult != null) {
            result.error("BUSY", "Directory picker already active", null)
            return
        }
        pendingPickResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PREFIX_URI_PERMISSION
            )
            // Hint the system picker toward `Movies/` when available.
            val moviesHint = Uri.parse(
                "content://com.android.externalstorage.documents/document/primary%3AMovies"
            )
            putExtra(DocumentsContract.EXTRA_INITIAL_URI, moviesHint)
        }
        try {
            activity.startActivityForResult(intent, REQUEST_PICK_TREE)
        } catch (t: Throwable) {
            pendingPickResult = null
            result.error("PICKER_FAILED", t.message, null)
        }
    }

    private fun hasPersistedPermission(treeUriStr: String): Boolean {
        if (treeUriStr.isEmpty()) return false
        return activity.contentResolver.persistedUriPermissions.any {
            it.uri.toString() == treeUriStr && it.isReadPermission && it.isWritePermission
        }
    }

    private fun friendlyTreeLabel(treeUri: Uri): String {
        val docId = try {
            DocumentsContract.getTreeDocumentId(treeUri)
        } catch (_: Throwable) {
            treeUri.lastPathSegment ?: "Folder"
        }
        return docId.substringAfter(":", docId).ifEmpty { "Internal Storage" }
    }

    private data class DocNode(
        val documentId: String,
        val name: String,
        val mimeType: String,
        val sizeBytes: Long,
        val lastModifiedMs: Long
    ) {
        val isDir: Boolean get() = mimeType == DocumentsContract.Document.MIME_TYPE_DIR
    }

    private fun listChildren(treeUri: Uri, parentDocId: String): List<DocNode> {
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentDocId)
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED
        )
        val nodes = mutableListOf<DocNode>()
        activity.contentResolver.query(childrenUri, projection, null, null, null)?.use { cursor ->
            val idxId = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
            val idxName = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
            val idxMime = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_MIME_TYPE)
            val idxSize = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_SIZE)
            val idxMod = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_LAST_MODIFIED)
            while (cursor.moveToNext()) {
                val id = if (idxId >= 0) cursor.getString(idxId) else continue
                val name = if (idxName >= 0) cursor.getString(idxName) ?: continue else continue
                val mime = if (idxMime >= 0) cursor.getString(idxMime).orEmpty() else ""
                val size = if (idxSize >= 0 && !cursor.isNull(idxSize)) cursor.getLong(idxSize) else 0L
                val mod = if (idxMod >= 0 && !cursor.isNull(idxMod)) cursor.getLong(idxMod) else 0L
                nodes.add(DocNode(id, name, mime, size, mod))
            }
        }
        return nodes
    }

    private fun splitSafe(relativePath: String): List<String> {
        val parts = relativePath.replace('\\', '/').split('/').filter { it.isNotEmpty() && it != "." }
        if (parts.any { it == ".." }) {
            throw IllegalArgumentException("Invalid relative path: $relativePath")
        }
        return parts
    }

    private fun findDocument(treeUri: Uri, relativePath: String): DocNode? {
        val parts = splitSafe(relativePath)
        if (parts.isEmpty()) return null
        var currentDocId = DocumentsContract.getTreeDocumentId(treeUri)
        var currentNode: DocNode? = null
        for (segment in parts) {
            val match = listChildren(treeUri, currentDocId).firstOrNull {
                it.name.equals(segment, ignoreCase = true)
            } ?: return null
            currentNode = match
            currentDocId = match.documentId
        }
        return currentNode
    }

    private fun ensureDir(treeUri: Uri, relativeDir: String): String {
        val parts = splitSafe(relativeDir)
        var currentDocId = DocumentsContract.getTreeDocumentId(treeUri)
        for (segment in parts) {
            val existing = listChildren(treeUri, currentDocId).firstOrNull {
                it.isDir && it.name.equals(segment, ignoreCase = true)
            }
            if (existing != null) {
                currentDocId = existing.documentId
            } else {
                val parentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, currentDocId)
                val created = DocumentsContract.createDocument(
                    activity.contentResolver,
                    parentUri,
                    DocumentsContract.Document.MIME_TYPE_DIR,
                    segment
                ) ?: throw IllegalStateException("Could not create SAF directory: $segment")
                currentDocId = DocumentsContract.getDocumentId(created)
            }
        }
        return currentDocId
    }

    private fun listFilesRecursive(treeUri: Uri, underRelativeDir: String?): List<Map<String, Any>> {
        val startSegments = if (underRelativeDir.isNullOrEmpty()) emptyList() else splitSafe(underRelativeDir)
        var startDocId = DocumentsContract.getTreeDocumentId(treeUri)
        for (seg in startSegments) {
            val child = listChildren(treeUri, startDocId).firstOrNull {
                it.isDir && it.name.equals(seg, ignoreCase = true)
            } ?: return emptyList()
            startDocId = child.documentId
        }

        val results = mutableListOf<Map<String, Any>>()
        fun walk(docId: String, prefix: String) {
            for (child in listChildren(treeUri, docId)) {
                if (child.name.startsWith(".")) continue
                val rel = if (prefix.isEmpty()) child.name else "$prefix/${child.name}"
                if (child.isDir) {
                    walk(child.documentId, rel)
                } else {
                    results.add(
                        mapOf(
                            "relativePath" to rel,
                            "sizeBytes" to child.sizeBytes,
                            "modifiedAtMs" to child.lastModifiedMs
                        )
                    )
                }
            }
        }
        walk(startDocId, startSegments.joinToString("/"))
        return results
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

    private fun importLocalFile(
        treeUri: Uri,
        localSourcePath: String,
        targetRelativeDir: String,
        targetFileName: String,
        moveSource: Boolean,
        onProgress: ((Long, Long) -> Unit)? = null,
        isCancelled: (() -> Boolean)? = null
    ): String {
        val srcFile = File(localSourcePath)
        if (!srcFile.exists()) {
            throw IllegalStateException("Local source file missing: $localSourcePath")
        }
        val expectedLen = srcFile.length()
        val dirDocId = ensureDir(treeUri, targetRelativeDir)
        val existingNames = listChildren(treeUri, dirDocId).map { it.name }.toSet()
        val uniqueName = resolveUniqueName(targetFileName, existingNames)

        val parentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, dirDocId)
        val createdUri = DocumentsContract.createDocument(
            activity.contentResolver,
            parentUri,
            mimeTypeFor(uniqueName),
            uniqueName
        ) ?: throw IllegalStateException("Could not create SAF file: $uniqueName")

        var copied = 0L
        try {
            onProgress?.invoke(0L, expectedLen)
            activity.contentResolver.openOutputStream(createdUri, "w")?.use { out ->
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
            } ?: throw IllegalStateException("Could not open SAF output stream")
            if (copied != expectedLen) {
                throw IllegalStateException("SAF copy size mismatch ($copied != $expectedLen)")
            }
        } catch (t: Throwable) {
            try {
                DocumentsContract.deleteDocument(activity.contentResolver, createdUri)
            } catch (_: Throwable) {
            }
            throw t
        }

        if (moveSource) {
            srcFile.delete()
        }

        val cleanDir = splitSafe(targetRelativeDir).joinToString("/")
        return if (cleanDir.isEmpty()) uniqueName else "$cleanDir/$uniqueName"
    }

    private fun moveFile(
        treeUri: Uri,
        fromRelativePath: String,
        toRelativeDir: String,
        toFileName: String
    ): String {
        val cleanFrom = splitSafe(fromRelativePath).joinToString("/")
        val cleanDir = splitSafe(toRelativeDir).joinToString("/")
        val targetRel = if (cleanDir.isEmpty()) toFileName else "$cleanDir/$toFileName"
        if (cleanFrom.equals(targetRel, ignoreCase = true)) return cleanFrom

        val srcNode = findDocument(treeUri, cleanFrom)
            ?: throw IllegalStateException("Source SAF file missing: $cleanFrom")
        val srcUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, srcNode.documentId)

        val destDirDocId = ensureDir(treeUri, cleanDir)
        val existingNames = listChildren(treeUri, destDirDocId).map { it.name }.toSet()
        val uniqueName = resolveUniqueName(toFileName, existingNames)
        val destParentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, destDirDocId)

        val createdUri = DocumentsContract.createDocument(
            activity.contentResolver,
            destParentUri,
            mimeTypeFor(uniqueName),
            uniqueName
        ) ?: throw IllegalStateException("Could not create destination SAF file: $uniqueName")

        try {
            activity.contentResolver.openInputStream(srcUri)?.use { input ->
                activity.contentResolver.openOutputStream(createdUri, "w")?.use { out ->
                    val buf = ByteArray(64 * 1024)
                    while (true) {
                        val n = input.read(buf)
                        if (n <= 0) break
                        out.write(buf, 0, n)
                    }
                    out.flush()
                } ?: throw IllegalStateException("Could not open SAF destination stream")
            } ?: throw IllegalStateException("Could not open SAF source stream")
        } catch (t: Throwable) {
            try {
                DocumentsContract.deleteDocument(activity.contentResolver, createdUri)
            } catch (_: Throwable) {
            }
            throw t
        }

        DocumentsContract.deleteDocument(activity.contentResolver, srcUri)
        pruneEmptyParents(treeUri, cleanFrom)
        return if (cleanDir.isEmpty()) uniqueName else "$cleanDir/$uniqueName"
    }

    private fun copyOut(
        treeUri: Uri,
        relativePath: String,
        destinationLocalPath: String,
        onProgress: ((Long, Long) -> Unit)? = null,
        isCancelled: (() -> Boolean)? = null
    ) {
        val node = findDocument(treeUri, relativePath)
            ?: throw IllegalStateException("SAF file not found: $relativePath")
        val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, node.documentId)
        val totalLen = node.sizeBytes
        val destFile = File(destinationLocalPath)
        destFile.parentFile?.mkdirs()
        try {
            onProgress?.invoke(0L, totalLen)
            var copied = 0L
            var lastEmit = 0L
            activity.contentResolver.openInputStream(docUri)?.use { input ->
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
            } ?: throw IllegalStateException("Could not open SAF file for reading")
        } catch (t: Throwable) {
            try {
                if (destFile.exists()) destFile.delete()
            } catch (_: Throwable) {
            }
            throw t
        }
    }

    private fun deleteFile(treeUri: Uri, relativePath: String): Boolean {
        val clean = splitSafe(relativePath).joinToString("/")
        val node = findDocument(treeUri, clean) ?: return false
        val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, node.documentId)
        val deleted = DocumentsContract.deleteDocument(activity.contentResolver, docUri)
        if (deleted) pruneEmptyParents(treeUri, clean)
        return deleted
    }

    private fun pruneEmptyParents(treeUri: Uri, fileRelativePath: String) {
        val parts = splitSafe(fileRelativePath).toMutableList()
        if (parts.size <= 1) return
        parts.removeAt(parts.lastIndex)
        while (parts.isNotEmpty()) {
            val dirRel = parts.joinToString("/")
            val dirNode = findDocument(treeUri, dirRel) ?: break
            if (!dirNode.isDir) break
            if (listChildren(treeUri, dirNode.documentId).isNotEmpty()) break
            val dirUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, dirNode.documentId)
            try {
                DocumentsContract.deleteDocument(activity.contentResolver, dirUri)
            } catch (_: Throwable) {
                break
            }
            parts.removeAt(parts.lastIndex)
        }
    }

    private fun parseSmbTarget(call: MethodCall): SmbTarget = SmbTarget(
        host = call.argument<String>("host")!!,
        port = call.argument<Int>("port") ?: 445,
        share = call.argument<String>("share")!!,
        basePath = call.argument<String>("basePath").orEmpty(),
        username = call.argument<String>("username"),
        password = call.argument<String>("password"),
        domain = call.argument<String>("domain")
    )

    private fun readSafSidecarBytes(treeUri: Uri, fileName: String): ByteArray? {
        if (fileName.isEmpty() || fileName == "." || fileName == ".." || fileName.contains('/') || fileName.contains('\\')) return null
        val rootDocId = DocumentsContract.getTreeDocumentId(treeUri)
        val match = listChildren(treeUri, rootDocId).firstOrNull {
            !it.isDir && it.name.equals(fileName, ignoreCase = true)
        } ?: return null
        val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, match.documentId)
        return activity.contentResolver.openInputStream(docUri)?.use { input ->
            input.readBytes()
        }
    }

    private fun writeSafSidecarBytes(treeUri: Uri, fileName: String, bytes: ByteArray): Boolean {
        if (fileName.isEmpty() || fileName == "." || fileName == ".." || fileName.contains('/') || fileName.contains('\\')) return false
        return try {
            val rootDocId = DocumentsContract.getTreeDocumentId(treeUri)
            val existing = listChildren(treeUri, rootDocId).firstOrNull {
                !it.isDir && it.name.equals(fileName, ignoreCase = true)
            }
            val targetUri = if (existing != null) {
                DocumentsContract.buildDocumentUriUsingTree(treeUri, existing.documentId)
            } else {
                val parentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, rootDocId)
                DocumentsContract.createDocument(
                    activity.contentResolver,
                    parentUri,
                    "application/octet-stream",
                    fileName
                ) ?: return false
            }
            activity.contentResolver.openOutputStream(targetUri, "wt")?.use { out ->
                out.write(bytes)
                out.flush()
            } ?: return false
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun deleteSafSidecarFile(treeUri: Uri, fileName: String): Boolean {
        if (fileName.isEmpty() || fileName == "." || fileName == ".." || fileName.contains('/') || fileName.contains('\\')) return false
        return try {
            val rootDocId = DocumentsContract.getTreeDocumentId(treeUri)
            val existing = listChildren(treeUri, rootDocId).firstOrNull {
                !it.isDir && it.name.equals(fileName, ignoreCase = true)
            } ?: return false
            val targetUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, existing.documentId)
            DocumentsContract.deleteDocument(activity.contentResolver, targetUri)
        } catch (_: Throwable) {
            false
        }
    }

    private fun readSafSidecarFile(treeUri: Uri, fileName: String): String? =
        readSafSidecarBytes(treeUri, fileName)?.toString(Charsets.UTF_8)

    private fun writeSafSidecarFile(treeUri: Uri, fileName: String, content: String): Boolean =
        writeSafSidecarBytes(treeUri, fileName, content.toByteArray(Charsets.UTF_8))

    private fun mimeTypeFor(fileName: String): String {
        return when (fileName.substringAfterLast('.', "").lowercase()) {
            "mkv" -> "video/x-matroska"
            "mp4", "m4v" -> "video/mp4"
            "webm" -> "video/webm"
            "avi" -> "video/x-msvideo"
            "ts" -> "video/mp2t"
            "mov" -> "video/quicktime"
            // Use `application/octet-stream` for sidecar subtitles so Android SAF never
            // auto-appends `.txt` or rejects `.ass`/`.ssa`/`.srt`/`.vtt` filenames!
            else -> "application/octet-stream"
        }
    }
}
