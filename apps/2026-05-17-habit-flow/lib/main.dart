import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:math';

// Utility functions for SharedPreferences
class AppPreferences {
  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static Future<void> setString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  static String? getString(String key) {
    return _prefs.getString(key);
  }

  static Future<void> setBool(String key, bool value) async {
    await _prefs.setBool(key, value);
  }

  static bool getBool(String key, {bool defaultValue = false}) {
    return _prefs.getBool(key) ?? defaultValue;
  }

  static Future<void> setInt(String key, int value) async {
    await _prefs.setInt(key, value);
  }

  static int? getInt(String key) {
    return _prefs.getInt(key);
  }

  static Future<void> setStringList(String key, List<String> value) async {
    await _prefs.setStringList(key, value);
  }

  static List<String>? getStringList(String key) {
    return _prefs.getStringList(key);
  }

  static Future<void> setDateTime(String key, DateTime value) async {
    await _prefs.setString(key, value.toIso8601String());
  }

  static DateTime? getDateTime(String key) {
    final String? isoString = _prefs.getString(key);
    return isoString != null ? DateTime.parse(isoString) : null;
  }
}

// Data Models
class Habit {
  String id;
  String name;
  String? description;
  String frequency;
  List<int>? specificDays;
  DateTime startDate;
  int targetValue;
  String? unit;
  String colorHex;
  int iconDataCodePoint;

  Habit({
    required this.id,
    required this.name,
    this.description,
    required this.frequency,
    this.specificDays,
    required this.startDate,
    required this.targetValue,
    this.unit,
    required this.colorHex,
    required this.iconDataCodePoint,
  });

  factory Habit.fromJson(Map<String, dynamic> json) {
    return Habit(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      frequency: json['frequency'],
      specificDays: (json['specificDays'] as List<dynamic>?)?.cast<int>(),
      startDate: DateTime.parse(json['startDate']),
      targetValue: json['targetValue'],
      unit: json['unit'],
      colorHex: json['colorHex'],
      iconDataCodePoint: json['iconDataCodePoint'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'frequency': frequency,
      'specificDays': specificDays,
      'startDate': startDate.toIso8601String(),
      'targetValue': targetValue,
      'unit': unit,
      'colorHex': colorHex,
      'iconDataCodePoint': iconDataCodePoint,
    };
  }

  IconData get iconData => IconData(iconDataCodePoint, fontFamily: 'MaterialIcons');
  Color get color => Color(int.parse(colorHex, radix: 16));

  bool appliesToDay(DateTime date) {
    if (date.isBefore(startDate.copyWith(hour: 0, minute: 0, second: 0, microsecond: 0, millisecond: 0))) {
      return false;
    }
    switch (frequency) {
      case 'daily':
        return true;
      case 'weekly':
      // This might need more sophisticated logic if it means X times a week, not specific days.
      // For now, assuming 'weekly' means it's an option for any day within the week.
      // If it's specific_days, it's handled below.
        return true;
      case 'specific_days':
        final int weekday = date.weekday; // Monday = 1, Sunday = 7
        return specificDays?.contains(weekday) ?? false;
      default:
        return false;
    }
  }
}

class HabitLog {
  String id;
  String habitId;
  DateTime date;
  int actualValue;
  bool isCompleted;

  HabitLog({
    required this.id,
    required this.habitId,
    required this.date,
    required this.actualValue,
    required this.isCompleted,
  });

  factory HabitLog.fromJson(Map<String, dynamic> json) {
    return HabitLog(
      id: json['id'],
      habitId: json['habitId'],
      date: DateTime.parse(json['date']),
      actualValue: json['actualValue'],
      isCompleted: json['isCompleted'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'habitId': habitId,
      'date': date.toIso8601String(),
      'actualValue': actualValue,
      'isCompleted': isCompleted,
    };
  }
}

// Global state management (simplified for a single-file app)
class HabitProvider extends ChangeNotifier {
  List<Habit> _habits = [];
  List<HabitLog> _logs = [];

  List<Habit> get habits => _habits;
  List<HabitLog> get logs => _logs;

  HabitProvider() {
    _loadHabits();
    _loadLogs();
  }

  Future<void> _loadHabits() async {
    await AppPreferences.init(); // Ensure preferences are initialized
    final String? habitsJson = AppPreferences.getString('habits');
    if (habitsJson != null) {
      final List<dynamic> habitList = json.decode(habitsJson);
      _habits = habitList.map((json) => Habit.fromJson(json)).toList();
    }
    notifyListeners();
  }

  Future<void> _saveHabits() async {
    final String habitsJson = json.encode(_habits.map((habit) => habit.toJson()).toList());
    await AppPreferences.setString('habits', habitsJson);
  }

  Future<void> _loadLogs() async {
    final String? logsJson = AppPreferences.getString('habit_logs');
    if (logsJson != null) {
      final List<dynamic> logList = json.decode(logsJson);
      _logs = logList.map((json) => HabitLog.fromJson(json)).toList();
    }
    notifyListeners();
  }

  Future<void> _saveLogs() async {
    final String logsJson = json.encode(_logs.map((log) => log.toJson()).toList());
    await AppPreferences.setString('habit_logs', logsJson);
  }

  Future<void> addHabit(Habit habit) async {
    _habits.add(habit);
    await _saveHabits();
    notifyListeners();
  }

  Future<void> updateHabit(Habit updatedHabit) async {
    final int index = _habits.indexWhere((h) => h.id == updatedHabit.id);
    if (index != -1) {
      _habits[index] = updatedHabit;
      await _saveHabits();
      notifyListeners();
    }
  }

  Future<void> deleteHabit(String habitId) async {
    _habits.removeWhere((h) => h.id == habitId);
    _logs.removeWhere((log) => log.habitId == habitId);
    await _saveHabits();
    await _saveLogs();
    notifyListeners();
  }

  HabitLog? getLogForDay(String habitId, DateTime date) {
    return _logs.firstWhereOrNull(
          (log) => log.habitId == habitId && _isSameDay(log.date, date),
    );
  }

  Future<void> toggleHabitCompletion(Habit habit, DateTime date, int? actualValue) async {
    final DateTime targetDate = date.copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0);
    final HabitLog? existingLog = getLogForDay(habit.id, targetDate);

    if (existingLog != null) {
      if (existingLog.isCompleted) {
        // Unmark completion
        _logs.removeWhere((log) => log.id == existingLog.id);
      } else {
        // Mark completion with value
        existingLog.actualValue = actualValue ?? habit.targetValue;
        existingLog.isCompleted = true;
      }
    } else {
      // Create new log
      _logs.add(
        HabitLog(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          habitId: habit.id,
          date: targetDate,
          actualValue: actualValue ?? habit.targetValue,
          isCompleted: true,
        ),
      );
    }
    await _saveLogs();
    notifyListeners();
  }

  List<Habit> getHabitsForDay(DateTime date) {
    return _habits.where((habit) => habit.appliesToDay(date)).toList();
  }

  // Helper to compare dates without time
  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }
}

extension ListExtensions<T> on List<T> {
  T? firstWhereOrNull(bool Function(T element) test) {
    for (final element in this) {
      if (test(element)) {
        return element;
      }
    }
    return null;
  }
}

// Main function
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppPreferences.init(); // Initialize SharedPreferences
  MobileAds.instance.initialize();

  // Set initial preferences if not already set
  if (AppPreferences.getDateTime('first_launch_date') == null) {
    await AppPreferences.setDateTime('first_launch_date', DateTime.now());
  }
  if (AppPreferences.getString('app_theme_mode') == null) {
    await AppPreferences.setString('app_theme_mode', 'system');
  }

  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final HabitProvider _habitProvider = HabitProvider();
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadThemeMode();
    _habitProvider.addListener(_onHabitProviderChange);
  }

  @override
  void dispose() {
    _habitProvider.removeListener(_onHabitProviderChange);
    super.dispose();
  }

  void _onHabitProviderChange() {
    setState(() {
      // This will cause MyApp to rebuild if theme or other global states tied to HabitProvider change.
      // For now, it's just theme related, but could be extended.
    });
  }

  Future<void> _loadThemeMode() async {
    final String? themeModeStr = AppPreferences.getString('app_theme_mode');
    setState(() {
      if (themeModeStr == 'dark') {
        _themeMode = ThemeMode.dark;
      } else if (themeModeStr == 'light') {
        _themeMode = ThemeMode.light;
      } else {
        _themeMode = ThemeMode.system;
      }
    });
  }

  void _setThemeMode(ThemeMode mode) async {
    String modeStr;
    if (mode == ThemeMode.dark) {
      modeStr = 'dark';
    } else if (mode == ThemeMode.light) {
      modeStr = 'light';
    } else {
      modeStr = 'system';
    }
    await AppPreferences.setString('app_theme_mode', modeStr);
    setState(() {
      _themeMode = mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _HabitProviderScope(
      habitProvider: _habitProvider,
      child: MaterialApp(
        title: 'HabitFlow (습관 흐름)',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: Colors.blue,
          brightness: Brightness.light,
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: Colors.blue,
          brightness: Brightness.dark,
        ),
        themeMode: _themeMode,
        initialRoute: '/home',
        routes: {
          '/home': (ctx) => HomeScreen(
            onThemeModeChanged: _setThemeMode,
            currentThemeMode: _themeMode,
          ),
          '/habitform': (ctx) => const HabitFormScreen(),
          '/habitdetail': (ctx) => const HabitDetailScreen(),
          '/statistics': (ctx) => const StatisticsScreen(),
        },
      ),
    );
  }
}

// Inherited widget for HabitProvider
class _HabitProviderScope extends InheritedNotifier<HabitProvider> {
  _HabitProviderScope({
    Key? key,
    required HabitProvider habitProvider,
    required Widget child,
  }) : super(key: key, notifier: habitProvider, child: child);

  static HabitProvider of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_HabitProviderScope>()!.notifier!;
  }
}

// Banner Ad Widget
class BannerAdWidget extends StatefulWidget {
  final String adUnitId;

  const BannerAdWidget({required this.adUnitId});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadBannerAd();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  void _loadBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: widget.adUnitId,
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          setState(() {
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, err) {
          ad.dispose();
          setState(() {
            _isAdLoaded = false;
          });
        },
      ),
    );
    _bannerAd?.load();
  }

  @override
  Widget build(BuildContext context) {
    if (_isAdLoaded && _bannerAd != null) {
      return SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      );
    } else {
      return const SizedBox.shrink();
    }
  }
}

// Habit Card Widget
class HabitCard extends StatefulWidget {
  final Habit habit;
  final HabitLog? log;
  final ValueChanged<int?> onToggleCompletion; // Callback for completion
  final VoidCallback onDetailPressed;

  const HabitCard({
    required this.habit,
    this.log,
    required this.onToggleCompletion,
    required this.onDetailPressed,
  });

  @override
  State<HabitCard> createState() => _HabitCardState();
}

class _HabitCardState extends State<HabitCard> {
  late int _currentValue;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.log?.actualValue ?? 0;
  }

  @override
  void didUpdateWidget(covariant HabitCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.log != widget.log) {
      _currentValue = widget.log?.actualValue ?? 0;
    }
  }

  void _showValueInputDialog() {
    final TextEditingController controller = TextEditingController(text: _currentValue.toString());
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('${widget.habit.name} 값 입력'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            decoration: InputDecoration(
              labelText: '${widget.habit.unit ?? '값'}',
              suffixText: widget.habit.unit,
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('확인'),
              onPressed: () {
                final int? value = int.tryParse(controller.text);
                if (value != null && value >= 0) {
                  setState(() {
                    _currentValue = value;
                  });
                  widget.onToggleCompletion(value);
                  Navigator.of(context).pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('유효한 숫자를 입력해주세요.')),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isCompleted = widget.log?.isCompleted ?? false;
    final int actualValue = widget.log?.actualValue ?? 0;
    final Color habitColor = widget.habit.color;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      color: isCompleted ? habitColor.withOpacity(0.2) : null,
      child: InkWell(
        onTap: widget.onDetailPressed,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(widget.habit.iconData, color: habitColor, size: 36),
              const SizedBox(width: 16.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.habit.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        decoration: isCompleted ? TextDecoration.lineThrough : null,
                        color: isCompleted ? Theme.of(context).colorScheme.onSurface.withOpacity(0.6) : null,
                      ),
                    ),
                    if (widget.habit.unit != null)
                      Text(
                        '목표: ${widget.habit.targetValue}${widget.habit.unit}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (isCompleted)
                      Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text(
                          '달성: $actualValue${widget.habit.unit ?? ''}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ),
              if (isCompleted)
                IconButton(
                  icon: const Icon(Icons.check_circle_rounded, color: Colors.green),
                  onPressed: () => widget.onToggleCompletion(null), // Unmark
                )
              else
                IconButton(
                  icon: const Icon(Icons.radio_button_unchecked),
                  onPressed: () {
                    if (widget.habit.targetValue > 1 && widget.habit.unit != null) {
                      _showValueInputDialog();
                    } else {
                      widget.onToggleCompletion(widget.habit.targetValue); // Mark as completed
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// HomeScreen
class HomeScreen extends StatefulWidget {
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ThemeMode currentThemeMode;

  const HomeScreen({
    required this.onThemeModeChanged,
    required this.currentThemeMode,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Ensure data is loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _HabitProviderScope.of(context)._loadHabits();
      _HabitProviderScope.of(context)._loadLogs();
    });
  }

  Future<void> _refreshHabits() async {
    await _HabitProviderScope.of(context)._loadHabits();
    await _HabitProviderScope.of(context)._loadLogs();
  }

  void _navigateToHabitDetail(Habit habit) {
    Navigator.of(context).pushNamed('/habitdetail', arguments: habit.id);
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('설정'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('테마 모드'),
                trailing: DropdownButton<ThemeMode>(
                  value: widget.currentThemeMode,
                  onChanged: (ThemeMode? newValue) {
                    if (newValue != null) {
                      widget.onThemeModeChanged(newValue);
                    }
                  },
                  items: const <DropdownMenuItem<ThemeMode>>[
                    DropdownMenuItem<ThemeMode>(
                      value: ThemeMode.system,
                      child: Text('시스템 기본값'),
                    ),
                    DropdownMenuItem<ThemeMode>(
                      value: ThemeMode.light,
                      child: Text('밝은 모드'),
                    ),
                    DropdownMenuItem<ThemeMode>(
                      value: ThemeMode.dark,
                      child: Text('어두운 모드'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('닫기'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final HabitProvider provider = _HabitProviderScope.of(context);
    final List<Habit> todayHabits = provider.getHabitsForDay(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('HabitFlow (습관 흐름)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics),
            tooltip: '통계',
            onPressed: () => Navigator.of(context).pushNamed('/statistics'),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: '설정',
            onPressed: _showSettingsDialog,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshHabits,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios),
                    onPressed: () {
                      setState(() {
                        _selectedDate = _selectedDate.subtract(const Duration(days: 1));
                      });
                    },
                  ),
                  TextButton(
                    onPressed: () async {
                      final DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null && picked != _selectedDate) {
                        setState(() {
                          _selectedDate = picked;
                        });
                      }
                    },
                    child: Text(
                      '${_selectedDate.year}년 ${_selectedDate.month}월 ${_selectedDate.day}일',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_ios),
                    onPressed: () {
                      setState(() {
                        _selectedDate = _selectedDate.add(const Duration(days: 1));
                      });
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: todayHabits.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_outline, size: 80, color: Theme.of(context).colorScheme.primary.withOpacity(0.6)),
                    const SizedBox(height: 16),
                    const Text('오늘 할 습관이 없습니다.', style: TextStyle(fontSize: 18)),
                    const SizedBox(height: 8),
                    const Text('새로운 습관을 추가하거나 날짜를 변경해보세요!', textAlign: TextAlign.center),
                  ],
                ),
              )
                  : ListView.builder(
                itemCount: todayHabits.length,
                itemBuilder: (context, index) {
                  final habit = todayHabits[index];
                  final log = provider.getLogForDay(habit.id, _selectedDate);
                  return HabitCard(
                    habit: habit,
                    log: log,
                    onToggleCompletion: (value) async {
                      await provider.toggleHabitCompletion(habit, _selectedDate, value);
                    },
                    onDetailPressed: () => _navigateToHabitDetail(habit),
                  );
                },
              ),
            ),
            const BannerAdWidget(adUnitId: 'ca-app-pub-3940256099942544/6300978111'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).pushNamed('/habitform'),
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

// HabitFormScreen
class HabitFormScreen extends StatefulWidget {
  final String? habitId; // For editing existing habit

  const HabitFormScreen({this.habitId});

  @override
  State<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends State<HabitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _targetValueController = TextEditingController();
  final TextEditingController _unitController = TextEditingController();

  String _selectedFrequency = 'daily'; // 'daily', 'weekly', 'specific_days'
  List<int> _selectedDays = []; // 1-7 for Mon-Sun
  DateTime _selectedStartDate = DateTime.now();
  String _selectedColorHex = 'FF2196F3'; // Default blue
  int _selectedIconCodePoint = Icons.task_alt.codePoint;

  Habit? _existingHabit;

  final List<Color> _availableColors = [
    Colors.blue, Colors.green, Colors.red, Colors.purple, Colors.orange,
    Colors.teal, Colors.pink, Colors.brown, Colors.indigo, Colors.amber,
  ];

  final List<IconData> _availableIcons = [
    Icons.task_alt, Icons.sports_gymnastics, Icons.water_drop, Icons.book,
    Icons.bed, Icons.local_library, Icons.meditation, Icons.food_bank,
    Icons.brush, Icons.code, Icons.fitness_center, Icons.directions_walk,
  ];

  @override
  void initState() {
    super.initState();
    if (widget.habitId != null) {
      _loadHabitData();
    }
  }

  Future<void> _loadHabitData() async {
    final HabitProvider provider = _HabitProviderScope.of(context);
    _existingHabit = provider.habits.firstWhereOrNull((h) => h.id == widget.habitId);

    if (_existingHabit != null) {
      _nameController.text = _existingHabit!.name;
      _descriptionController.text = _existingHabit!.description ?? '';
      _selectedFrequency = _existingHabit!.frequency;
      _selectedDays = _existingHabit!.specificDays ?? [];
      _selectedStartDate = _existingHabit!.startDate;
      _targetValueController.text = _existingHabit!.targetValue.toString();
      _unitController.text = _existingHabit!.unit ?? '';
      _selectedColorHex = _existingHabit!.colorHex;
      _selectedIconCodePoint = _existingHabit!.iconDataCodePoint;
    }
    setState(() {}); // Refresh UI with loaded data
  }

  Future<void> _saveHabit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final HabitProvider provider = _HabitProviderScope.of(context);
    final String id = widget.habitId ?? DateTime.now().millisecondsSinceEpoch.toString();

    final Habit newHabit = Habit(
      id: id,
      name: _nameController.text,
      description: _descriptionController.text.isEmpty ? null : _descriptionController.text,
      frequency: _selectedFrequency,
      specificDays: _selectedFrequency == 'specific_days' && _selectedDays.isNotEmpty ? _selectedDays : null,
      startDate: _selectedStartDate,
      targetValue: int.parse(_targetValueController.text),
      unit: _unitController.text.isEmpty ? null : _unitController.text,
      colorHex: _selectedColorHex,
      iconDataCodePoint: _selectedIconCodePoint,
    );

    if (_existingHabit != null) {
      await provider.updateHabit(newHabit);
    } else {
      await provider.addHabit(newHabit);
    }

    Navigator.of(context).pop(); // Go back to previous screen
  }

  void _selectColor(Color color) {
    setState(() {
      _selectedColorHex = color.value.toRadixString(16).substring(2).toUpperCase(); // Remove FF and convert
    });
  }

  void _selectIcon(IconData icon) {
    setState(() {
      _selectedIconCodePoint = icon.codePoint;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _targetValueController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.habitId == null ? '습관 추가' : '습관 수정'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            tooltip: '저장',
            onPressed: _saveHabit,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: '습관 이름',
                  hintText: '예: 물 8잔 마시기',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '습관 이름을 입력해주세요.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: '설명 (선택 사항)',
                  hintText: '자세한 설명을 추가하세요.',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              Text('빈도', style: Theme.of(context).textTheme.titleSmall),
              Column(
                children: [
                  RadioListTile<String>(
                    title: const Text('매일'),
                    value: 'daily',
                    groupValue: _selectedFrequency,
                    onChanged: (String? value) {
                      if (value != null) setState(() => _selectedFrequency = value);
                    },
                  ),
                  RadioListTile<String>(
                    title: const Text('특정 요일'),
                    value: 'specific_days',
                    groupValue: _selectedFrequency,
                    onChanged: (String? value) {
                      if (value != null) setState(() => _selectedFrequency = value);
                    },
                  ),
                ],
              ),
              if (_selectedFrequency == 'specific_days')
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Text('요일 선택', style: Theme.of(context).textTheme.bodySmall),
                    Wrap(
                      spacing: 8.0,
                      children: List.generate(7, (index) {
                        final int day = index + 1; // 월=1, 일=7
                        final String dayName = ['월', '화', '수', '목', '금', '토', '일'][index];
                        final bool isSelected = _selectedDays.contains(day);
                        return ChoiceChip(
                          label: Text(dayName),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedDays.add(day);
                              } else {
                                _selectedDays.remove(day);
                              }
                            });
                          },
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ListTile(
                title: const Text('시작일'),
                subtitle: Text('${_selectedStartDate.year}년 ${_selectedStartDate.month}월 ${_selectedStartDate.day}일'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final DateTime? picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedStartDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null && picked != _selectedStartDate) {
                    setState(() {
                      _selectedStartDate = picked;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _targetValueController,
                      keyboardType: TextInputType.number,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: const InputDecoration(
                        labelText: '목표 값',
                        hintText: '예: 8',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return '목표 값을 입력해주세요.';
                        }
                        if (int.tryParse(value) == null || int.parse(value) <= 0) {
                          return '유효한 숫자를 입력해주세요.';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _unitController,
                      decoration: const InputDecoration(
                        labelText: '단위 (선택 사항)',
                        hintText: '예: 잔, 분, 회',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('습관 색상', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: _availableColors.map((color) {
                  final String colorHex = color.value.toRadixString(16).substring(2).toUpperCase();
                  final bool isSelected = _selectedColorHex == colorHex;
                  return GestureDetector(
                    onTap: () => _selectColor(color),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: isSelected ? Border.all(color: Colors.white, width: 3) : null,
                      ),
                      child: isSelected ? const Icon(Icons.check, color: Colors.white) : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Text('습관 아이콘', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: _availableIcons.length,
                itemBuilder: (context, index) {
                  final IconData icon = _availableIcons[index];
                  final bool isSelected = _selectedIconCodePoint == icon.codePoint;
                  return GestureDetector(
                    onTap: () => _selectIcon(icon),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected ? Theme.of(context).colorScheme.primary.withOpacity(0.2) : null,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).dividerColor,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Icon(icon, size: 30, color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              const BannerAdWidget(adUnitId: 'ca-app-pub-3940256099942544/6300978111'),
            ],
          ),
        ),
      ),
    );
  }
}

// HabitDetailScreen
class HabitDetailScreen extends StatefulWidget {
  final String habitId;

  const HabitDetailScreen({required this.habitId});

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  Habit? _habit;
  List<HabitLog> _habitLogs = [];
  final DateTime _focusedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadHabitDetails();
  }

  void _loadHabitDetails() {
    final HabitProvider provider = _HabitProviderScope.of(context);
    _habit = provider.habits.firstWhereOrNull((h) => h.id == widget.habitId);
    _habitLogs = provider.logs.where((log) => log.habitId == widget.habitId).toList();
    setState(() {});
  }

  void _navigateToEditHabit() {
    Navigator.of(context).pushNamed('/habitform', arguments: _habit!.id).then((_) {
      _loadHabitDetails(); // Refresh data after returning from edit screen
    });
  }

  Future<void> _deleteHabit() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('습관 삭제'),
          content: Text('${_habit?.name} 습관을 정말로 삭제하시겠습니까? 관련 기록도 모두 삭제됩니다.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('삭제'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await _HabitProviderScope.of(context).deleteHabit(widget.habitId);
      Navigator.of(context).pop(); // Go back to Home Screen
    }
  }

  int _calculateCurrentStreak() {
    if (_habit == null) return 0;

    int streak = 0;
    DateTime currentDate = DateTime.now().copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0);
    DateTime habitStartDate = _habit!.startDate.copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0);

    // If habit hasn't started yet, streak is 0
    if (currentDate.isBefore(habitStartDate)) return 0;

    // Iterate backwards from today
    while (currentDate.isAfter(habitStartDate) || _isSameDay(currentDate, habitStartDate)) {
      if (!_habit!.appliesToDay(currentDate)) {
        currentDate = currentDate.subtract(const Duration(days: 1));
        continue;
      }

      final log = _habitLogs.firstWhereOrNull((l) => _isSameDay(l.date, currentDate));
      if (log != null && log.isCompleted) {
        streak++;
        currentDate = currentDate.subtract(const Duration(days: 1));
      } else {
        // If today or a required past day is not completed, streak breaks
        if (_isSameDay(currentDate, DateTime.now().copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0))) {
          // If today is not completed, streak is 0 unless it's the very first day
          // For current streak, if today is not done, current streak is 0
          // unless previous day was last completed day.
          // This part needs careful handling: if today is incomplete but eligible, streak is broken.
          // if (!log.isCompleted)
          //   return 0; // If today is required but not done, current streak is 0 for past consecutive days.
        } else {
          break; // Streak broken for a past required day
        }
        break; // Stop if not completed
      }
    }

    return streak;
  }

  int _calculateLongestStreak() {
    if (_habit == null) return 0;

    int longestStreak = 0;
    int currentStreak = 0;
    DateTime startDate = _habit!.startDate.copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0);
    DateTime endDate = DateTime.now().copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0);

    for (DateTime date = startDate; date.isBefore(endDate) || _isSameDay(date, endDate); date = date.add(const Duration(days: 1))) {
      if (!_habit!.appliesToDay(date)) {
        continue;
      }

      final log = _habitLogs.firstWhereOrNull((l) => _isSameDay(l.date, date));
      if (log != null && log.isCompleted) {
        currentStreak++;
      } else {
        if (currentStreak > longestStreak) {
          longestStreak = currentStreak;
        }
        currentStreak = 0;
      }
    }
    if (currentStreak > longestStreak) { // Check for streak ending on current day
      longestStreak = currentStreak;
    }

    return longestStreak;
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  @override
  Widget build(BuildContext context) {
    if (_habit == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('습관 상세')),
        body: const Center(child: Text('습관을 찾을 수 없습니다.')),
      );
    }

    final String frequencyText;
    if (_habit!.frequency == 'daily') {
      frequencyText = '매일';
    } else if (_habit!.frequency == 'specific_days' && _habit!.specificDays != null) {
      final List<String> dayNames = ['월', '화', '수', '목', '금', '토', '일'];
      final String days = _habit!.specificDays!.map((dayNum) => dayNames[dayNum - 1]).join(', ');
      frequencyText = '매주 $days';
    } else {
      frequencyText = '설정 안됨'; // Fallback
    }

    final int currentStreak = _calculateCurrentStreak();
    final int longestStreak = _calculateLongestStreak();

    return Scaffold(
      appBar: AppBar(
        title: Text(_habit!.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: '수정',
            onPressed: _navigateToEditHabit,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: Icon(_habit!.iconData, color: _habit!.color, size: 40),
              title: Text(_habit!.name, style: Theme.of(context).textTheme.headlineSmall),
              subtitle: Text(_habit!.description ?? '설명 없음'),
            ),
            const Divider(),
            _buildInfoRow(context, '빈도', frequencyText, Icons.repeat),
            _buildInfoRow(context, '시작일', '${_habit!.startDate.year}년 ${_habit!.startDate.month}월 ${_habit!.startDate.day}일', Icons.calendar_today),
            _buildInfoRow(context, '목표', '${_habit!.targetValue} ${_habit!.unit ?? ''}', Icons.sports_score),
            const Divider(),
            _buildStreakInfo(context, '현재 스트릭', '$currentStreak일', Icons.local_fire_department),
            _buildStreakInfo(context, '최장 스트릭', '$longestStreak일', Icons.star),
            const SizedBox(height: 24),
            Text('달성 기록', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            // Simple calendar view (can be replaced with TableCalendar for full functionality)
            Container(
              height: 300,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7, // 7 days a week
                  childAspectRatio: 1,
                  crossAxisSpacing: 2,
                  mainAxisSpacing: 2,
                ),
                itemCount: 30, // Display roughly 30 days
                itemBuilder: (context, index) {
                  final DateTime day = DateTime.now().subtract(Duration(days: 29 - index));
                  final bool isToday = _isSameDay(day, DateTime.now());
                  final bool isHabitDay = _habit!.appliesToDay(day);
                  final HabitLog? log = _habitLogs.firstWhereOrNull((l) => _isSameDay(l.date, day));
                  final bool isCompleted = log?.isCompleted ?? false;

                  return Container(
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? _habit!.color.withOpacity(0.7)
                          : (isHabitDay ? Theme.of(context).colorScheme.surfaceVariant : Theme.of(context).disabledColor.withOpacity(0.1)),
                      border: isToday ? Border.all(color: Theme.of(context).colorScheme.primary, width: 2) : null,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          day.day.toString(),
                          style: TextStyle(
                            color: isCompleted ? Colors.white : Theme.of(context).colorScheme.onSurface,
                            fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        if (isCompleted)
                          Icon(Icons.check, color: Colors.white, size: 16),
                        if (!isCompleted && isHabitDay)
                          Icon(Icons.circle_outlined, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), size: 16),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 32),
            Center(
              child: ElevatedButton.icon(
                onPressed: _deleteHabit,
                icon: const Icon(Icons.delete_forever),
                label: const Text('습관 삭제'),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.onErrorContainer,
                  backgroundColor: Theme.of(context).colorScheme.errorContainer,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const BannerAdWidget(adUnitId: 'ca-app-pub-3940256099942544/6300978111'),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String title, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary.withOpacity(0.7)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.bodySmall),
                Text(value, style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakInfo(BuildContext context, String title, String value, IconData icon) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Icon(icon, color: Colors.orange, size: 28),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.labelLarge),
                Text(value, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// StatisticsScreen
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen();

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  String? _selectedHabitId; // Null for all habits
  List<Habit> _allHabits = [];
  List<HabitLog> _allLogs = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final HabitProvider provider = _HabitProviderScope.of(context);
    _allHabits = provider.habits;
    _allLogs = provider.logs;
    setState(() {});
  }

  // Calculate overall completion percentage for a given habit or all habits
  double _calculateCompletionRate(String? habitId) {
    final List<Habit> relevantHabits = habitId == null
        ? _allHabits
        : _allHabits.where((h) => h.id == habitId).toList();

    if (relevantHabits.isEmpty) return 0.0;

    int totalApplicableDays = 0;
    int completedDays = 0;

    DateTime firstLaunchDate = AppPreferences.getDateTime('first_launch_date') ?? DateTime.now();
    DateTime startDate = firstLaunchDate.copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0);
    DateTime endDate = DateTime.now().copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0);

    for (DateTime date = startDate; date.isBefore(endDate) || _isSameDay(date, endDate); date = date.add(const Duration(days: 1))) {
      bool anyHabitApplies = false;
      for (final habit in relevantHabits) {
        if (habit.appliesToDay(date)) {
          anyHabitApplies = true;
          totalApplicableDays++;
          final log = _allLogs.firstWhereOrNull((l) => _isSameDay(l.date, date) && l.habitId == habit.id);
          if (log != null && log.isCompleted) {
            completedDays++;
          }
        }
      }
    }

    if (totalApplicableDays == 0) return 0.0;
    return (completedDays / totalApplicableDays) * 100;
  }

  // Calculate current streak for a specific habit
  int _calculateCurrentStreakForHabit(Habit habit) {
    int streak = 0;
    DateTime currentDate = DateTime.now().copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0);
    DateTime habitStartDate = habit.startDate.copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0);

    if (currentDate.isBefore(habitStartDate)) return 0;

    while (currentDate.isAfter(habitStartDate) || _isSameDay(currentDate, habitStartDate)) {
      if (!habit.appliesToDay(currentDate)) {
        currentDate = currentDate.subtract(const Duration(days: 1));
        continue;
      }

      final log = _allLogs.firstWhereOrNull((l) => _isSameDay(l.date, currentDate) && l.habitId == habit.id);
      if (log != null && log.isCompleted) {
        streak++;
        currentDate = currentDate.subtract(const Duration(days: 1));
      } else {
        break; // Streak broken
      }
    }
    return streak;
  }

  // Calculate longest streak for a specific habit
  int _calculateLongestStreakForHabit(Habit habit) {
    int longestStreak = 0;
    int currentStreak = 0;
    DateTime startDate = habit.startDate.copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0);
    DateTime endDate = DateTime.now().copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0);

    for (DateTime date = startDate; date.isBefore(endDate) || _isSameDay(date, endDate); date = date.add(const Duration(days: 1))) {
      if (!habit.appliesToDay(date)) {
        continue;
      }

      final log = _allLogs.firstWhereOrNull((l) => _isSameDay(l.date, date) && l.habitId == habit.id);
      if (log != null && log.isCompleted) {
        currentStreak++;
      } else {
        if (currentStreak > longestStreak) {
          longestStreak = currentStreak;
        }
        currentStreak = 0;
      }
    }
    if (currentStreak > longestStreak) {
      longestStreak = currentStreak;
    }
    return longestStreak;
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  @override
  Widget build(BuildContext context) {
    final double completionRate = _calculateCompletionRate(_selectedHabitId);
    final Habit? selectedHabit = _selectedHabitId == null
        ? null
        : _allHabits.firstWhereOrNull((h) => h.id == _selectedHabitId);

    int totalHabits = _allHabits.length;
    int activeHabits = _allHabits.where((h) => h.startDate.isBefore(DateTime.now()) || _isSameDay(h.startDate, DateTime.now())).length;

    int longestOverallStreak = 0;
    if (_selectedHabitId == null) {
      for (final habit in _allHabits) {
        final int longest = _calculateLongestStreakForHabit(habit);
        if (longest > longestOverallStreak) {
          longestOverallStreak = longest;
        }
      }
    } else {
      if (selectedHabit != null) {
        longestOverallStreak = _calculateLongestStreakForHabit(selectedHabit);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('통계'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('전체 요약', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummaryRow('총 습관 수', '$totalHabits개'),
                    _buildSummaryRow('진행 중인 습관', '$activeHabits개'),
                    _buildSummaryRow('전체 달성률', '${completionRate.toStringAsFixed(1)}%'),
                    _buildSummaryRow('최장 스트릭', '$longestOverallStreak일'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('습관별 상세 통계', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: '습관 선택',
                border: OutlineInputBorder(),
              ),
              value: _selectedHabitId,
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('모든 습관'),
                ),
                ..._allHabits.map((habit) => DropdownMenuItem(
                  value: habit.id,
                  child: Text(habit.name),
                )).toList(),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedHabitId = value;
                });
              },
            ),
            const SizedBox(height: 24),
            if (_selectedHabitId != null && selectedHabit == null)
              const Center(child: Text('선택된 습관을 찾을 수 없습니다.')),
            if (_selectedHabitId != null && selectedHabit != null)
              _buildSingleHabitStats(selectedHabit),
            if (_selectedHabitId == null)
              _buildOverallStatisticsChart(), // Placeholder for a chart, can be expanded.
            const SizedBox(height: 16),
            const BannerAdWidget(adUnitId: 'ca-app-pub-3940256099942544/6300978111'),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          Text(value, style: Theme.of(context).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildSingleHabitStats(Habit habit) {
    final double completionRate = _calculateCompletionRate(habit.id);
    final int currentStreak = _calculateCurrentStreakForHabit(habit);
    final int longestStreak = _calculateLongestStreakForHabit(habit);
    final int totalCompletions = _allLogs.where((log) => log.habitId == habit.id && log.isCompleted).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(habit.name, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSummaryRow('습관 달성률', '${completionRate.toStringAsFixed(1)}%'),
                _buildSummaryRow('현재 스트릭', '$currentStreak일'),
                _buildSummaryRow('최장 스트릭', '$longestStreak일'),
                _buildSummaryRow('총 달성 횟수', '$totalCompletions회'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        // Placeholder for a detailed chart for a single habit
        Text('달성 추세 (이번 달)', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Container(
          height: 150,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              '차트 구현 예정',
              style: TextStyle(color: Theme.of(context).disabledColor),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOverallStatisticsChart() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('월별 전체 달성률 추이', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Container(
          height: 200,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              '차트 구현 예정',
              style: TextStyle(color: Theme.of(context).disabledColor),
            ),
          ),
        ),
      ],
    );
  }
}