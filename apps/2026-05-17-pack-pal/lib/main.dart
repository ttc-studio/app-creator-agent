import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
      title: 'PackPal',
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeScreen(),
        '/create_travel': (context) => const CreateTravelScreen(),
        '/packing_list': (context) => const PackingListScreen(),
        '/templates': (context) => const TemplatesScreen(),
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
    _loadAd();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  void _loadAd() {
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
          // debugPrint('BannerAd failed to load: $err');
        },
      ),
    )..load();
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

// Data Models
enum TravelType {
  camping,
  business,
  beach,
  city,
  hiking,
  winter,
  other,
}

extension TravelTypeExtension on TravelType {
  String get name {
    switch (this) {
      case TravelType.camping:
        return '캠핑';
      case TravelType.business:
        return '비즈니스';
      case TravelType.beach:
        return '해변';
      case TravelType.city:
        return '도시';
      case TravelType.hiking:
        return '하이킹';
      case TravelType.winter:
        return '겨울';
      case TravelType.other:
        return '기타';
    }
  }

  IconData get icon {
    switch (this) {
      case TravelType.camping:
        return Icons.camping;
      case TravelType.business:
        return Icons.business_center;
      case TravelType.beach:
        return Icons.beach_access;
      case TravelType.city:
        return Icons.location_city;
      case TravelType.hiking:
        return Icons.hiking;
      case TravelType.winter:
        return Icons.ac_unit;
      case TravelType.other:
        return Icons.luggage;
    }
  }
}

class PackingItem {
  String name;
  bool isChecked;
  int quantity;

  PackingItem({required this.name, this.isChecked = false, this.quantity = 1});

  factory PackingItem.fromJson(Map<String, dynamic> json) {
    return PackingItem(
      name: json['name'] as String,
      isChecked: json['isChecked'] as bool,
      quantity: json['quantity'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'isChecked': isChecked,
      'quantity': quantity,
    };
  }
}

class Travel {
  String id;
  String title;
  TravelType type;
  DateTime startDate;
  DateTime endDate;
  List<PackingItem> items;

  Travel({
    required this.id,
    required this.title,
    required this.type,
    required this.startDate,
    required this.endDate,
    this.items = const [],
  });

  factory Travel.fromJson(Map<String, dynamic> json) {
    return Travel(
      id: json['id'] as String,
      title: json['title'] as String,
      type: TravelType.values.firstWhere((e) => e.toString() == 'TravelType.${json['type']}'),
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      items: (json['items'] as List<dynamic>)
          .map((e) => PackingItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'type': type.name,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'items': items.map((e) => e.toJson()).toList(),
    };
  }
}

// SharedPreferences Helper
class SharedPreferencesHelper {
  static const String _travelsKey = 'pack_pal_travels';

  static Future<List<Travel>> loadTravels() async {
    final prefs = await SharedPreferences.getInstance();
    final String? travelsJson = prefs.getString(_travelsKey);
    if (travelsJson != null) {
      final List<dynamic> decoded = json.decode(travelsJson) as List<dynamic>;
      return decoded.map((e) => Travel.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  static Future<void> saveTravels(List<Travel> travels) async {
    final prefs = await SharedPreferences.getInstance();
    final String travelsJson = json.encode(travels.map((e) => e.toJson()).toList());
    await prefs.setString(_travelsKey, travelsJson);
  }
}

// HomeScreen
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Travel> _travels = [];

  @override
  void initState() {
    super.initState();
    _loadTravels();
  }

  Future<void> _loadTravels() async {
    final loadedTravels = await SharedPreferencesHelper.loadTravels();
    setState(() {
      _travels = loadedTravels;
    });
  }

  Future<void> _addOrUpdateTravel(Travel travel) async {
    setState(() {
      int index = _travels.indexWhere((t) => t.id == travel.id);
      if (index != -1) {
        _travels[index] = travel;
      } else {
        _travels.add(travel);
      }
    });
    await SharedPreferencesHelper.saveTravels(_travels);
    _loadTravels(); // Reload to ensure order/consistency if needed, though not strictly required for updates
  }

  Future<void> _deleteTravel(String travelId) async {
    setState(() {
      _travels.removeWhere((travel) => travel.id == travelId);
    });
    await SharedPreferencesHelper.saveTravels(_travels);
    _loadTravels();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PackPal: 여행 목록'),
        actions: [
          IconButton(
            icon: const Icon(Icons.palette),
            onPressed: () {
              // Toggle theme logic can be added here if not using ThemeMode.system
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _travels.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.luggage, size: 80, color: Colors.grey.withOpacity(0.5)),
                        const SizedBox(height: 16),
                        Text(
                          '아직 여행 계획이 없어요!\n새로운 여행을 만들어보세요.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18, color: Colors.grey.withOpacity(0.8)),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8.0),
                    itemCount: _travels.length,
                    itemBuilder: (context, index) {
                      final travel = _travels[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8.0),
                        child: InkWell(
                          onTap: () async {
                            final updatedTravel = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PackingListScreen(travel: travel),
                              ),
                            );
                            if (updatedTravel != null && updatedTravel is Travel) {
                              _addOrUpdateTravel(updatedTravel);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              children: [
                                Icon(travel.type.icon, size: 40, color: Theme.of(context).primaryColor),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        travel.title,
                                        style: Theme.of(context).textTheme.headlineSmall,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${travel.type.name} • ${travel.startDate.toLocal().toString().split(' ')[0]} ~ ${travel.endDate.toLocal().toString().split(' ')[0]}',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                      const SizedBox(height: 4),
                                      LinearProgressIndicator(
                                        value: travel.items.isEmpty ? 0 : travel.items.where((item) => item.isChecked).length / travel.items.length,
                                        color: Theme.of(context).colorScheme.tertiary,
                                        backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${travel.items.where((item) => item.isChecked).length} / ${travel.items.length} 아이템 체크 완료',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () async {
                                    final updatedTravel = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => CreateTravelScreen(existingTravel: travel),
                                      ),
                                    );
                                    if (updatedTravel != null && updatedTravel is Travel) {
                                      _addOrUpdateTravel(updatedTravel);
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete, color: Theme.of(context).colorScheme.error),
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('여행 삭제'),
                                        content: Text('${travel.title} 여행을 정말 삭제하시겠습니까?'),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(context),
                                            child: const Text('취소'),
                                          ),
                                          FilledButton(
                                            onPressed: () {
                                              _deleteTravel(travel.id);
                                              Navigator.pop(context);
                                            },
                                            child: const Text('삭제'),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const BannerAdWidget(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final newTravel = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CreateTravelScreen()),
          );
          if (newTravel != null && newTravel is Travel) {
            _addOrUpdateTravel(newTravel);
          }
        },
        icon: const Icon(Icons.add_road),
        label: const Text('새로운 여행'),
      ),
    );
  }
}

// CreateTravelScreen
class CreateTravelScreen extends StatefulWidget {
  final Travel? existingTravel;

  const CreateTravelScreen({super.key, this.existingTravel});

  @override
  State<CreateTravelScreen> createState() => _CreateTravelScreenState();
}

class _CreateTravelScreenState extends State<CreateTravelScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TravelType _selectedTravelType;
  late DateTime _startDate;
  late DateTime _endDate;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.existingTravel != null;
    _titleController = TextEditingController(text: widget.existingTravel?.title ?? '');
    _selectedTravelType = widget.existingTravel?.type ?? TravelType.city;
    _startDate = widget.existingTravel?.startDate ?? DateTime.now();
    _endDate = widget.existingTravel?.endDate ?? DateTime.now().add(const Duration(days: 3));

    if (_endDate.isBefore(_startDate)) {
      _endDate = _startDate.add(const Duration(days: 1));
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 5)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );
    if (picked != null && (picked.start != _startDate || picked.end != _endDate)) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  List<PackingItem> _generateDefaultItems(TravelType type) {
    switch (type) {
      case TravelType.camping:
        return [
          PackingItem(name: '텐트'),
          PackingItem(name: '침낭'),
          PackingItem(name: '랜턴'),
          PackingItem(name: '요리도구'),
          PackingItem(name: '의류 (활동복)'),
          PackingItem(name: '상비약'),
          PackingItem(name: '세면도구'),
        ];
      case TravelType.business:
        return [
          PackingItem(name: '노트북'),
          PackingItem(name: '충전기 (폰/노트북)'),
          PackingItem(name: '정장/비즈니스 캐주얼'),
          PackingItem(name: '명함'),
          PackingItem(name: '서류/태블릿'),
          PackingItem(name: '세면도구'),
        ];
      case TravelType.beach:
        return [
          PackingItem(name: '수영복'),
          PackingItem(name: '선크림'),
          PackingItem(name: '선글라스'),
          PackingItem(name: '모자'),
          PackingItem(name: '비치타월'),
          PackingItem(name: '샌들'),
          PackingItem(name: '세면도구'),
        ];
      case TravelType.city:
        return [
          PackingItem(name: '편한 신발'),
          PackingItem(name: '외투'),
          PackingItem(name: '우산'),
          PackingItem(name: '카메라'),
          PackingItem(name: '충전기'),
          PackingItem(name: '세면도구'),
        ];
      case TravelType.hiking:
        return [
          PackingItem(name: '등산화'),
          PackingItem(name: '등산복'),
          PackingItem(name: '배낭'),
          PackingItem(name: '생수'),
          PackingItem(name: '간식'),
          PackingItem(name: '구급약'),
        ];
      case TravelType.winter:
        return [
          PackingItem(name: '두꺼운 외투'),
          PackingItem(name: '목도리'),
          PackingItem(name: '장갑'),
          PackingItem(name: '모자'),
          PackingItem(name: '핫팩'),
          PackingItem(name: '보온병'),
        ];
      case TravelType.other:
        return [
          PackingItem(name: '옷'),
          PackingItem(name: '세면도구'),
          PackingItem(name: '충전기'),
          PackingItem(name: '개인 물품'),
        ];
    }
  }

  void _saveTravel() {
    if (_formKey.currentState!.validate()) {
      final String id = widget.existingTravel?.id ?? DateTime.now().millisecondsSinceEpoch.toString();
      List<PackingItem> initialItems = widget.existingTravel?.items ?? _generateDefaultItems(_selectedTravelType);

      final newTravel = Travel(
        id: id,
        title: _titleController.text,
        type: _selectedTravelType,
        startDate: _startDate,
        endDate: _endDate,
        items: initialItems,
      );
      Navigator.pop(context, newTravel);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? '여행 정보 수정' : '새로운 여행 생성'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: '여행 이름',
                  hintText: '예: 제주도 가족 여행',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '여행 이름을 입력해주세요.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              InputDecorator(
                decoration: InputDecoration(
                  labelText: '여행 유형',
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<TravelType>(
                    value: _selectedTravelType,
                    isExpanded: true,
                    onChanged: (TravelType? newValue) {
                      if (newValue != null) {
                        setState(() {
                          _selectedTravelType = newValue;
                        });
                      }
                    },
                    items: TravelType.values.map<DropdownMenuItem<TravelType>>((TravelType type) {
                      return DropdownMenuItem<TravelType>(
                        value: type,
                        child: Row(
                          children: [
                            Icon(type.icon, size: 20),
                            const SizedBox(width: 8),
                            Text(type.name),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                title: Text(
                    '여행 기간: ${_startDate.toLocal().toString().split(' ')[0]} ~ ${_endDate.toLocal().toString().split(' ')[0]}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _selectDateRange(context),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4.0),
                  side: BorderSide(color: Theme.of(context).dividerColor),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: FilledButton.icon(
                  onPressed: _saveTravel,
                  icon: Icon(_isEditing ? Icons.save : Icons.add),
                  label: Text(_isEditing ? '여행 정보 저장' : '여행 생성'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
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

// PackingListScreen
class PackingListScreen extends StatefulWidget {
  final Travel travel;

  const PackingListScreen({super.key, required this.travel});

  @override
  State<PackingListScreen> createState() => _PackingListScreenState();
}

class _PackingListScreenState extends State<PackingListScreen> {
  late Travel _currentTravel;
  final TextEditingController _itemController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _currentTravel = widget.travel;
  }

  void _addItem() {
    if (_itemController.text.isNotEmpty) {
      setState(() {
        _currentTravel.items.add(PackingItem(name: _itemController.text));
        _itemController.clear();
      });
    }
  }

  void _toggleItemChecked(int index) {
    setState(() {
      _currentTravel.items[index].isChecked = !_currentTravel.items[index].isChecked;
    });
  }

  void _deleteItem(int index) {
    setState(() {
      _currentTravel.items.removeAt(index);
    });
  }

  void _editItemQuantity(int index, int newQuantity) {
    setState(() {
      if (newQuantity > 0) {
        _currentTravel.items[index].quantity = newQuantity;
      }
    });
  }

  @override
  void dispose() {
    _itemController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        Navigator.pop(context, _currentTravel);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_currentTravel.title),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _currentTravel),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: '템플릿으로 초기화',
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('템플릿으로 초기화'),
                    content: const Text('정말 이 여행의 짐 목록을 초기화하고 현재 여행 유형의 템플릿으로 다시 생성하시겠습니까? (현재 목록은 삭제됩니다)'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('취소'),
                      ),
                      FilledButton(
                        onPressed: () {
                          setState(() {
                            _currentTravel.items = _generateDefaultItems(_currentTravel.type);
                          });
                          Navigator.pop(context);
                        },
                        child: const Text('초기화'),
                      ),
                    ],
                  ),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.dashboard),
              tooltip: '템플릿 목록',
              onPressed: () async {
                final selectedTemplate = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => TemplatesScreen()),
                );
                if (selectedTemplate != null && selectedTemplate is List<PackingItem>) {
                  setState(() {
                    _currentTravel.items.addAll(selectedTemplate.where((newItem) => !_currentTravel.items.any((existingItem) => existingItem.name == newItem.name)));
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('템플릿 항목이 추가되었습니다.')),
                  );
                }
              },
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Card(
                elevation: 0,
                color: Theme.of(context).colorScheme.surfaceVariant,
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_currentTravel.type.name, style: Theme.of(context).textTheme.labelLarge),
                          Text(
                            '${_currentTravel.startDate.toLocal().toString().split(' ')[0]} ~ ${_currentTravel.endDate.toLocal().toString().split(' ')[0]}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                      Text(
                        '${_currentTravel.items.where((item) => item.isChecked).length} / ${_currentTravel.items.length}',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: _currentTravel.items.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_box_outline_blank, size: 80, color: Colors.grey.withOpacity(0.5)),
                          const SizedBox(height: 16),
                          Text(
                            '짐 목록이 비어있습니다.\n새로운 항목을 추가하거나 템플릿을 이용해 보세요!',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 18, color: Colors.grey.withOpacity(0.8)),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _currentTravel.items.length,
                      itemBuilder: (context, index) {
                        final item = _currentTravel.items[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                          child: ListTile(
                            leading: Checkbox(
                              value: item.isChecked,
                              onChanged: (bool? value) {
                                _toggleItemChecked(index);
                              },
                            ),
                            title: Text(
                              item.name,
                              style: TextStyle(
                                decoration: item.isChecked ? TextDecoration.lineThrough : TextDecoration.none,
                                color: item.isChecked ? Colors.grey : null,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove),
                                  onPressed: item.quantity > 1
                                      ? () => _editItemQuantity(index, item.quantity - 1)
                                      : null,
                                ),
                                Text('${item.quantity}'),
                                IconButton(
                                  icon: const Icon(Icons.add),
                                  onPressed: () => _editItemQuantity(index, item.quantity + 1),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => _deleteItem(index),
                                ),
                              ],
                            ),
                            onTap: () => _toggleItemChecked(index),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _itemController,
                      decoration: const InputDecoration(
                        labelText: '새로운 짐 항목 추가',
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.backpack),
                      ),
                      onSubmitted: (_) => _addItem(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FloatingActionButton(
                    onPressed: _addItem,
                    mini: true,
                    child: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
            const BannerAdWidget(),
          ],
        ),
      ),
    );
  }

  // Helper method to generate default items based on travel type (duplicated for simplicity)
  List<PackingItem> _generateDefaultItems(TravelType type) {
    switch (type) {
      case TravelType.camping:
        return [
          PackingItem(name: '텐트'),
          PackingItem(name: '침낭'),
          PackingItem(name: '랜턴'),
          PackingItem(name: '요리도구'),
          PackingItem(name: '의류 (활동복)'),
          PackingItem(name: '상비약'),
          PackingItem(name: '세면도구'),
        ];
      case TravelType.business:
        return [
          PackingItem(name: '노트북'),
          PackingItem(name: '충전기 (폰/노트북)'),
          PackingItem(name: '정장/비즈니스 캐주얼'),
          PackingItem(name: '명함'),
          PackingItem(name: '서류/태블릿'),
          PackingItem(name: '세면도구'),
        ];
      case TravelType.beach:
        return [
          PackingItem(name: '수영복'),
          PackingItem(name: '선크림'),
          PackingItem(name: '선글라스'),
          PackingItem(name: '모자'),
          PackingItem(name: '비치타월'),
          PackingItem(name: '샌들'),
          PackingItem(name: '세면도구'),
        ];
      case TravelType.city:
        return [
          PackingItem(name: '편한 신발'),
          PackingItem(name: '외투'),
          PackingItem(name: '우산'),
          PackingItem(name: '카메라'),
          PackingItem(name: '충전기'),
          PackingItem(name: '세면도구'),
        ];
      case TravelType.hiking:
        return [
          PackingItem(name: '등산화'),
          PackingItem(name: '등산복'),
          PackingItem(name: '배낭'),
          PackingItem(name: '생수'),
          PackingItem(name: '간식'),
          PackingItem(name: '구급약'),
        ];
      case TravelType.winter:
        return [
          PackingItem(name: '두꺼운 외투'),
          PackingItem(name: '목도리'),
          PackingItem(name: '장갑'),
          PackingItem(name: '모자'),
          PackingItem(name: '핫팩'),
          PackingItem(name: '보온병'),
        ];
      case TravelType.other:
        return [
          PackingItem(name: '옷'),
          PackingItem(name: '세면도구'),
          PackingItem(name: '충전기'),
          PackingItem(name: '개인 물품'),
        ];
    }
  }
}

// TemplatesScreen
class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  TravelType _selectedTemplateType = TravelType.city;
  List<PackingItem> _selectedTemplateItems = [];

  @override
  void initState() {
    super.initState();
    _updateTemplateItems();
  }

  void _updateTemplateItems() {
    setState(() {
      _selectedTemplateItems = _generateDefaultItems(_selectedTemplateType);
    });
  }

  List<PackingItem> _generateDefaultItems(TravelType type) {
    switch (type) {
      case TravelType.camping:
        return [
          PackingItem(name: '텐트'),
          PackingItem(name: '침낭'),
          PackingItem(name: '랜턴'),
          PackingItem(name: '요리도구'),
          PackingItem(name: '의류 (활동복)'),
          PackingItem(name: '상비약'),
          PackingItem(name: '세면도구'),
          PackingItem(name: '벌레 퇴치제'),
          PackingItem(name: '선글라스'),
          PackingItem(name: '모자'),