import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(home: HomePage());
  }
}

class HomePage extends StatelessWidget {
  Future<void> requestPermission() async {
    await Permission.notification.request();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Smart Alert")),
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            await requestPermission();
          },
          child: Text("Enable Notifications Access"),
        ),
      ),
    );
  }
}
