import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/visit.dart';
import '../providers.dart';
import 'log_visit_screen.dart';
import 'visit_card.dart';

class VisitsListScreen extends ConsumerStatefulWidget {
  const VisitsListScreen({super.key, required this.initialSimulation});
  final bool initialSimulation;
  @override
  ConsumerState<VisitsListScreen> createState() => _ListState();
}

class _ListState extends ConsumerState<VisitsListScreen>
    with WidgetsBindingObserver {
  final connectivity = Connectivity();
  late final StreamSubscription<List<ConnectivityResult>> subscription;
  Timer? timer, midnight;
  bool simulated = false, disconnected = false;
  bool get offline => simulated || disconnected;

  @override
  void initState() {
    super.initState();
    simulated = widget.initialSimulation;
    ref.read(apiProvider).offline = simulated;
    WidgetsBinding.instance.addObserver(this);
    subscription = connectivity.onConnectivityChanged.listen(
      network,
      onError: (Object e) => debugPrint(e.toString()),
    );
    resume();
  }

  void resume() {
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 15), (_) => sync());
    final now = DateTime.now();
    midnight?.cancel();
    midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () {
        ref.invalidate(todayProvider);
        resume();
      },
    );
    refreshNetwork();
  }

  Future<void> refreshNetwork() async {
    try {
      final result = await connectivity.checkConnectivity();
      if (mounted) network(result);
    } catch (e) {
      debugPrint(e.toString());
    }
    if (mounted) await sync();
  }

  void network(List<ConnectivityResult> results) {
    if (!mounted) return;
    changeOffline(
      () => disconnected = results.contains(ConnectivityResult.none),
    );
  }

  bool savingSetting = false;
  Future<void> setSimulation(bool enabled) async {
    setState(() => savingSetting = true);
    try {
      await ref.read(storageProvider).saveSimulation(enabled);
      if (mounted) changeOffline(() => simulated = enabled);
    } catch (_) {
      if (mounted) message('Could not save offline preference. Try again.');
    } finally {
      if (mounted) setState(() => savingSetting = false);
    }
  }

  void changeOffline(VoidCallback change) {
    final before = offline;
    setState(change);
    ref.read(apiProvider).offline = offline;
    if (before && !offline) sync(force: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(todayProvider);
      resume();
    } else if (state == AppLifecycleState.paused) {
      timer?.cancel();
      midnight?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    subscription.cancel();
    timer?.cancel();
    midnight?.cancel();
    super.dispose();
  }

  Future<void> sync({bool force = false}) async {
    try {
      await ref.read(syncProvider).sync(force: force);
    } catch (e) {
      debugPrint(e.toString());
      if (mounted) message('Could not access saved visits. Try syncing again.');
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> logVisit() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LogVisitScreen()),
    );
    if (mounted && saved == true) {
      message('Visit saved on this device.');
      unawaited(sync());
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text("Today's visits"),
        actions: [
          IconButton(
            tooltip: 'Sync now',
            onPressed: () => sync(force: true),
            icon: const Icon(Icons.sync),
          ),
          PopupMenuButton<bool>(
            tooltip: 'Offline settings',
            enabled: !savingSetting,
            onSelected: setSimulation,
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                value: !simulated,
                checked: simulated,
                child: const Text('Simulate offline'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: logVisit,
        icon: const Icon(Icons.add),
        label: const Text('Log a visit'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (offline)
              ColoredBox(
                color: Theme.of(context).colorScheme.tertiaryContainer,
                child: ListTile(
                  leading: const Icon(Icons.cloud_off_outlined),
                  title: Text(simulated ? 'Simulated offline' : 'Offline'),
                  subtitle: const Text(
                    'Visits stay on this device and sync when online.',
                  ),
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
    onRefresh: () => sync(force: true),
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
