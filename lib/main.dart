import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:audioplayers/audioplayers.dart';

// ======================= CONFIGURATION =======================
// TODO: PASTE YOUR KEY HERE
const String _apiKey = 'AIzaSyAEpwFZ1P-Q7quEThhvf0to21vTzefbLqc';

// Global Theme Controller
final ValueNotifier<ThemeMode> _themeNotifier = ValueNotifier(ThemeMode.dark);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.database;
  await DatabaseHelper.instance.markTodayLogin();
  runApp(const StudyZenApp()); // Removed 'const' to be safe
}

// ======================= THEME ENGINE =======================
class AppTheme {
  // DARK MODE
  static const Color darkBg = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkPrimary = Color(0xFF38BDF8); // Cyan
  static const Color darkSecondary = Color(0xFFA855F7); // Purple
  static const Color darkText = Color(0xFFF1F5F9);

  // LIGHT MODE
  static const Color lightBg = Color(0xFFF0F2F5);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightPrimary = Color(0xFF4F46E5); // Indigo
  static const Color lightSecondary = Color(0xFFEC4899); // Pink
  static const Color lightText = Color(0xFF1E293B);

  static ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: darkBg,
    primaryColor: darkPrimary,
    cardColor: darkSurface,
    canvasColor: darkSurface,
    colorScheme: const ColorScheme.dark(
      primary: darkPrimary,
      secondary: darkSecondary,
      surface: darkSurface,
      onSurface: darkText,
      error: Color(0xFFFF4D4D),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      iconTheme: IconThemeData(color: darkText),
      titleTextStyle: TextStyle(color: darkText, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1),
    ),
    useMaterial3: true,
    fontFamily: 'Roboto',
  );

  static ThemeData get lightTheme => ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: lightBg,
    primaryColor: lightPrimary,
    cardColor: lightSurface,
    canvasColor: lightSurface,
    colorScheme: const ColorScheme.light(
      primary: lightPrimary,
      secondary: lightSecondary,
      surface: lightSurface,
      onSurface: lightText,
      error: Color(0xFFEF4444),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      iconTheme: IconThemeData(color: lightText),
      titleTextStyle: TextStyle(color: lightText, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1),
    ),
    useMaterial3: true,
    fontFamily: 'Roboto',
  );
}

// ======================= CUSTOM UI WIDGETS =======================

class CyberCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final Color? color;
  final VoidCallback? onTap;

  const CyberCard({super.key, required this.child, this.padding, this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 12),
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color ?? Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black.withOpacity(0.3) : Colors.grey.withOpacity(0.15),
              blurRadius: 12,
              offset: const Offset(0, 6),
            )
          ],
          border: isDark ? Border.all(color: Colors.white.withOpacity(0.05)) : Border.all(color: Colors.black.withOpacity(0.05)),
        ),
        child: child,
      ),
    );
  }
}

class CyberTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final int maxLines;

  const CyberTextField({super.key, required this.controller, required this.hint, this.icon, this.maxLines = 1});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
      decoration: InputDecoration(
        prefixIcon: icon != null ? Icon(icon, color: Theme.of(context).primaryColor) : null,
        hintText: hint,
        hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
        filled: true,
        fillColor: isDark ? Colors.black.withOpacity(0.2) : Colors.grey.withOpacity(0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Theme.of(context).primaryColor)),
      ),
    );
  }
}

class StaggeredList extends StatelessWidget {
  final int index;
  final Widget child;
  const StaggeredList({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + (index * 100)),
      curve: Curves.easeOutCubic,
      builder: (context, double val, _) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - val)),
          child: Opacity(opacity: val, child: child),
        );
      },
    );
  }
}

class BouncingButton extends StatefulWidget {
  final VoidCallback onPressed;
  final Widget child;
  final Color? color;

  const BouncingButton({super.key, required this.onPressed, required this.child, this.color});

  @override
  State<BouncingButton> createState() => _BouncingButtonState();
}

class _BouncingButtonState extends State<BouncingButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final Duration _duration = const Duration(milliseconds: 100);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duration, lowerBound: 0.0, upperBound: 0.05);
  }

  void _onTapDown(TapDownDetails details) => _controller.forward();
  void _onTapUp(TapUpDetails details) {
    _controller.reverse();
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => Transform.scale(
          scale: 1 - _controller.value,
          child: Container(
            decoration: BoxDecoration(
              color: widget.color ?? Theme.of(context).primaryColor,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [BoxShadow(color: (widget.color ?? Theme.of(context).primaryColor).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            child: Center(child: widget.child),
          ),
        ),
      ),
    );
  }
}

// ======================= DATABASE HELPER =======================
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('study_zen_v6.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);
    return await openDatabase(path, version: 3, onCreate: _createDB, onUpgrade: _upgradeDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('CREATE TABLE study_sessions (id INTEGER PRIMARY KEY AUTOINCREMENT, day TEXT, hours REAL, date_full TEXT)');
    await db.execute('CREATE TABLE todos (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, priority INTEGER, is_done INTEGER)');
    await db.execute('CREATE TABLE streak_log (date TEXT PRIMARY KEY)');
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 3) {
      try { await db.execute('CREATE TABLE streak_log (date TEXT PRIMARY KEY)'); } catch (e) { }
    }
  }

  Future<void> markTodayLogin() async {
    final db = await instance.database;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await db.rawInsert('INSERT OR IGNORE INTO streak_log (date) VALUES (?)', [todayStr]);
  }

  Future<Set<String>> getStreakDates() async {
    final db = await instance.database;
    final result = await db.query('streak_log');
    return result.map((e) => e['date'] as String).toSet();
  }

  Future<void> addStudySession(double hours) async {
    final db = await instance.database;
    final String dayName = DateFormat('E').format(DateTime.now());
    final String fullDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final existing = await db.query('study_sessions', where: 'date_full = ?', whereArgs: [fullDate]);

    if (existing.isNotEmpty) {
      double currentHours = existing.first['hours'] as double;
      await db.update('study_sessions', {'hours': currentHours + hours}, where: 'date_full = ?', whereArgs: [fullDate]);
    } else {
      await db.insert('study_sessions', {'day': dayName, 'hours': hours, 'date_full': fullDate});
    }
  }

  Future<List<Map<String, dynamic>>> getWeeklyData() async {
    final db = await instance.database;
    return await db.query('study_sessions', orderBy: "id DESC", limit: 7);
  }

  Future<double> getPerformanceDiff() async {
    final db = await instance.database;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final yesterdayStr = DateFormat('yyyy-MM-dd').format(DateTime.now().subtract(const Duration(days: 1)));
    final todayRes = await db.query('study_sessions', where: 'date_full = ?', whereArgs: [todayStr]);
    final yestRes = await db.query('study_sessions', where: 'date_full = ?', whereArgs: [yesterdayStr]);
    double todayHours = todayRes.isNotEmpty ? (todayRes.first['hours'] as double) : 0.0;
    double yestHours = yestRes.isNotEmpty ? (yestRes.first['hours'] as double) : 0.0;
    return todayHours - yestHours;
  }

  Future<int> addTodo(String title, int priority) async {
    final db = await instance.database;
    return await db.insert('todos', {'title': title, 'priority': priority, 'is_done': 0});
  }

  Future<List<Map<String, dynamic>>> getTodos() async {
    final db = await instance.database;
    return await db.query('todos', orderBy: "is_done ASC, priority DESC");
  }

  Future<void> toggleTodo(int id, int currentStatus) async {
    final db = await instance.database;
    await db.update('todos', {'is_done': currentStatus == 0 ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteTodo(int id) async {
    final db = await instance.database;
    await db.delete('todos', where: 'id = ?', whereArgs: [id]);
  }
}

// ======================= MAIN APP START =======================
class StudyZenApp extends StatelessWidget {
  const StudyZenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeNotifier,
      builder: (context, currentMode, _) {
        return MaterialApp(
          title: 'StudyZen',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: currentMode,
          home: const SplashScreen(),
        );
      },
    );
  }
}

// ======================= SPLASH =======================
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _controller.forward().then((_) async {
      await Future.delayed(const Duration(seconds: 1));
      _checkLogin();
    });
  }

  Future<void> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => (prefs.getBool('isLoggedIn') ?? false) ? const MainNavScreen() : const AuthScreen()));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bolt, size: 100, color: Theme.of(context).primaryColor),
              const SizedBox(height: 20),
              Text("STUDY ZEN", style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, letterSpacing: 5, color: Theme.of(context).colorScheme.onSurface)),
              Text("SYSTEM INITIALIZED", style: TextStyle(fontSize: 14, color: Theme.of(context).primaryColor, letterSpacing: 2)),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================= AUTH =======================
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  Future<void> _login() async {
    if (_formKey.currentState!.validate()) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);
      await DatabaseHelper.instance.markTodayLogin();
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainNavScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.lock_open_rounded, size: 60, color: Theme.of(context).primaryColor),
              const SizedBox(height: 20),
              Center(child: Text("ACCESS PORTAL", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 2, color: Theme.of(context).colorScheme.onSurface))),
              const SizedBox(height: 40),
              CyberCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      CyberTextField(controller: _emailCtrl, hint: "Identity (Email)", icon: Icons.email_outlined),
                      const SizedBox(height: 20),
                      CyberTextField(controller: _passCtrl, hint: "Passcode", icon: Icons.key_outlined),
                      const SizedBox(height: 30),
                      BouncingButton(
                        onPressed: _login,
                        child: const Text("AUTHENTICATE", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1, color: Colors.white)),
                      )
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================= NAV DRAWER =======================
class AboutDrawer extends StatelessWidget {
  const AboutDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Drawer(
      backgroundColor: Theme.of(context).canvasColor,
      child: Column(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Theme.of(context).primaryColor, Theme.of(context).colorScheme.secondary])
            ),
            child: const Center(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.bolt, size: 50, color: Colors.white),
                SizedBox(height: 10),
                Text("STUDY ZEN", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              ],
            )),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text("ABOUT", style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                const SizedBox(height: 20),
                CyberCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Neural Enhancement Suite v4.0", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                      const SizedBox(height: 10),
                      Text("Designed to optimize cognitive performance through integrated tools for focus, organization, and knowledge acquisition.", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7))),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text("DEVELOPERS", style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                const SizedBox(height: 20),
                const CyberCard(child: ListTile(leading: Icon(Icons.code), title: Text("Alex Chen"), subtitle: Text("Lead Architect"))),
                const CyberCard(child: ListTile(leading: Icon(Icons.design_services), title: Text("Sarah Jenkins"), subtitle: Text("UI/UX Nexus"))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text("Theme Override: ", style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                IconButton(
                  icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode, color: Theme.of(context).primaryColor),
                  onPressed: () {
                    _themeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


// ======================= MAIN NAVIGATION CONTAINER =======================
class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});
  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _idx = 0;
  final PageController _pageController = PageController();

  void _switchTab(int index) {
    setState(() => _idx = index);
    _pageController.jumpToPage(index);
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomeTab(onNavigateBtnClicked: _switchTab),
      const TimerTab(),
      const CyberToDoTab(),
      const AIChatTab(),
      const AIQuizTab(),
      const AINotesTab(),
      const ZenTab(),
    ];

    return Scaffold(
      drawer: const AboutDrawer(),
      appBar: AppBar(
        title: Text(_getPageName(_idx)),
        centerTitle: true,
      ),
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: pages,
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          indicatorColor: Theme.of(context).primaryColor.withOpacity(0.15),
          labelTextStyle: MaterialStateProperty.all(const TextStyle(fontSize: 10)),
          iconTheme: MaterialStateProperty.all(const IconThemeData(size: 22)),
        ),
        child: NavigationBar(
          height: 70,
          backgroundColor: Theme.of(context).cardColor,
          selectedIndex: _idx,
          onDestinationSelected: (i) {
            setState(() => _idx = i);
            _pageController.jumpToPage(i);
          },
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.timer_outlined), selectedIcon: Icon(Icons.timer), label: 'Focus'),
            NavigationDestination(icon: Icon(Icons.check_circle_outline), selectedIcon: Icon(Icons.check_circle), label: 'Tasks'),
            NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'Mentor'),
            NavigationDestination(icon: Icon(Icons.psychology_outlined), selectedIcon: Icon(Icons.psychology), label: 'Quiz'),
            NavigationDestination(icon: Icon(Icons.picture_as_pdf_outlined), selectedIcon: Icon(Icons.picture_as_pdf), label: 'Notes'),
            NavigationDestination(icon: Icon(Icons.self_improvement_outlined), selectedIcon: Icon(Icons.self_improvement), label: 'Zen'),
          ],
        ),
      ),
    );
  }

  String _getPageName(int idx) {
    switch(idx) {
      case 0: return "DASHBOARD";
      case 1: return "FOCUS TIMER";
      case 2: return "TASK MATRIX";
      case 3: return "AI MENTOR";
      case 4: return "NEURAL QUIZ";
      case 5: return "NOTES GEN";
      case 6: return "BIO-HACKING";
      default: return "STUDYZEN";
    }
  }
}

// ======================= TAB 0: HOME TAB =======================
class HomeTab extends StatefulWidget {
  final Function(int) onNavigateBtnClicked;
  const HomeTab({super.key, required this.onNavigateBtnClicked});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  String _greeting = "";
  String _quote = "";
  Set<String> _streakDates = {};
  List<Map<String, dynamic>> _data = [];
  double _perf = 0.0;
  bool _loading = true;

  final List<String> _quotes = [
    "Focus is the key to unlocking potential.",
    "Small progress is still progress.",
    "Your future is created by what you do today.",
    "Discipline is freedom.",
    "Deep work yields deep life.",
    "Consistency beats intensity."
  ];

  @override
  void initState() {
    super.initState();
    _setGreeting();
    _loadData();
  }

  void _setGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) _greeting = "Good Morning";
    else if (hour < 17) _greeting = "Good Afternoon";
    else _greeting = "Good Evening";
    _quote = _quotes[Random().nextInt(_quotes.length)];
  }

  Future<void> _loadData() async {
    final dates = await DatabaseHelper.instance.getStreakDates();
    final d = await DatabaseHelper.instance.getWeeklyData();
    final p = await DatabaseHelper.instance.getPerformanceDiff();
    if (mounted) setState(() {
      _streakDates = dates;
      _data = d.reversed.toList();
      _perf = p;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Greeting
          StaggeredList(
            index: 0,
            child: CyberCard(
              child: Row(
                children: [
                  CircleAvatar(backgroundColor: Theme.of(context).primaryColor.withOpacity(0.2), radius: 25, child: Icon(Icons.person, color: Theme.of(context).primaryColor)),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("$_greeting, Operator.", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                        const SizedBox(height: 5),
                        Text("“$_quote”", style: TextStyle(color: Theme.of(context).primaryColor, fontStyle: FontStyle.italic, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 25),

          // 2. Quick Nav Grid
          Text("QUICK ACCESS", style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const SizedBox(height: 15),
          StaggeredList(
            index: 1,
            child: GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 15,
              mainAxisSpacing: 15,
              childAspectRatio: 1.5,
              children: [
                _navBtn(Icons.timer, "Focus", Colors.blue, 1),
                _navBtn(Icons.check_circle, "Tasks", Colors.orange, 2),
                _navBtn(Icons.psychology, "Quiz", Colors.purple, 4),
                _navBtn(Icons.chat_bubble, "Mentor", Colors.green, 3),
                _navBtn(Icons.picture_as_pdf, "Notes", Colors.red, 5),
                _navBtn(Icons.self_improvement, "Zen", Colors.teal, 6),
              ],
            ),
          ),
          const SizedBox(height: 25),

          // 3. Stats Section
          Text("PERFORMANCE ANALYTICS", style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const SizedBox(height: 15),
          StaggeredList(
            index: 2,
            child: CyberCard(
              child: Row(children: [
                Icon(_perf >= 0 ? Icons.trending_up : Icons.trending_down, color: _perf >= 0 ? Colors.green : Colors.red, size: 40),
                const SizedBox(width: 20),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("Daily Delta", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6))), Text("${_perf >= 0 ? '+' : ''}${_perf.toStringAsFixed(1)} hrs vs yesterday", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))])
              ]),
            ),
          ),
          const SizedBox(height: 15),
          StaggeredList(
            index: 3,
            child: CyberCard(
                padding: const EdgeInsets.all(15),
                child: SizedBox(
                  height: 200,
                  child: _data.isEmpty ? const Center(child: Text("No Study Logs Yet")) : BarChart(BarChartData(
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, _) => v.toInt() < _data.length ? Padding(padding: const EdgeInsets.only(top: 8.0), child: Text(_data[v.toInt()]['day'], style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)))) : const Text('')))
                      ),
                      barGroups: _data.asMap().entries.map((e) => BarChartGroupData(x: e.key, barRods: [BarChartRodData(toY: (e.value['hours'] as num).toDouble(), color: Theme.of(context).colorScheme.secondary, width: 16, borderRadius: BorderRadius.circular(6))])).toList()
                  )),
                )
            ),
          ),
          const SizedBox(height: 25),

          // 4. Streak Heatmap
          Text("LOGIN STREAK", style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const SizedBox(height: 15),
          StaggeredList(
            index: 4,
            child: CyberCard(
              padding: const EdgeInsets.all(15),
              child: _loading ? const Center(child: CircularProgressIndicator()) : _buildHeatmap(),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _navBtn(IconData icon, String label, Color color, int navIndex) {
    return BouncingButton(
      color: Theme.of(context).cardColor,
      onPressed: () => widget.onNavigateBtnClicked(navIndex),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 32, color: color),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
        ],
      ),
    );
  }

  Widget _buildHeatmap() {
    const int totalWeeks = 14;
    const int totalDays = totalWeeks * 7;
    final now = DateTime.now();
    final int daysSinceMonday = now.weekday - 1;
    final DateTime currentWeekMonday = now.subtract(Duration(days: daysSinceMonday));
    final DateTime startDate = currentWeekMonday.subtract(const Duration(days: (totalWeeks - 1) * 7));
    List<DateTime> dates = List.generate(totalDays, (i) => startDate.add(Duration(days: i)));

    return SizedBox(
      height: 140,
      child: GridView.builder(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 7,
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
          childAspectRatio: 1.0,
        ),
        itemCount: dates.length,
        itemBuilder: (context, index) {
          final date = dates[index];
          final dateStr = DateFormat('yyyy-MM-dd').format(date);
          final hasLogin = _streakDates.contains(dateStr);

          final boxColor = hasLogin
              ? Theme.of(context).primaryColor
              : Theme.of(context).colorScheme.onSurface.withOpacity(0.05);

          return Tooltip(
            message: dateStr,
            child: Container(
              decoration: BoxDecoration(
                color: boxColor,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          );
        },
      ),
    );
  }
}


// ======================= TAB 1: TECH TIMER =======================
class TimerTab extends StatefulWidget {
  const TimerTab({super.key});
  @override
  State<TimerTab> createState() => _TimerTabState();
}

class _TimerTabState extends State<TimerTab> with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  bool _running = false;
  int _seconds = 0;
  Timer? _timer;
  late AnimationController _pulseController;
  final AudioPlayer _audioPlayer = AudioPlayer();
  String _selectedNoise = "NONE";
  final Map<String, String> _noiseFiles = { "NONE": "", "WHITE": "white.mp3", "PINK": "pink.mp3", "BROWN": "brown.mp3" };

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(vsync: this, duration: const Duration(seconds: 1), lowerBound: 0.9, upperBound: 1.1);

    _audioPlayer.setAudioContext(AudioContext(
      android: AudioContextAndroid(
        isSpeakerphoneOn: true,
        stayAwake: true,
        contentType: AndroidContentType.music,
        usageType: AndroidUsageType.media,
        audioFocus: AndroidAudioFocus.gain,
      ),
      iOS: AudioContextIOS(),
    ));
  }

  Future<void> _toggle() async {
    if (!_running) {
      setState(() => _running = true);
      _pulseController.repeat(reverse: true);
      _timer = Timer.periodic(const Duration(seconds: 1), (t) => setState(() => _seconds++));
      if (_selectedNoise != "NONE") {
        try {
          await _audioPlayer.setReleaseMode(ReleaseMode.loop);
          await _audioPlayer.setVolume(1.0);
          await _audioPlayer.play(AssetSource(_noiseFiles[_selectedNoise]!));
        } catch (e) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Audio Error: $e")));
        }
      }
    } else {
      setState(() => _running = false);
      _pulseController.stop();
      _pulseController.value = 1.0;
      _timer?.cancel();
      await _audioPlayer.stop();
      _saveSession();
    }
  }

  Future<void> _saveSession() async {
    double hours = _seconds / 3600;
    if (hours > 0) {
      await DatabaseHelper.instance.addStudySession(hours);
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Session Data Uplinked")));
      setState(() => _seconds = 0);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _timer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    int m = (_seconds % 3600) ~/ 60;
    int s = _seconds % 60;
    String timeStr = "${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          StaggeredList(
            index: 1,
            child: CyberCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedNoise,
                  dropdownColor: Theme.of(context).cardColor,
                  icon: Icon(Icons.headphones, color: Theme.of(context).primaryColor),
                  isExpanded: true,
                  items: _noiseFiles.keys.map((String key) {
                    return DropdownMenuItem<String>(
                      value: key,
                      child: Text(key == "NONE" ? "Silence" : "$key Noise", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                    );
                  }).toList(),
                  onChanged: _running ? null : (v) => setState(() => _selectedNoise = v!),
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),
          ScaleTransition(
            scale: _pulseController,
            child: Container(
              width: 280, height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _running
                      ? [Theme.of(context).colorScheme.secondary.withOpacity(0.8), Theme.of(context).primaryColor]
                      : [Theme.of(context).cardColor, Theme.of(context).cardColor],
                ),
                boxShadow: [
                  BoxShadow(
                      color: _running ? Theme.of(context).primaryColor.withOpacity(0.5) : Colors.black12,
                      blurRadius: 30,
                      spreadRadius: 5
                  )
                ],
                border: Border.all(color: Theme.of(context).primaryColor.withOpacity(0.5), width: 2),
              ),
              child: Center(
                child: Text(timeStr, style: TextStyle(fontSize: 70, fontWeight: FontWeight.w100, color: _running ? Colors.white : Theme.of(context).colorScheme.onSurface)),
              ),
            ),
          ),
          const SizedBox(height: 60),
          StaggeredList(
            index: 2,
            child: BouncingButton(
              color: _running ? Theme.of(context).colorScheme.error : Theme.of(context).primaryColor,
              onPressed: _toggle,
              child: Text(_running ? "TERMINATE" : "INITIATE", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2, color: Colors.white)),
            ),
          )
        ],
      ),
    );
  }
}

// ======================= TAB 2: CYBER TO-DO =======================
class CyberToDoTab extends StatefulWidget {
  const CyberToDoTab({super.key});
  @override
  State<CyberToDoTab> createState() => _CyberToDoTabState();
}

class _CyberToDoTabState extends State<CyberToDoTab> {
  List<Map<String, dynamic>> _todos = [];
  final _taskCtrl = TextEditingController();
  int _selectedPriority = 1;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    final tasks = await DatabaseHelper.instance.getTodos();
    if (!mounted) return;
    setState(() => _todos = tasks);
  }

  Future<void> _addTask() async {
    if (_taskCtrl.text.isEmpty) return;
    await DatabaseHelper.instance.addTodo(_taskCtrl.text, _selectedPriority);
    _taskCtrl.clear();
    Navigator.pop(context);
    _loadTasks();
  }

  Future<void> _addToCalendar(String title) async {
    final Uri calendarUrl = Uri.parse("https://calendar.google.com/calendar/render?action=TEMPLATE&text=$title");
    try { await launchUrl(calendarUrl, mode: LaunchMode.externalApplication); } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Could not open Calendar app")));
    }
  }

  void _showAddDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: Text("NEW OBJECTIVE", style: TextStyle(color: Theme.of(context).primaryColor, letterSpacing: 2, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CyberTextField(controller: _taskCtrl, hint: "Task Name"),
            const SizedBox(height: 20),
            StatefulBuilder(builder: (ctx, setDialogState) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _pBtn(1, "LOW", Colors.blue, setDialogState),
                  _pBtn(2, "MED", Colors.orange, setDialogState),
                  _pBtn(3, "HIGH", Colors.red, setDialogState),
                ],
              );
            }),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
          ElevatedButton(onPressed: _addTask, child: const Text("EXECUTE")),
        ],
      ),
    );
  }

  Widget _pBtn(int level, String label, Color color, StateSetter setDialogState) {
    bool isSelected = _selectedPriority == level;
    return GestureDetector(
      onTap: () => setDialogState(() => _selectedPriority = level),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: isSelected ? color.withOpacity(0.2) : null, border: Border.all(color: isSelected ? color : Colors.grey), borderRadius: BorderRadius.circular(8)),
        child: Text(label, style: TextStyle(color: isSelected ? color : Colors.grey, fontWeight: FontWeight.bold)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: _todos.isEmpty
            ? Center(child: Text("NO ACTIVE TASKS", style: TextStyle(color: Theme.of(context).disabledColor, letterSpacing: 2)))
            : ListView.builder(
          itemCount: _todos.length,
          itemBuilder: (ctx, i) {
            final item = _todos[i];
            final pColor = item['priority'] == 3 ? Colors.red : (item['priority'] == 2 ? Colors.orange : Colors.blue);
            return StaggeredList(
              index: i,
              child: Dismissible(
                key: Key(item['id'].toString()),
                onDismissed: (_) async { await DatabaseHelper.instance.deleteTodo(item['id']); _loadTasks(); },
                background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), color: Colors.red, child: const Icon(Icons.delete, color: Colors.white)),
                child: CyberCard(
                  padding: const EdgeInsets.all(0),
                  child: ListTile(
                    leading: Checkbox(value: item['is_done'] == 1, activeColor: pColor, onChanged: (_) async { await DatabaseHelper.instance.toggleTodo(item['id'], item['is_done']); _loadTasks(); }),
                    title: Text(item['title'], style: TextStyle(decoration: item['is_done'] == 1 ? TextDecoration.lineThrough : null, color: item['is_done'] == 1 ? Colors.grey : Theme.of(context).colorScheme.onSurface)),
                    trailing: IconButton(icon: Icon(Icons.calendar_today, size: 20, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)), onPressed: () => _addToCalendar(item['title'])),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(onPressed: _showAddDialog, backgroundColor: Theme.of(context).primaryColor, child: const Icon(Icons.add, color: Colors.white)),
    );
  }
}

// ======================= TAB 3: AI MENTOR =======================
class AIChatTab extends StatefulWidget {
  const AIChatTab({super.key});
  @override
  State<AIChatTab> createState() => _AIChatTabState();
}

class _AIChatTabState extends State<AIChatTab> {
  final _chatCtrl = TextEditingController();
  final List<Map<String, String>> _messages = [{"role": "bot", "text": "Greetings. I am your AI Mentor."}];
  bool _isTyping = false;

  Future<void> _sendMessage() async {
    if (_chatCtrl.text.isEmpty) return;
    final txt = _chatCtrl.text;
    setState(() { _messages.add({"role": "user", "text": txt}); _isTyping = true; _chatCtrl.clear(); });
    FocusScope.of(context).unfocus();

    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey);
      final res = await model.generateContent([Content.text("You are a helpful AI tutor. User: $txt. IMPORTANT: If using math, use Unicode symbols (like √, π, ∑, ∫, ², ₁/₂) and plain text. Do NOT use LaTeX code. Use Markdown for bold/lists.")]);
      if (mounted) setState(() { _messages.add({"role": "bot", "text": res.text ?? "Error."}); _isTyping = false; });
    } catch (e) { if (mounted) setState(() { _isTyping = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: _messages.length,
            itemBuilder: (ctx, i) {
              final isUser = _messages[i]['role'] == 'user';
              return StaggeredList(
                index: i,
                child: Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: CyberCard(
                    color: isUser ? Theme.of(context).primaryColor.withOpacity(0.2) : Theme.of(context).cardColor,
                    child: MarkdownBody(data: _messages[i]['text']!, styleSheet: MarkdownStyleSheet(p: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
                  ),
                ),
              );
            },
          ),
        ),
        if (_isTyping) Padding(padding: const EdgeInsets.all(8.0), child: Text("Thinking...", style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)))),
        Padding(
          padding: const EdgeInsets.all(10),
          child: CyberCard(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Expanded(child: TextField(controller: _chatCtrl, style: TextStyle(color: Theme.of(context).colorScheme.onSurface), decoration: const InputDecoration(hintText: "Ask a question...", border: InputBorder.none))),
                IconButton(icon: Icon(Icons.send, color: Theme.of(context).primaryColor), onPressed: _sendMessage)
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ======================= TAB 4: QUIZ (ENHANCED) =======================
class QuizQuestion {
  final String question;
  final List<String> options;
  QuizQuestion(this.question, this.options);
}

class AIQuizTab extends StatefulWidget {
  const AIQuizTab({super.key});
  @override
  State<AIQuizTab> createState() => _AIQuizTabState();
}
class _AIQuizTabState extends State<AIQuizTab> {
  final _topicCtrl = TextEditingController();
  final _examCtrl = TextEditingController();
  List<QuizQuestion> _quizData = [];
  bool _loading = false;
  String _difficulty = "Medium";
  double _questionCount = 5;

  Future<void> _gen() async {
    if (_topicCtrl.text.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please enter a topic"))); return; }
    setState(() { _loading = true; _quizData = []; });
    FocusScope.of(context).unfocus();

    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey, generationConfig: GenerationConfig(responseMimeType: 'application/json'));

      String prompt = "Create a $_difficulty difficulty quiz with ${_questionCount.toInt()} questions about '${_topicCtrl.text}'.";
      if (_examCtrl.text.isNotEmpty) {
        prompt += " Focus on material relevant to the '${_examCtrl.text}' exam.";
      }
      prompt += " RETURN ONLY RAW JSON representing a list of objects. Each object must have a 'question' field (string) and an 'options' field (array of 4 strings). Check output is valid JSON.";

      final res = await model.generateContent([Content.text(prompt)]);
      final String jsonText = res.text ?? "[]";

      final List<dynamic> parsedList = jsonDecode(jsonText);
      List<QuizQuestion> questions = parsedList.map((q) {
        return QuizQuestion(
          q['question'].toString(),
          (q['options'] as List<dynamic>).map((e) => e.toString()).toList(),
        );
      }).toList();

      if(!mounted) return;
      setState(() { _loading = false; _quizData = questions; });
    } catch(e) {
      if(mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error generating quiz: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CyberCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("QUIZ PARAMETERS", style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                const SizedBox(height: 15),
                CyberTextField(controller: _topicCtrl, hint: "General Topic (e.g., Biology)", icon: Icons.topic_outlined),
                const SizedBox(height: 10),
                CyberTextField(controller: _examCtrl, hint: "Specific Exam (Optional, e.g., SAT)", icon: Icons.assignment_outlined),
                const SizedBox(height: 15),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Difficulty:", style: TextStyle(color: textColor)),
                    DropdownButton<String>(
                      value: _difficulty,
                      dropdownColor: Theme.of(context).cardColor,
                      style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                      underline: Container(height: 2, color: Theme.of(context).primaryColor),
                      items: ["Easy", "Medium", "Hard"].map((String value) {
                        return DropdownMenuItem<String>(value: value, child: Text(value));
                      }).toList(),
                      onChanged: (v) => setState(() => _difficulty = v!),
                    )
                  ],
                ),
                const SizedBox(height: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Questions: ${_questionCount.toInt()}", style: TextStyle(color: textColor)),
                    Slider(
                      value: _questionCount,
                      min: 3, max: 10, divisions: 7,
                      activeColor: Theme.of(context).primaryColor,
                      label: _questionCount.toInt().toString(),
                      onChanged: (v) => setState(() => _questionCount = v),
                    ),
                  ],
                )
              ],
            ),
          ),
          const SizedBox(height: 20),
          StaggeredList(index: 2, child: BouncingButton(onPressed: _loading ? (){} : _gen, child: Text(_loading ? "PROCESSING..." : "INITIALIZE QUIZ GENERATION", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1)))),
          const SizedBox(height: 25),

          if (_quizData.isNotEmpty) Text("GENERATED QUIZ DATA", style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          if (_quizData.isNotEmpty) const SizedBox(height: 10),
          ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _quizData.length,
              itemBuilder: (c, i) {
                final q = _quizData[i];
                return StaggeredList(
                  index: i + 3,
                  child: CyberCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Q${i+1}: ${q.question}", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
                        const SizedBox(height: 10),
                        ...q.options.map((opt) => Padding(
                          padding: const EdgeInsets.only(bottom: 4.0),
                          child: Row(children: [Icon(Icons.radio_button_unchecked, size: 16, color: Theme.of(context).primaryColor), const SizedBox(width: 8), Expanded(child: Text(opt, style: TextStyle(color: textColor.withOpacity(0.8))))]),
                        )).toList()
                      ],
                    ),
                  ),
                );
              }
          )
        ],
      ),
    );
  }
}

// ======================= TAB 5: NOTES =======================
class AINotesTab extends StatefulWidget {
  const AINotesTab({super.key});
  @override
  State<AINotesTab> createState() => _AINotesTabState();
}
class _AINotesTabState extends State<AINotesTab> {
  final _topicCtrl = TextEditingController();
  bool _isGenerating = false;
  String _notes = "";

  Future<void> _gen() async {
    if (_topicCtrl.text.isEmpty) return;
    setState(() { _isGenerating = true; _notes = ""; });
    FocusScope.of(context).unfocus();
    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey);
      final res = await model.generateContent([Content.text("Write detailed study notes on: ${_topicCtrl.text}. Use Markdown nicely with headings, bullet points, and bold text.")]);
      if(!mounted) return;
      setState(() { _isGenerating = false; _notes = res.text ?? "Error"; });
    } catch(e) { if(mounted) setState(() => _isGenerating = false); }
  }

  Future<void> _pdf() async {
    if (_notes.isEmpty) return;
    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(build: (c) => [pw.Header(level: 0, child: pw.Text("Notes: ${_topicCtrl.text}")), pw.Paragraph(text: _notes)]));
    await Printing.layoutPdf(onLayout: (f) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          CyberCard(
            padding: const EdgeInsets.all(10),
            child: Row(children: [Expanded(child: CyberTextField(controller: _topicCtrl, hint: "Enter Topic for Notes")), const SizedBox(width: 10), IconButton(icon: Icon(Icons.send, color: Theme.of(context).primaryColor), onPressed: _gen)]),
          ),
          const SizedBox(height: 20),
          Expanded(child: CyberCard(child: _isGenerating ? const Center(child: CircularProgressIndicator()) : SingleChildScrollView(child: MarkdownBody(data: _notes.isEmpty ? "Generated notes will appear here..." : _notes, styleSheet: MarkdownStyleSheet(p: TextStyle(color: Theme.of(context).colorScheme.onSurface), h1: TextStyle(color: Theme.of(context).primaryColor), listBullet: TextStyle(color: Theme.of(context).colorScheme.secondary)))))),
          if (_notes.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 20), child: BouncingButton(onPressed: _pdf, color: Colors.green, child: const Text("EXPORT PDF", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1))))
        ],
      ),
    );
  }
}

// ======================= TAB 6: ZEN =======================
class ZenTab extends StatefulWidget {
  const ZenTab({super.key});
  @override
  State<ZenTab> createState() => _ZenTabState();
}
class _ZenTabState extends State<ZenTab> with SingleTickerProviderStateMixin {
  String _mode = "MENU";
  late AnimationController _ctrl;
  int _counter = 0;
  String _instruction = "";
  Timer? _zenTimer;

  @override void initState() { super.initState(); _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 4)); }
  @override void dispose() { _ctrl.dispose(); _zenTimer?.cancel(); super.dispose(); }

  void _run4462() async {
    if (!mounted || _mode != "4462") return;
    setState(() => _instruction = "INHALE (4s)"); _ctrl.duration = const Duration(seconds: 4); _ctrl.forward(from: 0); await Future.delayed(const Duration(seconds: 4));
    if (!mounted || _mode != "4462") return; setState(() => _instruction = "HOLD (4s)"); await Future.delayed(const Duration(seconds: 4));
    if (!mounted || _mode != "4462") return; setState(() => _instruction = "EXHALE (6s)"); _ctrl.duration = const Duration(seconds: 6); _ctrl.reverse(from: 1); await Future.delayed(const Duration(seconds: 6));
    if (!mounted || _mode != "4462") return; setState(() => _instruction = "HOLD (2s)"); await Future.delayed(const Duration(seconds: 2));
    _run4462();
  }

  void _startTimer(String mode, int minutes) {
    setState(() { _mode = mode; _counter = minutes * 60; _instruction = mode == "PRANA" ? "PRANAYAM FOCUS" : "STRETCH & RELAX"; });
    _zenTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() { if (_counter > 0) _counter--; else _stop(); });
    });
  }

  void _stop() { _zenTimer?.cancel(); _ctrl.stop(); setState(() => _mode = "MENU"); }

  @override
  Widget build(BuildContext context) {
    if (_mode == "MENU") {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("BIO-HACKING MODULES", style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 20),
            _zenBtn("4-4-6-2 Breathing", "Stress Reduction", Icons.air, () { setState(() => _mode = "4462"); _run4462(); }, 0),
            _zenBtn("10 Min Pranayam", "Energy Focus", Icons.waves, () => _startTimer("PRANA", 10), 1),
            _zenBtn("10 Min Stretching", "Physical Release", Icons.accessibility_new, () => _startTimer("WARMUP", 10), 2),
          ],
        ),
      );
    }
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(_instruction, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)),
      const SizedBox(height: 40),
      if (_mode == "4462") AnimatedBuilder(animation: _ctrl, builder: (c, _) => Container(width: 150 + (_ctrl.value * 100), height: 150 + (_ctrl.value * 100), decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Theme.of(context).colorScheme.secondary.withOpacity(0.5), Colors.transparent])))),
      if (_mode != "4462") Text("${(_counter ~/ 60).toString().padLeft(2, '0')}:${(_counter % 60).toString().padLeft(2, '0')}", style: TextStyle(fontSize: 60, color: Theme.of(context).colorScheme.onSurface)),
      const SizedBox(height: 50),
      BouncingButton(onPressed: _stop, color: Colors.red, child: const Text("STOP SESSION", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))
    ]));
  }

  Widget _zenBtn(String txt, String sub, IconData icon, VoidCallback tap, int idx) => Padding(padding: const EdgeInsets.only(bottom: 15), child: StaggeredList(index: idx, child: CyberCard(onTap: tap, child: Row(children: [Icon(icon, color: Theme.of(context).colorScheme.secondary, size: 30), const SizedBox(width: 20), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(txt, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Theme.of(context).colorScheme.onSurface)), Text(sub, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), fontSize: 12))])]))));
}