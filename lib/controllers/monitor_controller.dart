import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

class MonitorController extends GetxController {
  // ── MethodChannel bridge to native Kotlin ──
  static const _channel = MethodChannel('com.example.filemover/channel');

  // ── Reactive state ──
  final sourcePath = '/storage/emulated/0/Download'.obs;
  final destPath = '/storage/emulated/0/MovedFiles'.obs;
  final isServiceRunning = false.obs;
  final permissionGranted = false.obs;
  final statusMessage = ''.obs;
  final isLoading = false.obs;

  // ── Text editing controllers for the UI ──
  late final TextEditingController sourceController;
  late final TextEditingController destController;

  @override
  void onInit() {
    super.onInit();
    sourceController = TextEditingController(text: sourcePath.value);
    destController = TextEditingController(text: destPath.value);

    // Sync text fields with reactive state
    sourceController.addListener(() {
      sourcePath.value = sourceController.text;
    });
    destController.addListener(() {
      destPath.value = destController.text;
    });

    _initializeState();
  }

  @override
  void onClose() {
    sourceController.dispose();
    destController.dispose();
    super.onClose();
  }

  /// Check permissions and service status on startup.
  Future<void> _initializeState() async {
    await checkPermissions();
    await checkServiceStatus();
  }

  // ── Permission Management ──

  /// Request all required permissions: MANAGE_EXTERNAL_STORAGE + POST_NOTIFICATIONS.
  Future<void> requestPermissions() async {
    isLoading.value = true;
    statusMessage.value = 'Requesting permissions...';

    try {
      // Request notification permission (Android 13+)
      final notifStatus = await Permission.notification.request();
      if (notifStatus.isDenied) {
        _log('Notification permission denied');
      }

      // Request MANAGE_EXTERNAL_STORAGE
      // This opens the system settings page (not a dialog)
      if (!await Permission.manageExternalStorage.isGranted) {
        statusMessage.value = 'Please grant "All Files Access" in Settings';
        await Permission.manageExternalStorage.request();
      }

      await checkPermissions();
    } catch (e) {
      _log('Error requesting permissions: $e');
      statusMessage.value = 'Error requesting permissions';
    } finally {
      isLoading.value = false;
    }
  }

  /// Check if all required permissions are currently granted.
  Future<void> checkPermissions() async {
    try {
      final storageGranted = await Permission.manageExternalStorage.isGranted;
      permissionGranted.value = storageGranted;

      if (storageGranted) {
        statusMessage.value = 'Permissions granted';
      } else {
        statusMessage.value = 'All Files Access permission required';
      }
    } catch (e) {
      _log('Error checking permissions: $e');
      permissionGranted.value = false;
    }
  }

  // ── Service Control ──

  /// Start the native FileMonitorService foreground service.
  Future<void> startService() async {
    if (!permissionGranted.value) {
      statusMessage.value = 'Grant permissions first';
      Get.snackbar(
        'Permission Required',
        'Please grant All Files Access before starting the service.',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );
      return;
    }

    if (sourcePath.value.trim().isEmpty || destPath.value.trim().isEmpty) {
      statusMessage.value = 'Set both directories first';
      Get.snackbar(
        'Missing Paths',
        'Please set both source and destination directories.',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );
      return;
    }

    isLoading.value = true;
    statusMessage.value = 'Starting service...';

    try {
      final result = await _channel.invokeMethod<bool>('startService', {
        'sourcePath': sourcePath.value.trim(),
        'destPath': destPath.value.trim(),
      });

      if (result == true) {
        isServiceRunning.value = true;
        statusMessage.value = 'Service running';
        _log('Service started successfully');
      }
    } on PlatformException catch (e) {
      _log('Failed to start service: ${e.message}');
      statusMessage.value = 'Failed to start: ${e.message}';
      Get.snackbar(
        'Error',
        'Failed to start service: ${e.message}',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      _log('Unexpected error starting service: $e');
      statusMessage.value = 'Unexpected error';
    } finally {
      isLoading.value = false;
    }
  }

  /// Stop the native FileMonitorService foreground service.
  Future<void> stopService() async {
    isLoading.value = true;
    statusMessage.value = 'Stopping service...';

    try {
      final result = await _channel.invokeMethod<bool>('stopService');

      if (result == true) {
        isServiceRunning.value = false;
        statusMessage.value = 'Service stopped';
        _log('Service stopped successfully');
      }
    } on PlatformException catch (e) {
      _log('Failed to stop service: ${e.message}');
      statusMessage.value = 'Failed to stop: ${e.message}';
    } catch (e) {
      _log('Unexpected error stopping service: $e');
      statusMessage.value = 'Unexpected error';
    } finally {
      isLoading.value = false;
    }
  }

  /// Update directories on a running service without restart.
  Future<void> updateDirectories() async {
    if (sourcePath.value.trim().isEmpty || destPath.value.trim().isEmpty) {
      Get.snackbar(
        'Missing Paths',
        'Please set both source and destination directories.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      final result = await _channel.invokeMethod<bool>('updateDirectories', {
        'sourcePath': sourcePath.value.trim(),
        'destPath': destPath.value.trim(),
      });

      if (result == true) {
        statusMessage.value = 'Directories updated';
        _log('Directories updated successfully');
        Get.snackbar(
          'Updated',
          'Directories updated successfully.',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 2),
        );
      }
    } on PlatformException catch (e) {
      _log('Failed to update directories: ${e.message}');
      statusMessage.value = 'Update failed: ${e.message}';
    }
  }

  /// Query native side for current service running state.
  Future<void> checkServiceStatus() async {
    try {
      final result = await _channel.invokeMethod<bool>('isServiceRunning');
      isServiceRunning.value = result ?? false;

      if (isServiceRunning.value) {
        statusMessage.value = 'Service running';
      }
    } on PlatformException catch (e) {
      _log('Failed to check service status: ${e.message}');
    } catch (e) {
      // Channel might not be available yet (e.g., first run)
      _log('Service status check unavailable: $e');
    }
  }

  void _log(String message) {
    // ignore: avoid_print
    print('[MonitorController] $message');
  }
}
