import 'dart:async';
import 'dart:math';

import '../models/visit.dart';

abstract interface class VisitApi {
  Future<void> upload(Visit visit);
}

class FakeVisitApi implements VisitApi {
  FakeVisitApi({
    this.failureRate = 0,
    this.latency = const Duration(milliseconds: 600),
  });
  double failureRate;
  final Duration latency;
  bool offline = false;
  bool timeoutAfterAccept = false;
  final _accepted = <String, Visit>{};
  int get acceptedCount => _accepted.length;
  int calls = 0;
  @override
  Future<void> upload(Visit visit) async {
    calls++;
    await Future<void>.delayed(latency);
    if (offline) throw Exception('Offline');
    if (_accepted.containsKey(visit.id)) return;
    if (Random().nextDouble() < failureRate) {
      throw Exception('Service unavailable');
    }
    _accepted[visit.id] = visit;
    if (timeoutAfterAccept) throw TimeoutException('Response lost');
  }
}
