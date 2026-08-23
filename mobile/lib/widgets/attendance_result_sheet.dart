import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum ResultKind { success, alreadyMarked, notFound, error }

/// Shows a full-width bottom sheet with clear success/duplicate/error
/// feedback after a scan or manual entry - designed to be readable at a
/// glance while an operator is processing a queue of students quickly.
Future<void> showAttendanceResultSheet(
  BuildContext context, {
  required ResultKind kind,
  required String title,
  String? name,
  String? rollNumber,
  String? subtitle,
}) {
  final config = _configFor(kind);

  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isDismissible: true,
    builder: (ctx) {
      Future.delayed(const Duration(milliseconds: 1600), () {
        if (Navigator.of(ctx).canPop()) Navigator.of(ctx).pop();
      });
      return Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 24)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: config.color.withOpacity(0.12), shape: BoxShape.circle),
              child: Icon(config.icon, color: config.color, size: 34),
            ),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            if (name != null) ...[
              const SizedBox(height: 10),
              Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textDark)),
            ],
            if (rollNumber != null) ...[
              const SizedBox(height: 2),
              Text(rollNumber, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
            ],
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
            ],
          ],
        ),
      );
    },
  );
}

class _ResultConfig {
  final Color color;
  final IconData icon;
  const _ResultConfig(this.color, this.icon);
}

_ResultConfig _configFor(ResultKind kind) {
  switch (kind) {
    case ResultKind.success:
      return const _ResultConfig(AppColors.primaryGreen, Icons.check_circle_rounded);
    case ResultKind.alreadyMarked:
      return const _ResultConfig(AppColors.warning, Icons.info_rounded);
    case ResultKind.notFound:
      return const _ResultConfig(AppColors.danger, Icons.person_off_rounded);
    case ResultKind.error:
      return const _ResultConfig(AppColors.danger, Icons.wifi_off_rounded);
  }
}
