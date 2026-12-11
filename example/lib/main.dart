import 'package:flutter/material.dart';
import 'package:flutter_no_internet_widget/flutter_no_internet_widget.dart';
import 'package:no_internet_widget_example/second_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(colorSchemeSeed: Colors.blue),
      // Inside the app, so the offline screen gets the Theme and MediaQuery,
      // and the app's routes survive going offline.
      builder: (context, child) => InternetWidget(
        offline: FullScreenWidget(
          child: Builder(
            builder: (context) => Scaffold(
              appBar: AppBar(title: const Text('No Internet Example')),
              body: Center(
                child: FilledButton(
                  onPressed: () => InternetWidget.checkNow(context),
                  child: const Text('Try again'),
                ),
              ),
            ),
          ),
        ),
        // ignore: avoid_print
        whenOffline: () => print('No Internet'),
        // ignore: avoid_print
        whenOnline: () => print('Connected to internet'),
        loadingWidget: const SizedBox.shrink(),
        online: child ?? const SizedBox.shrink(),
      ),
      home: const MyHomePage(title: 'Flutter Demo Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Text('You have pushed the button this many times:'),
            Text('$_counter', style: Theme.of(context).textTheme.headlineLarge),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => const SecondScreen(),
                  ),
                );
              },
              child: const Text('Navigate'),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ),
    );
  }
}
