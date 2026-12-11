import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_no_internet_widget/flutter_no_internet_widget.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// Counts its own builds and mounts, to prove it is never remounted.
class _Counter extends StatefulWidget {
  const _Counter();

  static int mounts = 0;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  @override
  void initState() {
    super.initState();
    _Counter.mounts++;
  }

  @override
  Widget build(BuildContext context) => const Text('online');
}

void main() {
  late FakeConnectivity connectivity;
  late FakeLookup lookup;

  setUp(() {
    connectivity = FakeConnectivity();
    lookup = FakeLookup();
    _Counter.mounts = 0;
  });

  Widget app(Widget internetWidget) => MaterialApp(
    home: Scaffold(body: internetWidget),
  );

  InternetWidget internet({
    OfflineWidgetType? offline,
    Widget? loadingWidget,
    VoidCallback? whenOnline,
    VoidCallback? whenOffline,
    Widget online = const _Counter(),
  }) => InternetWidget(
    connectivity: connectivity,
    lookup: lookup.call,
    recheckInterval: null,
    offline: offline,
    loadingWidget: loadingWidget,
    whenOnline: whenOnline,
    whenOffline: whenOffline,
    online: online,
  );

  testWidgets('shows the online widget when connected', (tester) async {
    await tester.pumpWidget(app(internet()));
    await tester.pumpAndSettle();
    expect(find.text('online'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('shows the default full screen widget when offline', (
    tester,
  ) async {
    lookup.online = false;
    await tester.pumpWidget(app(internet(offline: const FullScreenWidget())));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('default-offline-widget')), findsOne);
  });

  testWidgets('keeps the online widget mounted across offline and back', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(internet(offline: const FullScreenWidget(child: Text('offline')))),
    );
    await tester.pumpAndSettle();
    connectivity.push([ConnectivityResult.none]);
    await tester.pumpAndSettle();
    expect(find.text('offline'), findsOneWidget);
    connectivity.push([ConnectivityResult.wifi]);
    await tester.pumpAndSettle();
    expect(find.text('offline'), findsNothing);
    expect(find.text('online'), findsOneWidget);
    expect(_Counter.mounts, 1);
  });

  testWidgets('calls whenOnline and whenOffline once per change', (
    tester,
  ) async {
    var onlineCalls = 0;
    var offlineCalls = 0;
    await tester.pumpWidget(
      app(
        internet(
          whenOnline: () => onlineCalls++,
          whenOffline: () => offlineCalls++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Rebuilding must not call them again.
    await tester.pumpWidget(
      app(
        internet(
          whenOnline: () => onlineCalls++,
          whenOffline: () => offlineCalls++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(onlineCalls, 1);
    connectivity.push([ConnectivityResult.none]);
    await tester.pumpAndSettle();
    expect(offlineCalls, 1);
  });

  testWidgets('checkNow from the offline widget brings the app back', (
    tester,
  ) async {
    lookup.online = false;
    await tester.pumpWidget(
      app(
        internet(
          offline: FullScreenWidget(
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => InternetWidget.checkNow(context),
                child: const Text('Try again'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    lookup.online = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('shows the loading widget only while the first check runs', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(internet(loadingWidget: const Text('checking'))),
    );
    expect(find.text('checking'), findsOneWidget);
    expect(find.text('online'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('checking'), findsNothing);
  });

  testWidgets('shows and hides the default snackbar', (tester) async {
    await tester.pumpWidget(app(internet(offline: const SnackbarWidget())));
    await tester.pumpAndSettle();
    connectivity.push([ConnectivityResult.none]);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('default-snackbar')), findsOneWidget);
    connectivity.push([ConnectivityResult.wifi]);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('default-snackbar')), findsNothing);
  });

  testWidgets('shows a custom top snackbar', (tester) async {
    lookup.online = false;
    await tester.pumpWidget(
      app(
        internet(
          offline: const TopSnackBar(
            SnackBar(
              duration: Duration(days: 1),
              content: Text('Custom Offline'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Custom Offline'), findsOneWidget);
  });

  testWidgets('does not pop routes when online with a bottom sheet', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: Scaffold(
          body: Builder(
            builder: (context) => internet(offline: BottomSheetWidget(context)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Text('second')),
    );
    await tester.pumpAndSettle();
    connectivity.push([ConnectivityResult.mobile]);
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
  });

  testWidgets('statusOf reports none outside an InternetWidget', (
    tester,
  ) async {
    late InternetStatus status;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          status = InternetWidget.statusOf(context);
          return const SizedBox.shrink();
        },
      ),
    );
    expect(status, InternetStatus.none);
  });
}
