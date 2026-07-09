import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/monitor_controller.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(MonitorController());
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              _buildHeader(colorScheme),
              const SizedBox(height: 28),

              // ── Status Card ──
              _buildStatusCard(controller, colorScheme),
              const SizedBox(height: 20),

              // ── Permission Card ──
              _buildPermissionCard(controller, colorScheme),
              const SizedBox(height: 20),

              // ── Path Configuration ──
              _buildPathConfig(controller, colorScheme),
              const SizedBox(height: 24),

              // ── Action Buttons ──
              _buildActionButtons(controller, colorScheme),
              const SizedBox(height: 24),

              // ── HyperOS Warning ──
              _buildHyperOSWarning(colorScheme),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ──
  Widget _buildHeader(ColorScheme colorScheme) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                colorScheme.primary,
                colorScheme.primary.withValues(alpha: 0.7),
              ],
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.drive_file_move_rounded,
            color: Colors.white,
            size: 28,
          ),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'File Mover',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              'Background file automation',
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Status Card ──
  Widget _buildStatusCard(MonitorController controller, ColorScheme colorScheme) {
    return Obx(() {
      final running = controller.isServiceRunning.value;
      final statusColor = running ? const Color(0xFF2EA043) : const Color(0xFFDA3633);

      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              // Animated status indicator
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.6, end: 1.0),
                    duration: const Duration(milliseconds: 1200),
                    builder: (context, value, child) {
                      return Container(
                        width: 16 * (running ? value : 1.0),
                        height: 16 * (running ? value : 1.0),
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                          boxShadow: running
                              ? [
                                  BoxShadow(
                                    color: statusColor.withValues(alpha: 0.5),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      running ? 'Service Active' : 'Service Stopped',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      controller.statusMessage.value.isEmpty
                          ? (running
                              ? 'Monitoring for new files...'
                              : 'Tap Start to begin monitoring')
                          : controller.statusMessage.value,
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                running ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                color: statusColor.withValues(alpha: 0.7),
                size: 24,
              ),
            ],
          ),
        ),
      );
    });
  }

  // ── Permission Card ──
  Widget _buildPermissionCard(MonitorController controller, ColorScheme colorScheme) {
    return Obx(() {
      final granted = controller.permissionGranted.value;

      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                granted ? Icons.check_circle_rounded : Icons.shield_rounded,
                color: granted ? const Color(0xFF2EA043) : const Color(0xFFD29922),
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      granted ? 'All Files Access Granted' : 'Permission Required',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    if (!granted)
                      Text(
                        'Tap to grant storage access',
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                  ],
                ),
              ),
              if (!granted)
                FilledButton.tonal(
                  onPressed: controller.isLoading.value
                      ? null
                      : () => controller.requestPermissions(),
                  child: controller.isLoading.value
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Grant'),
                ),
              if (granted)
                IconButton(
                  onPressed: () => controller.checkPermissions(),
                  icon: Icon(
                    Icons.refresh_rounded,
                    color: colorScheme.onSurface.withValues(alpha: 0.4),
                    size: 20,
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  // ── Path Configuration ──
  Widget _buildPathConfig(MonitorController controller, ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DIRECTORIES',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface.withValues(alpha: 0.4),
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 12),

        // Source directory
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.folder_open_rounded,
                      color: colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Source Directory',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller.sourceController,
                  style: const TextStyle(fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: '/storage/emulated/0/Download',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Arrow indicator
        Center(
          child: Icon(
            Icons.arrow_downward_rounded,
            color: colorScheme.primary.withValues(alpha: 0.4),
            size: 24,
          ),
        ),
        const SizedBox(height: 12),

        // Destination directory
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.folder_rounded,
                      color: const Color(0xFF2EA043),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Destination Directory',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller.destController,
                  style: const TextStyle(fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: '/storage/emulated/0/MovedFiles',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Action Buttons ──
  Widget _buildActionButtons(MonitorController controller, ColorScheme colorScheme) {
    return Obx(() {
      final running = controller.isServiceRunning.value;
      final loading = controller.isLoading.value;
      final hasPermission = controller.permissionGranted.value;

      return Column(
        children: [
          // Start / Stop button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: running
                ? FilledButton.icon(
                    onPressed: loading ? null : () => controller.stopService(),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFDA3633),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.stop_rounded),
                    label: Text(
                      loading ? 'Stopping...' : 'Stop Service',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : FilledButton.icon(
                    onPressed: (loading || !hasPermission)
                        ? null
                        : () => controller.startService(),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2EA043),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          const Color(0xFF2EA043).withValues(alpha: 0.3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      loading ? 'Starting...' : 'Start Service',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
          ),

          // Update directories button (only when running)
          if (running) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: loading ? null : () => controller.updateDirectories(),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: colorScheme.primary.withValues(alpha: 0.4),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.sync_rounded, size: 20),
                label: const Text(
                  'Update Directories',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ],
        ],
      );
    });
  }

  // ── HyperOS Warning Card ──
  Widget _buildHyperOSWarning(ColorScheme colorScheme) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: const Color(0xFFD29922).withValues(alpha: 0.3),
        ),
      ),
      color: const Color(0xFFD29922).withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: const Color(0xFFD29922),
                  size: 22,
                ),
                const SizedBox(width: 8),
                Text(
                  'HyperOS / MIUI Users',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFD29922).withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'For the background service to work reliably on Xiaomi devices, '
              'you MUST configure the following settings manually:',
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onSurface.withValues(alpha: 0.7),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            _buildWarningStep(
              '1',
              'Enable Autostart',
              'Settings → Apps → Manage apps → File Mover → Autostart → ON',
              colorScheme,
            ),
            const SizedBox(height: 8),
            _buildWarningStep(
              '2',
              'Disable Battery Restrictions',
              'Settings → Apps → Manage apps → File Mover → Battery Saver → No Restrictions',
              colorScheme,
            ),
            const SizedBox(height: 8),
            _buildWarningStep(
              '3',
              'Lock App in Recents',
              'Open recent apps → Long press File Mover → Tap lock icon',
              colorScheme,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWarningStep(
    String number,
    String title,
    String description,
    ColorScheme colorScheme,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: const Color(0xFFD29922).withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFFD29922),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface.withValues(alpha: 0.85),
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurface.withValues(alpha: 0.45),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
