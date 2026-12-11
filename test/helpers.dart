import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:mocktail/mocktail.dart';

/// Connectivity whose changes the test pushes by hand.
class FakeConnectivity extends Mock implements Connectivity {
  final controller = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      controller.stream;

  void push(List<ConnectivityResult> results) => controller.add(results);
}

/// Reachability check whose answer the test controls.
class FakeLookup {
  FakeLookup({this.online = true});

  bool online;
  int calls = 0;

  Future<bool> call(String host) async {
    calls++;
    return online;
  }
}
