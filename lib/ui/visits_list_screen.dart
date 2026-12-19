import 'package:hugeicons/hugeicons.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/visit.dart';
import '../providers.dart';
import '../sync/sync_controller.dart';
import 'log_visit_screen.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'visit_summary.dart';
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
      floatingActionButton: today.asData?.value.isEmpty == true
          ? null
          : FloatingActionButton.extended(
              onPressed: _logVisit,
              icon: const HugeIcon(
                icon: HugeIcons.strokeRoundedAdd01,
                size: 20,
                color: AppColors.surface,
              ),
              label: const Text('Log a visit'),
            ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppTheme.padding),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_date(context), style: AppTheme.label),
                        const Text("Today's visits", style: AppTheme.title),
                      ],
                    ),
                  ),
                  _round(
                    IconButton(
                      tooltip: 'Sync now',
                      onPressed: () => controller.sync(force: true),
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedRefresh,
                        color: AppColors.text,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _round(
                    PopupMenuButton<bool>(
                      tooltip: 'Offline settings',
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedMoreVertical,
                        color: AppColors.text,
                        size: 22,
                      ),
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
                  ),
                ],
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
                data: (visits) => _visitList(visits, status, olderCount),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _date(BuildContext context) {
    final date = DateTime.now();
    final local = MaterialLocalizations.of(context);
    final weekday = local.formatFullDate(date).split(',').first;
    final month = local.formatMonthYear(date).split(' ').first;
    return '$weekday, ${date.day} $month';
  }

  Widget _round(Widget child) => Material(
    color: AppColors.neutral,
    shape: const CircleBorder(),
    child: SizedBox.square(dimension: 48, child: child),
  );

  Widget _visitList(List<Visit> visits, SyncState status, int olderCount) {
    final synced = visits
        .where((v) => v.syncStatus == SyncStatus.synced)
        .length;
    return RefreshIndicator(
      onRefresh: () =>
          ref.read(syncControllerProvider.notifier).sync(force: true),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppTheme.padding,
          0,
          AppTheme.padding,
          100 + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: visits.length + 1,
        itemBuilder: (_, index) {
          if (index == 0) {
            return Column(
              children: [
                VisitSummary(
                  total: visits.length,
                  synced: synced,
                  olderCount: olderCount,
                  status: status,
                ),
                if (visits.isEmpty) _empty(),
              ],
            );
          }
          return Padding(
            padding: const EdgeInsets.only(top: AppTheme.gap),
            child: VisitCard(visits[index - 1], offline: status.isOffline),
          );
        },
      ),
    );
  }

  Widget _empty() => Padding(
    padding: const EdgeInsets.only(top: 48),
    child: Column(
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: AppColors.visits.fill,
          child: const HugeIcon(
            icon: HugeIcons.strokeRoundedStore02,
            size: 36,
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 20),
        const Text('No visits yet today', style: AppTheme.heading),
        const SizedBox(height: 6),
        Text(
          'Visits save on your phone, even with no signal.',
          textAlign: TextAlign.center,
          style: AppTheme.body.copyWith(color: AppColors.secondary),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _logVisit,
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedAdd01,
            size: 20,
            color: AppColors.surface,
          ),
          label: const Text('Log your first visit'),
        ),
      ],
    ),
  );
}
