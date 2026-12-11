import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_no_internet_widget/flutter_no_internet_widget.dart';
import 'package:flutter_no_internet_widget/src/_cubit/internet_cubit.dart';

///FlutterNoInternetWidget
class InternetWidget extends StatelessWidget {
  /// Use InternetWidget to  show online or offline widgets
  ///
  /// ```dart
  /// InternetWidget(
  ///   key: ValueKey('internet-widget'),
  ///   loadingWidget: Center(
  ///     child: CircularProgressIndicator(),
  ///   ),
  ///   lookupUrl: 'example.com',
  ///   offline: const FullScreenWidget(
  ///     child: Text('Offline'),
  ///   ),
  ///   online: const Text(
  ///     'Online',
  ///   ),
  /// ),
  /// ```
  /// In case you want to use the default settings,
  /// just provide the online widget
  /// ```dart
  /// InternetWidget(
  ///  online: Container(),
  /// ),
  /// ```
  ///
  /// The [online] widget stays mounted the whole time, so going offline
  /// and back keeps its state (routes, scroll positions, forms). To give a
  /// full screen offline widget a Theme, MediaQuery and Navigator, put the
  /// InternetWidget inside your app, for example in `MaterialApp.builder`.
  const InternetWidget({
    required this.online,
    super.key,
    this.height,
    this.width,
    this.lookupUrl,
    this.loadingWidget,
    this.whenOffline,
    this.whenOnline,
    this.connectivity,
    this.offline,
    this.lookupTimeout = const Duration(seconds: 5),
    this.recheckInterval = const Duration(seconds: 10),
    this.transitionDuration = const Duration(milliseconds: 250),
    this.lookup,
  });

  ///Width of the widget
  final double? width;

  ///Height of the widget
  final double? height;

  ///Widget to be displayed when there is internet connection
  final Widget online;

  ///Shown over [online] while the first check runs. Defaults to a
  ///centered progress indicator; pass `SizedBox.shrink()` to show the
  ///online widget straight away.
  final Widget? loadingWidget;

  ///Called once each time the internet comes back.
  final VoidCallback? whenOnline;

  ///Called once each time the internet goes away.
  final VoidCallback? whenOffline;

  ///Host (or URL) to resolve to decide whether the internet is reachable.
  ///Use your own API host so "online" means "your backend is reachable".
  final String? lookupUrl;

  ///Provide your own Connectivity Object
  final Connectivity? connectivity;

  ///Widget to be displayed when there is no internet connection
  final OfflineWidgetType? offline;

  ///Longest time a single reachability check may take.
  final Duration lookupTimeout;

  ///How often to check again while offline. Null turns it off.
  final Duration? recheckInterval;

  ///Fade duration of the full screen offline widget.
  final Duration transitionDuration;

  ///Replaces the DNS reachability check, mostly for tests.
  final InternetLookup? lookup;

  /// Runs a reachability check now and returns whether the device is
  /// online. Call it from a "Try again" button inside the offline widget.
  static Future<bool> checkNow(BuildContext context) =>
      context.read<InternetCubit>().check();

  /// The current status, rebuilding [context] when it changes. Returns
  /// [InternetStatus.none] outside an [InternetWidget].
  static InternetStatus statusOf(BuildContext context) {
    try {
      return context.select<InternetCubit, InternetStatus>(
        (cubit) => cubit.state.internetStatus,
      );
    } on ProviderNotFoundException {
      return InternetStatus.none;
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget child = BlocProvider<InternetCubit>(
      create: (context) => InternetCubit(
        connectivity: connectivity,
        urlLookup: lookupUrl,
        lookupTimeout: lookupTimeout,
        recheckInterval: recheckInterval,
        lookup: lookup,
      ),
      child: _InternetView(widget: this),
    );
    if (width != null || height != null) {
      child = SizedBox(width: width, height: height, child: child);
    }
    // Only add a Directionality when the app has none yet, so RTL apps
    // keep their own.
    if (Directionality.maybeOf(context) == null) {
      child = Directionality(textDirection: TextDirection.ltr, child: child);
    }
    return child;
  }
}

class _InternetView extends StatefulWidget {
  const _InternetView({required this.widget});

  final InternetWidget widget;

  @override
  State<_InternetView> createState() => _InternetViewState();
}

class _InternetViewState extends State<_InternetView> {
  // Whether a snackbar or bottom sheet from this widget is showing.
  bool _popupShown = false;

  OfflineWidgetType? get _offline => widget.widget.offline;

  void _onStatusChanged(BuildContext context, InternetState state) {
    if (state.isOffline) {
      widget.widget.whenOffline?.call();
      _showPopup(context);
    } else if (state.isOnline) {
      widget.widget.whenOnline?.call();
      _hidePopup(context);
    }
  }

  void _showPopup(BuildContext context) {
    final offline = _offline;
    if (_popupShown) return;
    if (offline is SnackbarWidget) {
      if (ScaffoldMessenger.maybeOf(context) == null) return;
      _popupShown = true;
      offline.display(context);
    } else if (offline is BottomSheetWidget && offline.child == null) {
      if (Navigator.maybeOf(context) == null) return;
      _popupShown = true;
      unawaited(offline.display(context));
    }
  }

  void _hidePopup(BuildContext context) {
    final offline = _offline;
    if (!_popupShown) return;
    _popupShown = false;
    if (offline is SnackbarWidget) {
      offline.hide(context);
    } else if (offline is BottomSheetWidget) {
      offline.hide(context);
    }
  }

  Widget? _overlay(InternetState state) {
    if (!state.isOffline) return null;
    final offline = _offline;
    if (offline is FullScreenWidget) {
      return offline.child ?? _defaultOfflineWidget;
    }
    if (offline is BottomSheetWidget) return offline.child;
    return null;
  }

  static const _defaultOfflineWidget = ColoredBox(
    color: Colors.white,
    child: Center(
      key: ValueKey('default-offline-widget'),
      child: Text('Offline'),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<InternetCubit, InternetState>(
      listenWhen: (prev, next) => prev.internetStatus != next.internetStatus,
      listener: _onStatusChanged,
      builder: (context, state) {
        final overlay = _overlay(state);
        final busy = state.cubitStatus == CubitStatus.busy;
        return Stack(
          fit: StackFit.expand,
          children: [
            // Same position in every state, so it is never remounted.
            KeyedSubtree(
              key: const ValueKey('internet-widget-online'),
              child: widget.widget.online,
            ),
            AnimatedSwitcher(
              duration: widget.widget.transitionDuration,
              child: overlay == null
                  ? const SizedBox.shrink()
                  : KeyedSubtree(
                      key: const ValueKey('internet-widget-offline'),
                      child: overlay,
                    ),
            ),
            if (busy)
              widget.widget.loadingWidget ??
                  const Center(child: CircularProgressIndicator()),
          ],
        );
      },
    );
  }
}
