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

final ValueNotifier<ThemeMode> _themeNotifier = ValueNotifier(ThemeMode.dark);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.database;
  await DatabaseHelper.instance.markTodayLogin();
  runApp(const StudyZenApp());
}

// ======================= THEME ENGINE =======================
class AppTheme {
  static const Color darkBg = Color(0xFF050505);
  static const Color darkSurface = Color(0xFF121212);
  static const Color darkCard = Color(0xFF1E1E1E);
  static const Color primary = Color(0xFF8B5CF6);
  static const Color secondary = Color(0xFF38BDF8);
  static const Color text = Color(0xFFF1F5F9);

  static const Color lightBg = Color(0xFFF0F2F5);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightPrimary = Color(0xFF4F46E5);
  static const Color lightSecondary = Color(0xFFEC4899);
  static const Color lightText = Color(0xFF1E293B);

  static ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: darkBg,
    primaryColor: primary,
    cardColor: darkCard,
    canvasColor: darkBg,
    colorScheme: const ColorScheme.dark(primary: primary, secondary: secondary, surface: darkSurface, onSurface: text, error: Color(0xFFFF4D4D)),
    appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, iconTheme: IconThemeData(color: text), titleTextStyle: TextStyle(color: text, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1)),
    useMaterial3: true, fontFamily: 'Roboto',
  );

  static ThemeData get lightTheme => ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: lightBg,
    primaryColor: lightPrimary,
    cardColor: lightSurface,
    canvasColor: lightSurface,
    colorScheme: const ColorScheme.light(primary: lightPrimary, secondary: lightSecondary, surface: lightSurface, onSurface: lightText, error: Color(0xFFEF4444)),
    appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, iconTheme: IconThemeData(color: lightText), titleTextStyle: TextStyle(color: lightText, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1)),
    useMaterial3: true, fontFamily: 'Roboto',
  );
}

// ======================= UTILS =======================
String cleanJson(String text) {
  // Removes markdown code block syntax to get raw JSON
  return text.replaceAll('```json', '').replaceAll('```', '').trim();
}

// ======================= CUSTOM WIDGETS =======================

class StudyZenLogo extends StatelessWidget {
  final double size;
  const StudyZenLogo({super.key, this.size = 100});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size, height: size,
      child: Stack(alignment: Alignment.center, children: [
        Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: AppTheme.primary.withOpacity(0.5), blurRadius: size/2, spreadRadius: 1)])),
        Icon(Icons.spa_rounded, size: size * 0.8, color: Colors.white),
        Icon(Icons.code, size: size * 0.4, color: AppTheme.primary.withOpacity(0.8)),
      ]),
    );
  }
}

class CyberCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final Color? color;
  final VoidCallback? onTap;
  final bool hasGlow;
  final BoxBorder? border;

  const CyberCard({super.key, required this.child, this.padding, this.color, this.onTap, this.hasGlow = false, this.border});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 15),
        padding: padding ?? const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color ?? Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          border: border ?? (isDark ? Border.all(color: Colors.white.withOpacity(0.08)) : null),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 15, offset: const Offset(0, 8)),
            if (hasGlow && isDark) BoxShadow(color: Theme.of(context).primaryColor.withOpacity(0.15), blurRadius: 25, spreadRadius: -5, offset: const Offset(0, 15)),
          ],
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
        hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4)),
        filled: true,
        fillColor: isDark ? const Color(0xFF27272A) : Colors.grey.withOpacity(0.1),
        contentPadding: const EdgeInsets.all(18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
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
      duration: Duration(milliseconds: 400 + (index * 100)),
      curve: Curves.easeOutBack,
      builder: (context, double val, _) => Transform.translate(offset: Offset(0, 30 * (1 - val)), child: Opacity(opacity: val.clamp(0.0, 1.0), child: child)),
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
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 100), lowerBound: 0.0, upperBound: 0.05);
  }
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) { _controller.reverse(); widget.onPressed(); },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(animation: _controller, builder: (c, _) => Transform.scale(scale: 1 - _controller.value, child: Container(
        decoration: BoxDecoration(color: widget.color ?? Theme.of(context).primaryColor, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: (widget.color ?? Theme.of(context).primaryColor).withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 5))]),
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
        child: Center(child: widget.child),
      ))),
    );
  }
}

// ======================= DATABASE =======================
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('study_zen_v9.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);
    return await openDatabase(path, version: 3, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('CREATE TABLE study_sessions (id INTEGER PRIMARY KEY AUTOINCREMENT, day TEXT, hours REAL, date_full TEXT)');
    await db.execute('CREATE TABLE todos (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, priority INTEGER, is_done INTEGER)');
    await db.execute('CREATE TABLE streak_log (date TEXT PRIMARY KEY)');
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

// ======================= APP START =======================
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
  @override void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));
    _controller.forward().then((_) async { await Future.delayed(const Duration(seconds: 1)); _checkLogin(); });
  }
  Future<void> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => (prefs.getBool('isLoggedIn') ?? false) ? const MainNavScreen() : const AuthScreen()));
  }
  @override void dispose() { _controller.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: Theme.of(context).scaffoldBackgroundColor, body: Center(child: FadeTransition(opacity: _fadeAnimation, child: Column(mainAxisSize: MainAxisSize.min, children: [const StudyZenLogo(size: 150), const SizedBox(height: 30), Text("STUDY ZEN", style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, letterSpacing: 5, color: Theme.of(context).colorScheme.onSurface))]))));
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
  @override Widget build(BuildContext context) => Scaffold(body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(30), child: Column(children: [const StudyZenLogo(size: 120), const SizedBox(height: 40), CyberCard(hasGlow: true, child: Form(key: _formKey, child: Column(children: [Text("ACCESS PORTAL", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 2, color: Theme.of(context).colorScheme.onSurface)), const SizedBox(height: 30), CyberTextField(controller: _emailCtrl, hint: "Identity (Email)", icon: Icons.email_outlined), const SizedBox(height: 20), CyberTextField(controller: _passCtrl, hint: "Passcode", icon: Icons.key_outlined), const SizedBox(height: 30), BouncingButton(onPressed: _login, child: const Text("AUTHENTICATE", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1, color: Colors.white))) ]))) ]))));
}

// ======================= DRAWER =======================
class AboutDrawer extends StatelessWidget {
  const AboutDrawer({super.key});
  @override Widget build(BuildContext context) {
    return Drawer(backgroundColor: const Color(0xFF000000), child: SafeArea(child: Column(children: [
      Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(20.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 10), const Text("Settings", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)), const SizedBox(height: 30),
        _sectionHeader("ACCOUNT"), _settingsCard([_settingsTile(Icons.person_outline, "User ID", "demo-user-001"), _divider(), _settingsTile(Icons.logout, "Sign Out", null, onTap: () => _logout(context))]),
        _sectionHeader("DATA"), _settingsCard([_settingsTile(Icons.cloud_off, "Offline Mode", "Enabled")]),
        _sectionHeader("ABOUT"), _settingsCard([_settingsTile(Icons.info_outline, "Version", "1.0.0"), _divider(), _settingsTile(Icons.shield_outlined, "Privacy Policy", null), _divider(), _settingsTile(Icons.help_outline, "Support", null)]),
      ]))),
      Padding(padding: const EdgeInsets.only(left: 20, right: 20, bottom: 20), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text("Dark Mode", style: TextStyle(color: Colors.grey)), Switch(value: _themeNotifier.value == ThemeMode.dark, activeColor: AppTheme.darkTheme.primaryColor, onChanged: (val) => _themeNotifier.value = val ? ThemeMode.dark : ThemeMode.light)])),
      Padding(padding: const EdgeInsets.all(20.0), child: Container(width: double.infinity, height: 55, decoration: BoxDecoration(color: AppTheme.darkTheme.primaryColor, borderRadius: BorderRadius.circular(15)), child: TextButton.icon(onPressed: () => _logout(context), icon: const Icon(Icons.logout, color: Colors.white), label: const Text("Sign Out", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))))),
    ])));
  }
  Future<void> _logout(BuildContext context) async { final prefs = await SharedPreferences.getInstance(); await prefs.setBool('isLoggedIn', false); if (!context.mounted) return; Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AuthScreen())); }
  Widget _sectionHeader(String title) => Padding(padding: const EdgeInsets.only(bottom: 10, top: 20, left: 5), child: Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)));
  Widget _settingsCard(List<Widget> children) => Container(decoration: BoxDecoration(color: const Color(0xFF151517), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.05))), child: Column(children: children));
  Widget _settingsTile(IconData icon, String title, String? subtitle, {VoidCallback? onTap}) => ListTile(leading: Icon(icon, color: AppTheme.darkTheme.primaryColor), title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)), subtitle: subtitle != null ? Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 12)) : null, trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey), onTap: onTap);
  Widget _divider() => Divider(height: 1, color: Colors.grey.withOpacity(0.1));
}

// ======================= MAIN NAV =======================
class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});
  @override State<MainNavScreen> createState() => _MainNavScreenState();
}
class _MainNavScreenState extends State<MainNavScreen> {
  int _idx = 0;
  final PageController _pageController = PageController();
  void _switchTab(int index) { setState(() => _idx = index); _pageController.jumpToPage(index); }
  @override Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AboutDrawer(),
      appBar: AppBar(title: Text(_getPageName(_idx)), centerTitle: true, leading: _idx == 0 ? Builder(builder: (context) => IconButton(icon: const Icon(Icons.menu), onPressed: () => Scaffold.of(context).openDrawer())) : IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => _switchTab(0))),
      body: PageView(controller: _pageController, physics: const NeverScrollableScrollPhysics(), children: [
        HomeTab(onNavigateBtnClicked: _switchTab), const TimerTab(), const CyberToDoTab(), const AIChatTab(), const AIQuizTab(), const FlashcardTab(), const AINotesTab(), const ZenTab()
      ]),
    );
  }
  String _getPageName(int idx) { switch(idx) { case 0: return "Dashboard"; case 1: return "Focus Timer"; case 2: return "Tasks"; case 3: return "AI Tutor"; case 4: return "Quiz"; case 5: return "Flashcards"; case 6: return "Notes"; case 7: return "Zen"; default: return "StudyZen"; } }
}

// ======================= TAB 0: HOME TAB =======================
class HomeTab extends StatefulWidget {
  final Function(int) onNavigateBtnClicked;
  const HomeTab({super.key, required this.onNavigateBtnClicked});
  @override State<HomeTab> createState() => _HomeTabState();
}
class _HomeTabState extends State<HomeTab> {
  String _greeting = ""; String _quote = ""; Set<String> _streakDates = {}; List<Map<String, dynamic>> _data = []; double _perf = 0.0; bool _loading = true;
  final List<String> _quotes = ["Focus is key.", "Small progress is progress.", "Discipline is freedom.", "Deep work yields deep life.", "Create the future."];
  @override void initState() { super.initState(); _setGreeting(); _loadData(); }
  void _setGreeting() { final h = DateTime.now().hour; _greeting = h < 12 ? "Good Morning" : (h < 17 ? "Good Afternoon" : "Good Evening"); _quote = _quotes[Random().nextInt(_quotes.length)]; }
  Future<void> _loadData() async { final dates = await DatabaseHelper.instance.getStreakDates(); final d = await DatabaseHelper.instance.getWeeklyData(); final p = await DatabaseHelper.instance.getPerformanceDiff(); if (mounted) setState(() { _streakDates = dates; _data = d.reversed.toList(); _perf = p; _loading = false; }); }

  @override Widget build(BuildContext context) {
    return SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      StaggeredList(index: 0, child: CyberCard(hasGlow: true, child: Row(children: [const StudyZenLogo(size: 60), const SizedBox(width: 20), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("$_greeting, Operator.", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)), const SizedBox(height: 5), Text("“$_quote”", style: TextStyle(color: Theme.of(context).primaryColor, fontStyle: FontStyle.italic, fontSize: 13))]))]))),
      const SizedBox(height: 20),
      StaggeredList(index: 1, child: Card(color: const Color(0xFF6D28D9), elevation: 5, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), child: InkWell(borderRadius: BorderRadius.circular(20), onTap: () => widget.onNavigateBtnClicked(3), child: Padding(padding: const EdgeInsets.all(20.0), child: Row(children: [const Icon(Icons.auto_awesome, color: Colors.white, size: 36), const SizedBox(width: 15), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [Text("AI Tutor", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)), Text("Get instant help with any topic.", style: TextStyle(color: Colors.white70, fontSize: 12))])), const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16)]))))),
      const SizedBox(height: 25), Text("QUICK ACCESS", style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold, letterSpacing: 1.2)), const SizedBox(height: 15),
      StaggeredList(index: 2, child: GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, crossAxisSpacing: 15, mainAxisSpacing: 15, childAspectRatio: 2.0, children: [
        _navBtn(Icons.timer, "Focus", Colors.blue, 1), _navBtn(Icons.check_circle, "Tasks", Colors.orange, 2), _navBtn(Icons.psychology, "Quiz", Colors.purple, 4),
        _navBtn(Icons.view_carousel, "Cards", Colors.pink, 5), _navBtn(Icons.picture_as_pdf, "Notes", Colors.red, 6), _navBtn(Icons.self_improvement, "Zen", Colors.teal, 7)
      ])),
      const SizedBox(height: 25), Text("ANALYTICS", style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold, letterSpacing: 1.2)), const SizedBox(height: 15),
      StaggeredList(index: 3, child: CyberCard(hasGlow: true, child: Row(children: [Icon(_perf >= 0 ? Icons.trending_up : Icons.trending_down, color: _perf >= 0 ? Colors.green : Colors.red, size: 40), const SizedBox(width: 20), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("Daily Delta", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6))), Text("${_perf >= 0 ? '+' : ''}${_perf.toStringAsFixed(1)} hrs vs yesterday", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))])]))),
      const SizedBox(height: 15),
      StaggeredList(index: 4, child: CyberCard(hasGlow: true, padding: const EdgeInsets.all(15), child: SizedBox(height: 200, child: _data.isEmpty ? const Center(child: Text("No Study Logs Yet")) : BarChart(BarChartData(gridData: const FlGridData(show: false), borderData: FlBorderData(show: false), titlesData: FlTitlesData(rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)), topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)), leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)), bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, _) => v.toInt() < _data.length ? Padding(padding: const EdgeInsets.only(top: 8.0), child: Text(_data[v.toInt()]['day'], style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)))) : const Text('')))), barGroups: _data.asMap().entries.map((e) => BarChartGroupData(x: e.key, barRods: [BarChartRodData(toY: (e.value['hours'] as num).toDouble(), color: Theme.of(context).colorScheme.secondary, width: 16, borderRadius: BorderRadius.circular(6))])).toList()))))),
      const SizedBox(height: 25), Text("LOGIN STREAK", style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold, letterSpacing: 1.2)), const SizedBox(height: 15),
      StaggeredList(index: 5, child: CyberCard(hasGlow: true, padding: const EdgeInsets.all(15), child: _loading ? const Center(child: CircularProgressIndicator()) : _buildHeatmap())), const SizedBox(height: 20),
    ]));
  }
  Widget _navBtn(IconData icon, String label, Color color, int idx) => BouncingButton(color: Theme.of(context).cardColor, onPressed: () => widget.onNavigateBtnClicked(idx), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, size: 24, color: color), const SizedBox(width: 10), Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface))]));
  Widget _buildHeatmap() {
    final now = DateTime.now(); final int daysSinceMonday = now.weekday - 1; final DateTime currentWeekMonday = now.subtract(Duration(days: daysSinceMonday)); final DateTime startDate = currentWeekMonday.subtract(const Duration(days: (14 - 1) * 7)); List<DateTime> dates = List.generate(14 * 7, (i) => startDate.add(Duration(days: i)));
    return SizedBox(height: 140, child: GridView.builder(scrollDirection: Axis.horizontal, physics: const NeverScrollableScrollPhysics(), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, crossAxisSpacing: 4, mainAxisSpacing: 4, childAspectRatio: 1.0), itemCount: dates.length, itemBuilder: (context, index) {
      final date = dates[index]; final dateStr = DateFormat('yyyy-MM-dd').format(date); final hasLogin = _streakDates.contains(dateStr);
      return Tooltip(message: dateStr, child: Container(decoration: BoxDecoration(color: hasLogin ? Theme.of(context).primaryColor : Theme.of(context).colorScheme.onSurface.withOpacity(0.05), borderRadius: BorderRadius.circular(3))));
    }));
  }
}

// TAB 1: TIMER
class TimerTab extends StatefulWidget { const TimerTab({super.key}); @override State<TimerTab> createState() => _TimerTabState(); }
class _TimerTabState extends State<TimerTab> with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  bool _running = false; int _seconds = 0; Timer? _timer; late AnimationController _pulseController; final AudioPlayer _audioPlayer = AudioPlayer(); String _selectedNoise = "NONE";
  final Map<String, String> _noiseFiles = { "NONE": "", "WHITE": "white.mp3", "PINK": "pink.mp3", "BROWN": "brown.mp3" };
  @override bool get wantKeepAlive => true;
  @override void initState() { super.initState(); _pulseController = AnimationController(vsync: this, duration: const Duration(seconds: 1), lowerBound: 0.9, upperBound: 1.1); _audioPlayer.setAudioContext(AudioContext(android: AudioContextAndroid(isSpeakerphoneOn: true, stayAwake: true, contentType: AndroidContentType.music, usageType: AndroidUsageType.media, audioFocus: AndroidAudioFocus.gain), iOS: AudioContextIOS())); }
  Future<void> _toggle() async { if (!_running) { setState(() => _running = true); _pulseController.repeat(reverse: true); _timer = Timer.periodic(const Duration(seconds: 1), (t) => setState(() => _seconds++)); if (_selectedNoise != "NONE") { try { await _audioPlayer.setReleaseMode(ReleaseMode.loop); await _audioPlayer.setVolume(1.0); await _audioPlayer.play(AssetSource(_noiseFiles[_selectedNoise]!)); } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Audio Error: $e"))); } } } else { setState(() => _running = false); _pulseController.stop(); _pulseController.value = 1.0; _timer?.cancel(); await _audioPlayer.stop(); _saveSession(); } }
  Future<void> _saveSession() async { double hours = _seconds / 3600; if (hours > 0) { await DatabaseHelper.instance.addStudySession(hours); if(!mounted) return; ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Session Data Uplinked"))); setState(() => _seconds = 0); } }
  @override void dispose() { _pulseController.dispose(); _timer?.cancel(); _audioPlayer.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) { super.build(context); int m = (_seconds % 3600) ~/ 60; int s = _seconds % 60; String timeStr = "${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
  return Padding(padding: const EdgeInsets.all(20.0), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [StaggeredList(index: 1, child: CyberCard(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5), child: DropdownButtonHideUnderline(child: DropdownButton<String>(value: _selectedNoise, dropdownColor: Theme.of(context).cardColor, icon: Icon(Icons.headphones, color: Theme.of(context).primaryColor), isExpanded: true, items: _noiseFiles.keys.map((String key) => DropdownMenuItem<String>(value: key, child: Text(key == "NONE" ? "Silence" : "$key Noise", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)))).toList(), onChanged: _running ? null : (v) => setState(() => _selectedNoise = v!))))), const SizedBox(height: 40), ScaleTransition(scale: _pulseController, child: Container(width: 280, height: 280, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: _running ? [Theme.of(context).colorScheme.secondary.withOpacity(0.8), Theme.of(context).primaryColor] : [Theme.of(context).cardColor, Theme.of(context).cardColor]), boxShadow: [BoxShadow(color: _running ? Theme.of(context).primaryColor.withOpacity(0.5) : Colors.black12, blurRadius: 30, spreadRadius: 5)], border: Border.all(color: Theme.of(context).primaryColor.withOpacity(0.5), width: 2)), child: Center(child: Text(timeStr, style: TextStyle(fontSize: 70, fontWeight: FontWeight.w100, color: _running ? Colors.white : Theme.of(context).colorScheme.onSurface))))), const SizedBox(height: 60), StaggeredList(index: 2, child: BouncingButton(color: _running ? Theme.of(context).colorScheme.error : Theme.of(context).primaryColor, onPressed: _toggle, child: Text(_running ? "TERMINATE" : "INITIATE", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2, color: Colors.white))))]));
  }
}

// TAB 2: TASKS
class CyberToDoTab extends StatefulWidget { const CyberToDoTab({super.key}); @override State<CyberToDoTab> createState() => _CyberToDoTabState(); }
class _CyberToDoTabState extends State<CyberToDoTab> {
  List<Map<String, dynamic>> _todos = []; final _taskCtrl = TextEditingController(); int _selectedPriority = 1;
  @override void initState() { super.initState(); _loadTasks(); }
  Future<void> _loadTasks() async { final tasks = await DatabaseHelper.instance.getTodos(); if (!mounted) return; setState(() => _todos = tasks); }
  Future<void> _addTask() async { if (_taskCtrl.text.isEmpty) return; await DatabaseHelper.instance.addTodo(_taskCtrl.text, _selectedPriority); _taskCtrl.clear(); Navigator.pop(context); _loadTasks(); }
  Future<void> _addToCalendar(String title) async { final Uri url = Uri.parse("https://calendar.google.com/calendar/render?action=TEMPLATE&text=$title"); try { await launchUrl(url, mode: LaunchMode.externalApplication); } catch (e) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Could not open Calendar"))); } }
  void _showAddDialog() { showDialog(context: context, builder: (ctx) => AlertDialog(backgroundColor: Theme.of(context).cardColor, title: Text("NEW OBJECTIVE", style: TextStyle(color: Theme.of(context).primaryColor, letterSpacing: 2, fontSize: 16)), content: Column(mainAxisSize: MainAxisSize.min, children: [CyberTextField(controller: _taskCtrl, hint: "Task Name"), const SizedBox(height: 20), StatefulBuilder(builder: (ctx, setDialogState) => Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [_pBtn(1, "LOW", Colors.blue, setDialogState), _pBtn(2, "MED", Colors.orange, setDialogState), _pBtn(3, "HIGH", Colors.red, setDialogState)]))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")), ElevatedButton(onPressed: _addTask, child: const Text("EXECUTE"))])); }
  Widget _pBtn(int level, String label, Color color, StateSetter setDialogState) { bool isSelected = _selectedPriority == level; return GestureDetector(onTap: () => setDialogState(() => _selectedPriority = level), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: isSelected ? color.withOpacity(0.2) : null, border: Border.all(color: isSelected ? color : Colors.grey), borderRadius: BorderRadius.circular(8)), child: Text(label, style: TextStyle(color: isSelected ? color : Colors.grey, fontWeight: FontWeight.bold)))); }
  @override Widget build(BuildContext context) => Scaffold(body: Padding(padding: const EdgeInsets.all(20), child: _todos.isEmpty ? Center(child: Text("NO ACTIVE TASKS", style: TextStyle(color: Theme.of(context).disabledColor, letterSpacing: 2))) : ListView.builder(itemCount: _todos.length, itemBuilder: (ctx, i) { final item = _todos[i]; final pColor = item['priority'] == 3 ? Colors.red : (item['priority'] == 2 ? Colors.orange : Colors.blue); return StaggeredList(index: i, child: Dismissible(key: Key(item['id'].toString()), onDismissed: (_) async { await DatabaseHelper.instance.deleteTodo(item['id']); _loadTasks(); }, background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), color: Colors.red, child: const Icon(Icons.delete, color: Colors.white)), child: CyberCard(padding: const EdgeInsets.all(0), border: Border(left: BorderSide(color: pColor, width: 4)), child: ListTile(leading: Checkbox(value: item['is_done'] == 1, activeColor: pColor, onChanged: (_) async { await DatabaseHelper.instance.toggleTodo(item['id'], item['is_done']); _loadTasks(); }), title: Text(item['title'], style: TextStyle(decoration: item['is_done'] == 1 ? TextDecoration.lineThrough : null, color: item['is_done'] == 1 ? Colors.grey : Theme.of(context).colorScheme.onSurface)), trailing: IconButton(icon: Icon(Icons.calendar_today, size: 20, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)), onPressed: () => _addToCalendar(item['title'])))))); })), floatingActionButton: FloatingActionButton(onPressed: _showAddDialog, backgroundColor: Theme.of(context).primaryColor, child: const Icon(Icons.add, color: Colors.white)));
}

// TAB 3: MENTOR
class AIChatTab extends StatefulWidget { const AIChatTab({super.key}); @override State<AIChatTab> createState() => _AIChatTabState(); }
class _AIChatTabState extends State<AIChatTab> {
  final _chatCtrl = TextEditingController(); final List<Map<String, String>> _messages = [{"role": "bot", "text": "Greetings. I am your AI Mentor."}]; bool _isTyping = false;
  Future<void> _sendMessage() async { if (_chatCtrl.text.isEmpty) return; final txt = _chatCtrl.text; setState(() { _messages.add({"role": "user", "text": txt}); _isTyping = true; _chatCtrl.clear(); }); FocusScope.of(context).unfocus(); try { final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey); final res = await model.generateContent([Content.text("You are a helpful AI tutor. User: $txt. IMPORTANT: If using math, use Unicode symbols (like √, π, ∑, ∫, ², ₁/₂) and plain text. Do NOT use LaTeX code. Use Markdown for bold/lists.")]); if (mounted) setState(() { _messages.add({"role": "bot", "text": res.text ?? "Error."}); _isTyping = false; }); } catch (e) { if (mounted) setState(() { _isTyping = false; }); } }
  @override Widget build(BuildContext context) => Column(children: [Expanded(child: ListView.builder(padding: const EdgeInsets.all(20), itemCount: _messages.length, itemBuilder: (ctx, i) { final isUser = _messages[i]['role'] == 'user'; return StaggeredList(index: i, child: Align(alignment: isUser ? Alignment.centerRight : Alignment.centerLeft, child: CyberCard(color: isUser ? Theme.of(context).primaryColor.withOpacity(0.2) : Theme.of(context).cardColor, child: MarkdownBody(data: _messages[i]['text']!, styleSheet: MarkdownStyleSheet(p: TextStyle(color: Theme.of(context).colorScheme.onSurface)))))); })), if (_isTyping) Padding(padding: const EdgeInsets.all(8.0), child: Text("Thinking...", style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)))), Padding(padding: const EdgeInsets.all(10), child: CyberCard(padding: const EdgeInsets.symmetric(horizontal: 10), child: Row(children: [Expanded(child: TextField(controller: _chatCtrl, style: TextStyle(color: Theme.of(context).colorScheme.onSurface), decoration: const InputDecoration(hintText: "Ask a question...", border: InputBorder.none))), IconButton(icon: Icon(Icons.send, color: Theme.of(context).primaryColor), onPressed: _sendMessage)])))]);
}

// TAB 4: QUIZ (ENHANCED AI ANALYSIS)
class QuizQuestion { final String question; final List<String> options; final int answerIndex; QuizQuestion(this.question, this.options, this.answerIndex); }
class AIQuizTab extends StatefulWidget { const AIQuizTab({super.key}); @override State<AIQuizTab> createState() => _AIQuizTabState(); }
class _AIQuizTabState extends State<AIQuizTab> {
  final _topicCtrl = TextEditingController(); final _examCtrl = TextEditingController(); List<QuizQuestion> _quizData = []; bool _loading = false; String _difficulty = "Medium"; double _questionCount = 5;
  int _currentQIndex = 0; int? _selectedOption; bool _isAnswered = false; int _score = 0;
  List<Map<String, String>> _quizHistory = [];
  bool _analyzing = false;

  Future<void> _gen() async { if (_topicCtrl.text.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please enter a topic"))); return; } setState(() { _loading = true; _quizData = []; _currentQIndex = 0; _score = 0; _selectedOption = null; _isAnswered = false; _quizHistory = []; }); FocusScope.of(context).unfocus(); try { final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey, generationConfig: GenerationConfig(responseMimeType: 'application/json')); String prompt = "Create a $_difficulty difficulty quiz with ${_questionCount.toInt()} questions about '${_topicCtrl.text}'."; if (_examCtrl.text.isNotEmpty) prompt += " Focus on '${_examCtrl.text}' exam."; prompt += " RETURN JSON list objects. Each object has 'question' (string), 'options' (array of 4 strings), and 'answerIndex' (0-3 int)."; final res = await model.generateContent([Content.text(prompt)]); final String jsonText = cleanJson(res.text ?? "[]"); final List<dynamic> parsedList = jsonDecode(jsonText); List<QuizQuestion> questions = parsedList.map((q) => QuizQuestion(q['question'].toString(), (q['options'] as List<dynamic>).map((e) => e.toString()).toList(), q['answerIndex'] as int)).toList(); if(!mounted) return; setState(() { _loading = false; _quizData = questions; }); } catch(e) { if(mounted) { setState(() => _loading = false); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"))); } } }

  void _checkAnswer(int index) {
    if (_isAnswered) return;

    final q = _quizData[_currentQIndex];
    _quizHistory.add({
      "question": q.question,
      "userAnswer": q.options[index],
      "correctAnswer": q.options[q.answerIndex],
      "isCorrect": (index == q.answerIndex).toString()
    });

    setState(() {
      _selectedOption = index;
      _isAnswered = true;
      if (index == q.answerIndex) _score++;
    });
  }

  void _nextQuestion() { if (_currentQIndex < _quizData.length - 1) { setState(() { _currentQIndex++; _selectedOption = null; _isAnswered = false; }); } else { _generateAIAnalysis(); } }

  // NEW: AI Analysis Function
  Future<void> _generateAIAnalysis() async {
    setState(() => _analyzing = true);
    String historyStr = _quizHistory.map((h) => "Q: ${h['question']} | User Answer: ${h['userAnswer']} | Correct: ${h['correctAnswer']} | Result: ${h['isCorrect']}").join("\n");
    String prompt = "Analyze this quiz performance on the topic '${_topicCtrl.text}'. Score: $_score/${_quizData.length}.\n\nDetails:\n$historyStr\n\nProvide a concise summary (under 100 words) highlighting strengths and specifically which sub-topics the student needs to review. Be encouraging.";

    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey);
      final res = await model.generateContent([Content.text(prompt)]);
      _showResults(res.text ?? "Great job!");
    } catch(e) {
      _showResults("Could not generate AI summary. Score: $_score");
    } finally {
      if(mounted) setState(() => _analyzing = false);
    }
  }

  void _showResults(String aiSummary) {
    showDialog(context: context, barrierDismissible: false, builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: Text("Quiz Analysis", style: TextStyle(color: Theme.of(context).primaryColor)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Score: $_score / ${_quizData.length}", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 15),
              Text("AI Feedback:", style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.secondary)),
              const SizedBox(height: 5),
              MarkdownBody(data: aiSummary, styleSheet: MarkdownStyleSheet(p: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () { Navigator.pop(ctx); setState(() { _quizData = []; }); }, child: const Text("Close"))]
    ));
  }

  @override Widget build(BuildContext context) {
    if (_analyzing) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const CircularProgressIndicator(), const SizedBox(height: 20), Text("AI is analyzing your performance...", style: TextStyle(color: Theme.of(context).colorScheme.onSurface))]));

    return SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (_quizData.isEmpty) ...[
        CyberCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("QUIZ PARAMETERS", style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold)), const SizedBox(height: 15), CyberTextField(controller: _topicCtrl, hint: "Topic", icon: Icons.topic_outlined), const SizedBox(height: 10), CyberTextField(controller: _examCtrl, hint: "Exam (Optional)", icon: Icons.assignment_outlined), const SizedBox(height: 15), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Difficulty:", style: TextStyle(color: Theme.of(context).colorScheme.onSurface)), DropdownButton<String>(value: _difficulty, dropdownColor: Theme.of(context).cardColor, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold), underline: Container(height: 2, color: Theme.of(context).primaryColor), items: ["Easy", "Medium", "Hard"].map((String value) => DropdownMenuItem<String>(value: value, child: Text(value))).toList(), onChanged: (v) => setState(() => _difficulty = v!))]), const SizedBox(height: 10), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("Questions: ${_questionCount.toInt()}", style: TextStyle(color: Theme.of(context).colorScheme.onSurface)), Slider(value: _questionCount, min: 3, max: 10, divisions: 7, activeColor: Theme.of(context).primaryColor, label: _questionCount.toInt().toString(), onChanged: (v) => setState(() => _questionCount = v))])])),
        const SizedBox(height: 20), StaggeredList(index: 2, child: BouncingButton(onPressed: _loading ? (){} : _gen, child: Text(_loading ? "PROCESSING..." : "START QUIZ", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
      ] else ...[
        LinearProgressIndicator(value: (_currentQIndex + 1) / _quizData.length, backgroundColor: Colors.grey, color: Theme.of(context).primaryColor),
        const SizedBox(height: 20),
        CyberCard(child: Column(children: [Text("Question ${_currentQIndex + 1}/${_quizData.length}", style: TextStyle(color: Theme.of(context).primaryColor)), const SizedBox(height: 10), Text(_quizData[_currentQIndex].question, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface), textAlign: TextAlign.center)])),
        const SizedBox(height: 20),
        ...List.generate(4, (index) {
          Color cardColor = Theme.of(context).cardColor;
          if (_isAnswered) {
            if (index == _quizData[_currentQIndex].answerIndex) cardColor = Colors.green.withOpacity(0.3);
            else if (index == _selectedOption) cardColor = Colors.red.withOpacity(0.3);
          }
          return Padding(padding: const EdgeInsets.only(bottom: 10), child: CyberCard(color: cardColor, onTap: () => _checkAnswer(index), child: Center(child: Text(_quizData[_currentQIndex].options[index], style: TextStyle(color: Theme.of(context).colorScheme.onSurface)))));
        }),
        if (_isAnswered) Padding(padding: const EdgeInsets.only(top: 20), child: BouncingButton(onPressed: _nextQuestion, child: Text(_currentQIndex < _quizData.length - 1 ? "NEXT QUESTION" : "FINISH", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))))
      ]
    ]));
  }
}

// TAB 5: FLASHCARDS
class Flashcard { final String term; final String definition; Flashcard(this.term, this.definition); }
class FlashcardTab extends StatefulWidget { const FlashcardTab({super.key}); @override State<FlashcardTab> createState() => _FlashcardTabState(); }
class _FlashcardTabState extends State<FlashcardTab> {
  final _topicCtrl = TextEditingController(); List<Flashcard> _cards = []; bool _loading = false;
  Future<void> _gen() async { if (_topicCtrl.text.isEmpty) return; setState(() { _loading = true; _cards = []; }); FocusScope.of(context).unfocus(); try { final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey, generationConfig: GenerationConfig(responseMimeType: 'application/json')); final res = await model.generateContent([Content.text("Create 10 flashcards on '${_topicCtrl.text}'. JSON format: [{'term': '', 'definition': ''}]. Term should be a conceptual question.")]); final List<dynamic> parsed = jsonDecode(cleanJson(res.text ?? "[]")); setState(() { _loading = false; _cards = parsed.map((c) => Flashcard(c['term'], c['definition'])).toList(); }); } catch(e) { if(mounted) setState(() => _loading = false); } }
  @override Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.all(20), child: Column(children: [
      CyberCard(padding: const EdgeInsets.all(10), child: Row(children: [Expanded(child: CyberTextField(controller: _topicCtrl, hint: "Flashcard Topic")), const SizedBox(width: 10), IconButton(icon: Icon(Icons.style, color: Theme.of(context).primaryColor), onPressed: _gen)])),
      const SizedBox(height: 20),
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : _cards.isEmpty ? Center(child: Text("No Cards", style: TextStyle(color: Theme.of(context).disabledColor))) : PageView.builder(itemCount: _cards.length, itemBuilder: (c, i) => _FlashcardItem(card: _cards[i])))
    ]));
  }
}
class _FlashcardItem extends StatefulWidget { final Flashcard card; const _FlashcardItem({required this.card}); @override State<_FlashcardItem> createState() => _FlashcardItemState(); }
class _FlashcardItemState extends State<_FlashcardItem> with SingleTickerProviderStateMixin {
  bool _showBack = false; late AnimationController _ctrl; late Animation<double> _anim;
  @override void initState() { super.initState(); _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400)); _anim = Tween<double>(begin: 0, end: 1).animate(_ctrl); }
  void _flip() { if (_showBack) { _ctrl.reverse(); } else { _ctrl.forward(); } setState(() => _showBack = !_showBack); }
  @override Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _flip,
      child: AnimatedBuilder(animation: _anim, builder: (context, child) {
        final angle = _anim.value * pi;
        final isBack = angle >= pi / 2;
        return Transform(
          transform: Matrix4.identity()..setEntry(3, 2, 0.001)..rotateY(angle),
          alignment: Alignment.center,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()..rotateY(isBack ? pi : 0),
            child: Container(
              margin: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: isBack ? Theme.of(context).primaryColor : Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 20, offset: const Offset(0, 10))],
                  border: Border.all(color: Colors.white10)
              ),
              child: Stack(children: [
                CustomPaint(painter: PatternPainter(color: Colors.white.withOpacity(0.05)), size: Size.infinite),
                Center(child: Padding(padding: const EdgeInsets.all(30.0), child: Text(isBack ? widget.card.definition : widget.card.term, textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isBack ? Colors.white : Theme.of(context).colorScheme.onSurface)))),
                Positioned(bottom: 20, right: 20, child: Icon(Icons.touch_app, color: Colors.white24))
              ]),
            ),
          ),
        );
      }),
    );
  }
}
class PatternPainter extends CustomPainter { final Color color; PatternPainter({required this.color}); @override void paint(Canvas canvas, Size size) { final paint = Paint()..color = color..strokeWidth = 2..style = PaintingStyle.stroke; canvas.drawCircle(Offset(size.width, 0), 100, paint); canvas.drawCircle(Offset(0, size.height), 80, paint); } @override bool shouldRepaint(covariant CustomPainter oldDelegate) => false; }

// TAB 6: NOTES
class AINotesTab extends StatefulWidget { const AINotesTab({super.key}); @override State<AINotesTab> createState() => _AINotesTabState(); }
class _AINotesTabState extends State<AINotesTab> {
  final _topicCtrl = TextEditingController(); bool _isGenerating = false; String _notes = "";
  Future<void> _gen() async { if (_topicCtrl.text.isEmpty) return; setState(() { _isGenerating = true; _notes = ""; }); FocusScope.of(context).unfocus(); try { final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey); final res = await model.generateContent([Content.text("Write detailed notes on: ${_topicCtrl.text}. Use Markdown.")]); if(!mounted) return; setState(() { _isGenerating = false; _notes = res.text ?? "Error"; }); } catch(e) { if(mounted) setState(() => _isGenerating = false); } }
  Future<void> _pdf() async { if (_notes.isEmpty) return; final pdf = pw.Document(); pdf.addPage(pw.MultiPage(build: (c) => [pw.Header(level: 0, child: pw.Text("Notes: ${_topicCtrl.text}")), pw.Paragraph(text: _notes)])); await Printing.layoutPdf(onLayout: (f) async => pdf.save()); }
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.all(20), child: Column(children: [CyberCard(padding: const EdgeInsets.all(10), child: Row(children: [Expanded(child: CyberTextField(controller: _topicCtrl, hint: "Enter Topic for Notes")), const SizedBox(width: 10), IconButton(icon: Icon(Icons.send, color: Theme.of(context).primaryColor), onPressed: _gen)])), const SizedBox(height: 20), Expanded(child: CyberCard(child: _isGenerating ? const Center(child: CircularProgressIndicator()) : SingleChildScrollView(child: MarkdownBody(data: _notes.isEmpty ? "Output area..." : _notes, styleSheet: MarkdownStyleSheet(p: TextStyle(color: Theme.of(context).colorScheme.onSurface), h1: TextStyle(color: Theme.of(context).primaryColor), listBullet: TextStyle(color: Theme.of(context).colorScheme.secondary)))))), if (_notes.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 20), child: BouncingButton(onPressed: _pdf, color: Colors.green, child: const Text("EXPORT PDF", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))))]));
}

// TAB 7: ZEN
class ZenTab extends StatefulWidget { const ZenTab({super.key}); @override State<ZenTab> createState() => _ZenTabState(); }
class _ZenTabState extends State<ZenTab> with SingleTickerProviderStateMixin {
  String _mode = "MENU"; String _instruction = ""; int _counter = 0; Timer? _zenTimer; late AnimationController _breatheController;
  @override void initState() { super.initState(); _breatheController = AnimationController(vsync: this, duration: const Duration(seconds: 4)); }
  @override void dispose() { _breatheController.dispose(); _zenTimer?.cancel(); super.dispose(); }
  void _start4462() { setState(() { _mode = "4462"; _instruction = "Get Ready"; }); _run4462Cycle(); }
  Future<void> _run4462Cycle() async { if (!mounted || _mode != "4462") return; setState(() => _instruction = "INHALE (4s)"); _breatheController.duration = const Duration(seconds: 4); _breatheController.forward(from: 0); await Future.delayed(const Duration(seconds: 4)); if (!mounted || _mode != "4462") return; setState(() => _instruction = "HOLD (4s)"); await Future.delayed(const Duration(seconds: 4)); if (!mounted || _mode != "4462") return; setState(() => _instruction = "EXHALE (6s)"); _breatheController.duration = const Duration(seconds: 6); _breatheController.reverse(from: 1); await Future.delayed(const Duration(seconds: 6)); if (!mounted || _mode != "4462") return; setState(() => _instruction = "HOLD (2s)"); await Future.delayed(const Duration(seconds: 2)); _run4462Cycle(); }
  void _startTimer(String mode, int minutes) { setState(() { _mode = mode; _counter = minutes * 60; _instruction = mode == "PRANA" ? "PRANAYAM FOCUS" : "STRETCH & RELAX"; }); _zenTimer = Timer.periodic(const Duration(seconds: 1), (t) { if (!mounted) return; setState(() { if (_counter > 0) _counter--; else _stop(); }); }); }
  void _stop() { _zenTimer?.cancel(); _breatheController.stop(); setState(() => _mode = "MENU"); }
  @override Widget build(BuildContext context) {
    if (_mode == "MENU") {
      return Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text("BIO-HACKING MODULES", style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold, letterSpacing: 1.2)), const SizedBox(height: 20),
        _zenBtn("4-4-6-2 Breathing", "Stress Reduction", Icons.air, _start4462, 0),
        _zenBtn("10 Min Pranayam", "Energy Focus", Icons.waves, () => _startTimer("PRANA", 10), 1),
        _zenBtn("10 Min Stretching", "Physical Release", Icons.accessibility_new, () => _startTimer("WARMUP", 10), 2),
      ]));
    }
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(_instruction, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)), const SizedBox(height: 40),
      if (_mode == "4462") AnimatedBuilder(animation: _breatheController, builder: (c, _) => Container(width: 150 + (_breatheController.value * 100), height: 150 + (_breatheController.value * 100), decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Theme.of(context).colorScheme.secondary.withOpacity(0.5), Colors.transparent])))),
      if (_mode != "4462") Text("${(_counter ~/ 60).toString().padLeft(2, '0')}:${(_counter % 60).toString().padLeft(2, '0')}", style: TextStyle(fontSize: 60, color: Theme.of(context).colorScheme.onSurface)),
      const SizedBox(height: 50), BouncingButton(onPressed: _stop, color: Colors.red, child: const Text("STOP SESSION", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))
    ]));
  }
  Widget _zenBtn(String txt, String sub, IconData icon, VoidCallback tap, int idx) => Padding(padding: const EdgeInsets.only(bottom: 15), child: StaggeredList(index: idx, child: CyberCard(onTap: tap, child: Row(children: [Icon(icon, color: Theme.of(context).colorScheme.secondary, size: 30), const SizedBox(width: 20), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(txt, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Theme.of(context).colorScheme.onSurface)), Text(sub, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), fontSize: 12))])]))));
}