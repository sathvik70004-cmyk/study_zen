import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

void main() {
  runApp(const StudyZenApp());
}

// ------------------- THEME & COLORS -------------------
class AppTheme {
  static const Color primary = Color(0xFF6C63FF);
  static const Color secondary = Color(0xFF03DAC6);
  static const Color background = Color(0xFFF3F5F9);
  static const Color darkText = Color(0xFF2D3142);
}

// ------------------- MAIN APP -------------------
class StudyZenApp extends StatelessWidget {
  const StudyZenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StudyZen',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: AppTheme.primary,
        scaffoldBackgroundColor: AppTheme.background,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppTheme.primary),
      ),
      home: const AuthScreen(),
    );
  }
}

// ------------------- 1. AUTH SCREEN -------------------
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();

  void _login() {
    if (_formKey.currentState!.validate()) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.spa_rounded, size: 80, color: AppTheme.primary),
                const SizedBox(height: 16),
                const Text("StudyZen", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppTheme.darkText)),
                const Text("Your AI Study Companion", style: TextStyle(fontSize: 16, color: Colors.grey)),
                const SizedBox(height: 40),
                TextFormField(
                  decoration: _inputDecoration("Email", Icons.email_outlined),
                  validator: (v) => v!.isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  decoration: _inputDecoration("Password", Icons.lock_outline),
                  obscureText: true,
                  validator: (v) => v!.isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _login,
                    child: const Text("Enter Zen Mode", style: TextStyle(fontSize: 18)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppTheme.primary),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: Colors.white,
    );
  }
}

// ------------------- 2. HOME SCREEN (Navigation) -------------------
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final List<Widget> _pages = [
    const DashboardTab(),
    const AIQuizTab(),
    const PlannerTab(),
    const BreathingTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: _pages[_currentIndex]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Tracker'),
          NavigationDestination(icon: Icon(Icons.psychology_outlined), label: 'AI Quiz'),
          NavigationDestination(icon: Icon(Icons.checklist_rtl_outlined), label: 'Plan'),
          NavigationDestination(icon: Icon(Icons.air_outlined), label: 'Breathe'),
        ],
      ),
    );
  }
}

// ------------------- TAB 1: TRACKER / DASHBOARD -------------------
class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  bool _isTimerRunning = false;
  int _seconds = 0;
  Timer? _timer;

  void _toggleTimer() {
    setState(() {
      _isTimerRunning = !_isTimerRunning;
      if (_isTimerRunning) {
        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          setState(() => _seconds++);
        });
      } else {
        _timer?.cancel();
      }
    });
  }

  String get _timerString {
    int hours = _seconds ~/ 3600;
    int minutes = (_seconds % 3600) ~/ 60;
    int secs = _seconds % 60;
    return "${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Hello, Student!", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const Text("Ready to focus today?", style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 30),
          Center(
            child: Container(
              height: 250,
              width: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.primary.withOpacity(0.2), width: 8),
                color: Colors.white,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_timerString, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: AppTheme.primary)),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: _toggleTimer,
                    icon: Icon(_isTimerRunning ? Icons.pause : Icons.play_arrow),
                    label: Text(_isTimerRunning ? "Pause" : "Start Focus"),
                    style: ElevatedButton.styleFrom(backgroundColor: _isTimerRunning ? Colors.orange : AppTheme.primary, foregroundColor: Colors.white),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------- TAB 2: REAL GEMINI AI QUIZ -------------------
class AIQuizTab extends StatefulWidget {
  const AIQuizTab({super.key});

  @override
  State<AIQuizTab> createState() => _AIQuizTabState();
}

class _AIQuizTabState extends State<AIQuizTab> {
  final TextEditingController _topicController = TextEditingController();
  String _difficulty = "Medium";
  bool _isLoading = false;
  List<String> _questions = [];

  // TODO: PASTE YOUR KEY INSIDE THE QUOTES BELOW
  final String _apiKey = 'AIzaSyBpHMTvAvAX5LW0WavQbyS1WiaHUpK1dO0';

  Future<void> _generateQuiz() async {
    if (_topicController.text.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() { _isLoading = true; _questions = []; });

    try {
      // DEBUG: Printing key to console to check for hidden spaces
      print("Using Key: '$_apiKey'");

      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: 'AIzaSyBpHMTvAvAX5LW0WavQbyS1WiaHUpK1dO0');
      final prompt = 'Create 10 quiz questions about "${_topicController.text}". Difficulty: $_difficulty. Return ONLY the questions, one per line.';
      final content = [Content.text(prompt)];

      final response = await model.generateContent(content);

      setState(() {
        _isLoading = false;
        if (response.text != null) {
          _questions = response.text!.split('\n').where((l) => l.trim().isNotEmpty).map((l) => l.replaceAll(RegExp(r'^\d+\.\s*'), '')).toList();
        }
      });
    } catch (e) {
      // THIS IS THE FIX: Show the REAL error on the screen
      print("REAL ERROR FOUND: $e");
      setState(() {
        _isLoading = false;
        _questions = ["ERROR DETAILS:\n$e"]; // <--- This prints the technical error
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          const Text("Gemini Quiz Master", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          TextField(
            controller: _topicController,
            decoration: InputDecoration(
              labelText: "Enter Topic (e.g. Physics)",
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true, fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _difficulty,
            items: ["Easy", "Medium", "Hard"].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => _difficulty = v!),
            decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _generateQuiz,
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.white, padding: const EdgeInsets.all(15)),
              icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.auto_awesome),
              label: Text(_isLoading ? " Gemini is thinking..." : "Generate Quiz"),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _questions.length,
              itemBuilder: (ctx, i) => Card(
                margin: const EdgeInsets.only(top: 10),
                child: ListTile(
                  leading: CircleAvatar(child: Text("${i + 1}"), backgroundColor: AppTheme.secondary.withOpacity(0.2)),
                  title: Text(_questions[i]),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}

// ------------------- TAB 3: PLANNER / TODO -------------------
class PlannerTab extends StatefulWidget {
  const PlannerTab({super.key});

  @override
  State<PlannerTab> createState() => _PlannerTabState();
}

class _PlannerTabState extends State<PlannerTab> {
  final List<Map<String, dynamic>> _tasks = [];
  final TextEditingController _taskController = TextEditingController();

  void _addTask() {
    if (_taskController.text.isNotEmpty) {
      setState(() {
        _tasks.add({"title": _taskController.text, "done": false, "time": DateFormat('kk:mm').format(DateTime.now())});
        _taskController.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          const Text("Daily Agenda", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Row(children: [Expanded(child: TextField(controller: _taskController, decoration: const InputDecoration(hintText: "Add new task..."))), IconButton(onPressed: _addTask, icon: const Icon(Icons.add_circle, color: AppTheme.primary, size: 30))]),
          const SizedBox(height: 20),
          Expanded(
            child: ListView.builder(
              itemCount: _tasks.length,
              itemBuilder: (ctx, i) {
                return Card(
                  child: CheckboxListTile(
                    value: _tasks[i]['done'],
                    title: Text(_tasks[i]['title'], style: TextStyle(decoration: _tasks[i]['done'] ? TextDecoration.lineThrough : null)),
                    subtitle: Text("Added: ${_tasks[i]['time']}"),
                    onChanged: (val) => setState(() => _tasks[i]['done'] = val),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}

// ------------------- TAB 4: BREATHING / MEDITATION -------------------
class BreathingTab extends StatefulWidget {
  const BreathingTab({super.key});

  @override
  State<BreathingTab> createState() => _BreathingTabState();
}

class _BreathingTabState extends State<BreathingTab> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat(reverse: true);
    _animation = Tween<double>(begin: 150.0, end: 300.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return Container(
            height: _animation.value,
            width: _animation.value,
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [AppTheme.secondary.withOpacity(0.6), AppTheme.primary.withOpacity(0.3)])),
            child: const Center(child: Text("Breathe", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
          );
        },
      ),
    );
  }
}