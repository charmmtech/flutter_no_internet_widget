import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_no_internet_widget/src/_cubit/internet_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

void main() {
  late FakeConnectivity connectivity;

  setUp(() => connectivity = FakeConnectivity());

  InternetCubit build(
    FakeLookup lookup, {
    Duration? recheck,
    String? url,
  }) => InternetCubit(
    connectivity: connectivity,
    lookup: lookup.call,
    recheckInterval: recheck,
    urlLookup: url,
  );

  test('starts busy, then reports connected', () async {
    final cubit = build(FakeLookup());
    expect(cubit.state.cubitStatus, CubitStatus.busy);
    await pumpEventQueue();
    expect(
      cubit.state,
      const InternetState(
        internetStatus: InternetStatus.connected,
      ),
    );
    await cubit.close();
  });

  test('reports disconnected when the lookup fails', () async {
    final cubit = build(FakeLookup(online: false));
    await pumpEventQueue();
    expect(cubit.state.isOffline, isTrue);
    await cubit.close();
  });

  test('reports offline on a timeout instead of hanging', () {
    fakeAsync((async) {
      final cubit = InternetCubit(
        connectivity: connectivity,
        lookup: (_) => Completer<bool>().future,
        lookupTimeout: const Duration(seconds: 2),
        recheckInterval: null,
      );
      async.elapse(const Duration(seconds: 3));
      expect(cubit.state.isOffline, isTrue);
      unawaited(cubit.close());
    });
  });

  test('goes offline when connectivity drops to none', () async {
    final cubit = build(FakeLookup());
    await pumpEventQueue();
    connectivity.push([ConnectivityResult.none]);
    await pumpEventQueue();
    expect(cubit.state.isOffline, isTrue);
    await cubit.close();
  });

  test('checks again when connectivity comes back', () async {
    final lookup = FakeLookup(online: false);
    final cubit = build(lookup);
    await pumpEventQueue();
    expect(cubit.state.isOffline, isTrue);
    lookup.online = true;
    connectivity.push([ConnectivityResult.wifi]);
    await pumpEventQueue();
    expect(cubit.state.isOnline, isTrue);
    await cubit.close();
  });

  test('rechecks on a timer while offline', () {
    fakeAsync((async) {
      final lookup = FakeLookup(online: false);
      final cubit = build(lookup, recheck: const Duration(seconds: 10));
      async.flushMicrotasks();
      expect(cubit.state.isOffline, isTrue);
      lookup.online = true;
      async.elapse(const Duration(seconds: 11));
      expect(cubit.state.isOnline, isTrue);
      final calls = lookup.calls;
      // No more polling once online.
      async.elapse(const Duration(seconds: 30));
      expect(lookup.calls, calls);
      unawaited(cubit.close());
    });
  });

  test('check() returns the result', () async {
    final lookup = FakeLookup(online: false);
    final cubit = build(lookup);
    await pumpEventQueue();
    lookup.online = true;
    expect(await cubit.check(), isTrue);
    expect(cubit.state.isOnline, isTrue);
    await cubit.close();
  });

  test('passes the host of a URL to the lookup', () async {
    String? seen;
    final cubit = InternetCubit(
      connectivity: connectivity,
      urlLookup: 'https://api.example.com/health',
      lookup: (host) async {
        seen = host;
        return true;
      },
    );
    await pumpEventQueue();
    expect(seen, 'api.example.com');
    await cubit.close();
  });

  test('close is safe and stops emitting', () async {
    final cubit = build(FakeLookup());
    await cubit.close();
    expect(cubit.isClosed, isTrue);
    expect(await cubit.check(), isFalse);
  });
}
