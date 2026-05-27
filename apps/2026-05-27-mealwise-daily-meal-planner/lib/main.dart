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
      title: '밀와이즈: 일일 식단 플래너',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.green),
      initialRoute: '/mealplan',
      routes: {
        '/mealplan': (ctx) => const MealPlanScreen(),
        '/addeditmeal': (ctx) => const AddEditMealScreen(),
        '/recipelist': (ctx) => const RecipeListScreen(),
        '/addeditrecipe': (ctx) => const AddEditRecipeScreen(),
        '/shoppinglist': (ctx) => const ShoppingListScreen(),
        '/settings': (ctx) => const SettingsScreen(),
      },
    );
  }
}

class MealPlanEntry {
  final String id;
  final DateTime date;
  final String mealType;
  final String? recipeId;
  final String? customMealName;
  MealPlanEntry({required this.id, required this.date, required this.mealType, this.recipeId, this.customMealName});
  Map<String, dynamic> toJson() => {'id': id, 'date': date.toIso8601String(), 'mealType': mealType, 'recipeId': recipeId, 'customMealName': customMealName};
  factory MealPlanEntry.fromJson(Map<String, dynamic> j) => MealPlanEntry(id: j['id'], date: DateTime.parse(j['date']), mealType: j['mealType'], recipeId: j['recipeId'], customMealName: j['customMealName']);
}

class Recipe {
  final String id;
  final String name;
  final List<String> ingredients;
  final String instructions;
  final String? notes;
  final String? imageUrl;
  bool isFavorite;
  Recipe({required this.id, required this.name, required this.ingredients, required this.instructions, this.notes, this.imageUrl, this.isFavorite = false});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'ingredients': ingredients, 'instructions': instructions, 'notes': notes, 'imageUrl': imageUrl, 'isFavorite': isFavorite};
  factory Recipe.fromJson(Map<String, dynamic> j) => Recipe(id: j['id'], name: j['name'], ingredients: List<String>.from(j['ingredients']), instructions: j['instructions'], notes: j['notes'], imageUrl: j['imageUrl'], isFavorite: j['isFavorite'] ?? false);
}

class ShoppingListItem {
  final String id;
  String name;
  String quantity;
  bool isCompleted;
  final String? sourceRecipeId;
  ShoppingListItem({required this.id, required this.name, required this.quantity, this.isCompleted = false, this.sourceRecipeId});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'quantity': quantity, 'isCompleted': isCompleted, 'sourceRecipeId': sourceRecipeId};
  factory ShoppingListItem.fromJson(Map<String, dynamic> j) => ShoppingListItem(id: j['id'], name: j['name'], quantity: j['quantity'], isCompleted: j['isCompleted'] ?? false, sourceRecipeId: j['sourceRecipeId']);
}

class AppStorage {
  static const _mealsKey = 'meal_plan_entries_json';
  static const _recipesKey = 'recipes_json';
  static const _shoppingKey = 'shopping_list_json';
  static const _mealTypesKey = 'meal_types_json';

  static Future<List<MealPlanEntry>> loadMeals() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_mealsKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => MealPlanEntry.fromJson(e)).toList();
  }

  static Future<void> saveMeals(List<MealPlanEntry> meals) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_mealsKey, jsonEncode(meals.map((e) => e.toJson()).toList()));
  }

  static Future<List<Recipe>> loadRecipes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_recipesKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => Recipe.fromJson(e)).toList();
  }

  static Future<void> saveRecipes(List<Recipe> recipes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_recipesKey, jsonEncode(recipes.map((e) => e.toJson()).toList()));
  }

  static Future<List<ShoppingListItem>> loadShopping() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_shoppingKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => ShoppingListItem.fromJson(e)).toList();
  }

  static Future<void> saveShopping(List<ShoppingListItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_shoppingKey, jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  static Future<List<String>> loadMealTypes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_mealTypesKey);
    if (raw == null) return ['아침', '점심', '저녁', '간식'];
    return List<String>.from(jsonDecode(raw));
  }

  static Future<void> saveMealTypes(List<String> types) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_mealTypesKey, jsonEncode(types));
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
        onAdFailedToLoad: (ad, _) { ad.dispose(); _ad = null; },
      ),
    )..load();
  }

  @override
  void dispose() { _ad?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _ad == null) return const SizedBox.shrink();
    return SizedBox(height: _ad!.size.height.toDouble(), child: AdWidget(ad: _ad!));
  }
}

class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});
  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  List<MealPlanEntry> _meals = [];
  List<String> _mealTypes = ['아침', '점심', '저녁', '간식'];
  DateTime _weekStart = DateTime.now();
  int _navIndex = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _weekStart = now.subtract(Duration(days: now.weekday - 1));
    _load();
  }

  Future<void> _load() async {
    final meals = await AppStorage.loadMeals();
    final types = await AppStorage.loadMealTypes();
    setState(() { _meals = meals; _mealTypes = types; });
  }

  List<DateTime> get _weekDays => List.generate(7, (i) => _weekStart.add(Duration(days: i)));

  MealPlanEntry? _entryFor(DateTime date, String mealType) {
    try {
      return _meals.firstWhere((m) => m.date.year == date.year && m.date.month == date.month && m.date.day == date.day && m.mealType == mealType);
    } catch (_) { return null; }
  }

  void _openAddEdit(DateTime date, String mealType, [MealPlanEntry? existing]) async {
    await Navigator.pushNamed(context, '/addeditmeal', arguments: {'date': date.toIso8601String(), 'mealType': mealType, 'entry': existing?.toJson()});
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final days = _weekDays;
    final weekLabel = '${days.first.month}월 ${days.first.day}일 - ${days.last.month}월 ${days.last.day}일';
    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('밀와이즈', style: TextStyle(fontWeight: FontWeight.bold)),
          Text(weekLabel, style: const TextStyle(fontSize: 12)),
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.calendar_today), onPressed: () async {
            final picked = await showDatePicker(context: context, initialDate: _weekStart, firstDate: DateTime(2020), lastDate: DateTime(2030));
            if (picked != null) setState(() => _weekStart = picked.subtract(Duration(days: picked.weekday - 1)));
          }),
          IconButton(icon: const Icon(Icons.settings), onPressed: () async { await Navigator.pushNamed(context, '/settings'); _load(); }),
        ],
      ),
      body: Column(children: [
        Expanded(child: GestureDetector(
          onHorizontalDragEnd: (d) {
            if (d.primaryVelocity! < -300) setState(() => _weekStart = _weekStart.add(const Duration(days: 7)));
            if (d.primaryVelocity! > 300) setState(() => _weekStart = _weekStart.subtract(const Duration(days: 7)));
          },
          child: ListView.builder(
            itemCount: days.length,
            itemBuilder: (ctx, i) {
              final day = days[i];
              final now = DateTime.now();
              final isToday = day.year == now.year && day.month == now.month && day.day == now.day;
              const dayNames = ['월', '화', '수', '목', '금', '토', '일'];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                color: isToday ? Theme.of(context).colorScheme.primaryContainer : null,
                child: ExpansionTile(
                  title: Text('${dayNames[i]} ${day.month}/${day.day}', style: TextStyle(fontWeight: isToday ? FontWeight.bold : FontWeight.normal)),
                  initiallyExpanded: isToday,
                  children: _mealTypes.map((type) {
                    final entry = _entryFor(day, type);
                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(radius: 14, child: Text(type[0], style: const TextStyle(fontSize: 11))),
                      title: Text(type),
                      subtitle: entry != null ? Text(entry.customMealName ?? entry.recipeId ?? '', maxLines: 1, overflow: TextOverflow.ellipsis) : const Text('식사 없음', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      trailing: entry != null
                        ? Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(icon: const Icon(Icons.edit, size: 18), onPressed: () => _openAddEdit(day, type, entry)),
                            IconButton(icon: const Icon(Icons.delete_outline, size: 18), onPressed: () async {
                              setState(() => _meals.removeWhere((m) => m.id == entry.id));
                              await AppStorage.saveMeals(_meals);
                            }),
                          ])
                        : IconButton(icon: const Icon(Icons.add_circle_outline, size: 20), onPressed: () => _openAddEdit(day, type)),
                      onTap: () => _openAddEdit(day, type, entry),
                    );
                  }).toList(),
                ),
              );
            },
          ),
        )),
        const BannerAdWidget(),
      ]),
      floatingActionButton: FloatingActionButton(onPressed: () => _openAddEdit(DateTime.now(), _mealTypes.first), child: const Icon(Icons.add)),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: (i) {
          if (i == 1) Navigator.pushNamed(context, '/recipelist').then((_) => _load());
          if (i == 2) Navigator.pushNamed(context, '/shoppinglist').then((_) => _load());
          setState(() => _navIndex = i);
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month), label: '식단표'),
          BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: '레시피'),
          BottomNavigationBarItem(icon: Icon(Icons.shopping_cart), label: '쇼핑 목록'),
        ],
      ),
    );
  }
}

class AddEditMealScreen extends StatefulWidget {
  const AddEditMealScreen({super.key});
  @override
  State<AddEditMealScreen> createState() => _AddEditMealScreenState();
}

class _AddEditMealScreenState extends State<AddEditMealScreen> {
  final _nameCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  String _mealType = '아침';
  String? _selectedRecipeId;
  String? _selectedRecipeName;
  List<String> _mealTypes = ['아침', '점심', '저녁', '간식'];
  bool _initialized = false;
  MealPlanEntry? _existing;

  @override
  void dispose() { _nameCtrl.dispose(); super.dispose(); }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) { _initialized = true; _init(); }
  }

  Future<void> _init() async {
    _mealTypes = await AppStorage.loadMealTypes();
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
    if (args != null) {
      _date = DateTime.parse(args['date'] as String);
      _mealType = args['mealType'] as String;
      if (args['entry'] != null) {
        _existing = MealPlanEntry.fromJson(args['entry'] as Map<String, dynamic>);
        _nameCtrl.text = _existing!.customMealName ?? '';
        _selectedRecipeId = _existing!.recipeId;
        if (_selectedRecipeId != null) {
          final recipes = await AppStorage.loadRecipes();
          try { _selectedRecipeName = recipes.firstWhere((r) => r.id == _selectedRecipeId).name; } catch (_) {}
        }
      }
    }
    if (!_mealTypes.contains(_mealType)) _mealType = _mealTypes.first;
    setState(() {});
  }

  Future<void> _save() async {
    if (_selectedRecipeId == null && _nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('식사명을 입력하거나 레시피를 선택하세요')));
      return;
    }
    final meals = await AppStorage.loadMeals();
    final entry = MealPlanEntry(
      id: _existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      date: _date, mealType: _mealType, recipeId: _selectedRecipeId,
      customMealName: _nameCtrl.text.trim().isEmpty ? null : _nameCtrl.text.trim(),
    );
    if (_existing != null) {
      final idx = meals.indexWhere((m) => m.id == _existing!.id);
      if (idx >= 0) meals[idx] = entry; else meals.add(entry);
    } else {
      meals.removeWhere((m) => m.date.year == _date.year && m.date.month == _date.month && m.date.day == _date.day && m.mealType == _mealType);
      meals.add(entry);
    }
    await AppStorage.saveMeals(meals);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_existing == null ? '식사 추가' : '식사 편집'),
        actions: [TextButton(onPressed: _save, child: const Text('저장'))],
      ),
      body: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('날짜'),
            subtitle: Text('${_date.year}년 ${_date.month}월 ${_date.day}일'),
            trailing: const Icon(Icons.calendar_today),
            onTap: () async {
              final p = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime(2030));
              if (p != null) setState(() => _date = p);
            },
          ),
          const Divider(),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _mealTypes.contains(_mealType) ? _mealType : _mealTypes.first,
            decoration: const InputDecoration(labelText: '식사 유형', border: OutlineInputBorder()),
            items: _mealTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
            onChanged: (v) => setState(() => _mealType = v!),
          ),
          const SizedBox(height: 16),
          if (_selectedRecipeId != null)
            Card(child: ListTile(
              leading: const Icon(Icons.menu_book, color: Colors.green),
              title: Text(_selectedRecipeName ?? _selectedRecipeId!),
              subtitle: const Text('레시피 연결됨'),
              trailing: IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() { _selectedRecipeId = null; _selectedRecipeName = null; })),
            ))
          else
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: '식사명 직접 입력', hintText: '예: 제육볶음', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.menu_book),
            label: const Text('레시피에서 선택'),
            onPressed: () async {
              final result = await Navigator.pushNamed(context, '/recipelist', arguments: {'selectionMode': true});
              if (result != null && result is Map) {
                setState(() { _selectedRecipeId = result['id'] as String; _selectedRecipeName = result['name'] as String; _nameCtrl.clear(); });
              }
            },
          ),
          if (_existing != null) ...[
            const SizedBox(height: 24),
            OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () async {
                final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
                  title: const Text('식사 삭제'), content: const Text('이 식사를 삭제할까요?'),
                  actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('삭제', style: TextStyle(color: Colors.red)))],
                ));
                if (confirm == true) {
                  final meals = await AppStorage.loadMeals();
                  meals.removeWhere((m) => m.id == _existing!.id);
                  await AppStorage.saveMeals(meals);
                  if (mounted) Navigator.pop(context);
                }
              },
              child: const Text('식사 삭제'),
            ),
          ],
        ])),
        const BannerAdWidget(),
      ]),
    );
  }
}

class RecipeListScreen extends StatefulWidget {
  const RecipeListScreen({super.key});
  @override
  State<RecipeListScreen> createState() => _RecipeListScreenState();
}

class _RecipeListScreenState extends State<RecipeListScreen> {
  List<Recipe> _recipes = [];
  String _search = '';
  bool _favOnly = false;
  bool _selectionMode = false;
  int _navIndex = 1;

  @override
  void initState() { super.initState(); _load(); }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args?['selectionMode'] == true) setState(() => _selectionMode = true);
  }

  Future<void> _load() async {
    final recipes = await AppStorage.loadRecipes();
    setState(() => _recipes = recipes);
  }

  List<Recipe> get _filtered => _recipes.where((r) {
    if (_favOnly && !r.isFavorite) return false;
    if (_search.isNotEmpty && !r.name.toLowerCase().contains(_search.toLowerCase())) return false;
    return true;
  }).toList();

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return Scaffold(
      appBar: AppBar(
        title: Text(_selectionMode ? '레시피 선택' : '레시피 목록'),
        actions: [
          IconButton(icon: Icon(_favOnly ? Icons.star : Icons.star_border, color: _favOnly ? Colors.amber : null), onPressed: () => setState(() => _favOnly = !_favOnly)),
          IconButton(icon: const Icon(Icons.search), onPressed: () async {
            final c = TextEditingController(text: _search);
            final q = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
              title: const Text('레시피 검색'),
              content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: '레시피 이름')),
              actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소')), TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('검색'))],
            ));
            if (q != null) setState(() => _search = q);
          }),
        ],
      ),
      body: Column(children: [
        if (_search.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), child: Chip(label: Text('검색: $_search'), onDeleted: () => setState(() => _search = ''))),
        Expanded(child: filtered.isEmpty
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.menu_book_outlined, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              Text(_search.isNotEmpty ? '검색 결과가 없습니다' : '등록된 레시피가 없습니다', style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 8),
              const Text('+ 버튼으로 레시피를 추가하세요', style: TextStyle(color: Colors.grey, fontSize: 12)),
            ]))
          : ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (ctx, i) {
                final r = filtered[i];
                return Dismissible(
                  key: Key(r.id),
                  direction: _selectionMode ? DismissDirection.none : DismissDirection.endToStart,
                  background: Container(color: Colors.red, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 16), child: const Icon(Icons.delete, color: Colors.white)),
                  confirmDismiss: (_) => showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
                    title: const Text('레시피 삭제'), content: Text('${r.name}을(를) 삭제할까요?'),
                    actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('삭제', style: TextStyle(color: Colors.red)))],
                  )),
                  onDismissed: (_) async { _recipes.removeWhere((x) => x.id == r.id); await AppStorage.saveRecipes(_recipes); setState(() {}); },
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: ListTile(
                      leading: CircleAvatar(backgroundColor: Theme.of(context).colorScheme.primaryContainer, child: Text(r.name[0], style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer))),
                      title: Text(r.name),
                      subtitle: Text('재료 ${r.ingredients.length}가지', style: const TextStyle(fontSize: 12)),
                      trailing: _selectionMode ? const Icon(Icons.chevron_right) : Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(icon: Icon(r.isFavorite ? Icons.star : Icons.star_border, color: r.isFavorite ? Colors.amber : null, size: 20), onPressed: () async { r.isFavorite = !r.isFavorite; await AppStorage.saveRecipes(_recipes); setState(() {}); }),
                        IconButton(icon: const Icon(Icons.edit, size: 20), onPressed: () async { await Navigator.pushNamed(context, '/addeditrecipe', arguments: {'recipe': r.toJson()}); _load(); }),
                      ]),
                      onTap: _selectionMode ? () => Navigator.pop(context, {'id': r.id, 'name': r.name}) : () async { await Navigator.pushNamed(context, '/addeditrecipe', arguments: {'recipe': r.toJson()}); _load(); },
                    ),
                  ),
                );
              },
            )),
        const BannerAdWidget(),
      ]),
      floatingActionButton: _selectionMode ? null : FloatingActionButton(onPressed: () async { await Navigator.pushNamed(context, '/addeditrecipe'); _load(); }, child: const Icon(Icons.add)),
      bottomNavigationBar: _selectionMode ? null : BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: (i) {
          if (i == 0) Navigator.pushReplacementNamed(context, '/mealplan');
          if (i == 2) Navigator.pushReplacementNamed(context, '/shoppinglist');
          setState(() => _navIndex = i);
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month), label: '식단표'),
          BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: '레시피'),
          BottomNavigationBarItem(icon: Icon(Icons.shopping_cart), label: '쇼핑 목록'),
        ],
      ),
    );
  }
}

class AddEditRecipeScreen extends StatefulWidget {
  const AddEditRecipeScreen({super.key});
  @override
  State<AddEditRecipeScreen> createState() => _AddEditRecipeScreenState();
}

class _AddEditRecipeScreenState extends State<AddEditRecipeScreen> {
  final _nameCtrl = TextEditingController();
  final _instrCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _ingCtrl = TextEditingController();
  List<String> _ingredients = [];
  bool _isFavorite = false;
  Recipe? _existing;
  bool _initialized = false;

  @override
  void dispose() { _nameCtrl.dispose(); _instrCtrl.dispose(); _notesCtrl.dispose(); _ingCtrl.dispose(); super.dispose(); }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (args?['recipe'] != null) {
        _existing = Recipe.fromJson(args!['recipe'] as Map<String, dynamic>);
        _nameCtrl.text = _existing!.name;
        _instrCtrl.text = _existing!.instructions;
        _notesCtrl.text = _existing!.notes ?? '';
        _ingredients = List.from(_existing!.ingredients);
        _isFavorite = _existing!.isFavorite;
        setState(() {});
      }
    }
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('레시피 이름을 입력하세요'))); return; }
    final recipes = await AppStorage.loadRecipes();
    final recipe = Recipe(
      id: _existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameCtrl.text.trim(), ingredients: _ingredients, instructions: _instrCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(), isFavorite: _isFavorite,
    );
    if (_existing != null) {
      final idx = recipes.indexWhere((r) => r.id == _existing!.id);
      if (idx >= 0) recipes[idx] = recipe; else recipes.add(recipe);
    } else { recipes.add(recipe); }
    await AppStorage.saveRecipes(recipes);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_existing == null ? '레시피 추가' : '레시피 편집'),
        actions: [
          IconButton(icon: Icon(_isFavorite ? Icons.star : Icons.star_border, color: _isFavorite ? Colors.amber : null), onPressed: () => setState(() => _isFavorite = !_isFavorite)),
          TextButton(onPressed: _save, child: const Text('저장')),
        ],
      ),
      body: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: '레시피 이름 *', border: OutlineInputBorder())),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('재료 목록', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            Text('${_ingredients.length}가지', style: const TextStyle(color: Colors.grey, fontSize: 13)),
          ]),
          const SizedBox(height: 8),
          ..._ingredients.asMap().entries.map((e) => Card(
            child: ListTile(dense: true, title: Text(e.value), trailing: IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => _ingredients.removeAt(e.key)))),
          )),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: _ingCtrl, decoration: const InputDecoration(hintText: '재료 추가 (예: 닭가슴살 200g)', isDense: true, border: OutlineInputBorder()))),
            const SizedBox(width: 8),
            IconButton.filled(icon: const Icon(Icons.add), onPressed: () {
              if (_ingCtrl.text.trim().isNotEmpty) { setState(() { _ingredients.add(_ingCtrl.text.trim()); _ingCtrl.clear(); }); }
            }),
          ]),
          const SizedBox(height: 16),
          TextField(controller: _instrCtrl, decoration: const InputDecoration(labelText: '조리법', hintText: '조리 순서를 입력하세요', border: OutlineInputBorder()), maxLines: 5),
          const SizedBox(height: 12),
          TextField(controller: _notesCtrl, decoration: const InputDecoration(labelText: '메모 (선택)', hintText: '팁, 변형 레시피 등', border: OutlineInputBorder()), maxLines: 2),
          if (_existing != null) ...[
            const SizedBox(height: 24),
            OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () async {
                final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
                  title: const Text('레시피 삭제'), content: const Text('이 레시피를 삭제할까요?'),
                  actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('삭제', style: TextStyle(color: Colors.red)))],
                ));
                if (confirm == true) {
                  final recipes = await AppStorage.loadRecipes();
                  recipes.removeWhere((r) => r.id == _existing!.id);
                  await AppStorage.saveRecipes(recipes);
                  if (mounted) Navigator.pop(context);
                }
              },
              child: const Text('레시피 삭제'),
            ),
          ],
        ])),
        const BannerAdWidget(),
      ]),
    );
  }
}

class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({super.key});
  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  List<ShoppingListItem> _items = [];
  int _navIndex = 2;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async { final items = await AppStorage.loadShopping(); setState(() => _items = items); }
  Future<void> _save() => AppStorage.saveShopping(_items);

  Future<void> _generateFromMeals() async {
    final meals = await AppStorage.loadMeals();
    final recipes = await AppStorage.loadRecipes();
    final Map<String, String> ingToRecipe = {};
    for (final meal in meals) {
      if (meal.recipeId != null) {
        try {
          final recipe = recipes.firstWhere((r) => r.id == meal.recipeId);
          for (final ing in recipe.ingredients) ingToRecipe[ing] = recipe.id;
        } catch (_) {}
      }
    }
    final existing = await AppStorage.loadShopping();
    final existingNames = existing.map((i) => i.name.toLowerCase()).toSet();
    final toAdd = <ShoppingListItem>[];
    final rng = Random();
    for (final e in ingToRecipe.entries) {
      final parts = e.key.trim().split(RegExp(r'\s+'));
      final name = parts.first;
      final qty = parts.length > 1 ? parts.sublist(1).join(' ') : '적당량';
      if (!existingNames.contains(name.toLowerCase())) {
        toAdd.add(ShoppingListItem(id: '${DateTime.now().millisecondsSinceEpoch}${rng.nextInt(9999)}', name: name, quantity: qty, sourceRecipeId: e.value));
      }
    }
    final merged = [...existing, ...toAdd];
    await AppStorage.saveShopping(merged);
    setState(() => _items = merged);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(toAdd.isEmpty ? '새로 추가할 항목이 없습니다' : '${toAdd.length}개 항목이 추가되었습니다')));
  }

  void _showAddDialog([ShoppingListItem? existing]) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final qtyCtrl = TextEditingController(text: existing?.quantity ?? '1개');
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(existing == null ? '쇼핑 항목 추가' : '항목 편집'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: '재료명'), autofocus: true),
        const SizedBox(height: 8),
        TextField(controller: qtyCtrl, decoration: const InputDecoration(labelText: '수량 (예: 2개, 500g)')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
        TextButton(onPressed: () {
          if (nameCtrl.text.trim().isNotEmpty) {
            setState(() {
              if (existing != null) {
                existing.name = nameCtrl.text.trim();
                existing.quantity = qtyCtrl.text.trim();
              } else {
                _items.add(ShoppingListItem(id: DateTime.now().millisecondsSinceEpoch.toString(), name: nameCtrl.text.trim(), quantity: qtyCtrl.text.trim()));
              }
            });
            _save();
          }
          Navigator.pop(ctx);
        }, child: const Text('저장')),
      ],
    ));
  }

  Widget _buildTile(ShoppingListItem item) {
    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(color: Colors.red, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 16), child: const Icon(Icons.delete, color: Colors.white)),
      onDismissed: (_) async { setState(() => _items.removeWhere((i) => i.id == item.id)); await _save(); },
      child: ListTile(
        leading: Checkbox(value: item.isCompleted, onChanged: (v) async { setState(() => item.isCompleted = v!); await _save(); }),
        title: Text(item.name, style: TextStyle(decoration: item.isCompleted ? TextDecoration.lineThrough : null, color: item.isCompleted ? Colors.grey : null)),
        subtitle: Text(item.quantity, style: const TextStyle(fontSize: 12)),
        trailing: IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _showAddDialog(item)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pending = _items.where((i) => !i.isCompleted).toList();
    final completed = _items.where((i) => i.isCompleted).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text('쇼핑 목록 (${_items.length})'),
        actions: [
          IconButton(icon: const Icon(Icons.sync), tooltip: '식단에서 자동 생성', onPressed: _generateFromMeals),
          IconButton(icon: const Icon(Icons.done_all), tooltip: '완료 항목 삭제', onPressed: () async { setState(() => _items.removeWhere((i) => i.isCompleted)); await _save(); }),
        ],
      ),
      body: Column(children: [
        Expanded(child: _items.isEmpty
          ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey),
              SizedBox(height: 16), Text('쇼핑 목록이 비어있습니다', style: TextStyle(color: Colors.grey)),
              SizedBox(height: 8), Text('새로고침 버튼으로 식단에서 자동 생성하거나\n+ 버튼으로 항목을 추가하세요', style: TextStyle(color: Colors.grey, fontSize: 12), textAlign: TextAlign.center),
            ]))
          : ListView(children: [
              if (pending.isNotEmpty) ...[
                Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text('구매 예정 (${pending.length})', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 13))),
                ...pending.map(_buildTile),
              ],
              if (completed.isNotEmpty) ...[
                Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text('구매 완료 (${completed.length})', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 13))),
                ...completed.map(_buildTile),
              ],
            ]),
        ),
        const BannerAdWidget(),
      ]),
      floatingActionButton: FloatingActionButton(onPressed: () => _showAddDialog(), child: const Icon(Icons.add)),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: (i) {
          if (i == 0) Navigator.pushReplacementNamed(context, '/mealplan');
          if (i == 1) Navigator.pushReplacementNamed(context, '/recipelist');
          setState(() => _navIndex = i);
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month), label: '식단표'),
          BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: '레시피'),
          BottomNavigationBarItem(icon: Icon(Icons.shopping_cart), label: '쇼핑 목록'),
        ],
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<String> _mealTypes = [];
  final _typeCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() { _typeCtrl.dispose(); super.dispose(); }

  Future<void> _load() async { final types = await AppStorage.loadMealTypes(); setState(() => _mealTypes = types); }
  Future<void> _save() => AppStorage.saveMealTypes(_mealTypes);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('설정')),
      body: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('식사 카테고리 관리', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('식단 계획에 사용할 카테고리를 순서대로 관리하세요.', style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 16),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            onReorder: (o, n) async {
              setState(() { if (n > o) n -= 1; final item = _mealTypes.removeAt(o); _mealTypes.insert(n, item); });
              await _save();
            },
            children: _mealTypes.asMap().entries.map((e) => ListTile(
              key: Key('mt_${e.key}'),
              leading: const Icon(Icons.drag_handle),
              title: Text(e.value),
              trailing: _mealTypes.length > 1 ? IconButton(icon: const Icon(Icons.delete_outline, size: 20), onPressed: () async { setState(() => _mealTypes.removeAt(e.key)); await _save(); }) : const SizedBox.shrink(),
            )).toList(),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _typeCtrl, decoration: const InputDecoration(hintText: '새 카테고리 (예: 야식)', border: OutlineInputBorder(), isDense: true))),
            const SizedBox(width: 8),
            FilledButton(onPressed: () async {
              final t = _typeCtrl.text.trim();
              if (t.isNotEmpty && !_mealTypes.contains(t)) { setState(() => _mealTypes.add(t)); _typeCtrl.clear(); await _save(); }
            }, child: const Text('추가')),
          ]),
          const SizedBox(height: 32),
          const Divider(),
          const ListTile(leading: Icon(Icons.info_outline), title: Text('앱 정보'), subtitle: Text('밀와이즈: 일일 식단 플래너 v1.0')),
        ])),
        const BannerAdWidget(),
      ]),
    );
  }
}