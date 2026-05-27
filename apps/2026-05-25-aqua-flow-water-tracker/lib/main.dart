import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:math';

class WaterLog {
  final String id;
  final int amountMl;
  final DateTime timestamp;
  final String? note;

  WaterLog({required this.id, required this.amountMl, required this.timestamp, this.note});

  Map<String, dynamic> toJson() => {
    'id': id,
    'amountMl': amountMl,
    'timestamp': timestamp.toIso8601String(),
    'note': note,
  };

  factory WaterLog.fromJson(Map<String, dynamic> json) => WaterLog(
    id: json['id'],
    amountMl: json['amountMl'],
    timestamp: DateTime.parse(json['timestamp']),
    note: json['note'],
  );
}

class UserSettings {
  int dailyGoalMl;
  List<int> customCupSizesMl;
  int? reminderIntervalMinutes;
  String? reminderStartTime;
  String? reminderEndTime;

  UserSettings({
    this.dailyGoalMl = 2000,
    List<int>? customCupSizesMl,
    this.reminderIntervalMinutes,
    this.reminderStartTime,
    this.reminderEndTime,
  }) : customCupSizesMl = customCupSizesMl ?? [200, 300, 500, 750];

  Map<String, dynamic> toJson() => {
    'dailyGoalMl': dailyGoalMl,
    'customCupSizesMl': customCupSizesMl,
    'reminderIntervalMinutes': reminderIntervalMinutes,
    'reminderStartTime': reminderStartTime,
    'reminderEndTime': reminderEndTime,
  };

  factory UserSettings.fromJson(Map<String, dynamic> json) => UserSettings(
    dailyGoalMl: json['dailyGoalMl'] ?? 2000,
    customCupSizesMl: (json['customCupSizesMl'] as List?)?.map((e) => e as int).toList() ?? [200, 300, 500, 750],
    reminderIntervalMinutes: json['reminderIntervalMinutes'],
    reminderStartTime: json['reminderStartTime'],
    reminderEndTime: json['reminderEndTime'],
  );
}

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  UserSettings _settings = UserSettings();
  final Map<String, List<WaterLog>> _logsCache = {};

  UserSettings get settings => _settings;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('user_settings_json');
    if (json != null) _settings = UserSettings.fromJson(jsonDecode(json));
  }

  Future<void> saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_settings_json', jsonEncode(_settings.toJson()));
  }

  String _dateKey(DateTime d) =>
      'water_logs_json_${d.year.toString().padLeft(4, '0')}_${d.month.toString().padLeft(2, '0')}_${d.day.toString().padLeft(2, '0')}';

  Future<List<WaterLog>> getLogs(DateTime date) async {
    final key = _dateKey(date);
    if (_logsCache.containsKey(key)) return List.from(_logsCache[key]!);
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(key);
    if (json == null) {
      _logsCache[key] = [];
      return [];
    }
    final list = (jsonDecode(json) as List).map((e) => WaterLog.fromJson(e)).toList();
    _logsCache[key] = list;
    return List.from(list);
  }

  Future<void> saveLogs(DateTime date, List<WaterLog> logs) async {
    final key = _dateKey(date);
    _logsCache[key] = List.from(logs);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(logs.map((e) => e.toJson()).toList()));
  }

  Future<void> addLog(WaterLog log) async {
    final logs = await getLogs(log.timestamp);
    logs.add(log);
    await saveLogs(log.timestamp, logs);
  }

  Future<void> removeLog(String id, DateTime date) async {
    final logs = await getLogs(date);
    logs.removeWhere((l) => l.id == id);
    await saveLogs(date, logs);
  }
}

class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _ad = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111',
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => setState(() => _loaded = true),
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          _ad = null;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _ad == null) return const SizedBox.shrink();
    return SizedBox(
      width: _ad!.size.width.toDouble(),
      height: _ad!.size.height.toDouble(),
      child: AdWidget(ad: _ad!),
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();
  await StorageService().init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '아쿠아플로우: 물 섭취량 추적기',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E88E5)),
        useMaterial3: true,
      ),
      initialRoute: '/home',
      routes: {
        '/home': (ctx) => const HomeScreen(),
        '/history': (ctx) => const HistoryScreen(),
        '/settings': (ctx) => const SettingsScreen(),
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _storage = StorageService();
  List<WaterLog> _todayLogs = [];
  int _todayTotal = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final logs = await _storage.getLogs(DateTime.now());
    if (!mounted) return;
    setState(() {
      _todayLogs = List.from(logs)..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      _todayTotal = logs.fold(0, (s, l) => s + l.amountMl);
      _loading = false;
    });
  }

  Future<void> _addWater(int ml) async {
    final log = WaterLog(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      amountMl: ml,
      timestamp: DateTime.now(),
    );
    await _storage.addLog(log);
    await _loadData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${ml}ml 추가!'), duration: const Duration(seconds: 1)),
    );
  }

  Future<void> _showCustomAmountDialog() async {
    final controller = TextEditingController();
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('직접 입력'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: '섭취량', suffixText: 'ml'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
          TextButton(
            onPressed: () {
              final v = int.tryParse(controller.text);
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('추가'),
          ),
        ],
      ),
    );
    if (result != null) await _addWater(result);
  }

  Future<void> _deleteLog(WaterLog log) async {
    await _storage.removeLog(log.id, log.timestamp);
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final settings = _storage.settings;
    final goal = settings.dailyGoalMl;
    final progress = goal > 0 ? (_todayTotal / goal).clamp(0.0, 1.0) : 0.0;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('오늘의 물 섭취'),
        backgroundColor: cs.primaryContainer,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.pushNamed(context, '/settings').then((_) => _loadData()),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              Text('오늘의 섭취량', style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: 160,
                                height: 160,
                                child: CustomPaint(
                                  painter: _CircleProgressPainter(
                                    progress: progress,
                                    color: cs.primary,
                                    bgColor: cs.onSurface.withOpacity(0.1),
                                  ),
                                  child: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '$_todayTotal',
                                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: cs.primary,
                                              ),
                                        ),
                                        const Text('ml'),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text('목표: ${goal}ml · ${(progress * 100).toStringAsFixed(0)}% 달성'),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(value: progress, minHeight: 10),
                              ),
                              if (progress >= 1.0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    '오늘 목표 달성!',
                                    style: TextStyle(color: cs.primary, fontWeight: FontWeight.bold),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text('빠른 추가', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ...settings.customCupSizesMl.map((ml) => _QuickAddButton(
                                label: '${ml}ml',
                                icon: Icons.local_drink,
                                onTap: () => _addWater(ml),
                              )),
                          _QuickAddButton(
                            label: '직접 입력',
                            icon: Icons.add,
                            onTap: _showCustomAmountDialog,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('오늘의 기록', style: Theme.of(context).textTheme.titleMedium),
                          TextButton.icon(
                            icon: const Icon(Icons.bar_chart),
                            label: const Text('통계 보기'),
                            onPressed: () =>
                                Navigator.pushNamed(context, '/history').then((_) => _loadData()),
                          ),
                        ],
                      ),
                      if (_todayLogs.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Column(
                            children: [
                              Icon(Icons.water_drop_outlined, size: 48, color: Colors.blueGrey),
                              SizedBox(height: 8),
                              Text(
                                '오늘의 기록이 없습니다.\n위 버튼으로 섭취량을 추가하세요!',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      else
                        ..._todayLogs.map((log) => Dismissible(
                              key: Key(log.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                color: Colors.red.shade400,
                                child: const Icon(Icons.delete, color: Colors.white),
                              ),
                              onDismissed: (_) => _deleteLog(log),
                              child: Card(
                                margin: const EdgeInsets.symmetric(vertical: 2),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: cs.primaryContainer,
                                    child: Icon(Icons.water_drop, color: cs.primary, size: 20),
                                  ),
                                  title: Text('${log.amountMl}ml',
                                      style: const TextStyle(fontWeight: FontWeight.w600)),
                                  subtitle: Text(_formatTime(log.timestamp)),
                                  trailing: log.note != null
                                      ? Text(log.note!,
                                          style: const TextStyle(color: Colors.grey, fontSize: 12))
                                      : null,
                                ),
                              ),
                            )),
                    ],
                  ),
                ),
                const BannerAdWidget(),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (i) {
          if (i == 1) Navigator.pushNamed(context, '/history').then((_) => _loadData());
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: '홈'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: '기록'),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _CircleProgressPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color bgColor;

  _CircleProgressPainter({required this.progress, required this.color, required this.bgColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - 10;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    stroke.color = bgColor;
    canvas.drawCircle(center, radius, stroke);

    stroke.color = color;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress,
      false,
      stroke,
    );
  }

  @override
  bool shouldRepaint(_CircleProgressPainter old) =>
      old.progress != progress || old.color != color;
}

class _QuickAddButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickAddButton({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: cs.primaryContainer,
        foregroundColor: cs.onPrimaryContainer,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _storage = StorageService();
  bool _isWeekly = true;
  DateTime _selectedDate = DateTime.now();
  List<WaterLog> _selectedDayLogs = [];
  List<MapEntry<DateTime, int>> _chartData = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final now = DateTime.now();
    final data = <MapEntry<DateTime, int>>[];

    if (_isWeekly) {
      for (int i = 6; i >= 0; i--) {
        final date = DateTime(now.year, now.month, now.day - i);
        final logs = await _storage.getLogs(date);
        data.add(MapEntry(date, logs.fold(0, (s, l) => s + l.amountMl)));
      }
    } else {
      final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
      for (int i = 1; i <= min(daysInMonth, now.day); i++) {
        final date = DateTime(now.year, now.month, i);
        final logs = await _storage.getLogs(date);
        data.add(MapEntry(date, logs.fold(0, (s, l) => s + l.amountMl)));
      }
    }

    final selLogs = await _storage.getLogs(_selectedDate);
    if (!mounted) return;
    setState(() {
      _chartData = data;
      _selectedDayLogs = List.from(selLogs)..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      _loading = false;
    });
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      await _loadData();
    }
  }

  Future<void> _deleteLog(WaterLog log) async {
    await _storage.removeLog(log.id, log.timestamp);
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final goal = _storage.settings.dailyGoalMl;
    final selectedTotal = _selectedDayLogs.fold(0, (s, l) => s + l.amountMl);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('섭취 기록 및 통계'),
        backgroundColor: cs.primaryContainer,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: true, label: Text('주간')),
                          ButtonSegment(value: false, label: Text('월간')),
                        ],
                        selected: {_isWeekly},
                        onSelectionChanged: (s) {
                          setState(() => _isWeekly = s.first);
                          _loadData();
                        },
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isWeekly ? '최근 7일 섭취량' : '이번 달 섭취량',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 140,
                                child: CustomPaint(
                                  painter: _BarChartPainter(
                                    data: _chartData,
                                    goal: goal.toDouble(),
                                    barColor: cs.primary,
                                    goalColor: cs.error,
                                  ),
                                  size: Size.infinite,
                                ),
                              ),
                              Row(
                                children: [
                                  Container(width: 12, height: 3, color: cs.error),
                                  const SizedBox(width: 4),
                                  Text('목표 ${goal}ml',
                                      style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Text('날짜별 상세: ', style: Theme.of(context).textTheme.titleMedium),
                          TextButton.icon(
                            icon: const Icon(Icons.calendar_month, size: 18),
                            label: Text(
                                '${_selectedDate.year}.${_selectedDate.month.toString().padLeft(2, '0')}.${_selectedDate.day.toString().padLeft(2, '0')}'),
                            onPressed: _selectDate,
                          ),
                        ],
                      ),
                      Card(
                        color: selectedTotal >= goal ? Colors.green.shade50 : null,
                        child: ListTile(
                          leading: Icon(
                            selectedTotal >= goal ? Icons.check_circle : Icons.radio_button_unchecked,
                            color: selectedTotal >= goal ? Colors.green : cs.primary,
                          ),
                          title: Text('총 ${selectedTotal}ml / 목표 ${goal}ml'),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: LinearProgressIndicator(
                              value: goal > 0 ? (selectedTotal / goal).clamp(0.0, 1.0) : 0,
                              minHeight: 6,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_selectedDayLogs.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Column(
                            children: [
                              Icon(Icons.water_drop_outlined, size: 48, color: Colors.blueGrey),
                              SizedBox(height: 8),
                              Text('선택한 날짜의 기록이 없습니다.',
                                  style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        )
                      else
                        ..._selectedDayLogs.map((log) => Dismissible(
                              key: Key(log.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                color: Colors.red.shade400,
                                child: const Icon(Icons.delete, color: Colors.white),
                              ),
                              onDismissed: (_) => _deleteLog(log),
                              child: Card(
                                margin: const EdgeInsets.symmetric(vertical: 2),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: cs.primaryContainer,
                                    child: Icon(Icons.water_drop, color: cs.primary, size: 20),
                                  ),
                                  title: Text('${log.amountMl}ml'),
                                  subtitle: Text(_fmtDt(log.timestamp)),
                                ),
                              ),
                            )),
                    ],
                  ),
                ),
                const BannerAdWidget(),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        onDestinationSelected: (i) {
          if (i == 0) Navigator.pop(context);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: '홈'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: '기록'),
        ],
      ),
    );
  }

  String _fmtDt(DateTime dt) =>
      '${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

class _BarChartPainter extends CustomPainter {
  final List<MapEntry<DateTime, int>> data;
  final double goal;
  final Color barColor;
  final Color goalColor;

  _BarChartPainter(
      {required this.data,
      required this.goal,
      required this.barColor,
      required this.goalColor});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final maxVal = data.map((e) => e.value.toDouble()).fold(goal, max);
    if (maxVal <= 0) return;

    final barAreaW = size.width / data.length;
    final barW = barAreaW * 0.6;
    final chartH = size.height - 20;
    final paint = Paint()..style = PaintingStyle.fill;
    final tp = TextPainter(textDirection: TextDirection.ltr);

    if (goal > 0) {
      final gy = chartH * (1 - goal / maxVal);
      canvas.drawLine(
        Offset(0, gy),
        Offset(size.width, gy),
        Paint()
          ..color = goalColor.withOpacity(0.6)
          ..strokeWidth = 1.5,
      );
    }

    for (int i = 0; i < data.length; i++) {
      final entry = data[i];
      final x = i * barAreaW + (barAreaW - barW) / 2;
      final barH = (entry.value / maxVal) * chartH;
      final y = chartH - barH;

      paint.color = entry.value >= goal ? Colors.green.shade400 : barColor;
      if (barH > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(x, y, barW, barH),
            topLeft: const Radius.circular(4),
            topRight: const Radius.circular(4),
          ),
          paint,
        );
      }

      final label = '${entry.key.month}/${entry.key.day}';
      tp.text = TextSpan(text: label, style: const TextStyle(fontSize: 9, color: Colors.grey));
      tp.layout();
      tp.paint(canvas, Offset(x + barW / 2 - tp.width / 2, size.height - 16));
    }
  }

  @override
  bool shouldRepaint(_BarChartPainter old) => true;
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _storage = StorageService();
  late UserSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = _storage.settings;
  }

  Future<void> _save() => _storage.saveSettings();

  Future<void> _showAddCupDialog() async {
    final ctrl = TextEditingController();
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('컵 용량 추가'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: '용량', suffixText: 'ml'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
          TextButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text);
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('추가'),
          ),
        ],
      ),
    );
    if (result != null && !_settings.customCupSizesMl.contains(result)) {
      setState(() => _settings.customCupSizesMl.add(result));
      await _save();
    }
  }

  Future<void> _pickTime(bool isStart) async {
    final cur = isStart ? _settings.reminderStartTime : _settings.reminderEndTime;
    TimeOfDay init =
        isStart ? const TimeOfDay(hour: 8, minute: 0) : const TimeOfDay(hour: 22, minute: 0);
    if (cur != null) {
      final parts = cur.split(':');
      init = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    }
    final picked = await showTimePicker(context: context, initialTime: init);
    if (picked != null) {
      final s =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() {
        if (isStart) {
          _settings.reminderStartTime = s;
        } else {
          _settings.reminderEndTime = s;
        }
      });
      await _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final reminderOn = _settings.reminderIntervalMinutes != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('설정'),
        backgroundColor: cs.primaryContainer,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('일일 목표 설정', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Center(
                        child: Text(
                          '${_settings.dailyGoalMl}ml',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: cs.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                      Slider(
                        value: _settings.dailyGoalMl.toDouble(),
                        min: 1000,
                        max: 4000,
                        divisions: 30,
                        label: '${_settings.dailyGoalMl}ml',
                        onChanged: (v) => setState(() => _settings.dailyGoalMl = v.round()),
                        onChangeEnd: (_) => _save(),
                      ),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [Text('1000ml'), Text('4000ml')],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('알림'),
                  subtitle: Text(reminderOn ? '알림 활성화됨' : '알림 비활성화됨'),
                  value: reminderOn,
                  onChanged: (v) {
                    setState(() {
                      if (v) {
                        _settings.reminderIntervalMinutes = 60;
                        _settings.reminderStartTime = '08:00';
                        _settings.reminderEndTime = '22:00';
                      } else {
                        _settings.reminderIntervalMinutes = null;
                        _settings.reminderStartTime = null;
                        _settings.reminderEndTime = null;
                      }
                    });
                    _save();
                  },
                ),
                if (reminderOn) ...[
                  ListTile(
                    title: const Text('알림 간격'),
                    trailing: DropdownButton<int>(
                      value: _settings.reminderIntervalMinutes,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 30, child: Text('30분')),
                        DropdownMenuItem(value: 60, child: Text('60분')),
                        DropdownMenuItem(value: 90, child: Text('90분')),
                        DropdownMenuItem(value: 120, child: Text('120분')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _settings.reminderIntervalMinutes = v);
                          _save();
                        }
                      },
                    ),
                  ),
                  ListTile(
                    title: const Text('시작 시간'),
                    subtitle: Text(_settings.reminderStartTime ?? '08:00'),
                    trailing: const Icon(Icons.access_time),
                    onTap: () => _pickTime(true),
                  ),
                  ListTile(
                    title: const Text('종료 시간'),
                    subtitle: Text(_settings.reminderEndTime ?? '22:00'),
                    trailing: const Icon(Icons.access_time),
                    onTap: () => _pickTime(false),
                  ),
                ],
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('컵 용량 관리', style: Theme.of(context).textTheme.titleMedium),
                      IconButton(
                        icon: Icon(Icons.add_circle, color: cs.primary),
                        onPressed: _showAddCupDialog,
                      ),
                    ],
                  ),
                ),
                if (_settings.customCupSizesMl.isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Text('+ 버튼으로 자주 사용하는 컵 용량을 추가하세요.',
                        style: TextStyle(color: Colors.grey)),
                  )
                else
                  ..._settings.customCupSizesMl.map((ml) => ListTile(
                        leading: Icon(Icons.local_drink, color: cs.primary),
                        title: Text('${ml}ml'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () {
                            setState(() => _settings.customCupSizesMl.remove(ml));
                            _save();
                          },
                        ),
                      )),
              ],
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
    );
  }
}