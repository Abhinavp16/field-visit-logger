import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/visit.dart';
import '../providers.dart';
import '../sync/sync_controller.dart';
import 'log_visit_screen.dart';
import 'visit_card.dart';

class VisitsListScreen extends ConsumerStatefulWidget {
  const VisitsListScreen({super.key});
  @override
  ConsumerState<VisitsListScreen> createState() => _VisitsListScreenState();
}

class _VisitsListScreenState extends ConsumerState<VisitsListScreen> {
  void _showSnackBar(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _logVisit() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LogVisitScreen()),
    );
    if (mounted && saved == true) {
      _showSnackBar('Visit saved on this device.');
      unawaited(ref.read(syncControllerProvider.notifier).sync());
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(syncControllerProvider);
    final controller = ref.read(syncControllerProvider.notifier);
    ref.listen(
      syncMessagesProvider,
      (_, message) => message.whenData(_showSnackBar),
    );
    final today = ref.watch(todayProvider);
    final olderCount = ref.watch(olderUnsyncedCountProvider).asData?.value ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Today's visits"),
        actions: [
          IconButton(
            tooltip: 'Sync now',
            onPressed: () => controller.sync(force: true),
            icon: const Icon(Icons.sync),
          ),
          PopupMenuButton<bool>(
            tooltip: 'Offline settings',
            enabled: !status.isSavingSetting,
            onSelected: controller.setSimulation,
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                value: !status.isSimulatedOffline,
                checked: status.isSimulatedOffline,
                child: const Text('Simulate offline'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _logVisit,
        icon: const Icon(Icons.add),
        label: const Text('Log a visit'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (status.isOffline)
              ColoredBox(
                color: Theme.of(context).colorScheme.tertiaryContainer,
                child: ListTile(
                  leading: const Icon(Icons.cloud_off_outlined),
                  title: Text(
                    status.isSimulatedOffline ? 'Simulated offline' : 'Offline',
                  ),
                  subtitle: const Text(
                    'Visits stay on this device and sync when online.',
                  ),
                ),
              ),
            if (olderCount > 0)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: Text(
                  "$olderCount older ${olderCount == 1 ? 'visit' : 'visits'} waiting to sync",
                ),
              ),
            Expanded(
              child: today.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
                  child: TextButton(
                    onPressed: () => ref.invalidate(todayProvider),
                    child: const Text('Could not load visits. Retry'),
                  ),
                ),
                data: _visitList,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _visitList(List<Visit> visits) => RefreshIndicator(
    onRefresh: () =>
        ref.read(syncControllerProvider.notifier).sync(force: true),
    child: ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: visits.length + 1,
      itemBuilder: (context, index) {
        if (index > 0) return VisitCard(visits[index - 1]);
        return _header(context, visits.length);
      },
    ),
  );
  Widget _header(BuildContext context, int count) {
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(DateTime.now());
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(date),
            Text(count == 1 ? '1 visit' : '$count visits'),
          ],
        ),
        const SizedBox(height: 12),
        if (count == 0)
          const Padding(
            padding: EdgeInsets.only(top: 100),
            child: Column(
              children: [
                Icon(Icons.storefront_outlined, size: 48),
                SizedBox(height: 12),
                Text('No visits yet today'),
              ],
            ),
          ),
      ],
    );
  }
}
