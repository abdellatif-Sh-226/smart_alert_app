import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(home: HomePage(), debugShowCheckedModeBanner: false);
  }
}

class HomePage extends StatefulWidget {
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const platform = MethodChannel('smart_alert');

  int seconds = 3;

  Future<void> sendSeconds(int value) async {
    try {
      await platform.invokeMethod('setSeconds', value);
    } catch (e) {
      print("Error: $e");
    }
  }

  Future<void> requestPermission() async {
    await Permission.notification.request();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Smart Alert")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Sound duration: $seconds seconds",
              style: const TextStyle(fontSize: 18),
            ),

            const SizedBox(height: 20),

            Slider(
              min: 1,
              max: 30,
              divisions: 29,
              value: seconds.toDouble(),
              label: "$seconds sec",
              onChanged: (value) {
                setState(() {
                  seconds = value.toInt();
                });

                sendSeconds(seconds);
              },
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: requestPermission,
              child: const Text("Enable Notifications Access"),
            ),
          ],
        ),
      ),
    );
  }
}
