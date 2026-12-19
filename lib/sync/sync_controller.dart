import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import 'connectivity_source.dart';

final connectivityProvider = Provider<ConnectivitySource>(
  (ref) => DeviceConnectivity(),
);
final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);
final syncStartupProvider = FutureProvider<void>(
  (ref) => ref.watch(syncControllerProvider.notifier).start(),
);
final syncMessagesProvider = StreamProvider<String>(
  (ref) => ref.watch(syncControllerProvider.notifier)._messages.stream,
);

@immutable
class SyncState {
  const SyncState({
    this.isSimulatedOffline = false,
    this.isDisconnected = false,
    this.isSavingSetting = false,
  });
  final bool isSimulatedOffline;
  final bool isDisconnected;
  final bool isSavingSetting;
  bool get isOffline => isSimulatedOffline || isDisconnected;

  SyncState copyWith({
    bool? isSimulatedOffline,
    bool? isDisconnected,
    bool? isSavingSetting,
  }) => SyncState(
    isSimulatedOffline: isSimulatedOffline ?? this.isSimulatedOffline,
    isDisconnected: isDisconnected ?? this.isDisconnected,
    isSavingSetting: isSavingSetting ?? this.isSavingSetting,
  );
}

class SyncController extends Notifier<SyncState> {
  final _messages = StreamController<String>.broadcast();
  Timer? _periodic;
  Timer? _midnight;
  int _networkRevision = 0;

  @override
  SyncState build() {
    ref.onDispose(_stopTimers);
    ref.onDispose(_messages.close);
    return const SyncState();
  }

  Future<void> start() async {
    final simulated = await ref.read(storageProvider).readSimulation();
    if (!ref.mounted) return;
    _setOffline(state.copyWith(isSimulatedOffline: simulated));
    final listener = AppLifecycleListener(
      onPause: _stopTimers,
      onResume: _resume,
    );
    ref.onDispose(listener.dispose);
    final subscription = ref
        .read(connectivityProvider)
        .onlineChanges
        .listen(
          _onConnectivityChanged,
          onError: (Object error) => debugPrint(error.toString()),
        );
    ref.onDispose(subscription.cancel);
    _startForegroundTimers();
    await _refreshNetwork();
  }

  void _stopTimers() {
    _periodic?.cancel();
    _midnight?.cancel();
  }

  void _startForegroundTimers() {
    _stopTimers();
    _periodic = Timer.periodic(const Duration(seconds: 15), (_) => sync());
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(midnight.difference(now), _resume);
  }

  void _resume() {
    ref.invalidate(todayProvider);
    ref.invalidate(olderUnsyncedCountProvider);
    _startForegroundTimers();
    unawaited(_refreshNetwork());
  }

  Future<void> _refreshNetwork() async {
    final revision = ++_networkRevision;
    bool? online;
    try {
      online = await ref.read(connectivityProvider).isOnline();
    } catch (error) {
      debugPrint(error.toString());
    }
    if (!ref.mounted) return;
    if (revision == _networkRevision && online != null) {
      final wasOffline = state.isOffline;
      _onConnectivityChanged(online);
      if (wasOffline && !state.isOffline) return;
    }
    unawaited(sync());
  }

  void _onConnectivityChanged(bool online) {
    _networkRevision++;
    _setOffline(state.copyWith(isDisconnected: !online));
  }

  void _setOffline(SyncState next) {
    final reconnect = state.isOffline && !next.isOffline;
    ref.read(apiProvider).offline = next.isOffline;
    state = next;
    if (reconnect) unawaited(sync(force: true));
  }

  Future<void> setSimulation(bool enabled) async {
    if (state.isSavingSetting) return;
    state = state.copyWith(isSavingSetting: true);
    try {
      await ref.read(storageProvider).saveSimulation(enabled);
      if (ref.mounted) _setOffline(state.copyWith(isSimulatedOffline: enabled));
    } catch (_) {
      if (ref.mounted) {
        _messages.add('Could not save offline preference. Try again.');
      }
    } finally {
      if (ref.mounted) state = state.copyWith(isSavingSetting: false);
    }
  }

  Future<void> sync({bool force = false}) async {
    try {
      await ref.read(syncProvider).sync(force: force);
    } catch (error) {
      debugPrint(error.toString());
      if (ref.mounted) {
        _messages.add('Could not access saved visits. Try syncing again.');
      }
    }
  }
}
