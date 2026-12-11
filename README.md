# flutter_no_internet_widget

Charmm's fork of [NaagAlgates/flutter_no_internet_widget](https://github.com/NaagAlgates/flutter_no_internet_widget).
Shows your app when the internet is reachable, and an offline screen,
snackbar or bottom sheet when it is not.

## Install

It is not on pub.dev. Add it from GitHub, pinned to a tag:

```yaml
dependencies:
  flutter_no_internet_widget:
    git:
      url: https://github.com/charmmtech/flutter_no_internet_widget.git
      ref: v1.1.0
```

## Usage

Put the widget inside your app, in `MaterialApp.builder`, so the offline
screen gets your Theme, MediaQuery and fonts. The app (`child`) stays
mounted underneath while offline, so nothing is lost when the connection
comes back.

```dart
MaterialApp.router(
  routerConfig: router,
  builder: (context, child) => InternetWidget(
    lookupUrl: 'api.example.com', // your own backend's host
    loadingWidget: const SizedBox.shrink(), // show the app right away
    offline: FullScreenWidget(
      child: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => InternetWidget.checkNow(context),
              child: const Text('Try again'),
            ),
          ),
        ),
      ),
    ),
    online: child ?? const SizedBox.shrink(),
  ),
);
```

### Offline styles

| `offline:` | What it does |
| --- | --- |
| `FullScreenWidget(child: ...)` | Covers the app with `child` (or a plain "Offline" screen). Fades in and out. |
| `SnackbarWidget()`, `TopSnackBar()`, `BottomSnackBar()` | Shows a snackbar while offline. Needs a `ScaffoldMessenger` above the widget. |
| `BottomSheetWidget(context, child: ...)` | Shows a modal sheet while offline, or overlays `child`. |

### Options

| Parameter | Default | Meaning |
| --- | --- | --- |
| `lookupUrl` | `github.com` | Host or URL resolved to decide whether the internet is reachable. |
| `lookupTimeout` | 5s | A check slower than this counts as offline. |
| `recheckInterval` | 10s | How often to check again while offline. `null` turns it off. |
| `loadingWidget` | spinner | Shown over the app while the first check runs. |
| `whenOnline`, `whenOffline` | | Called once each time the status changes. |
| `transitionDuration` | 250ms | Fade of the full screen offline widget. |
| `lookup` | DNS | Replace the reachability check, for tests. |

`InternetWidget.checkNow(context)` checks right away and returns whether the
device is online. `InternetWidget.statusOf(context)` returns the current
`InternetStatus` and rebuilds when it changes.

## Development

```sh
flutter pub get
flutter analyze lib test
flutter test
```
