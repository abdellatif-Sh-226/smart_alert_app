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
  List<String> keywords = ['appel'];
  final TextEditingController newKeywordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    newKeywordController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await platform.invokeMethod('getSettings');
      if (settings is Map) {
        setState(() {
          seconds = settings['sound_seconds'] is int
              ? settings['sound_seconds'] as int
              : seconds;

          final rawKeywords = settings['match_words'];
          if (rawKeywords is List) {
            final loaded = rawKeywords
                .whereType<String>()
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList();
            if (loaded.isNotEmpty) {
              keywords = loaded;
            }
          }
        });
      }
    } catch (e) {
      print('Error loading settings: $e');
    }
  }

  Future<void> sendSeconds(int value) async {
    try {
      await platform.invokeMethod('setSeconds', value);
    } catch (e) {
      print("Error: $e");
    }
  }

  Future<void> sendKeywords(List<String> values) async {
    try {
      await platform.invokeMethod('setKeywords', values);
    } catch (e) {
      print("Error: $e");
    }
  }

  Future<void> requestPermission() async {
    await Permission.notification.request();
  }

  void addKeyword() {
    final raw = newKeywordController.text.trim();
    if (raw.isEmpty) return;
    final normalized = raw.toLowerCase();
    if (keywords.any((word) => word.toLowerCase() == normalized)) {
      newKeywordController.clear();
      return;
    }
    setState(() {
      keywords.add(raw);
      newKeywordController.clear();
    });
    sendKeywords(keywords);
  }

  void removeKeyword(String value) {
    setState(() {
      keywords.remove(value);
    });
    sendKeywords(keywords);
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
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: newKeywordController,
                    decoration: const InputDecoration(
                      labelText: 'Add keyword',
                      hintText: 'Type a word and tap +',
                      border: OutlineInputBorder(),
                    ),
                    onFieldSubmitted: (_) => addKeyword(),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  onPressed: addKeyword,
                  icon: const Icon(Icons.add),
                  tooltip: 'Add keyword',
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (keywords.isEmpty)
              const Text('No keywords set. Add one to enable matching.')
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: keywords
                    .map(
                      (word) => Chip(
                        label: Text(word),
                        deleteIcon: const Icon(Icons.close),
                        onDeleted: () => removeKeyword(word),
                      ),
                    )
                    .toList(),
              ),
            const SizedBox(height: 10),
            Text(
              'Watching ${keywords.length} keyword${keywords.length == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 16),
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
