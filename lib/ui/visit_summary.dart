import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../sync/sync_controller.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

class VisitSummary extends StatelessWidget {
  const VisitSummary({
    super.key,
    required this.total,
    required this.synced,
    required this.olderCount,
    required this.status,
  });
  final int total;
  final int synced;
  final int olderCount;
  final SyncState status;

  @override
  Widget build(BuildContext context) {
    final pending = total - synced + olderCount;
    return Column(
      children: [
        if (total > 0)
          Row(
            children: [
              _tile(
                'Visits',
                total,
                AppColors.visits,
                HugeIcons.strokeRoundedStore01,
              ),
              const SizedBox(width: 8),
              _tile(
                'Synced',
                synced,
                AppColors.synced,
                HugeIcons.strokeRoundedCloudCheck,
              ),
              const SizedBox(width: 8),
              _tile(
                'To sync',
                total - synced,
                AppColors.toSync,
                HugeIcons.strokeRoundedClock01,
              ),
            ],
          ),
        if (status.isOffline)
          _banner(
            AppColors.waiting,
            HugeIcons.strokeRoundedCloudOff,
            status.isSimulatedOffline ? 'Simulated offline' : "You're offline",
            pending == 0
                ? "New visits will be saved on this phone and sync when you're back online."
                : "$pending ${pending == 1 ? 'visit is' : 'visits are'} saved on this phone and will sync when you're back online.",
          ),
        if (olderCount > 0)
          _banner(
            AppColors.synced,
            HugeIcons.strokeRoundedHistory,
            "$olderCount older ${olderCount == 1 ? 'visit' : 'visits'} waiting to sync",
          ),
      ],
    );
  }

  Widget _tile(String label, int count, Tint tint, List<List<dynamic>> icon) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: tint.fill,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$count',
                      style: AppTheme.title.copyWith(color: tint.ink),
                    ),
                  ),
                  HugeIcon(icon: icon, size: 20, color: tint.ink),
                ],
              ),
              Text(label, style: AppTheme.label.copyWith(color: tint.ink)),
            ],
          ),
        ),
      );

  Widget _banner(
    Tint tint,
    List<List<dynamic>> icon,
    String title, [
    String? detail,
  ]) => Container(
    margin: const EdgeInsets.only(top: AppTheme.gap),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: tint.fill,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        HugeIcon(icon: icon, size: 20, color: tint.ink),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTheme.heading.copyWith(color: tint.ink, fontSize: 15),
              ),
              if (detail != null)
                Text(detail, style: AppTheme.body.copyWith(color: tint.ink)),
            ],
          ),
        ),
      ],
    ),
  );
}
