import 'package:flutter/material.dart';
import 'models/topic.dart';
import 'services/storage_service.dart';

void main() {
  runApp(const SpacedRepetitionApp());
}

class SpacedRepetitionApp extends StatelessWidget {
  const SpacedRepetitionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spaced Repetition',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: Colors.black,
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
          iconTheme: IconThemeData(color: Colors.black),
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Colors.black),
          bodyMedium: TextStyle(color: Colors.black),
          titleLarge: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.black, width: 1.5),
            borderRadius: BorderRadius.all(Radius.circular(4)),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.black, width: 2.5),
            borderRadius: BorderRadius.all(Radius.circular(4)),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.black, width: 1.5),
            borderRadius: BorderRadius.all(Radius.circular(4)),
          ),
          labelStyle: TextStyle(color: Colors.black),
          hintStyle: TextStyle(color: Colors.grey),
        ),
        tabBarTheme: const TabBarThemeData(
          labelColor: Colors.black,
          unselectedLabelColor: Colors.grey,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: UnderlineTabIndicator(
            borderSide: BorderSide(color: Colors.black, width: 3),
          ),
          labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          unselectedLabelStyle: TextStyle(fontWeight: FontWeight.normal, fontSize: 16),
        ),
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final StorageService _storageService = StorageService();
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  
  List<Topic> _topics = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // Load initial data
  Future<void> _loadData() async {
    final topics = await _storageService.loadTopics();
    setState(() {
      _topics = topics;
      _isLoading = false;
    });
  }

  // Save data helper
  Future<void> _saveData() async {
    await _storageService.saveTopics(_topics);
  }

  // Add a new topic
  void _addTopic(String name) {
    if (name.trim().isEmpty) return;
    
    final newTopic = Topic.createNew(name.trim());
    setState(() {
      _topics.insert(0, newTopic); // Add at the start of the list
    });
    _saveData();
    _textController.clear();
    
    // Maintain focus on the input textfield for quick consecutive additions
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added "${newTopic.name}". Scheduled for Tomorrow.'),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.black,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Delete a topic
  void _deleteTopic(String id) {
    setState(() {
      _topics.removeWhere((t) => t.id == id);
    });
    _saveData();
  }

  // Handle successful revision (Tick)
  void _handleReviseSuccess(Topic topic) {
    setState(() {
      topic.reviseSuccess();
    });
    _saveData();

    final dateStr = _formatDate(topic.nextRevisionDate);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Revised "${topic.name}". Next review: $dateStr (Box ${topic.boxIndex + 1})'),
        duration: const Duration(seconds: 3),
        backgroundColor: Colors.black,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Handle failed revision (Cross)
  void _handleReviseFailed(Topic topic) {
    setState(() {
      topic.reviseFailed();
    });
    _saveData();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Reset "${topic.name}" back to Box 1. Next review: Tomorrow'),
        duration: const Duration(seconds: 3),
        backgroundColor: Colors.black,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Formatting date for B&W display
  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final normalized = DateTime(dt.year, dt.month, dt.day);

    if (normalized == today) {
      return 'Today';
    } else if (normalized == tomorrow) {
      return 'Tomorrow';
    } else {
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    }
  }

  // Count overdue days
  int _daysOverdue(DateTime nextRevisionDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextRevisionDate.year, nextRevisionDate.month, nextRevisionDate.day);
    return today.difference(due).inDays;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: Colors.black),
        ),
      );
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Topics learned today
    final learnedToday = _topics.where((t) {
      final added = DateTime(t.dateAdded.year, t.dateAdded.month, t.dateAdded.day);
      return added == today;
    }).toList();

    // Topics due today or earlier (overdue)
    final dueTopics = _topics.where((t) => t.isDue(today)).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('LEARNING TRACKER'),
          bottom: TabBar(
            tabs: [
              const Tab(text: 'ADD & TODAY'),
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('REVISE QUEUE'),
                    if (dueTopics.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${dueTopics.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Learn Section
            _buildLearnTab(learnedToday),
            // Tab 2: Revise Section
            _buildReviseTab(dueTopics),
          ],
        ),
      ),
    );
  }

  Widget _buildLearnTab(List<Topic> learnedToday) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'WHAT DID YOU LEARN TODAY?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _textController,
                  focusNode: _focusNode,
                  decoration: const InputDecoration(
                    hintText: 'Enter topic name...',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: _addTopic,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                height: 50,
                width: 50,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black, width: 1.5),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: IconButton(
                  icon: const Icon(Icons.add, color: Colors.black),
                  onPressed: () => _addTopic(_textController.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            "TODAY'S ENTRIES",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: learnedToday.isEmpty
                ? Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black12, width: 1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'No topics added today.\nType above and press enter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: learnedToday.length,
                    itemBuilder: (context, index) {
                      final topic = learnedToday[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black, width: 1.5),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: ListTile(
                          title: Text(
                            topic.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Box ${topic.boxIndex + 1} • Next revision: ${_formatDate(topic.nextRevisionDate)}',
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.black),
                            onPressed: () => _deleteTopic(topic.id),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviseTab(List<Topic> dueTopics) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TOPICS TO REVISE TODAY',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: dueTopics.isEmpty
                ? Center(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black, width: 1.5),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.check_circle_outline, size: 48, color: Colors.black),
                          SizedBox(height: 12),
                          Text(
                            'ALL REVISED!',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'You have completed all scheduled revisions.',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: dueTopics.length,
                    itemBuilder: (context, index) {
                      final topic = dueTopics[index];
                      final overdue = _daysOverdue(topic.nextRevisionDate);
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black, width: 2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          topic.name.toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Box ${topic.boxIndex + 1} (Interval: ${topic.intervalDays}d)',
                                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                                        ),
                                        if (overdue > 0) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            'OVERDUE BY $overdue DAY${overdue > 1 ? 'S' : ''}',
                                            style: const TextStyle(
                                              color: Colors.black,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              decoration: TextDecoration.underline,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  // Action Buttons
                                  Row(
                                    children: [
                                      // Failed/Forgot button (Cross)
                                      Container(
                                        decoration: BoxDecoration(
                                          border: Border.all(color: Colors.black, width: 1.5),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: IconButton(
                                          icon: const Icon(Icons.close, color: Colors.black),
                                          tooltip: 'Forgot / Reset to Box 1',
                                          onPressed: () => _handleReviseFailed(topic),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      // Success button (Tick)
                                      Container(
                                        decoration: BoxDecoration(
                                          color: Colors.black,
                                          border: Border.all(color: Colors.black, width: 1.5),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: IconButton(
                                          icon: const Icon(Icons.check, color: Colors.white),
                                          tooltip: 'Revised & Remembered',
                                          onPressed: () => _handleReviseSuccess(topic),
                                        ),
                                      ),
                                    ],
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
        ],
      ),
    );
  }
}
