import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

// --------------------------------------------------------------------------
// 데이터 모델
// --------------------------------------------------------------------------

class WorkoutRoutine {
  final String id;
  String name;
  String description;
  int prepTime;
  int workTime;
  int restTime;
  int rounds;
  int sets;
  int setRestTime;
  final DateTime createdAt;
  DateTime? lastUsed;
  int totalUses;

  WorkoutRoutine({
    required this.id,
    required this.name,
    this.description = '',
    this.prepTime = 10,
    this.workTime = 30,
    this.restTime = 10,
    this.rounds = 3,
    this.sets = 3,
    this.setRestTime = 60,
    required this.createdAt,
    this.lastUsed,
    this.totalUses = 0,
  });

  factory WorkoutRoutine.fromJson(Map<String, dynamic> json) {
    return WorkoutRoutine(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      prepTime: json['prepTime'],
      workTime: json['workTime'],
      restTime: json['restTime'],
      rounds: json['rounds'],
      sets: json['sets'],
      setRestTime: json['setRestTime'],
      createdAt: DateTime.parse(json['createdAt']),
      lastUsed: json['lastUsed'] != null ? DateTime.parse(json['lastUsed']) : null,
      totalUses: json['totalUses'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'prepTime': prepTime,
      'workTime': workTime,
      'restTime': restTime,
      'rounds': rounds,
      'sets': sets,
      'setRestTime': setRestTime,
      'createdAt': createdAt.toIso8601String(),
      'lastUsed': lastUsed?.toIso8601String(),
      'totalUses': totalUses,
    };
  }

  WorkoutRoutine copyWith({
    String? id,
    String? name,
    String? description,
    int? prepTime,
    int? workTime,
    int? restTime,
    int? rounds,
    int? sets,
    int? setRestTime,
    DateTime? createdAt,
    DateTime? lastUsed,
    int? totalUses,
  }) {
    return WorkoutRoutine(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      prepTime: prepTime ?? this.prepTime,
      workTime: workTime ?? this.workTime,
      restTime: restTime ?? this.restTime,
      rounds: rounds ?? this.rounds,
      sets: sets ?? this.sets,
      setRestTime: setRestTime ?? this.setRestTime,
      createdAt: createdAt ?? this.createdAt,
      lastUsed: lastUsed ?? this.lastUsed,
      totalUses: totalUses ?? this.totalUses,
    );
  }
}

class AppSettings {
  bool enableSound;
  bool enableVibration;

  AppSettings({
    this.enableSound = true,
    this.enableVibration = true,
  });

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      enableSound: json['enableSound'] ?? true,
      enableVibration: json['enableVibration'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enableSound': enableSound,
      'enableVibration': enableVibration,
    };
  }
}

// --------------------------------------------------------------------------
// 앱 상태 관리 (SharedPreferences)
// --------------------------------------------------------------------------

class AppStateManager with ChangeNotifier {
  static const String _routinesKey = 'workoutRoutines';
  static const String _settingsKey = 'appSettings';

  List<WorkoutRoutine> _routines = [];
  AppSettings _settings = AppSettings();
  bool _isInitialized = false;

  List<WorkoutRoutine> get routines => List.unmodifiable(_routines);
  AppSettings get settings => _settings;
  bool get isInitialized => _isInitialized;

  AppStateManager() {
    _init();
  }

  Future<void> _init() async {
    await _loadRoutines();
    await _loadSettings();
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> _loadRoutines() async {
    final prefs = await SharedPreferences.getInstance();
    final String? routinesString = prefs.getString(_routinesKey);
    if (routinesString != null) {
      final List<dynamic> jsonList = jsonDecode(routinesString);
      _routines = jsonList.map((json) => WorkoutRoutine.fromJson(json)).toList();
    }
    _routines.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> _saveRoutines() async {
    final prefs = await SharedPreferences.getInstance();
    final String routinesString = jsonEncode(_routines.map((r) => r.toJson()).toList());
    await prefs.setString(_routinesKey, routinesString);
  }

  Future<void> addRoutine(WorkoutRoutine routine) async {
    _routines.add(routine);
    _routines.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _saveRoutines();
    notifyListeners();
  }

  Future<void> updateRoutine(WorkoutRoutine updatedRoutine) async {
    final index = _routines.indexWhere((r) => r.id == updatedRoutine.id);
    if (index != -1) {
      _routines[index] = updatedRoutine;
      _routines.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      await _saveRoutines();
      notifyListeners();
    }
  }

  Future<void> deleteRoutine(String routineId) async {
    _routines.removeWhere((r) => r.id == routineId);
    await _saveRoutines();
    notifyListeners();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final String? settingsString = prefs.getString(_settingsKey);
    if (settingsString != null) {
      _settings = AppSettings.fromJson(jsonDecode(settingsString));
    }
  }

  Future<void> updateSettings(AppSettings newSettings) async {
    _settings = newSettings;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(_settings.toJson()));
    notifyListeners();
  }
}

// --------------------------------------------------------------------------
// 메인 앱
// --------------------------------------------------------------------------

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  final AppStateManager _appStateManager = AppStateManager();

  MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return InheritedAppStateManager(
      appStateManager: _appStateManager,
      child: MaterialApp(
        title: '인터벌 마스터: 맞춤형 운동 타이머',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        home: const InitialLoader(),
        routes: {
          '/routinelist': (ctx) => const RoutineListScreen(),
          '/routineeditor': (ctx) => const RoutineEditorScreen(),
          '/timer': (ctx) => const TimerScreen(),
        },
      ),
    );
  }
}

// InheritedWidget for AppStateManager
class InheritedAppStateManager extends InheritedNotifier<AppStateManager> {
  const InheritedAppStateManager({
    super.key,
    required AppStateManager appStateManager,
    required super.child,
  }) : super(notifier: appStateManager);

  static AppStateManager of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<InheritedAppStateManager>()!
        .notifier!;
  }
}

// InitialLoader to wait for AppStateManager initialization
class InitialLoader extends StatefulWidget {
  const InitialLoader({super.key});

  @override
  State<InitialLoader> createState() => _InitialLoaderState();
}

class _InitialLoaderState extends State<InitialLoader> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appStateManager = InheritedAppStateManager.of(context);
    if (!appStateManager.isInitialized) {
      appStateManager.addListener(_onAppStateManagerInitialized);
    } else {
      _navigateToRoutineList();
    }
  }

  void _onAppStateManagerInitialized() {
    final appStateManager = InheritedAppStateManager.of(context);
    if (appStateManager.isInitialized) {
      appStateManager.removeListener(_onAppStateManagerInitialized);
      _navigateToRoutineList();
    }
  }

  void _navigateToRoutineList() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/routinelist');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('데이터 로딩 중...'),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------------------
// 광고 위젯
// --------------------------------------------------------------------------

class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;
  final String _adUnitId = 'ca-app-pub-3940256099942544/6300978111';

  @override
  void initState() {
    super.initState();
    _loadBannerAd();
  }

  void _loadBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      size: AdSize.fullBanner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          setState(() {
            _bannerAd = ad as BannerAd;
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, err) {
          ad.dispose();
          setState(() {
            _isAdLoaded = false;
          });
          debugPrint('배너 광고 로드 실패: $err');
        },
      ),
    );
    _bannerAd!.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isAdLoaded && _bannerAd != null) {
      return SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      );
    }
    return const SizedBox.shrink();
  }
}

// --------------------------------------------------------------------------
// 화면 1: RoutineListScreen
// --------------------------------------------------------------------------

class RoutineListScreen extends StatefulWidget {
  const RoutineListScreen({super.key});

  @override
  State<RoutineListScreen> createState() => _RoutineListScreenState();
}

class _RoutineListScreenState extends State<RoutineListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      InheritedAppStateManager.of(context).addListener(_onRoutinesChanged);
    });
  }

  @override
  void dispose() {
    InheritedAppStateManager.of(context).removeListener(_onRoutinesChanged);
    super.dispose();
  }

  void _onRoutinesChanged() {
    setState(() {}); // Rebuild to reflect routine changes
  }

  @override
  Widget build(BuildContext context) {
    final appStateManager = InheritedAppStateManager.of(context);
    final routines = appStateManager.routines;

    return Scaffold(
      appBar: AppBar(
        title: const Text('내 루틴'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              _showSettingsDialog(context);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: routines.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.fitness_center_outlined, size: 80, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('아직 루틴이 없네요!', style: TextStyle(fontSize: 18, color: Colors.grey)),
                        SizedBox(height: 8),
                        Text('아래 + 버튼을 눌러 첫 루틴을 만들어보세요.',
                            style: TextStyle(fontSize: 14, color: Colors.grey)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8.0),
                    itemCount: routines.length,
                    itemBuilder: (context, index) {
                      final routine = routines[index];
                      return Dismissible(
                        key: ValueKey(routine.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20.0),
                          color: Colors.red,
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (direction) async {
                          return await showDialog(
                            context: context,
                            builder: (BuildContext dialogContext) {
                              return AlertDialog(
                                title: const Text("루틴 삭제"),
                                content: Text("'${routine.name}' 루틴을 정말 삭제하시겠습니까?"),
                                actions: <Widget>[
                                  TextButton(
                                    onPressed: () => Navigator.of(dialogContext).pop(false),
                                    child: const Text("취소"),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.of(dialogContext).pop(true),
                                    child: const Text("삭제"),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                        onDismissed: (direction) {
                          appStateManager.deleteRoutine(routine.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("'${routine.name}' 루틴이 삭제되었습니다.")),
                          );
                        },
                        child: Card(
                          margin: const EdgeInsets.symmetric(vertical: 4.0),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                            title: Text(routine.name, style: Theme.of(context).textTheme.titleLarge),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  routine.description.isNotEmpty
                                      ? routine.description
                                      : '준비 ${routine.prepTime}초, 운동 ${routine.workTime}초, 휴식 ${routine.restTime}초, ${routine.rounds}라운드, ${routine.sets}세트',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text('총 사용 횟수: ${routine.totalUses}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () {
                                    Navigator.of(context).pushNamed(
                                      '/routineeditor',
                                      arguments: routine.id,
                                    );
                                  },
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.of(context).pushNamed(
                                      '/timer',
                                      arguments: routine.id,
                                    );
                                  },
                                  child: const Text('시작'),
                                ),
                              ],
                            ),
                            onTap: () {
                              Navigator.of(context).pushNamed(
                                '/timer',
                                arguments: routine.id,
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const BannerAdWidget(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).pushNamed('/routineeditor');
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showSettingsDialog(BuildContext context) {
    final appStateManager = InheritedAppStateManager.of(context);
    AppSettings currentSettings = appStateManager.settings;
    bool enableSound = currentSettings.enableSound;
    bool enableVibration = currentSettings.enableVibration;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setState) {
            return AlertDialog(
              title: const Text("앱 설정"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    title: const Text("음성 안내"),
                    value: enableSound,
                    onChanged: (bool value) {
                      setState(() {
                        enableSound = value;
                      });
                    },
                  ),
                  SwitchListTile(
                    title: const Text("진동 안내"),
                    value: enableVibration,
                    onChanged: (bool value) {
                      setState(() {
                        enableVibration = value;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text("닫기"),
                ),
                TextButton(
                  onPressed: () {
                    appStateManager.updateSettings(
                      AppSettings(
                        enableSound: enableSound,
                        enableVibration: enableVibration,
                      ),
                    );
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text("저장"),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// --------------------------------------------------------------------------
// 화면 2: RoutineEditorScreen
// --------------------------------------------------------------------------

class RoutineEditorScreen extends StatefulWidget {
  const RoutineEditorScreen({super.key});

  @override
  State<RoutineEditorScreen> createState() => _RoutineEditorScreenState();
}

class _RoutineEditorScreenState extends State<RoutineEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _id;
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late int _prepTime;
  late int _workTime;
  late int _restTime;
  late int _rounds;
  late int _sets;
  late int _setRestTime;
  bool _isEditing = false;
  WorkoutRoutine? _originalRoutine;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final String? routineId = ModalRoute.of(context)!.settings.arguments as String?;
    if (routineId != null && !_isEditing) {
      final appStateManager = InheritedAppStateManager.of(context);
      _originalRoutine = appStateManager.routines.firstWhere((r) => r.id == routineId);
      _id = _originalRoutine!.id;
      _nameController.text = _originalRoutine!.name;
      _descriptionController.text = _originalRoutine!.description;
      _prepTime = _originalRoutine!.prepTime;
      _workTime = _originalRoutine!.workTime;
      _restTime = _originalRoutine!.restTime;
      _rounds = _originalRoutine!.rounds;
      _sets = _originalRoutine!.sets;
      _setRestTime = _originalRoutine!.setRestTime;
      _isEditing = true;
    } else if (routineId == null && !_isEditing) {
      // New routine
      _id = const Uuid().generateV4();
      _prepTime = 10;
      _workTime = 30;
      _restTime = 10;
      _rounds = 3;
      _sets = 3;
      _setRestTime = 60;
      _isEditing = false;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _saveRoutine() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      final appStateManager = InheritedAppStateManager.of(context);

      final newRoutine = WorkoutRoutine(
        id: _id,
        name: _nameController.text,
        description: _descriptionController.text,
        prepTime: _prepTime,
        workTime: _workTime,
        restTime: _restTime,
        rounds: _rounds,
        sets: _sets,
        setRestTime: _setRestTime,
        createdAt: _originalRoutine?.createdAt ?? DateTime.now(),
        lastUsed: _originalRoutine?.lastUsed,
        totalUses: _originalRoutine?.totalUses ?? 0,
      );

      if (_isEditing) {
        appStateManager.updateRoutine(newRoutine);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("'${newRoutine.name}' 루틴이 업데이트되었습니다.")),
        );
      } else {
        appStateManager.addRoutine(newRoutine);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("'${newRoutine.name}' 루틴이 추가되었습니다.")),
        );
      }
      Navigator.of(context).pop();
    }
  }

  Widget _buildTimeSlider(String label, int value, ValueChanged<int> onChanged, {int min = 0, int max = 300, int divisions = 60}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: $value초', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          Slider(
            value: value.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: divisions,
            label: '$value초',
            onChanged: (double newValue) {
              setState(() {
                onChanged(newValue.toInt());
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNumberInput(String label, int value, ValueChanged<int> onChanged, {int min = 1, int max = 100}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('$label: $value회', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: value > min
                    ? () {
                        setState(() {
                          onChanged(value - 1);
                        });
                      }
                    : null,
              ),
              Text('$value', style: const TextStyle(fontSize: 18)),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: value < max
                    ? () {
                        setState(() {
                          onChanged(value + 1);
                        });
                      }
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? '루틴 편집' : '루틴 추가'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveRoutine,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: '루틴 이름',
                        hintText: '예: 빠른 HIIT',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return '루틴 이름은 필수입니다.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: '설명 (선택 사항)',
                        hintText: '예: 지방 연소를 위한 고강도 인터벌 운동',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 24),
                    _buildTimeSlider(
                      '준비 시간',
                      _prepTime,
                      (val) => _prepTime = val,
                      max: 60,
                      divisions: 12,
                    ),
                    _buildTimeSlider(
                      '운동 시간',
                      _workTime,
                      (val) => _workTime = val,
                      min: 1,
                      max: 300,
                      divisions: 59,
                    ),
                    _buildTimeSlider(
                      '휴식 시간',
                      _restTime,
                      (val) => _restTime = val,
                      max: 300,
                      divisions: 59,
                    ),
                    _buildNumberInput(
                      '라운드 수',
                      _rounds,
                      (val) => _rounds = val,
                      max: 20,
                    ),
                    _buildNumberInput(
                      '세트 수',
                      _sets,
                      (val) => _sets = val,
                      max: 20,
                    ),
                    _buildTimeSlider(
                      '세트 간 휴식 시간',
                      _setRestTime,
                      (val) => _setRestTime = val,
                      max: 600,
                      divisions: 119,
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
    );
  }
}

// Simple UUID generator
class Uuid {
  final Random _random = Random();

  String generateV4() {
    // Generate xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx
    final int special = 8 + _random.nextInt(4); // 8, 9, A, B
    return '${_bitsDigits(16, 4)}${_bitsDigits(16, 4)}-'
        '${_bitsDigits(16, 4)}-'
        '4${_bitsDigits(12, 3)}-'
        '${_printDigits(special, 1)}${_bitsDigits(12, 3)}-'
        '${_bitsDigits(16, 4)}${_bitsDigits(16, 4)}${_bitsDigits(16, 4)}';
  }

  String _bitsDigits(int bitCount, int digitCount) =>
      _printDigits(_generateBits(bitCount), digitCount);

  int _generateBits(int bitCount) => _random.nextInt(1 << bitCount);

  String _printDigits(int value, int count) =>
      value.toRadixString(16).padLeft(count, '0');
}

// --------------------------------------------------------------------------
// 화면 3: TimerScreen
// --------------------------------------------------------------------------

enum TimerPhase {
  prep,
  work,
  rest,
  setRest,
  finished,
}

class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key});

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  late WorkoutRoutine _routine;
  late AppSettings _settings;
  Timer? _timer;
  int _currentTimerValue = 0; // 초 단위
  TimerPhase _currentPhase = TimerPhase.prep;
  int _currentSet = 1;
  int _currentRound = 1;
  bool _isPaused = true; // 초기 상태는 일시정지 (시작 버튼을 눌러야 시작)
  bool _isTimerInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isTimerInitialized) {
      final String? routineId = ModalRoute.of(context)!.settings.arguments as String?;
      if (routineId == null) {
        Navigator.of(context).pop(); // 루틴 ID가 없으면 돌아가기
        return;
      }
      final appStateManager = InheritedAppStateManager.of(context);
      _routine = appStateManager.routines.firstWhere((r) => r.id == routineId);
      _settings = appStateManager.settings;

      _currentTimerValue = _routine.prepTime;
      _currentPhase = TimerPhase.prep;
      if (_routine.prepTime == 0) { // 준비 시간이 0이면 바로 운동으로 전환
        _currentPhase = TimerPhase.work;
        _currentTimerValue = _routine.workTime;
      }

      _isTimerInitialized = true;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    if (!_isPaused) return; // 이미 실행 중이면 무시
    setState(() {
      _isPaused = false;
    });

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isPaused) return; // 일시정지 상태면 타이머 진행 안 함

      setState(() {
        if (_currentTimerValue > 0) {
          _currentTimerValue--;
          _playTickSoundAndVibrate(3, _currentTimerValue); // 3, 2, 1 카운트다운
        } else {
          _moveToNextPhase();
        }
      });
    });
  }

  void _pauseTimer() {
    setState(() {
      _isPaused = true;
    });
  }

  void _skipPhase() {
    _timer?.cancel();
    _moveToNextPhase();
  }

  void _stopTimer({bool completed = false}) async {
    _timer?.cancel();
    if (completed) {
      await _updateRoutineStats();
    }
    await _showCompletionDialog(completed);
    if (mounted) {
      Navigator.of(context).popUntil(ModalRoute.withName('/routinelist'));
    }
  }

  Future<void> _updateRoutineStats() async {
    final appStateManager = InheritedAppStateManager.of(context);
    _routine = _routine.copyWith(
      lastUsed: DateTime.now(),
      totalUses: _routine.totalUses + 1,
    );
    await appStateManager.updateRoutine(_routine);
  }

  Future<void> _showCompletionDialog(bool completed) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(completed ? "운동 완료!" : "운동 중단"),
          content: Text(
            completed
                ? "'${_routine.name}' 루틴을 성공적으로 완료했습니다.\n수고하셨습니다!"
                : "'${_routine.name}' 루틴이 중단되었습니다.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text("확인"),
            ),
          ],
        );
      },
    );
  }

  void _moveToNextPhase() {
    _playPhaseChangeSoundAndVibrate();

    TimerPhase nextPhase;
    int nextTimerValue;

    switch (_currentPhase) {
      case TimerPhase.prep:
        nextPhase = TimerPhase.work;
        nextTimerValue = _routine.workTime;
        break;
      case TimerPhase.work:
        if (_routine.restTime > 0 && _currentRound < _routine.rounds) {
          nextPhase = TimerPhase.rest;
          nextTimerValue = _routine.restTime;
        } else {
          // No rest or last round
          _currentRound++;
          if (_currentRound > _routine.rounds) {
            // All rounds completed for current set
            _currentRound = 1; // Reset rounds for next set
            _currentSet++;
            if (_currentSet <= _routine.sets && _routine.setRestTime > 0) {
              nextPhase = TimerPhase.setRest;
              nextTimerValue = _routine.setRestTime;
            } else {
              // All sets completed
              nextPhase = TimerPhase.finished;
              nextTimerValue = 0;
            }
          } else {
            // Next round in current set
            nextPhase = TimerPhase.work;
            nextTimerValue = _routine.workTime;
          }
        }
        break;
      case TimerPhase.rest:
        _currentRound++;
        if (_currentRound > _routine.rounds) {
          _currentRound = 1; // Reset for next set
          _currentSet++;
          if (_currentSet <= _routine.sets && _routine.setRestTime > 0) {
            nextPhase = TimerPhase.setRest;
            nextTimerValue = _routine.setRestTime;
          } else {
            nextPhase = TimerPhase.finished;
            nextTimerValue = 0;
          }
        } else {
          nextPhase = TimerPhase.work;
          nextTimerValue = _routine.workTime;
        }
        break;
      case TimerPhase.setRest:
        _currentSet++;
        if (_currentSet > _routine.sets) {
          nextPhase = TimerPhase.finished;
          nextTimerValue = 0;
        } else {
          nextPhase = TimerPhase.work;
          nextTimerValue = _routine.workTime;
        }
        break;
      case TimerPhase.finished:
        _stopTimer(completed: true);
        return;
    }

    setState(() {
      _currentPhase = nextPhase;
      _currentTimerValue = nextTimerValue;
    });

    if (_currentPhase == TimerPhase.finished) {
      _stopTimer(completed: true);
    }
  }

  void _playPhaseChangeSoundAndVibrate() async {
    if (_settings.enableVibration) {
      HapticFeedback.heavyImpact(); // 단계 전환 시 강한 진동
    }
    if (_settings.enableSound) {
      // 실제 앱에서는 SoundPool 등의 라이브러리를 사용하여 짧은 효과음을 재생할 수 있습니다.
      // 여기서는 구현 없이 메시지만 출력합니다.
      debugPrint('Phase change sound played for $_currentPhase');
    }
  }

  void _playTickSoundAndVibrate(int threshold, int currentValue) async {
    if (currentValue > 0 && currentValue <= threshold) {
      if (_settings.enableVibration) {
        HapticFeedback.lightImpact(); // 카운트다운 시 약한 진동
      }
      if (_settings.enableSound) {
        debugPrint('Tick sound played: $currentValue');
      }
    }
  }

  Color _getPhaseColor(TimerPhase phase) {
    switch (phase) {
      case TimerPhase.prep:
        return Colors.blue.shade300;
      case TimerPhase.work:
        return Colors.green.shade400;
      case TimerPhase.rest:
        return Colors.orange.shade300;
      case TimerPhase.setRest:
        return Colors.purple.shade300;
      case TimerPhase.finished:
        return Colors.grey.shade400;
    }
  }

  String _getPhaseText(TimerPhase phase) {
    switch (phase) {
      case TimerPhase.prep:
        return '준비';
      case TimerPhase.work:
        return '운동';
      case TimerPhase.rest:
        return '휴식';
      case TimerPhase.setRest:
        return '세트 휴식';
      case TimerPhase.finished:
        return '완료';
    }
  }

  double _getPhaseProgress() {
    int totalTimeForCurrentPhase = 0;
    switch (_currentPhase) {
      case TimerPhase.prep:
        totalTimeForCurrentPhase = _routine.prepTime;
        break;
      case TimerPhase.work:
        totalTimeForCurrentPhase = _routine.workTime;
        break;
      case TimerPhase.rest:
        totalTimeForCurrentPhase = _routine.restTime;
        break;
      case TimerPhase.setRest:
        totalTimeForCurrentPhase = _routine.setRestTime;
        break;
      case TimerPhase.finished:
        return 1.0;
    }
    if (totalTimeForCurrentPhase == 0) return 1.0; // Prevent division by zero
    return (totalTimeForCurrentPhase - _currentTimerValue) / totalTimeForCurrentPhase;
  }

  String _formatTime(int seconds) {
    final int minutes = seconds ~/ 60;
    final int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (!_isTimerInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final totalSets = _routine.sets;
    final totalRoundsPerSet = _routine.rounds;

    return PopScope(
      canPop: false,
      onPopInvoked: (bool didPop) async {
        if (didPop) return;
        final bool shouldQuit = await showDialog(
          context: context,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              title: const Text("운동 종료 확인"),
              content: const Text("운동을 종료하시겠습니까? 진행 상황이 저장되지 않습니다."),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text("취소"),
                ),
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text("종료"),
                ),
              ],
            );
          },
        );
        if (shouldQuit && mounted) {
          _stopTimer();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_routine.name),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              final bool shouldQuit = await showDialog(
                context: context,
                builder: (BuildContext dialogContext) {
                  return AlertDialog(
                    title: const Text("운동 종료 확인"),
                    content: const Text("운동을 종료하시겠습니까? 진행 상황이 저장되지 않습니다."),
                    actions: <Widget>[
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: const Text("취소"),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: const Text("종료"),
                      ),
                    ],
                  );
                },
              );
              if (shouldQuit && mounted) {
                _stopTimer();
              }
            },
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: Container(
                color: _getPhaseColor(_currentPhase),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _getPhaseText(_currentPhase),
                      style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _formatTime(_currentTimerValue),
                      style: const TextStyle(
                        fontSize: 96,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFeatures: [FontFeature.tabularFigures()], // 고정 폭 숫자
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Set $_currentSet/$totalSets, Round $_currentRound/$totalRoundsPerSet',
                      style: const TextStyle(fontSize: 28, color: Colors.white70),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      height: 10,
                      width: MediaQuery.of(context).size.width * 0.8,
                      child: LinearProgressIndicator(
                        value: _getPhaseProgress(),
                        backgroundColor: Colors.white30,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 48),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.stop, size: 48),
                          color: Colors.white,
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (BuildContext dialogContext) {
                                return AlertDialog(
                                  title: const Text("운동 중단"),
                                  content: const Text("정말 운동을 중단하시겠습니까?"),
                                  actions: <Widget>[
                                    TextButton(
                                      onPressed: () => Navigator.of(dialogContext).pop(false),
                                      child: const Text("취소"),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.of(dialogContext).pop(true),
                                      child: const Text("중단"),
                                    ),
                                  ],
                                );
                              },
                            ).then((value) {
                              if (value == true) {
                                _stopTimer();
                              }
                            });
                          },
                        ),
                        const SizedBox(width: 32),
                        IconButton(
                          icon: Icon(_isPaused ? Icons.play_arrow : Icons.pause, size: 64),
                          color: Colors.white,
                          onPressed: () {
                            if (_isPaused) {
                              _startTimer();
                            } else {
                              _pauseTimer();
                            }
                          },
                        ),
                        const SizedBox(width: 32),
                        IconButton(
                          icon: const Icon(Icons.skip_next, size: 48),
                          color: Colors.white,
                          onPressed: _skipPhase,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const BannerAdWidget(),
          ],
        ),
      ),
    );
  }
}