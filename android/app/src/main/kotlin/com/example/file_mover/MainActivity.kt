package com.example.file_mover

import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.Settings
import android.util.Log
import android.view.View
import android.widget.TextView
import android.widget.Toast
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import com.google.android.material.button.MaterialButton

class MainActivity : AppCompatActivity() {

    companion object {
        const val TAG = "MainActivity"
        const val PREFS_NAME = "file_mover_prefs"
        const val KEY_SOURCE_PATH = "source_path"
        const val KEY_DEST_PATH = "dest_path"
    }

    private lateinit var prefs: SharedPreferences
    private lateinit var editSourcePath: com.google.android.material.textfield.TextInputEditText
    private lateinit var editDestPath: com.google.android.material.textfield.TextInputEditText
    private lateinit var btnToggleService: MaterialButton
    private lateinit var statusDot: View
    private lateinit var statusTitle: TextView
    private lateinit var statusSubtitle: TextView
    private lateinit var permissionIcon: android.widget.ImageView
    private lateinit var permissionText: TextView
    private lateinit var btnGrantPermission: MaterialButton

    // ── Directory picker launchers ──

    private val sourcePickerLauncher = registerForActivityResult(
        ActivityResultContracts.OpenDocumentTree()
    ) { uri ->
        uri?.let {
            val path = convertUriToPath(it)
            if (path != null) {
                editSourcePath.setText(path)
                Log.d(TAG, "Source directory selected: $path")
            } else {
                Toast.makeText(this, "Could not resolve directory path", Toast.LENGTH_SHORT).show()
            }
        }
    }

    private val destPickerLauncher = registerForActivityResult(
        ActivityResultContracts.OpenDocumentTree()
    ) { uri ->
        uri?.let {
            val path = convertUriToPath(it)
            if (path != null) {
                editDestPath.setText(path)
                Log.d(TAG, "Destination directory selected: $path")
            } else {
                Toast.makeText(this, "Could not resolve directory path", Toast.LENGTH_SHORT).show()
            }
        }
    }

    private val storagePermissionLauncher = registerForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) {
        updatePermissionUI()
        updateServiceUI()
    }

    // ── Lifecycle ──

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        bindViews()
        setupListeners()
        loadSavedPaths()
        requestNotificationPermission()
        updatePermissionUI()
        updateServiceUI()
    }

    override fun onResume() {
        super.onResume()
        updatePermissionUI()
        updateServiceUI()
    }

    // ── View Binding ──

    private fun bindViews() {
        editSourcePath = findViewById(R.id.editSourcePath)
        editDestPath = findViewById(R.id.editDestPath)
        btnToggleService = findViewById(R.id.btnToggleService)
        statusDot = findViewById(R.id.statusDot)
        statusTitle = findViewById(R.id.statusTitle)
        statusSubtitle = findViewById(R.id.statusSubtitle)
        permissionIcon = findViewById(R.id.permissionIcon)
        permissionText = findViewById(R.id.permissionText)
        btnGrantPermission = findViewById(R.id.btnGrantPermission)
    }

    // ── Event Listeners ──

    private fun setupListeners() {
        // Browse buttons
        findViewById<MaterialButton>(R.id.btnBrowseSource).setOnClickListener {
            sourcePickerLauncher.launch(null)
        }

        findViewById<MaterialButton>(R.id.btnBrowseDest).setOnClickListener {
            destPickerLauncher.launch(null)
        }

        // Grant permission button
        btnGrantPermission.setOnClickListener {
            requestStoragePermission()
        }

        // Start/Stop service toggle
        btnToggleService.setOnClickListener {
            if (FileMonitorService.isRunning) {
                stopMonitorService()
            } else {
                startMonitorService()
            }
        }
    }

    // ── Saved Paths ──

    private fun loadSavedPaths() {
        val savedSource = prefs.getString(KEY_SOURCE_PATH, null)
        val savedDest = prefs.getString(KEY_DEST_PATH, null)

        if (!savedSource.isNullOrEmpty()) {
            editSourcePath.setText(savedSource)
        }
        if (!savedDest.isNullOrEmpty()) {
            editDestPath.setText(savedDest)
        }
    }

    private fun savePaths(source: String, dest: String) {
        prefs.edit()
            .putString(KEY_SOURCE_PATH, source)
            .putString(KEY_DEST_PATH, dest)
            .apply()
    }

    // ── Service Control ──

    private fun startMonitorService() {
        if (!Environment.isExternalStorageManager()) {
            Toast.makeText(this, "Grant 'All Files Access' first", Toast.LENGTH_LONG).show()
            requestStoragePermission()
            return
        }

        val source = editSourcePath.text?.toString()?.trim() ?: ""
        val dest = editDestPath.text?.toString()?.trim() ?: ""

        if (source.isEmpty() || dest.isEmpty()) {
            Toast.makeText(this, "Set both source and destination directories", Toast.LENGTH_SHORT).show()
            return
        }

        try {
            savePaths(source, dest)
            val intent = Intent(this, FileMonitorService::class.java)
            startForegroundService(intent)
            Log.d(TAG, "FileMonitorService started")

            // Small delay to let the service start before updating UI
            statusDot.postDelayed({ updateServiceUI() }, 500)
        } catch (e: Exception) {
            Log.e(TAG, "Error starting service", e)
            Toast.makeText(this, "Failed to start: ${e.message}", Toast.LENGTH_LONG).show()
        }
    }

    private fun stopMonitorService() {
        try {
            val intent = Intent(this, FileMonitorService::class.java)
            stopService(intent)
            Log.d(TAG, "FileMonitorService stopped")
            updateServiceUI()
        } catch (e: Exception) {
            Log.e(TAG, "Error stopping service", e)
            Toast.makeText(this, "Failed to stop: ${e.message}", Toast.LENGTH_LONG).show()
        }
    }

    // ── Permissions ──

    private fun requestStoragePermission() {
        try {
            val intent = Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION).apply {
                addCategory("android.intent.category.DEFAULT")
                data = Uri.parse("package:$packageName")
            }
            storagePermissionLauncher.launch(intent)
        } catch (e: Exception) {
            // Fallback to general settings
            val intent = Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION)
            storagePermissionLauncher.launch(intent)
        }
    }

    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS)
                != PackageManager.PERMISSION_GRANTED
            ) {
                requestPermissions(
                    arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),
                    100
                )
            }
        }
    }

    // ── UI Updates ──

    private fun updatePermissionUI() {
        val granted = Environment.isExternalStorageManager()

        if (granted) {
            permissionText.text = "All Files Access Granted"
            permissionIcon.setImageResource(android.R.drawable.ic_dialog_info)
            btnGrantPermission.visibility = View.GONE
        } else {
            permissionText.text = "Permission Required"
            permissionIcon.setImageResource(android.R.drawable.ic_dialog_alert)
            btnGrantPermission.visibility = View.VISIBLE
        }
    }

    private fun updateServiceUI() {
        val running = FileMonitorService.isRunning

        // Status dot
        val dotDrawable = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(
                getColor(if (running) R.color.status_active else R.color.status_stopped)
            )
        }
        statusDot.background = dotDrawable

        // Status text
        statusTitle.text = if (running) "Service Active" else "Service Stopped"
        statusSubtitle.text = if (running) "Monitoring for new files..." else "Tap Start to begin monitoring"

        // Toggle button
        btnToggleService.text = if (running) "Stop Service" else "Start Service"
        btnToggleService.setBackgroundColor(
            getColor(if (running) R.color.status_stopped else R.color.secondary)
        )

        // Disable start if no permission
        if (!running) {
            btnToggleService.isEnabled = Environment.isExternalStorageManager()
        } else {
            btnToggleService.isEnabled = true
        }
    }

    // ── URI to Path Conversion ──

    /**
     * Converts a SAF content URI (from ACTION_OPEN_DOCUMENT_TREE) to an absolute file path.
     * Works for primary storage and common external storage locations.
     */
    private fun convertUriToPath(uri: Uri): String? {
        try {
            val docId = DocumentsContract.getTreeDocumentId(uri)
            Log.d(TAG, "Document ID: $docId")

            // Format is usually "primary:path/to/folder" or "XXXX-XXXX:path"
            val parts = docId.split(":", limit = 2)

            if (parts.size < 2) {
                // Root of storage selected
                return if (parts[0] == "primary") {
                    Environment.getExternalStorageDirectory().absolutePath
                } else {
                    "/storage/${parts[0]}"
                }
            }

            val storageType = parts[0]
            val relativePath = parts[1]

            return if (storageType == "primary") {
                "${Environment.getExternalStorageDirectory().absolutePath}/$relativePath"
            } else {
                // External SD card or USB storage
                "/storage/$storageType/$relativePath"
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to convert URI to path: $uri", e)
            return null
        }
    }
}
