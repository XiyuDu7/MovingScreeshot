package com.example.file_mover

import android.content.Context
import android.content.Intent
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        const val TAG = "MainActivity"
        const val CHANNEL = "com.example.filemover/channel"
        const val PREFS_NAME = "file_mover_prefs"
        const val KEY_SOURCE_PATH = "source_path"
        const val KEY_DEST_PATH = "dest_path"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startService" -> handleStartService(call.argument("sourcePath"), call.argument("destPath"), result)
                "stopService" -> handleStopService(result)
                "updateDirectories" -> handleUpdateDirectories(call.argument("sourcePath"), call.argument("destPath"), result)
                "isServiceRunning" -> handleIsServiceRunning(result)
                else -> result.notImplemented()
            }
        }
    }

    private fun handleStartService(sourcePath: String?, destPath: String?, result: MethodChannel.Result) {
        try {
            Log.d(TAG, "startService called with sourcePath=$sourcePath, destPath=$destPath")

            if (sourcePath.isNullOrEmpty() || destPath.isNullOrEmpty()) {
                result.error("INVALID_ARGS", "sourcePath and destPath are required", null)
                return
            }

            val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putString(KEY_SOURCE_PATH, sourcePath)
                .putString(KEY_DEST_PATH, destPath)
                .apply()

            val intent = Intent(this, FileMonitorService::class.java)
            startForegroundService(intent)

            Log.d(TAG, "FileMonitorService started")
            result.success(true)
        } catch (e: Exception) {
            Log.e(TAG, "Error starting service", e)
            result.error("START_ERROR", "Failed to start service: ${e.message}", null)
        }
    }

    private fun handleStopService(result: MethodChannel.Result) {
        try {
            Log.d(TAG, "stopService called")

            val intent = Intent(this, FileMonitorService::class.java)
            stopService(intent)

            Log.d(TAG, "FileMonitorService stopped")
            result.success(true)
        } catch (e: Exception) {
            Log.e(TAG, "Error stopping service", e)
            result.error("STOP_ERROR", "Failed to stop service: ${e.message}", null)
        }
    }

    private fun handleUpdateDirectories(sourcePath: String?, destPath: String?, result: MethodChannel.Result) {
        try {
            Log.d(TAG, "updateDirectories called with sourcePath=$sourcePath, destPath=$destPath")

            if (sourcePath.isNullOrEmpty() || destPath.isNullOrEmpty()) {
                result.error("INVALID_ARGS", "sourcePath and destPath are required", null)
                return
            }

            val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putString(KEY_SOURCE_PATH, sourcePath)
                .putString(KEY_DEST_PATH, destPath)
                .apply()

            Log.d(TAG, "Directories updated in SharedPreferences")

            // If the service is currently running, restart it to pick up new paths
            if (FileMonitorService.isRunning) {
                Log.d(TAG, "Service is running, restarting with new directories")

                val stopIntent = Intent(this, FileMonitorService::class.java)
                stopService(stopIntent)

                val startIntent = Intent(this, FileMonitorService::class.java)
                startForegroundService(startIntent)

                Log.d(TAG, "FileMonitorService restarted with updated directories")
            }

            result.success(true)
        } catch (e: Exception) {
            Log.e(TAG, "Error updating directories", e)
            result.error("UPDATE_ERROR", "Failed to update directories: ${e.message}", null)
        }
    }

    private fun handleIsServiceRunning(result: MethodChannel.Result) {
        try {
            val running = FileMonitorService.isRunning
            Log.d(TAG, "isServiceRunning: $running")
            result.success(running)
        } catch (e: Exception) {
            Log.e(TAG, "Error checking service status", e)
            result.error("STATUS_ERROR", "Failed to check service status: ${e.message}", null)
        }
    }
}
