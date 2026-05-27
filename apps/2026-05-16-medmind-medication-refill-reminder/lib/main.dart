import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:math';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MedMind',
      theme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeScreen(),
        '/addMedication': (context) => const AddMedicationScreen(),
        '/medicationDetail': (context) => const MedicationDetailScreen(),
        '/history': (context) => const HistoryScreen(),
      },
    );
  }
}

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
      size: AdSize.banner,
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
          // ignore: avoid_print
          print('BannerAd failed to load: $err');
        },
      ),
    )..load();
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
    } else {
      return const SizedBox.shrink();
    }
  }
}

class Medication {
  String id;
  String name;
  String dosage; // 예: "1정", "5ml"
  int stock; // 현재 재고량
  int refillThreshold; // 재고가 이 값 이하로 떨어지면 리필 알림
  List<TimeOfDay> reminderTimes;
  List<int> reminderDays; // 0:월, 1:화, ..., 6:일
  DateTime startDate;
  DateTime? endDate;
  String notes;
  List<TakenRecord> history;

  Medication({
    required this.id,
    required this.name,
    required this.dosage,
    this.stock = 0,
    this.refillThreshold = 5,
    required this.reminderTimes,
    this.reminderDays = const [0, 1, 2, 3, 4, 5, 6],
    required this.startDate,
    this.endDate,
    this.notes = '',
    this.history = const [],
  });

  factory Medication.fromJson(Map<String, dynamic> json) {
    return Medication(
      id: json['id'] as String,
      name: json['name'] as String,
      dosage: json['dosage'] as String,
      stock: json['stock'] as int,
      refillThreshold: json['refillThreshold'] as int,
      reminderTimes: (json['reminderTimes'] as List)
          .map((e) => TimeOfDay(
              hour: e['hour'] as int, minute: e['minute'] as int))
          .toList(),
      reminderDays: (json['reminderDays'] as List)
          .map((e) => e as int)
          .toList(),
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: json['endDate'] != null
          ? DateTime.parse(json['endDate'] as String)
          : null,
      notes: json['notes'] as String,
      history: (json['history'] as List)
          .map((e) => TakenRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'dosage': dosage,
      'stock': stock,
      'refillThreshold': refillThreshold,
      'reminderTimes': reminderTimes
          .map((e) => {'hour': e.hour, 'minute': e.minute})
          .toList(),
      'reminderDays': reminderDays,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'notes': notes,
      'history': history.map((e) => e.toJson()).toList(),
    };
  }

  // 복용했을 때 재고 감소
  void takeMedication() {
    if (stock > 0) {
      stock--;
      history = List.from(history)..add(TakenRecord(takenAt: DateTime.now()));
    }
  }

  // 리필 시 재고 추가
  void refillMedication(int amount) {
    if (amount > 0) {
      stock += amount;
    }
  }

  // 오늘 복용해야 할 시간 목록
  List<TimeOfDay> get todayReminderTimes {
    final now = DateTime.now();
    final todayWeekday = now.weekday == 7 ? 6 : now.weekday - 1; // Dart weekday: 1(월)-7(일) -> 0(월)-6(일)
    if (reminderDays.contains(todayWeekday)) {
      return reminderTimes;
    }
    return [];
  }
}

class TakenRecord {
  DateTime takenAt;

  TakenRecord({required this.takenAt});

  factory TakenRecord.fromJson(Map<String, dynamic> json) {
    return TakenRecord(
      takenAt: DateTime.parse(json['takenAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'takenAt': takenAt.toIso8601String(),
    };
  }
}

class SharedPreferencesHelper {
  static const String _medicationsKey = 'medications';

  static Future<List<Medication>> loadMedications() async {
    final prefs = await SharedPreferences.getInstance();
    final String? medicationsJson = prefs.getString(_medicationsKey);
    if (medicationsJson != null) {
      final List<dynamic> jsonList = jsonDecode(medicationsJson);
      return jsonList
          .map((json) => Medication.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  static Future<void> saveMedications(List<Medication> medications) async {
    final prefs = await SharedPreferences.getInstance();
    final String medicationsJson =
        jsonEncode(medications.map((med) => med.toJson()).toList());
    await prefs.setString(_medicationsKey, medicationsJson);
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Medication> _medications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMedications();
  }

  Future<void> _loadMedications() async {
    setState(() {
      _isLoading = true;
    });
    _medications = await SharedPreferencesHelper.loadMedications();
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _saveMedications() async {
    await SharedPreferencesHelper.saveMedications(_medications);
  }

  Future<void> _deleteMedication(String id) async {
    setState(() {
      _medications.removeWhere((med) => med.id == id);
    });
    await _saveMedications();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('약이 삭제되었습니다.')),
      );
    }
  }

  void _markAsTaken(Medication medication) {
    setState(() {
      medication.takeMedication();
    });
    _saveMedications();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${medication.name} 복용 완료!')),
      );
    }
  }

  void _showRefillDialog(Medication medication) {
    final TextEditingController amountController = TextEditingController();
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('${medication.name} 리필'),
          content: TextField(
            controller: amountController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: '리필 수량',
              border: OutlineInputBorder(),
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            FilledButton(
              child: const Text('리필'),
              onPressed: () {
                final int? amount = int.tryParse(amountController.text);
                if (amount != null && amount > 0) {
                  setState(() {
                    medication.refillMedication(amount);
                  });
                  _saveMedications();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${medication.name} ${amount}개 리필 완료!')),
                    );
                  }
                  Navigator.of(context).pop();
                } else {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('유효한 수량을 입력해주세요.')),
                    );
                  }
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('MedMind'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.pushNamed(context, '/history', arguments: _medications);
            },
            tooltip: '복용 기록',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _medications.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.medical_services_outlined, size: 80, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        '등록된 약이 없습니다.',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '새로운 약을 추가하여 관리해보세요!',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: _medications.length,
                  itemBuilder: (context, index) {
                    final medication = _medications[index];
                    final bool needsRefill = medication.stock <= medication.refillThreshold;
                    final List<TimeOfDay> todayReminders = medication.todayReminderTimes;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16.0),
                      elevation: needsRefill ? 4 : 2,
                      color: needsRefill ? Theme.of(context).colorScheme.errorContainer : null,
                      child: InkWell(
                        onTap: () async {
                          final updatedMedication = await Navigator.pushNamed(
                            context,
                            '/medicationDetail',
                            arguments: medication,
                          ) as Medication?;
                          if (updatedMedication != null) {
                            setState(() {
                              final medIndex = _medications.indexWhere((m) => m.id == updatedMedication.id);
                              if (medIndex != -1) {
                                _medications[medIndex] = updatedMedication;
                              }
                            });
                            _saveMedications();
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      medication.name,
                                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: needsRefill ? Theme.of(context).colorScheme.onErrorContainer : null,
                                          ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (needsRefill)
                                    Chip(
                                      label: Text('리필 필요!', style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer)),
                                      backgroundColor: Theme.of(context).colorScheme.error,
                                      labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text('복용량: ${medication.dosage}', style: Theme.of(context).textTheme.bodyMedium),
                              Text('남은 재고: ${medication.stock}개', style: Theme.of(context).textTheme.bodyMedium),
                              if (todayReminders.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  '오늘 복용 시간: ${todayReminders.map((t) => t.format(context)).join(', ')}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (medication.stock > 0)
                                    OutlinedButton.icon(
                                      icon: const Icon(Icons.check),
                                      label: const Text('복용'),
                                      onPressed: () => _markAsTaken(medication),
                                    ),
                                  const SizedBox(width: 8),
                                  FilledButton.icon(
                                    icon: const Icon(Icons.add),
                                    label: const Text('리필'),
                                    onPressed: () => _showRefillDialog(medication),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final newMedication = await Navigator.pushNamed(context, '/addMedication') as Medication?;
          if (newMedication != null) {
            setState(() {
              _medications.add(newMedication);
            });
            await _saveMedications();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${newMedication.name}이(가) 추가되었습니다.')),
              );
            }
          }
        },
        icon: const Icon(Icons.add_circle_outline),
        label: const Text('새 약 추가'),
      ),
      bottomNavigationBar: const BannerAdWidget(),
    );
  }
}

class AddMedicationScreen extends StatefulWidget {
  const AddMedicationScreen({super.key});

  @override
  State<AddMedicationScreen> createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dosageController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();
  final TextEditingController _refillThresholdController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  List<TimeOfDay> _reminderTimes = [];
  final List<bool> _selectedDays = List.filled(7, true); // Mon-Sun
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _stockController.dispose();
    _refillThresholdController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && !_reminderTimes.contains(picked)) {
      setState(() {
        _reminderTimes.add(picked);
        _reminderTimes.sort((a, b) => a.hour == b.hour ? a.minute.compareTo(b.minute) : a.hour.compareTo(b.hour));
      });
    }
  }

  Future<void> _selectDate(BuildContext context, {required bool isStartDate}) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? _startDate : (_endDate ?? _startDate),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(_startDate)) {
            _endDate = picked; // Start date can't be after end date
          }
        } else {
          _endDate = picked;
          if (_endDate!.isBefore(_startDate)) {
            _startDate = picked; // End date can't be before start date
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('새 약 추가'),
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
                  labelText: '약 이름',
                  hintText: '예: 타이레놀',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '약 이름을 입력해주세요.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dosageController,
                decoration: const InputDecoration(
                  labelText: '복용량',
                  hintText: '예: 1정, 5ml',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '복용량을 입력해주세요.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _stockController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '초기 재고량',
                  hintText: '예: 30',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty || int.tryParse(value) == null) {
                    return '유효한 숫자를 입력해주세요.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _refillThresholdController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '리필 알림 임계값',
                  hintText: '재고가 이 값 이하일 때 알림 (예: 5)',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty || int.tryParse(value) == null) {
                    return '유효한 숫자를 입력해주세요.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('복용 시작일'),
                subtitle: Text('${_startDate.toLocal()}'.split(' ')[0]),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _selectDate(context, isStartDate: true),
              ),
              ListTile(
                title: const Text('복용 종료일 (선택)'),
                subtitle: Text(_endDate != null ? '${_endDate!.toLocal()}'.split(' ')[0] : '설정 안 함'),
                trailing: _endDate != null
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _endDate = null;
                          });
                        },
                      )
                    : const Icon(Icons.calendar_today),
                onTap: () => _selectDate(context, isStartDate: false),
              ),
              const SizedBox(height: 16),
              Text('복용 시간', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8.0,
                runSpacing: 4.0,
                children: _reminderTimes
                    .map((time) => Chip(
                          label: Text(time.format(context)),
                          onDeleted: () {
                            setState(() {
                              _reminderTimes.remove(time);
                            });
                          },
                        ))
                    .toList(),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _selectTime(context),
                  icon: const Icon(Icons.add_alarm),
                  label: const Text('복용 시간 추가'),
                ),
              ),
              const SizedBox(height: 16),
              Text('복용 요일', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ToggleButtons(
                isSelected: _selectedDays,
                onPressed: (index) {
                  setState(() {
                    _selectedDays[index] = !_selectedDays[index];
                  });
                },
                borderRadius: BorderRadius.circular(8.0),
                children: const <Widget>[
                  Text('월'),
                  Text('화'),
                  Text('수'),
                  Text('목'),
                  Text('금'),
                  Text('토'),
                  Text('일'),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: '메모 (선택 사항)',
                  hintText: '특별한 지침, 주의사항 등을 기록하세요.',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      if (_reminderTimes.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('복용 시간을 최소 하나 이상 추가해주세요.')),
                        );
                        return;
                      }
                      final List<int> selectedDaysIndices = [];
                      for (int i = 0; i < _selectedDays.length; i++) {
                        if (_selectedDays[i]) {
                          selectedDaysIndices.add(i);
                        }
                      }
                      if (selectedDaysIndices.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('복용 요일을 최소 하나 이상 선택해주세요.')),
                        );
                        return;
                      }

                      final newMedication = Medication(
                        id: DateTime.now().millisecondsSinceEpoch.toString(), // Unique ID
                        name: _nameController.text,
                        dosage: _dosageController.text,
                        stock: int.parse(_stockController.text),
                        refillThreshold: int.parse(_refillThresholdController.text),
                        reminderTimes: _reminderTimes,
                        reminderDays: selectedDaysIndices,
                        startDate: _startDate,
                        endDate: _endDate,
                        notes: _notesController.text,
                      );
                      Navigator.pop(context, newMedication);
                    }
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('약 저장'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    textStyle: const TextStyle(fontSize: 18),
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

class MedicationDetailScreen extends StatefulWidget {
  const MedicationDetailScreen({super.key});

  @override
  State<MedicationDetailScreen> createState() => _MedicationDetailScreenState();
}

class _MedicationDetailScreenState extends State<MedicationDetailScreen> {
  late Medication _medication;
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _dosageController;
  late TextEditingController _stockController;
  late TextEditingController _refillThresholdController;
  late TextEditingController _notesController;

  List<TimeOfDay> _reminderTimes = [];
  List<bool> _selectedDays = List.filled(7, false); // Mon-Sun
  late DateTime _startDate;
  DateTime? _endDate;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.of(context)!.settings.arguments != null) {
      _medication = ModalRoute.of(context)!.settings.arguments as Medication;
      _nameController = TextEditingController(text: _medication.name);
      _dosageController = TextEditingController(text: _medication.dosage);
      _stockController = TextEditingController(text: _medication.stock.toString());
      _refillThresholdController = TextEditingController(text: _medication.refillThreshold.toString());
      _notesController = TextEditingController(text: _medication.notes);
      _reminderTimes = List.from(_medication.reminderTimes);
      _startDate = _medication.startDate;
      _endDate = _medication.endDate;

      for (int i = 0; i < _selectedDays.length; i++) {
        _selectedDays[i] = _medication.reminderDays.contains(i);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _stockController.dispose();
    _refillThresholdController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && !_reminderTimes.contains(picked)) {
      setState(() {
        _reminderTimes.add(picked);
        _reminderTimes.sort((a, b) => a.hour == b.hour ? a.minute.compareTo(b.minute) : a.hour.compareTo(b.hour));
      });
    }
  }

  Future<void> _selectDate(BuildContext context, {required bool isStartDate}) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? _startDate : (_endDate ?? _startDate),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(_startDate)) {
            _endDate = picked;
          }
        } else {
          _endDate = picked;
          if (_endDate!.isBefore(_startDate)) {
            _startDate = picked;
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('약 상세/수정'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            tooltip: '약 삭제',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('약 삭제'),
                  content: Text('${_medication.name}을(를) 정말 삭제하시겠습니까?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
                    FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('삭제')),
                  ],
                ),
              );
              if (confirm == true) {
                // Return null to indicate deletion, HomeScreen will handle actual removal
                Navigator.pop(context, null);
              }
            },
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
                  labelText: '약 이름',
                  hintText: '예: 타이레놀',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '약 이름을 입력해주세요.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dosageController,
                decoration: const InputDecoration(
                  labelText: '복용량',
                  hintText: '예: 1정, 5ml',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '복용량을 입력해주세요.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _stockController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '현재 재고량',
                  hintText: '예: 30',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty || int.tryParse(value) == null) {
                    return '유효한 숫자를 입력해주세요.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _refillThresholdController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '리필 알림 임계값',
                  hintText: '재고가 이 값 이하일 때 알림 (예: 5)',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty || int.tryParse(value) == null) {
                    return '유효한 숫자를 입력해주세요.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('복용 시작일'),
                subtitle: Text('${_startDate.toLocal()}'.split(' ')[0]),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _selectDate(context, isStartDate: true),
              ),
              ListTile(
                title: const Text('복용 종료일 (선택)'),
                subtitle: Text(_endDate != null ? '${_endDate!.toLocal()}'.split(' ')[0] : '설정 안 함'),
                trailing: _endDate != null
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _endDate = null;
                          });
                        },
                      )
                    : const Icon(Icons.calendar_today),
                onTap: () => _selectDate(context, isStartDate: false),
              ),
              const SizedBox(height: 16),
              Text('복용 시간', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8.0,
                runSpacing: 4.0,
                children: _reminderTimes
                    .map((time) => Chip(
                          label: Text(time.format(context)),
                          onDeleted: () {
                            setState(() {
                              _reminderTimes.remove(time);
                            });
                          },
                        ))
                    .toList(),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _selectTime(context),
                  icon: const Icon(Icons.add_alarm),
                  label: const Text('복용 시간 추가'),
                ),
              ),
              const SizedBox(height: