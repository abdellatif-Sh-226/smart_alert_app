import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(home: HomePage());
  }
}

class HomePage extends StatefulWidget {
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  TextEditingController controller = TextEditingController(text: "5000");

  Future<void> saveDuration() async {
    final prefs = await SharedPreferences.getInstance();
    int value = int.parse(controller.text);
    await prefs.setInt("sound_duration", value);

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("Saved: $value ms")));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Smart Alert Settings")),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            Text("Sound duration (ms)"),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 20),
            ElevatedButton(onPressed: saveDuration, child: Text("Save")),
          ],
        ),
      ),
    );
  }
}
