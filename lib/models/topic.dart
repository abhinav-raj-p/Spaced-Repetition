import 'dart:convert';

const List<int> leitnerIntervals = [1, 2, 4, 7, 15, 30, 60];

class Topic {
  final String id;
  final String name;
  final DateTime dateAdded;
  DateTime nextRevisionDate;
  int boxIndex; // 0 to 6 (Box 1 to Box 7)
  int intervalDays; // 1, 2, 4, 7, 15, 30, 60
  final List<DateTime> revisionHistory;

  Topic({
    required this.id,
    required this.name,
    required this.dateAdded,
    required this.nextRevisionDate,
    required this.boxIndex,
    required this.intervalDays,
    required this.revisionHistory,
  });

  // Factory to create a new topic learned today
  factory Topic.createNew(String name) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final nextRev = today.add(const Duration(days: 1)); // Box 1 = 1 day

    return Topic(
      id: now.microsecondsSinceEpoch.toString(),
      name: name,
      dateAdded: today,
      nextRevisionDate: nextRev,
      boxIndex: 0,
      intervalDays: 1,
      revisionHistory: [],
    );
  }

  // Handle successful revision (Tick)
  void reviseSuccess() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    // Record in history
    revisionHistory.add(today);

    // Increment box index (max out at Box 7, index 6)
    if (boxIndex < leitnerIntervals.length - 1) {
      boxIndex += 1;
    }
    
    intervalDays = leitnerIntervals[boxIndex];
    nextRevisionDate = today.add(Duration(days: intervalDays));
  }

  // Handle failed revision (Cross)
  void reviseFailed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    // Record in history
    revisionHistory.add(today);

    // Reset to Box 1 (index 0)
    boxIndex = 0;
    intervalDays = leitnerIntervals[0]; // 1 day
    nextRevisionDate = today.add(Duration(days: intervalDays));
  }

  // Check if topic is due today or earlier
  bool isDue(DateTime date) {
    final normalizedCompare = DateTime(date.year, date.month, date.day);
    final normalizedNextRev = DateTime(nextRevisionDate.year, nextRevisionDate.month, nextRevisionDate.day);
    return normalizedNextRev.isBefore(normalizedCompare) || normalizedNextRev.isAtSameMomentAs(normalizedCompare);
  }

  // Serialization to Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'dateAdded': dateAdded.toIso8601String(),
      'nextRevisionDate': nextRevisionDate.toIso8601String(),
      'boxIndex': boxIndex,
      'intervalDays': intervalDays,
      'revisionHistory': revisionHistory.map((d) => d.toIso8601String()).toList(),
    };
  }

  // Deserialization from Map
  factory Topic.fromMap(Map<String, dynamic> map) {
    return Topic(
      id: map['id'] as String,
      name: map['name'] as String,
      dateAdded: DateTime.parse(map['dateAdded'] as String),
      nextRevisionDate: DateTime.parse(map['nextRevisionDate'] as String),
      boxIndex: map['boxIndex'] as int,
      intervalDays: map['intervalDays'] as int,
      revisionHistory: (map['revisionHistory'] as List<dynamic>?)
              ?.map((d) => DateTime.parse(d as String))
              .toList() ??
          [],
    );
  }

  String toJson() => json.encode(toMap());

  factory Topic.fromJson(String source) => Topic.fromMap(json.decode(source) as Map<String, dynamic>);
}
