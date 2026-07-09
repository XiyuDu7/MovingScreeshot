package com.example.file_mover

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.FileObserver
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import java.io.File
import java.nio.file.Files
import java.nio.file.StandardCopyOption

class FileMonitorService : Service() {

    companion object {
        const val TAG = "FileMonitorService"
        const val CHANNEL_ID = "file_monitor_channel"
        const val NOTIFICATION_ID = 1
        const val PREFS_NAME = "file_mover_prefs"
        const val KEY_SOURCE_PATH = "source_path"
        const val KEY_DEST_PATH = "dest_path"

        @Volatile
        var isRunning: Boolean = false
    }

    private var fileObserver: FileObserver? = null

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "Service onCreate")
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d(TAG, "Service onStartCommand, startId=$startId")

        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("File Mover")
            .setContentText("Monitoring files in background")
            .setSmallIcon(android.R.drawable.ic_menu_save)
            .setOngoing(true)
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            ServiceCompat.startForeground(
                this,
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            ServiceCompat.startForeground(
                this,
                NOTIFICATION_ID,
                notification,
                0
            )
        }

        isRunning = true

        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val sourcePath = prefs.getString(KEY_SOURCE_PATH, null)
        val destPath = prefs.getString(KEY_DEST_PATH, null)

        if (sourcePath.isNullOrEmpty() || destPath.isNullOrEmpty()) {
            Log.e(TAG, "Source or destination path is not configured. Stopping service.")
            stopSelf(startId)
            return START_NOT_STICKY
        }

        Log.d(TAG, "Source path: $sourcePath")
        Log.d(TAG, "Destination path: $destPath")

        val sourceDir = File(sourcePath)
        if (!sourceDir.exists()) {
            Log.e(TAG, "Source directory does not exist: $sourcePath")
            stopSelf(startId)
            return START_NOT_STICKY
        }

        val destDir = File(destPath)
        if (!destDir.exists()) {
            val created = destDir.mkdirs()
            Log.d(TAG, "Created destination directory: $destPath, success=$created")
        }

        startFileObserver(sourceDir, destDir)

        return START_STICKY
    }

    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            CHANNEL_ID,
            "File Monitor",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "Notifications for file monitoring service"
        }
        val notificationManager = getSystemService(NotificationManager::class.java)
        notificationManager.createNotificationChannel(channel)
        Log.d(TAG, "Notification channel created")
    }

    private fun startFileObserver(sourceDir: File, destDir: File) {
        // Stop any existing observer
        fileObserver?.stopWatching()

        val eventMask = FileObserver.CLOSE_WRITE or FileObserver.MOVED_TO

        fileObserver = object : FileObserver(sourceDir, eventMask) {
            override fun onEvent(event: Int, path: String?) {
                if (path == null) return

                // Ignore hidden files
                if (path.startsWith(".")) {
                    Log.d(TAG, "Ignoring hidden file: $path")
                    return
                }

                val eventType = when (event and FileObserver.ALL_EVENTS) {
                    FileObserver.CLOSE_WRITE -> "CLOSE_WRITE"
                    FileObserver.MOVED_TO -> "MOVED_TO"
                    else -> "UNKNOWN($event)"
                }
                Log.d(TAG, "Event $eventType detected for file: $path")

                // Add a small delay to ensure file write is complete
                try {
                    Thread.sleep(500)
                } catch (e: InterruptedException) {
                    Log.w(TAG, "Sleep interrupted", e)
                    Thread.currentThread().interrupt()
                    return
                }

                moveFile(File(sourceDir, path), destDir)
            }
        }

        fileObserver?.startWatching()
        Log.d(TAG, "FileObserver started watching: ${sourceDir.absolutePath}")
    }

    private fun moveFile(sourceFile: File, destDir: File) {
        try {
            if (!sourceFile.exists()) {
                Log.w(TAG, "Source file no longer exists (already moved?): ${sourceFile.absolutePath}")
                return
            }

            if (!sourceFile.canRead()) {
                Log.e(TAG, "Permission denied: cannot read source file: ${sourceFile.absolutePath}")
                return
            }

            // Ensure destination directory exists
            if (!destDir.exists()) {
                destDir.mkdirs()
            }

            var destFile = File(destDir, sourceFile.name)

            // Handle duplicate filenames by appending _1, _2, etc.
            if (destFile.exists()) {
                val nameWithoutExtension = sourceFile.nameWithoutExtension
                val extension = sourceFile.extension
                var counter = 1

                do {
                    val newName = if (extension.isNotEmpty()) {
                        "${nameWithoutExtension}_${counter}.${extension}"
                    } else {
                        "${nameWithoutExtension}_${counter}"
                    }
                    destFile = File(destDir, newName)
                    counter++
                } while (destFile.exists())

                Log.d(TAG, "Destination file already exists, using: ${destFile.name}")
            }

            Files.move(
                sourceFile.toPath(),
                destFile.toPath(),
                StandardCopyOption.REPLACE_EXISTING
            )

            Log.d(TAG, "File moved successfully: ${sourceFile.name} -> ${destFile.absolutePath}")

        } catch (e: java.nio.file.NoSuchFileException) {
            Log.e(TAG, "File not found during move: ${sourceFile.absolutePath}", e)
        } catch (e: java.nio.file.AccessDeniedException) {
            Log.e(TAG, "Permission denied during move: ${sourceFile.absolutePath}", e)
        } catch (e: SecurityException) {
            Log.e(TAG, "Security exception during move: ${sourceFile.absolutePath}", e)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to move file: ${sourceFile.absolutePath}", e)
        }
    }

    override fun onTimeout(startId: Int, fgsType: Int) {
        Log.w(TAG, "Service timed out (Android 15+), startId=$startId, fgsType=$fgsType. Stopping self.")
        stopSelf(startId)
    }

    override fun onDestroy() {
        Log.d(TAG, "Service onDestroy")
        fileObserver?.stopWatching()
        fileObserver = null
        isRunning = false
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? {
        return null
    }
}
