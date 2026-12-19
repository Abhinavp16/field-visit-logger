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
  ConsumerState<VisitsListScreen> createState() => _VisitsListScreenState();
}

class _VisitsListScreenState extends ConsumerState<VisitsListScreen>
    with WidgetsBindingObserver {
  final _connectivity = Connectivity();
  late final StreamSubscription<List<ConnectivityResult>> _subscription;
  Timer? _timer;
  Timer? _midnight;
  bool _simulated = false;
  bool _disconnected = false;
  bool get _offline => _simulated || _disconnected;

  @override
  void initState() {
    super.initState();
    _simulated = widget.initialSimulation;
    ref.read(apiProvider).offline = _simulated;
    WidgetsBinding.instance.addObserver(this);
    _subscription = _connectivity.onConnectivityChanged.listen(
      _onConnectivityChanged,
      onError: (Object e) => debugPrint(e.toString()),
    );
    _startForegroundTimers();
  }

  void _startForegroundTimers() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _sync());
    final now = DateTime.now();
    _midnight?.cancel();
    _midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () {
        ref.invalidate(todayProvider);
        _startForegroundTimers();
      },
    );
    _refreshNetwork();
  }

  Future<void> _refreshNetwork() async {
    try {
      final result = await _connectivity.checkConnectivity();
      if (mounted) _onConnectivityChanged(result);
    } catch (e) {
      debugPrint(e.toString());
    }
    if (mounted) await _sync();
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    if (!mounted) return;
    _setOffline(
      () => _disconnected = results.contains(ConnectivityResult.none),
    );
  }

  bool _savingSetting = false;
  Future<void> _setSimulation(bool enabled) async {
    setState(() => _savingSetting = true);
    try {
      await ref.read(storageProvider).saveSimulation(enabled);
      if (mounted) _setOffline(() => _simulated = enabled);
    } catch (_) {
      if (mounted)
        _showSnackBar('Could not save offline preference. Try again.');
    } finally {
      if (mounted) setState(() => _savingSetting = false);
    }
  }

  void _setOffline(VoidCallback change) {
    final before = _offline;
    setState(change);
    ref.read(apiProvider).offline = _offline;
    if (before && !_offline) _sync(force: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(todayProvider);
      _startForegroundTimers();
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
      _midnight?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription.cancel();
    _timer?.cancel();
    _midnight?.cancel();
    super.dispose();
  }

  Future<void> _sync({bool force = false}) async {
    try {
      await ref.read(syncProvider).sync(force: force);
    } catch (e) {
      debugPrint(e.toString());
      if (mounted)
        _showSnackBar('Could not access saved visits. Try syncing again.');
    }
  }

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
      unawaited(_sync());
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
            onPressed: () => _sync(force: true),
            icon: const Icon(Icons.sync),
          ),
          PopupMenuButton<bool>(
            tooltip: 'Offline settings',
            enabled: !_savingSetting,
            onSelected: _setSimulation,
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                value: !_simulated,
                checked: _simulated,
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
            if (_offline)
              ColoredBox(
                color: Theme.of(context).colorScheme.tertiaryContainer,
                child: ListTile(
                  leading: const Icon(Icons.cloud_off_outlined),
                  title: Text(_simulated ? 'Simulated offline' : 'Offline'),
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
    onRefresh: () => _sync(force: true),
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
