import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Internet Status enum
enum InternetStatus {
  /// When the status initialized or unknown
  none,

  /// When internet is connected
  connected,

  /// When internet is disconnected
  disconnected,
}

/// CubitStatus enum
enum CubitStatus {
  ///State is awaiting a  response
  busy,

  ///State is  none
  none,
}

/// Resolves [host] and returns whether the device can reach the internet.
///
/// The default resolves the host over DNS. Tests can pass their own.
typedef InternetLookup = Future<bool> Function(String host);

///Internet State cubit
class InternetState extends Equatable {
  ///Internet State Constructor
  const InternetState({
    this.internetStatus = InternetStatus.none,
    this.cubitStatus = CubitStatus.none,
  });

  ///Internet Status enum declaration
  final InternetStatus internetStatus;

  ///CubitStatus enum declaration
  final CubitStatus cubitStatus;

  @override
  List<Object> get props => [internetStatus, cubitStatus];

  /// Update the state on state change
  InternetState copyWith({
    InternetStatus? internetStatus,
    CubitStatus? cubitStatus,
  }) {
    return InternetState(
      internetStatus: internetStatus ?? this.internetStatus,
      cubitStatus: cubitStatus ?? this.cubitStatus,
    );
  }
}

///Internet State cubit
class InternetCubit extends Cubit<InternetState> {
  ///Internet State cubit
  ///
  /// [lookupTimeout] caps each reachability check, so a flaky network
  /// reports offline instead of hanging. While offline the cubit checks
  /// again every [recheckInterval] (pass null to only check when the
  /// connectivity changes or [check] is called).
  InternetCubit({
    Connectivity? connectivity,
    this.urlLookup = defaultLookupHost,
    this.lookupTimeout = const Duration(seconds: 5),
    this.recheckInterval = const Duration(seconds: 10),
    InternetLookup? lookup,
  }) : connectivity = connectivity ?? Connectivity(),
       _lookup = lookup ?? _dnsLookup,
       super(const InternetState()) {
    _init();
  }

  /// Host resolved when no [urlLookup] is given.
  static const defaultLookupHost = 'github.com';

  ///  Connectivity package
  final Connectivity connectivity;

  ///URL lookup for internet
  final String? urlLookup;

  /// Longest time a single reachability check may take.
  final Duration lookupTimeout;

  /// How often to check again while offline. Null turns it off.
  final Duration? recheckInterval;

  final InternetLookup _lookup;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _recheckTimer;

  /// Increases with every check so a slow, stale check can't overwrite
  /// the result of a newer one.
  int _checkId = 0;

  void _init() {
    emit(state.copyWith(cubitStatus: CubitStatus.busy));
    if (kIsWeb) {
      _emitStatus(InternetStatus.connected);
      return;
    }
    _subscribeConnectivityChanges();
    unawaited(check());
  }

  void _subscribeConnectivityChanges() {
    try {
      _connectivitySubscription = connectivity.onConnectivityChanged.listen((
        results,
      ) {
        if (results.every((r) => r == ConnectivityResult.none)) {
          _checkId++; // Drop any check still in flight.
          _emitStatus(InternetStatus.disconnected);
        } else {
          unawaited(check());
        }
      }, onError: (Object _) => unawaited(check()));
    } on MissingPluginException {
      _emitStatus(InternetStatus.connected);
    }
  }

  /// Checks reachability now and returns whether the device is online.
  ///
  /// Call it from a "Try again" button on an offline screen.
  Future<bool> check() async {
    if (isClosed) return false;
    if (kIsWeb) {
      _emitStatus(InternetStatus.connected);
      return true;
    }
    final id = ++_checkId;
    var online = false;
    try {
      online = await _lookup(
        _normalizeLookupHost(urlLookup),
      ).timeout(lookupTimeout);
    } on Object {
      online = false;
    }
    // A newer check, a connectivity change or close() got there first.
    if (id != _checkId || isClosed) return state.isOnline;
    _emitStatus(
      online ? InternetStatus.connected : InternetStatus.disconnected,
    );
    return online;
  }

  static Future<bool> _dnsLookup(String host) async {
    final addresses = await InternetAddress.lookup(host);
    return addresses.isNotEmpty && addresses.first.rawAddress.isNotEmpty;
  }

  static String _normalizeLookupHost(String? value) {
    final raw = (value ?? defaultLookupHost).trim();
    if (raw.isEmpty) return defaultLookupHost;
    final parsed = Uri.tryParse(raw);
    if (parsed != null && parsed.hasScheme && parsed.host.isNotEmpty) {
      return parsed.host;
    }
    return raw;
  }

  void _emitStatus(InternetStatus status) {
    if (isClosed) return;
    emit(InternetState(internetStatus: status));
    _scheduleRecheck(status);
  }

  void _scheduleRecheck(InternetStatus status) {
    final interval = recheckInterval;
    if (status != InternetStatus.disconnected || interval == null) {
      _recheckTimer?.cancel();
      _recheckTimer = null;
      return;
    }
    _recheckTimer ??= Timer.periodic(interval, (_) => unawaited(check()));
  }

  @override
  Future<void> close() async {
    _checkId++;
    _recheckTimer?.cancel();
    await _connectivitySubscription?.cancel();
    return super.close();
  }
}

/// Convenience getters on [InternetState].
extension InternetStateX on InternetState {
  /// Whether the last check found the internet reachable.
  bool get isOnline => internetStatus == InternetStatus.connected;

  /// Whether the last check found no internet.
  bool get isOffline => internetStatus == InternetStatus.disconnected;
}
