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

class KeywordEntry {
  final String word;
  final int seconds;

  KeywordEntry({required this.word, required this.seconds});

  Map<String, Object> toMap() => {'word': word, 'seconds': seconds};

  factory KeywordEntry.fromMap(dynamic map) {
    if (map is! Map) return KeywordEntry(word: 'appel', seconds: 3);
    final rawWord = map['word'];
    final rawSeconds = map['seconds'];
    final word = rawWord is String && rawWord.trim().isNotEmpty
        ? rawWord.trim()
        : 'appel';
    final seconds = rawSeconds is int
        ? rawSeconds
        : rawSeconds is double
        ? rawSeconds.toInt()
        : 3;
    return KeywordEntry(word: word, seconds: seconds.clamp(1, 30));
  }
}

class HomePage extends StatefulWidget {
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const platform = MethodChannel('smart_alert');

  List<KeywordEntry> keywords = [KeywordEntry(word: 'appel', seconds: 3)];
  final TextEditingController newKeywordController = TextEditingController();
  final TextEditingController newDurationController = TextEditingController(
    text: '3',
  );
  int newKeywordSeconds = 3;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    newKeywordController.dispose();
    newDurationController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await platform.invokeMethod('getSettings');
      if (settings is Map) {
        final rawKeywords = settings['match_words'];
        if (rawKeywords is List) {
          final loaded = rawKeywords
              .whereType<Map>()
              .map(KeywordEntry.fromMap)
              .where((entry) => entry.word.isNotEmpty)
              .toList();
          if (loaded.isNotEmpty) {
            setState(() {
              keywords = loaded;
            });
          }
        }
      }
    } catch (e) {
      print('Error loading settings: $e');
    }
  }

  Future<void> sendKeywords(List<KeywordEntry> values) async {
    try {
      await platform.invokeMethod(
        'setKeywords',
        values.map((entry) => entry.toMap()).toList(),
      );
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
    if (keywords.any((entry) => entry.word.toLowerCase() == normalized)) {
      newKeywordController.clear();
      return;
    }

    final entry = KeywordEntry(word: raw, seconds: newKeywordSeconds);
    setState(() {
      keywords.add(entry);
      newKeywordController.clear();
    });
    sendKeywords(keywords);
  }

  void removeKeyword(int index) {
    setState(() {
      keywords.removeAt(index);
    });
    sendKeywords(keywords);
  }

  void updateKeywordSeconds(int index, int seconds) {
    setState(() {
      keywords[index] = KeywordEntry(
        word: keywords[index].word,
        seconds: seconds,
      );
    });
    sendKeywords(keywords);
  }

  void updateNewKeywordSeconds(String value) {
    final parsed = int.tryParse(value);
    if (parsed == null) return;
    final clamped = parsed.clamp(1, 30);
    setState(() {
      newKeywordSeconds = clamped;
      newDurationController.text = clamped.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Smart Alert")),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Add notification keywords with custom sound duration',
                style: TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: newKeywordController,
                      decoration: const InputDecoration(
                        labelText: 'Keyword',
                        hintText: 'Type the word to match',
                        border: OutlineInputBorder(),
                      ),
                      onFieldSubmitted: (_) => addKeyword(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 90,
                    child: TextFormField(
                      controller: newDurationController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Seconds',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: updateNewKeywordSeconds,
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
              const SizedBox(height: 16),
              if (keywords.isEmpty)
                const Text('No keywords set. Add one to enable matching.')
              else
                Column(
                  children: List.generate(keywords.length, (index) {
                    final entry = keywords[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    entry.word,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: () => removeKeyword(index),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Slider(
                                    min: 1,
                                    max: 30,
                                    divisions: 29,
                                    value: entry.seconds.toDouble(),
                                    label: '${entry.seconds} sec',
                                    onChanged: (value) => updateKeywordSeconds(
                                      index,
                                      value.toInt(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('${entry.seconds}s'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: requestPermission,
                child: const Text("Enable Notifications Access"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
