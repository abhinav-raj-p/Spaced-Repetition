import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/topic.dart';

class StorageService {
  static const String _fileName = 'spaced_repetition_topics.json';

  // Get local file reference
  Future<File> get _localFile async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/$_fileName');
  }

  // Load topics from local storage
  Future<List<Topic>> loadTopics() async {
    try {
      final file = await _localFile;
      if (!await file.exists()) {
        return [];
      }
      
      final contents = await file.readAsString();
      if (contents.trim().isEmpty) {
        return [];
      }

      final List<dynamic> jsonList = json.decode(contents) as List<dynamic>;
      return jsonList
          .map((item) => Topic.fromMap(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      // Return empty list on any reading error
      return [];
    }
  }

  // Save topics to local storage
  Future<void> saveTopics(List<Topic> topics) async {
    try {
      final file = await _localFile;
      final List<Map<String, dynamic>> jsonList = topics.map((t) => t.toMap()).toList();
      await file.writeAsString(json.encode(jsonList));
    } catch (e) {
      // In a production app, we would log this error.
    }
  }
}
