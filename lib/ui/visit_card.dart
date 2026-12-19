import 'package:material_ui/material_ui.dart';

import '../models/visit.dart';

class VisitCard extends StatelessWidget {
  const VisitCard(this.visit, {super.key});
  final Visit visit;
  @override
  Widget build(BuildContext context) {
    String time(DateTime date) => TimeOfDay.fromDateTime(date).format(context);
    final retry = visit.nextRetryAt;
    final (icon, label, color) = switch (visit.syncStatus) {
      SyncStatus.pending => (Icons.schedule, 'Pending', Colors.orange.shade900),
      SyncStatus.syncing => (Icons.sync, 'Syncing', Colors.blue.shade800),
      SyncStatus.synced => (
        Icons.cloud_done_outlined,
        'Synced',
        Colors.teal.shade800,
      ),
      SyncStatus.failed => (
        Icons.sync_problem,
        retry == null ? 'Failed' : 'Failed, retrying at ${time(retry)}',
        Colors.red.shade800,
      ),
    };
    return Card.filled(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    visit.shopName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(time(visit.createdAt)),
              ],
            ),
            Text(visit.outcome.label),
            if (visit.note case final String note)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(note),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(color: color, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
