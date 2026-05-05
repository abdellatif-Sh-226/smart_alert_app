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
    return MaterialApp(
      title: 'Smart Alert',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class KeywordEntry {
  final String word;
  final int seconds;
  final String title;

  KeywordEntry({required this.word, required this.seconds, this.title = ''});

  Map<String, Object> toMap() => {
    'word': word,
    'seconds': seconds,
    'title': title,
  };

  factory KeywordEntry.fromMap(dynamic map) {
    if (map is! Map) {
      return KeywordEntry(word: 'appel', seconds: 3);
    }

    final rawWord = map['word'];
    final rawSeconds = map['seconds'];
    final rawTitle = map['title'];

    final word = rawWord is String && rawWord.trim().isNotEmpty
        ? rawWord.trim()
        : 'appel';
    final seconds = rawSeconds is int
        ? rawSeconds
        : rawSeconds is double
        ? rawSeconds.toInt()
        : rawSeconds is String
        ? int.tryParse(rawSeconds) ?? 3
        : 3;
    final title = rawTitle is String ? rawTitle.trim() : '';

    return KeywordEntry(
      word: word,
      seconds: seconds.clamp(1, 30),
      title: title,
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const platform = MethodChannel('smart_alert');

  List<KeywordEntry> keywords = [KeywordEntry(word: 'appel', seconds: 3)];
  final TextEditingController newKeywordController = TextEditingController();
  final TextEditingController newTitleController = TextEditingController();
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
    newTitleController.dispose();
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
      debugPrint('Error loading settings: $e');
    }
  }

  Future<void> sendKeywords(List<KeywordEntry> values) async {
    try {
      await platform.invokeMethod(
        'setKeywords',
        values.map((entry) => entry.toMap()).toList(),
      );
    } catch (e) {
      debugPrint('Error saving keywords: $e');
    }
  }

  Future<void> requestPermission() async {
    await Permission.notification.request();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Notification permission requested.')),
    );
  }

  void addKeyword() {
    final raw = newKeywordController.text.trim();
    final title = newTitleController.text.trim();
    if (raw.isEmpty) return;

    final normalized = raw.toLowerCase();
    if (keywords.any((entry) => entry.word.toLowerCase() == normalized)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This keyword already exists.')),
      );
      return;
    }

    final entry = KeywordEntry(
      word: raw,
      seconds: newKeywordSeconds,
      title: title,
    );

    setState(() {
      keywords.add(entry);
      newKeywordController.clear();
      newTitleController.clear();
      newKeywordSeconds = 3;
      newDurationController.text = '3';
    });

    sendKeywords(keywords);
  }

  void removeKeyword(int index) {
    final removed = keywords[index];
    setState(() {
      keywords.removeAt(index);
    });
    sendKeywords(keywords);

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Removed "${removed.word}"')));
  }

  void updateKeywordSeconds(int index, int seconds) {
    setState(() {
      final current = keywords[index];
      keywords[index] = KeywordEntry(
        word: current.word,
        seconds: seconds,
        title: current.title,
      );
    });
    sendKeywords(keywords);
  }

  void editKeyword(int index) {
    final current = keywords[index];
    final editWordController = TextEditingController(text: current.word);
    final editTitleController = TextEditingController(text: current.title);
    final editSecondsController = TextEditingController(
      text: current.seconds.toString(),
    );

    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit keyword rule'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: editWordController,
                decoration: const InputDecoration(labelText: 'Keyword'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: editTitleController,
                decoration: const InputDecoration(
                  labelText: 'Title filter',
                  hintText: 'Leave blank to match any title',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: editSecondsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Duration (seconds)',
                ),
              ),
            ],
          ),

          //oussema
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final newWord = editWordController.text.trim();
                final newTitle = editTitleController.text.trim();
                final newSeconds =
                    int.tryParse(editSecondsController.text) ?? current.seconds;

                if (newWord.isEmpty) return;
                final normalized = newWord.toLowerCase();
                if (keywords.any(
                  (entry) =>
                      entry.word.toLowerCase() == normalized &&
                      keywords.indexOf(entry) != index,
                )) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('A rule with that keyword already exists.'),
                    ),
                  );
                  return;
                }

                setState(() {
                  keywords[index] = KeywordEntry(
                    word: newWord,
                    seconds: newSeconds.clamp(1, 30),
                    title: newTitle,
                  );
                });
                sendKeywords(keywords);
                Navigator.of(context).pop();
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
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
      appBar: AppBar(title: const Text('Smart Alert'), centerTitle: true),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Custom notification alerts',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Create keyword rules and choose how long the ringtone plays when a matching notification arrives.',
                        style: TextStyle(fontSize: 15, color: Colors.black87),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: newKeywordController,
                              decoration: const InputDecoration(
                                labelText: 'Keyword',
                                hintText: 'e.g. appel',
                              ),
                              textInputAction: TextInputAction.next,
                              onSubmitted: (_) => addKeyword(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 96,
                            child: TextField(
                              controller: newDurationController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Seconds',
                              ),
                              onChanged: updateNewKeywordSeconds,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: newTitleController,
                        decoration: const InputDecoration(
                          labelText: 'Title filter',
                          hintText:
                              'Optional: notification title must contain this',
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: addKeyword,
                          icon: const Icon(Icons.add),
                          label: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Text('Add rule'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: keywords.isEmpty
                    ? Center(
                        child: Text(
                          'No rules yet. Add a keyword rule to get started.',
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 15,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.builder(
                        itemCount: keywords.length,
                        itemBuilder: (context, index) {
                          final entry = keywords[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          entry.word,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => editKeyword(index),
                                        icon: const Icon(Icons.edit),
                                        tooltip: 'Edit rule',
                                      ),
                                      IconButton(
                                        onPressed: () => removeKeyword(index),
                                        icon: const Icon(Icons.delete_outline),
                                        tooltip: 'Remove rule',
                                      ),
                                    ],
                                  ),
                                  if (entry.title.isNotEmpty) ...[
                                    Text(
                                      'Title filter: ${entry.title}',
                                      style: TextStyle(color: Colors.grey[700]),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('Duration: ${entry.seconds}s'),
                                      SizedBox(
                                        width: 180,
                                        child: Slider(
                                          value: entry.seconds.toDouble(),
                                          min: 1,
                                          max: 30,
                                          divisions: 29,
                                          label: '${entry.seconds}s',
                                          onChanged: (value) =>
                                              updateKeywordSeconds(
                                                index,
                                                value.toInt(),
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: requestPermission,
                icon: const Icon(Icons.notifications_active),
                label: const Text('Request notification access'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
