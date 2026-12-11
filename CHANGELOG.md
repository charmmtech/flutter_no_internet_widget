# 1.1.0

* Works with Dart 3.8+, connectivity_plus 7 and flutter_bloc 9; drops responsive_sizer.
* The online widget stays mounted while offline, so app state and routes survive a disconnect.
* `whenOnline` and `whenOffline` fire once per change instead of on every rebuild.
* Snackbars and bottom sheets are hidden only when this widget showed them. The old code popped the current route on every rebuild while online.
* Reachability checks time out (`lookupTimeout`, 5s by default) and repeat while offline (`recheckInterval`, 10s by default).
* `InternetWidget.checkNow(context)` for a "Try again" button, and `InternetWidget.statusOf(context)`.
* `lookupUrl` accepts a full URL; only its host is resolved.
* The full screen offline widget fades in and out (`transitionDuration`).
* Keeps the app's own Directionality instead of forcing left to right.
* `lookup` parameter to replace the DNS check in tests.

# 1.0.0+18-dev.1

* Added Snackbar support
* Added BottomSheet support
* Added Overlay on fullscreen
