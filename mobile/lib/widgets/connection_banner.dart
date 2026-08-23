import 'package:flutter/material.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';

class ConnectionBanner extends StatelessWidget {
  final VoidCallback? onRetry;
  const ConnectionBanner({super.key, this.onRetry});

  Future<void> _handleSync(BuildContext context) async {
    if (onRetry != null) {
      onRetry!();
      return;
    }
    final success = await SyncService.instance.triggerSync();
    if (!context.mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sync complete! Attendance records updated.'),
          backgroundColor: AppColors.primaryGreen,
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Server unreachable. Check Server Settings or your network connection.'),
          backgroundColor: AppColors.warning,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SyncService.instance.isOffline,
      builder: (context, offline, _) {
        return ValueListenableBuilder<int>(
          valueListenable: SyncService.instance.unsyncedCount,
          builder: (context, count, _) {
            return ValueListenableBuilder<bool>(
              valueListenable: SyncService.instance.isSyncing,
              builder: (context, syncing, _) {
                if (!offline && count == 0 && !syncing) {
                  return const SizedBox.shrink();
                }

                String message = 'Working offline — will sync when connected';
                if (syncing) {
                  message = 'Syncing attendance with server...';
                } else if (count > 0) {
                  message = '$count unsynced record${count == 1 ? '' : 's'} — will sync when connected';
                }

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  color: offline ? AppColors.warning.withOpacity(0.18) : AppColors.primaryGreen.withOpacity(0.15),
                  child: Row(
                    children: [
                      Icon(
                        offline ? Icons.wifi_off_rounded : Icons.sync_rounded,
                        color: offline ? AppColors.warning : AppColors.primaryGreen,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          message,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textDark),
                        ),
                      ),
                      if (syncing)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryGreen),
                        )
                      else
                        TextButton(
                          onPressed: () => _handleSync(context),
                          style: TextButton.styleFrom(
                            minimumSize: Size.zero,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          ),
                          child: const Text(
                            'Sync Now',
                            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.darkGreen, fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
