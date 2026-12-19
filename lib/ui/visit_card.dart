import 'package:material_ui/material_ui.dart';

import '../models/visit.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

class VisitCard extends StatelessWidget {
  const VisitCard(this.visit, {super.key, required this.offline});
  final Visit visit;
  final bool offline;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(visit.shopName, style: AppTheme.heading)),
              const SizedBox(width: 8),
              Text(
                TimeOfDay.fromDateTime(visit.createdAt).format(context),
                style: AppTheme.label,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _pill(),
          if (visit.note case final String note)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                note,
                style: AppTheme.body.copyWith(color: AppColors.secondary),
              ),
            ),
          const SizedBox(height: 14),
          _status(context),
        ],
      ),
    ),
  );

  Widget _pill() {
    final tint = AppColors.outcome(visit.outcome);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      decoration: ShapeDecoration(
        color: tint.fill,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 7, color: tint.ink),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              visit.outcome.label,
              style: AppTheme.label.copyWith(color: tint.ink),
            ),
          ),
        ],
      ),
    );
  }

  Widget _status(BuildContext context) {
    if (offline && visit.syncStatus != SyncStatus.synced) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          color: AppColors.waiting.fill,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              color: AppColors.waiting.ink,
              size: 18,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'Waiting for network',
                style: AppTheme.label.copyWith(color: AppColors.waiting.ink),
              ),
            ),
          ],
        ),
      );
    }
    final retry = visit.nextRetryAt;
    final (icon, label, color) = switch (visit.syncStatus) {
      SyncStatus.pending => (Icons.schedule, 'Pending', AppColors.secondary),
      SyncStatus.syncing => (Icons.sync, 'Syncing', AppColors.syncing),
      SyncStatus.synced => (
        Icons.cloud_done_outlined,
        'Synced',
        AppColors.teal,
      ),
      SyncStatus.failed => (
        Icons.error_outline,
        retry == null
            ? 'Upload failed'
            : 'Upload failed \u00b7 retrying at ${TimeOfDay.fromDateTime(retry).format(context)}',
        AppColors.failed,
      ),
    };
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(label, style: AppTheme.label.copyWith(color: color)),
        ),
      ],
    );
  }
}
