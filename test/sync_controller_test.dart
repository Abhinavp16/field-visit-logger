import 'dart:async';

import 'package:field_visit_logger/data/sqflite_visit_repository.dart';
import 'package:field_visit_logger/providers.dart';
import 'package:field_visit_logger/sync/connectivity_source.dart';
import 'package:field_visit_logger/sync/sync_controller.dart';
import 'package:field_visit_logger/sync/sync_service.dart';
import 'package:field_visit_logger/sync/visit_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/in_memory_visit_repository.dart';

class _Connectivity implements ConnectivitySource {
  final events = StreamController<bool>.broadcast(sync: true);
  @override
  Future<bool> isOnline() async => true;
  @override
  Stream<bool> get onlineChanges => events.stream;
}

class _Settings extends SqfliteVisitRepository {
  bool simulated = false;
  @override
  Future<bool> readSimulation() async => simulated;
  @override
  Future<void> saveSimulation(bool enabled) async {
    simulated = enabled;
  }
}

class _RecordingSync extends SyncService {
  _RecordingSync(FakeVisitApi api) : super(InMemoryVisitRepository(), api);
  final calls = <bool>[];
  @override
  Future<void> sync({bool force = false}) async {
    calls.add(force);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('SyncController', () {
    late _Connectivity network;
    late _Settings settings;
    late FakeVisitApi api;
    late _RecordingSync sync;
    late ProviderContainer container;

    setUp(() {
      network = _Connectivity();
      settings = _Settings();
      api = FakeVisitApi();
      sync = _RecordingSync(api);
      container = ProviderContainer(
        overrides: [
          connectivityProvider.overrideWithValue(network),
          storageProvider.overrideWithValue(settings),
          apiProvider.overrideWithValue(api),
          syncProvider.overrideWithValue(sync),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await network.events.close();
        await settings.close();
      });
    });

    test(
      'reconnection forces exactly one sync even with duplicate events',
      () async {
        await container.read(syncStartupProvider.future);
        expect(sync.calls, [false]);
        network.events.add(false);
        expect(api.offline, isTrue);
        network.events.add(true);
        network.events.add(true);
        expect(api.offline, isFalse);
        expect(sync.calls, [false, true]);
      },
    );

    test('restores and persists the toggle and updates the API', () async {
      settings.simulated = true;
      await container.read(syncStartupProvider.future);
      expect(api.offline, isTrue);
      final controller = container.read(syncControllerProvider.notifier);
      await controller.setSimulation(false);
      expect(await settings.readSimulation(), isFalse);
      expect(api.offline, isFalse);
      await controller.setSimulation(true);
      expect(await settings.readSimulation(), isTrue);
      expect(api.offline, isTrue);
      expect(container.read(syncControllerProvider).isSavingSetting, isFalse);
    });
  });
}
