import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '머니플로우: 지출 & 예산 관리',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (ctx) => const HomeScreen(),
        '/home': (ctx) => const HomeScreen(),
        '/addtransaction': (ctx) => const AddTransactionScreen(),
        '/budget': (ctx) => const BudgetScreen(),
        '/analysis': (ctx) => const AnalysisScreen(),
        '/settings': (ctx) => const SettingsScreen(),
        '/addbudget': (ctx) => const AddBudgetScreen(),
      },
    );
  }
}

class Transaction {
  final String id;
  final double amount;
  final String category;
  final DateTime date;
  final String type; // 'expense' or 'income'
  final String note;
  final bool isRecurring;
  final String? recurringId;

  Transaction({
    required this.id,
    required this.amount,
    required this.category,
    required this.date,
    required this.type,
    required this.note,
    this.isRecurring = false,
    this.recurringId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'category': category,
        'date': date.toIso8601String(),
        'type': type,
        'note': note,
        'isRecurring': isRecurring,
        'recurringId': recurringId,
      };

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
        id: json['id'],
        amount: json['amount'],
        category: json['category'],
        date: DateTime.parse(json['date']),
        type: json['type'],
        note: json['note'],
        isRecurring: json['isRecurring'] ?? false,
        recurringId: json['recurringId'],
      );

  Transaction copyWith({
    String? id,
    double? amount,
    String? category,
    DateTime? date,
    String? type,
    String? note,
    bool? isRecurring,
    String? recurringId,
  }) {
    return Transaction(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
      type: type ?? this.type,
      note: note ?? this.note,
      isRecurring: isRecurring ?? this.isRecurring,
      recurringId: recurringId ?? this.recurringId,
    );
  }
}

class Category {
  final String id;
  final String name;
  final int iconCodePoint;
  final String type; // 'expense' or 'income'

  Category({
    required this.id,
    required this.name,
    required this.iconCodePoint,
    required this.type,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'iconCodePoint': iconCodePoint,
        'type': type,
      };

  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: json['id'],
        name: json['name'],
        iconCodePoint: json['iconCodePoint'],
        type: json['type'],
      );
}

class Budget {
  final String id;
  final String categoryId;
  final double amount;
  final String period; // 'monthly' or 'weekly'
  final DateTime startDate;

  Budget({
    required this.id,
    required this.categoryId,
    required this.amount,
    required this.period,
    required this.startDate,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'categoryId': categoryId,
        'amount': amount,
        'period': period,
        'startDate': startDate.toIso8601String(),
      };

  factory Budget.fromJson(Map<String, dynamic> json) => Budget(
        id: json['id'],
        categoryId: json['categoryId'],
        amount: json['amount'],
        period: json['period'],
        startDate: DateTime.parse(json['startDate']),
      );

  Budget copyWith({
    String? id,
    String? categoryId,
    double? amount,
    String? period,
    DateTime? startDate,
  }) {
    return Budget(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      period: period ?? this.period,
      startDate: startDate ?? this.startDate,
    );
  }
}

class AppDataManager extends ChangeNotifier {
  List<Transaction> _transactions = [];
  List<Category> _categories = [];
  List<Budget> _budgets = [];
  String _currencySymbol = '₩';
  DateTime? _lastBackupDate;
  bool _initialSetupCompleted = false;

  List<Transaction> get transactions => _transactions;
  List<Category> get categories => _categories;
  List<Budget> get budgets => _budgets;
  String get currencySymbol => _currencySymbol;
  DateTime? get lastBackupDate => _lastBackupDate;
  bool get initialSetupCompleted => _initialSetupCompleted;

  AppDataManager() {
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    final prefs = await SharedPreferences.getInstance();

    _initialSetupCompleted = prefs.getBool('initial_setup_completed') ?? false;
    if (!_initialSetupCompleted) {
      await _setupInitialData();
      _initialSetupCompleted = true;
      await prefs.setBool('initial_setup_completed', true);
    }

    _currencySymbol = prefs.getString('currency_symbol') ?? '₩';
    String? backupDateString = prefs.getString('last_backup_date');
    if (backupDateString != null) {
      _lastBackupDate = DateTime.parse(backupDateString);
    }

    _transactions = (prefs.getStringList('transactions') ?? [])
        .map((e) => Transaction.fromJson(jsonDecode(e)))
        .toList();
    _categories = (prefs.getStringList('categories') ?? [])
        .map((e) => Category.fromJson(jsonDecode(e)))
        .toList();
    _budgets = (prefs.getStringList('budgets') ?? [])
        .map((e) => Budget.fromJson(jsonDecode(e)))
        .toList();

    notifyListeners();
  }

  Future<void> _saveAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'transactions', _transactions.map((e) => jsonEncode(e.toJson())).toList());
    await prefs.setStringList(
        'categories', _categories.map((e) => jsonEncode(e.toJson())).toList());
    await prefs.setStringList(
        'budgets', _budgets.map((e) => jsonEncode(e.toJson())).toList());
    await prefs.setString('currency_symbol', _currencySymbol);
    if (_lastBackupDate != null) {
      await prefs.setString('last_backup_date', _lastBackupDate!.toIso8601String());
    }
  }

  Future<void> _setupInitialData() async {
    _categories = [
      Category(
          id: 'food',
          name: '식비',
          iconCodePoint: Icons.fastfood.codePoint,
          type: 'expense'),
      Category(
          id: 'transport',
          name: '교통비',
          iconCodePoint: Icons.directions_bus.codePoint,
          type: 'expense'),
      Category(
          id: 'housing',
          name: '주거비',
          iconCodePoint: Icons.home.codePoint,
          type: 'expense'),
      Category(
          id: 'salary',
          name: '급여',
          iconCodePoint: Icons.wallet.codePoint,
          type: 'income'),
      Category(
          id: 'investment',
          name: '투자',
          iconCodePoint: Icons.trending_up.codePoint,
          type: 'income'),
    ];
    await _saveAllData();
  }

  void addTransaction(Transaction transaction) {
    _transactions.add(transaction);
    _saveAllData();
    notifyListeners();
  }

  void updateTransaction(Transaction updatedTransaction) {
    int index =
        _transactions.indexWhere((tx) => tx.id == updatedTransaction.id);
    if (index != -1) {
      _transactions[index] = updatedTransaction;
      _saveAllData();
      notifyListeners();
    }
  }

  void deleteTransaction(String id) {
    _transactions.removeWhere((tx) => tx.id == id);
    _saveAllData();
    notifyListeners();
  }

  void addCategory(Category category) {
    _categories.add(category);
    _saveAllData();
    notifyListeners();
  }

  void updateCategory(Category updatedCategory) {
    int index = _categories.indexWhere((cat) => cat.id == updatedCategory.id);
    if (index != -1) {
      _categories[index] = updatedCategory;
      _saveAllData();
      notifyListeners();
    }
  }

  void deleteCategory(String id) {
    _categories.removeWhere((cat) => cat.id == id);
    _saveAllData();
    notifyListeners();
  }

  void addBudget(Budget budget) {
    _budgets.add(budget);
    _saveAllData();
    notifyListeners();
  }

  void updateBudget(Budget updatedBudget) {
    int index = _budgets.indexWhere((b) => b.id == updatedBudget.id);
    if (index != -1) {
      _budgets[index] = updatedBudget;
      _saveAllData();
      notifyListeners();
    }
  }

  void deleteBudget(String id) {
    _budgets.removeWhere((b) => b.id == id);
    _saveAllData();
    notifyListeners();
  }

  void setCurrencySymbol(String symbol) {
    _currencySymbol = symbol;
    _saveAllData();
    notifyListeners();
  }

  void setLastBackupDate(DateTime date) {
    _lastBackupDate = date;
    _saveAllData();
    notifyListeners();
  }

  double getTotalBalance() {
    double totalIncome = _transactions
        .where((tx) => tx.type == 'income')
        .fold(0.0, (sum, tx) => sum + tx.amount);
    double totalExpense = _transactions
        .where((tx) => tx.type == 'expense')
        .fold(0.0, (sum, tx) => sum + tx.amount);
    return totalIncome - totalExpense;
  }

  double getMonthlyIncome(DateTime month) {
    return _transactions
        .where((tx) =>
            tx.type == 'income' &&
            tx.date.year == month.year &&
            tx.date.month == month.month)
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  double getMonthlyExpense(DateTime month) {
    return _transactions
        .where((tx) =>
            tx.type == 'expense' &&
            tx.date.year == month.year &&
            tx.date.month == month.month)
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  List<Transaction> getRecentTransactions({int count = 10}) {
    List<Transaction> sortedTransactions = List.from(_transactions);
    sortedTransactions.sort((a, b) => b.date.compareTo(a.date));
    return sortedTransactions.take(count).toList();
  }

  Category? getCategoryById(String categoryId) {
    return _categories.firstWhereOrNull((cat) => cat.id == categoryId);
  }

  List<BudgetProgress> getBudgetProgress(DateTime month) {
    List<BudgetProgress> progressList = [];
    for (var budget in _budgets) {
      if (budget.period == 'monthly' &&
          budget.startDate.year == month.year &&
          budget.startDate.month == month.month) {
        double spentAmount = _transactions
            .where((tx) =>
                tx.type == 'expense' &&
                tx.category == budget.categoryId &&
                tx.date.year == month.year &&
                tx.date.month == month.month)
            .fold(0.0, (sum, tx) => sum + tx.amount);
        progressList.add(BudgetProgress(
          budget: budget,
          spentAmount: spentAmount,
          category: getCategoryById(budget.categoryId),
        ));
      }
    }
    return progressList;
  }

  Map<String, double> getCategoryExpense(DateTime? startDate, DateTime? endDate) {
    Map<String, double> categoryExpense = {};
    _transactions
        .where((tx) =>
            tx.type == 'expense' &&
            (startDate == null || tx.date.isAfter(startDate.subtract(Duration(days: 1)))) &&
            (endDate == null || tx.date.isBefore(endDate.add(Duration(days: 1)))))
        .forEach((tx) {
      categoryExpense.update(tx.category, (value) => value + tx.amount,
          ifAbsent: () => tx.amount);
    });
    return categoryExpense;
  }

  Map<DateTime, double> getMonthlyTotal(String type, DateTime? startDate, DateTime? endDate) {
    Map<DateTime, double> monthlyTotals = {};
    _transactions
        .where((tx) =>
            tx.type == type &&
            (startDate == null || tx.date.isAfter(startDate.subtract(Duration(days: 1)))) &&
            (endDate == null || tx.date.isBefore(endDate.add(Duration(days: 1)))))
        .forEach((tx) {
      DateTime monthStart = DateTime(tx.date.year, tx.date.month);
      monthlyTotals.update(monthStart, (value) => value + tx.amount,
          ifAbsent: () => tx.amount);
    });
    return monthlyTotals;
  }
}

extension ListExtension<T> on List<T> {
  T? firstWhereOrNull(bool Function(T element) test) {
    for (var element in this) {
      if (test(element)) {
        return element;
      }
    }
    return null;
  }
}

class BudgetProgress {
  final Budget budget;
  final double spentAmount;
  final Category? category;

  BudgetProgress({
    required this.budget,
    required this.spentAmount,
    required this.category,
  });

  double get progress => (spentAmount / budget.amount).clamp(0.0, 1.0);
  bool get isOverBudget => spentAmount > budget.amount;
}

class AppDataProvider extends InheritedNotifier<AppDataManager> {
  const AppDataProvider({
    super.key,
    required AppDataManager notifier,
    required Widget child,
  }) : super(notifier: notifier, child: child);

  static AppDataManager of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AppDataProvider>()!
        .notifier!;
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
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, err) {
          ad.dispose();
          setState(() {
            _isAdLoaded = false;
          });
        },
        onAdOpened: (ad) {},
        onAdClosed: (ad) {},
        onAdImpression: (ad) {},
      ),
    );
    _bannerAd!.load();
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppDataProvider.of(context)._loadAllData();
    });
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    _pageController.jumpToPage(index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('머니플로우: 지출 & 예산 관리'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.pushNamed(context, '/settings');
            },
          ),
        ],
      ),
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        children: const [
          _HomeOverviewTab(),
          BudgetScreen(),
          AnalysisScreen(),
        ],
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              onPressed: () {
                Navigator.pushNamed(context, '/addtransaction');
              },
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.home),
            label: '홈',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet),
            label: '예산',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart),
            label: '분석',
          ),
        ],
      ),
    );
  }
}

class _HomeOverviewTab extends StatelessWidget {
  const _HomeOverviewTab();

  @override
  Widget build(BuildContext context) {
    final appData = AppDataProvider.of(context);
    final currency = appData.currencySymbol;
    final now = DateTime.now();
    final monthlyIncome = appData.getMonthlyIncome(now);
    final monthlyExpense = appData.getMonthlyExpense(now);
    final balance = appData.getTotalBalance();
    final recentTransactions = appData.getRecentTransactions(count: 5);
    final budgetProgressList = appData.getBudgetProgress(now);

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('현재 잔액',
                        style: TextStyle(fontSize: 16, color: Colors.grey)),
                    Text('$currency ${balance.toStringAsFixed(0)}',
                        style: const TextStyle(
                            fontSize: 28, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('월간 수입',
                                style: TextStyle(color: Colors.grey)),
                            Text('$currency ${monthlyIncome.toStringAsFixed(0)}',
                                style: const TextStyle(
                                    fontSize: 18, color: Colors.green)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('월간 지출',
                                style: TextStyle(color: Colors.grey)),
                            Text('$currency ${monthlyExpense.toStringAsFixed(0)}',
                                style: const TextStyle(
                                    fontSize: 18, color: Colors.red)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('이번 달 예산 ($currency)',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            budgetProgressList.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Icon(Icons.wallet, size: 48, color: Colors.grey),
                          SizedBox(height: 8),
                          Text('설정된 예산이 없습니다. 예산을 추가해보세요!',
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    itemCount: budgetProgressList.length,
                    itemBuilder: (context, index) {
                      final progress = budgetProgressList[index];
                      final categoryName = progress.category?.name ?? '알 수 없음';
                      final totalAmount = progress.budget.amount;
                      final spentAmount = progress.spentAmount;

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(categoryName,
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold)),
                                  Text(
                                    '$currency ${spentAmount.toStringAsFixed(0)} / $currency ${totalAmount.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      color: progress.isOverBudget
                                          ? Colors.red
                                          : Colors.green,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: progress.progress,
                                backgroundColor: Colors.grey[300],
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  progress.isOverBudget
                                      ? Colors.red
                                      : Colors.blue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('최근 거래 내역',
                    style: Theme.of(context).textTheme.headlineSmall),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const TransactionHistoryScreen()));
                  },
                  child: const Text('전체 보기'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            recentTransactions.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Icon(Icons.receipt_long, size: 48, color: Colors.grey),
                          SizedBox(height: 8),
                          Text('최근 거래 내역이 없습니다. 새로운 거래를 추가해보세요!',
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    itemCount: recentTransactions.length,
                    itemBuilder: (context, index) {
                      final transaction = recentTransactions[index];
                      final category =
                          appData.getCategoryById(transaction.category);
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: Icon(
                            category != null
                                ? IconData(category.iconCodePoint,
                                    fontFamily: 'MaterialIcons')
                                : Icons.category,
                            color: transaction.type == 'income'
                                ? Colors.green
                                : Colors.red,
                          ),
                          title: Text(category?.name ?? '알 수 없음'),
                          subtitle: Text(
                              '${transaction.note.isNotEmpty ? '${transaction.note} | ' : ''}${transaction.date.toLocal().toString().split(' ')[0]}'),
                          trailing: Text(
                            '${transaction.type == 'income' ? '+' : '-'}$currency ${transaction.amount.toStringAsFixed(0)}',
                            style: TextStyle(
                              color: transaction.type == 'income'
                                  ? Colors.green
                                  : Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onTap: () {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => AddTransactionScreen(
                                        transaction: transaction)));
                          },
                        ),
                      );
                    },
                  ),
            const SizedBox(height: 24),
            const BannerAdWidget(),
          ],
        ),
      ),
    );
  }
}

class TransactionHistoryScreen extends StatelessWidget {
  const TransactionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appData = AppDataProvider.of(context);
    final transactions = appData.transactions;
    final currency = appData.currencySymbol;

    transactions.sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(
        title: const Text('전체 거래 내역'),
      ),
      body: transactions.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('아직 거래 내역이 없습니다. 새로운 거래를 추가해보세요!',
                      style: TextStyle(color: Colors.grey, fontSize: 16)),
                ],
              ),
            )
          : ListView.builder(
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final transaction = transactions[index];
                final category = appData.getCategoryById(transaction.category);
                return Dismissible(
                  key: Key(transaction.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (direction) {
                    appData.deleteTransaction(transaction.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${category?.name ?? '거래'}가 삭제되었습니다.')),
                    );
                  },
                  child: Card(
                    margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    child: ListTile(
                      leading: Icon(
                        category != null
                            ? IconData(category.iconCodePoint,
                                fontFamily: 'MaterialIcons')
                            : Icons.category,
                        color: transaction.type == 'income'
                            ? Colors.green
                            : Colors.red,
                      ),
                      title: Text(category?.name ?? '알 수 없음'),
                      subtitle: Text(
                          '${transaction.note.isNotEmpty ? '${transaction.note} | ' : ''}${transaction.date.toLocal().toString().split(' ')[0]}'),
                      trailing: Text(
                        '${transaction.type == 'income' ? '+' : '-'}$currency ${transaction.amount.toStringAsFixed(0)}',
                        style: TextStyle(
                          color: transaction.type == 'income'
                              ? Colors.green
                              : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onTap: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    AddTransactionScreen(transaction: transaction)));
                      },
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: const BannerAdWidget(),
    );
  }
}

class AddTransactionScreen extends StatefulWidget {
  final Transaction? transaction;

  const AddTransactionScreen({super.key, this.transaction});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late double _amount;
  late String _selectedCategoryId;
  late DateTime _selectedDate;
  late String _transactionType; // 'expense' or 'income'
  late String _note;
  late bool _isRecurring;
  String? _recurringId;

  @override
  void initState() {
    super.initState();
    if (widget.transaction != null) {
      _amount = widget.transaction!.amount;
      _selectedCategoryId = widget.transaction!.category;
      _selectedDate = widget.transaction!.date;
      _transactionType = widget.transaction!.type;
      _note = widget.transaction!.note;
      _isRecurring = widget.transaction!.isRecurring;
      _recurringId = widget.transaction!.recurringId;
    } else {
      _amount = 0.0;
      _selectedCategoryId = '';
      _selectedDate = DateTime.now();
      _transactionType = 'expense';
      _note = '';
      _isRecurring = false;
      _recurringId = null;
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  void _saveTransaction() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final appData = AppDataProvider.of(context);
      if (_selectedCategoryId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('카테고리를 선택해주세요.')),
        );
        return;
      }

      final newTransaction = Transaction(
        id: widget.transaction?.id ?? DateTime.now().toIso8601String(),
        amount: _amount,
        category: _selectedCategoryId,
        date: _selectedDate,
        type: _transactionType,
        note: _note,
        isRecurring: _isRecurring,
        recurringId: _isRecurring ? (_recurringId ?? UniqueKey().toString()) : null,
      );

      if (widget.transaction != null) {
        appData.updateTransaction(newTransaction);
      } else {
        appData.addTransaction(newTransaction);
      }
      Navigator.pop(context);
    }
  }

  void _deleteTransaction() {
    if (widget.transaction != null) {
      AppDataProvider.of(context).deleteTransaction(widget.transaction!.id);
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('거래가 삭제되었습니다.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appData = AppDataProvider.of(context);
    final categories = appData.categories
        .where((cat) => cat.type == _transactionType)
        .toList();
    final currency = appData.currencySymbol;

    if (_selectedCategoryId.isEmpty && categories.isNotEmpty) {
      _selectedCategoryId = categories.first.id;
    } else if (_selectedCategoryId.isNotEmpty &&
        !categories.any((cat) => cat.id == _selectedCategoryId)) {
      // If current category doesn't match type, reset to first available
      _selectedCategoryId = categories.isNotEmpty ? categories.first.id : '';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.transaction == null ? '새 거래 추가' : '거래 편집'),
        actions: [
          if (widget.transaction != null)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('거래 삭제'),
                    content: const Text('정말로 이 거래를 삭제하시겠습니까?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('취소'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _deleteTransaction();
                        },
                        child: const Text('삭제'),
                      ),
                    ],
                  ),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveTransaction,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  initialValue: _amount == 0.0 ? '' : _amount.toString(),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: '금액',
                    prefixText: '$currency ',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return '금액을 입력해주세요.';
                    }
                    if (double.tryParse(value) == null) {
                      return '유효한 숫자를 입력해주세요.';
                    }
                    if (double.parse(value) <= 0) {
                      return '0보다 큰 금액을 입력해주세요.';
                    }
                    return null;
                  },
                  onSaved: (value) {
                    _amount = double.parse(value!);
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('지출'),
                        selected: _transactionType == 'expense',
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _transactionType = 'expense';
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('수입'),
                        selected: _transactionType == 'income',
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _transactionType = 'income';
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedCategoryId.isNotEmpty &&
                          categories.any((cat) => cat.id == _selectedCategoryId)
                      ? _selectedCategoryId
                      : null,
                  decoration: const InputDecoration(
                    labelText: '카테고리',
                    border: OutlineInputBorder(),
                  ),
                  items: categories
                      .map((category) => DropdownMenuItem(
                            value: category.id,
                            child: Row(
                              children: [
                                Icon(IconData(category.iconCodePoint,
                                    fontFamily: 'MaterialIcons')),
                                const SizedBox(width: 8),
                                Text(category.name),
                              ],
                            ),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCategoryId = value!;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return '카테고리를 선택해주세요.';
                    }
                    return null;
                  },
                  hint: const Text('카테고리 선택'),
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: const Text('날짜'),
                  subtitle:
                      Text(_selectedDate.toLocal().toString().split(' ')[0]),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () => _selectDate(context),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: _note,
                  decoration: const InputDecoration(
                    labelText: '메모 (선택 사항)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  onSaved: (value) {
                    _note = value ?? '';
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('반복 거래'),
                    Switch(
                      value: _isRecurring,
                      onChanged: (value) {
                        setState(() {
                          _isRecurring = value;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const BannerAdWidget(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  @override
  Widget build(BuildContext context) {
    final appData = AppDataProvider.of(context);
    final currency = appData.currencySymbol;
    final now = DateTime.now();
    final budgetProgressList = appData.getBudgetProgress(now);

    return Scaffold(
      appBar: AppBar(
        title: const Text('예산 관리'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.pushNamed(context, '/addbudget');
            },
          ),
        ],
      ),
      body: budgetProgressList.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.wallet_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('아직 예산이 설정되지 않았습니다. 새로운 예산을 추가해보세요!',
                      style: TextStyle(color: Colors.grey, fontSize: 16)),
                ],
              ),
            )
          : ListView.builder(
              itemCount: budgetProgressList.length,
              itemBuilder: (context, index) {
                final progress = budgetProgressList[index];
                final categoryName = progress.category?.name ?? '알 수 없음';
                final totalAmount = progress.budget.amount;
                final spentAmount = progress.spentAmount;

                return Dismissible(
                  key: Key(progress.budget.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (direction) {
                    appData.deleteBudget(progress.budget.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$categoryName 예산이 삭제되었습니다.')),
                    );
                  },
                  child: Card(
                    margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    child: ListTile(
                      leading: Icon(
                        progress.category != null
                            ? IconData(progress.category!.iconCodePoint,
                                fontFamily: 'MaterialIcons')
                            : Icons.category,
                      ),
                      title: Text(categoryName),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$currency ${spentAmount.toStringAsFixed(0)} / $currency ${totalAmount.toStringAsFixed(0)}',
                            style: TextStyle(
                              color: progress.isOverBudget
                                  ? Colors.red
                                  : Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          LinearProgressIndicator(
                            value: progress.progress,
                            backgroundColor: Colors.grey[300],
                            valueColor: AlwaysStoppedAnimation<Color>(
                              progress.isOverBudget ? Colors.red : Colors.blue,
                            ),
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => AddBudgetScreen(
                                    budget: progress.budget)));
                      },
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: const BannerAdWidget(),
    );
  }
}

class AddBudgetScreen extends StatefulWidget {
  final Budget? budget;

  const AddBudgetScreen({super.key, this.budget});

  @override
  State<AddBudgetScreen> createState() => _AddBudgetScreenState();
}

class _AddBudgetScreenState extends State<AddBudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  late double _amount;
  late String _selectedCategoryId;
  late String _period; // 'monthly' or 'weekly'
  late DateTime _startDate;

  @override
  void initState() {
    super.initState();
    if (widget.budget != null) {
      _amount = widget.budget!.amount;
      _selectedCategoryId = widget.budget!.categoryId;
      _period = widget.budget!.period;
      _startDate = widget.budget!.startDate;
    } else {
      _amount = 0.0;
      _selectedCategoryId = '';
      _period = 'monthly';
      _startDate = DateTime.now();
    }
  }

  void _saveBudget() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final appData = AppDataProvider.of(context);
      if (_selectedCategoryId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('카테고리를 선택해주세요.')),
        );
        return;
      }

      final newBudget = Budget(
        id: widget.budget?.id ?? DateTime.now().toIso8601String(),
        categoryId: _selectedCategoryId,
        amount: _amount,
        period: _period,
        startDate: DateTime(_startDate.year, _startDate.month, 1), // Always start from 1st day of month for monthly budgets
      );

      if (widget.budget != null) {
        appData.updateBudget(newBudget);
      } else {
        appData.addBudget(newBudget);
      }
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appData = AppDataProvider.of(context);
    final expenseCategories =
        appData.categories.where((cat) => cat.type == 'expense').toList();
    final currency = appData.currencySymbol;

    if (_selectedCategoryId.isEmpty && expenseCategories.isNotEmpty) {
      _selectedCategoryId = expenseCategories.first.id;
    } else if (_selectedCategoryId.isNotEmpty &&
        !expenseCategories.any((cat) => cat.id == _selectedCategoryId)) {
      _selectedCategoryId = expenseCategories.isNotEmpty ? expenseCategories.first.id : '';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.budget == null ? '새 예산 추가' : '예산 편집'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveBudget,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  initialValue: _amount == 0.0 ? '' : _amount.toString(),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: '예산 금액',
                    prefixText: '$currency ',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return '금액을 입력해주세요.';
                    }
                    if (double.tryParse(value) == null) {
                      return '유효한 숫자를 입력해주세요.';
                    }
                    if (double.parse(value) <= 0) {
                      return '0보다 큰 금액을 입력해주세요.';
                    }
                    return null;
                  },
                  onSaved: (value) {
                    _amount = double.parse(value!);
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedCategoryId.isNotEmpty &&
                          expenseCategories
                              .any((cat) => cat.id == _selectedCategoryId)
                      ? _selectedCategoryId
                      : null,
                  decoration: const InputDecoration(
                    labelText: '카테고리',
                    border: OutlineInputBorder(),
                  ),
                  items: expenseCategories
                      .map((category) => DropdownMenuItem(
                            value: category.id,
                            child: Row(
                              children: [
                                Icon(IconData(category.iconCodePoint,
                                    fontFamily: 'MaterialIcons')),
                                const SizedBox(width: 8),
                                Text(category.name),
                              ],
                            ),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCategoryId = value!;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return '카테고리를 선택해주세요.';
                    }
                    return null;
                  },
                  hint: const Text('예산 카테고리 선택'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _period,
                  decoration: const InputDecoration(
                    labelText: '예산 주기',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'monthly', child: Text('월간')),
                    // DropdownMenuItem(value: 'weekly', child: Text('주간')), // 주간 예산은 현재 미지원
                  ],
                  onChanged: (value) {
                    setState(() {
                      _period = value!;
                    });
                  },
                ),
                const SizedBox(height: 24),
                const BannerAdWidget(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  String _selectedPeriod = '이번 달'; // '이번 달', '지난 달', '이번 해', '전체'
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _updateDateRange();
  }

  void _updateDateRange() {
    final now = DateTime.now();
    setState(() {
      if (_selectedPeriod == '이번 달') {
        _startDate = DateTime(now.year, now.month, 1);
        _endDate = DateTime(now.year, now.month + 1, 0);
      } else if (_selectedPeriod == '지난 달') {
        _startDate = DateTime(now.year, now.month - 1, 1);
        _endDate = DateTime(now.year, now.month, 0);
      } else if (_selectedPeriod == '이번 해') {
        _startDate = DateTime(now.year, 1, 1);
        _endDate = DateTime(now.year, 12, 31);
      } else if (_selectedPeriod == '전체') {
        _startDate = null;
        _endDate = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final appData = AppDataProvider.of(context);
    final currency = appData.currencySymbol;
    final categoryExpenses =
        appData.getCategoryExpense(_startDate, _endDate);
    final monthlyExpenses =
        appData.getMonthlyTotal('expense', _startDate, _endDate);
    final monthlyIncomes =
        appData.getMonthlyTotal('income', _startDate, _endDate);

    final totalPeriodExpense = categoryExpenses.values.fold(0.0, (sum, val) => sum + val);

    final sortedCategoryExpenses = categoryExpenses.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final totalMonthlyExpense = monthlyExpenses.values.fold(0.0, (sum, val) => sum + val);
    final totalMonthlyIncome = monthlyIncomes.values.fold(0.0, (sum, val) => sum + val);

    return Scaffold(
      appBar: AppBar(
        title: const Text('지출 분석'),
        actions: [
          DropdownButton<String>(
            value: _selectedPeriod,
            onChanged: (String? newValue) {
              setState(() {
                _selectedPeriod = newValue!;
                _updateDateRange();
              });
            },
            items: <String>['이번 달', '지난 달', '이번 해', '전체']
                .map<DropdownMenuItem<String>>((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value),
              );
            }).toList(),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('카테고리별 지출 ($currency)',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              if (categoryExpenses.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Icon(Icons.pie_chart_outline, size: 64, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('선택된 기간에 지출 내역이 없습니다.',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    // Pie Chart Placeholder
                    _buildPieChart(categoryExpenses, appData.categories, currency),
                    const SizedBox(height: 24),
                    Text('지출 상위 카테고리',
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 16),
                    ListView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      shrinkWrap: true,
                      itemCount: sortedCategoryExpenses.length,
                      itemBuilder: (context, index) {
                        final entry = sortedCategoryExpenses[index];
                        final category = appData.getCategoryById(entry.key);
                        final percentage = totalPeriodExpense > 0
                            ? (entry.value / totalPeriodExpense) * 100
                            : 0.0;
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: ListTile(
                            leading: Icon(
                              category != null
                                  ? IconData(category.iconCodePoint,
                                      fontFamily: 'MaterialIcons')
                                  : Icons.category,
                            ),
                            title: Text(category?.name ?? '알 수 없음'),
                            trailing: Text(
                                '$currency ${entry.value.toStringAsFixed(0)} (${percentage.toStringAsFixed(1)}%)'),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              const SizedBox(height: 24),
              Text('월별 수입/지출 추이 ($currency)',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              if (monthlyExpenses.isEmpty && monthlyIncomes.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Icon(Icons.bar_chart, size: 64, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('선택된 기간에 수입/지출 내역이 없습니다.',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                )
              else
                _buildBarChart(monthlyExpenses, monthlyIncomes, currency),
              const SizedBox(height: 24),
              const BannerAdWidget(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPieChart(Map<String, double> data, List<Category> categories, String currency) {
    if (data.isEmpty) return const SizedBox.shrink();

    List<Color> colors = [
      Colors.red, Colors.blue, Colors.green, Colors.yellow, Colors.purple, Colors.orange,
      Colors.teal, Colors.brown, Colors.pink, Colors.cyan,
    ];
    int colorIndex = 0;

    return Center(
      child: SizedBox(
        width: 200,
        height: 200,
        child: CustomPaint(
          painter: _PieChartPainter(
            data: data,
            categories: categories,
            colors: colors,
            currency: currency,
            colorIndex: colorIndex,
          ),
        ),
      ),
    );
  }

  Widget _buildBarChart(Map<DateTime, double> expenses, Map<DateTime, double> incomes, String currency) {
    List<DateTime> months = (expenses.keys.toList() + incomes.keys.toList()).toSet().toList();
    months.sort();

    if (months.isEmpty) return const SizedBox.shrink();

    double maxAmount = 0;
    for (var month in months) {
      maxAmount = max(maxAmount, expenses[month] ?? 0);
      maxAmount = max(maxAmount, incomes[month] ?? 0);
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: months.map((month) {
            final expense = expenses[month] ?? 0;
            final income = incomes[month] ?? 0;
            final heightFactorExpense = maxAmount > 0 ? expense / maxAmount : 0;
            final heightFactorIncome = maxAmount > 0 ? income / maxAmount : 0;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Column(
                children: [
                  Text('$currency ${income.toStringAsFixed(0)}', style: const TextStyle(fontSize: 10, color: Colors.green)),
                  Text('$currency ${expense.toStringAsFixed(0)}', style: const TextStyle(fontSize: 10, color: Colors.red)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: 16,
                        height: 100 * heightFactorIncome,
                        color: Colors.green.shade300,
                      ),
                      Container(
                        width: 16,
                        height: 100 * heightFactorExpense,
                        color: Colors.red.shade300,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('${month.month}월', style: const TextStyle(fontSize: 12)),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _PieChartPainter extends CustomPainter {
  final Map<String, double> data;
  final List<Category> categories;
  final List<Color> colors;
  final String currency;
  final int colorIndex;

  _PieChartPainter({
    required this.data,
    required this.categories,
    required this.colors,
    required this.currency,
    required this.colorIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    double total = data.values.fold(0, (sum, value) => sum + value);
    double startAngle = -pi / 2; // Start from the top
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2;

    int currentColorIndex = colorIndex;

    for (var entry in data.entries) {
      final sweepAngle = (entry.value / total) * 2 * pi;
      final paint = Paint()
        ..color = colors[currentColorIndex % colors.length]
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      // Optionally draw labels directly on the pie slices
      final midAngle = startAngle + sweepAngle / 2;
      final labelRadius = radius * 0.7; // Position labels slightly inwards
      final labelOffset = Offset(
        center.dx + labelRadius * cos(midAngle),
        center.dy + labelRadius * sin(midAngle),
      );

      final percentage = (entry.value / total) * 100;
      if (percentage > 5) { // Only draw percentage if slice is large enough
        final textSpan = TextSpan(
          text: '${percentage.toStringAsFixed(1)}%',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        );
        final textPainter = TextPainter(
          text: textSpan,
          textDirection: TextDirection.ltr,
        );
        textPainter.layout();
        textPainter.paint(canvas,
            labelOffset - Offset(textPainter.width / 2, textPainter.height / 2));
      }

      startAngle += sweepAngle;
      currentColorIndex++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}


class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _categoryNameController = TextEditingController();
  final List<IconData> _availableIcons = [
    Icons.fastfood,
    Icons.directions_bus,
    Icons.home,
    Icons.wallet,
    Icons.trending_up,
    Icons.shopping_bag,
    Icons.health_and_safety,
    Icons.school,
    Icons.movie,
    Icons.savings,
    Icons.lightbulb,
    Icons.fitness_center,
    Icons.phone_android,
    Icons.pets,
    Icons.card_giftcard,
    Icons.park,
    Icons.book,
    Icons.car_rental,
    Icons.work,
    Icons.money,
  ];
  IconData? _selectedIcon;
  String? _selectedCategoryType;

  @override
  void dispose() {
    _categoryNameController.dispose();
    super.dispose();
  }

  void _showAddCategoryDialog(BuildContext context, {Category? categoryToEdit}) {
    _categoryNameController.text = categoryToEdit?.name ?? '';
    _selectedIcon = categoryToEdit != null
        ? IconData(categoryToEdit.iconCodePoint, fontFamily: 'MaterialIcons')
        : null;
    _selectedCategoryType = categoryToEdit?.type ?? 'expense';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setStateModal) {
            return Padding(
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                  top: 20,
                  left: 20,
                  right: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(categoryToEdit == null ? '새 카테고리 추가' : '카테고리 편집',
                      style: Theme.of(ctx).textTheme.headlineSmall),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _categoryNameController,
                    decoration: const InputDecoration(
                      labelText: '카테고리 이름',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 4.0,
                    children: _availableIcons.map((icon) {
                      return ChoiceChip(
                        label: Icon(icon),
                        selected: _selectedIcon == icon,
                        onSelected: (selected) {
                          if (selected) {
                            setStateModal(() {
                              _selectedIcon = icon;
                            });
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('지출'),
                          selected: _selectedCategoryType == 'expense',
                          onSelected: (selected) {
                            if (selected) {
                              setStateModal(() {
                                _selectedCategoryType = 'expense';
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('수입'),
                          selected: _selectedCategoryType == 'income',
                          onSelected: (selected) {
                            if (selected) {
                              setStateModal(() {
                                _selectedCategoryType = 'income';
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                        },
                        child: const Text('취소'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          if (_categoryNameController.text.isEmpty ||
                              _selectedIcon == null ||
                              _selectedCategoryType == null) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(content: Text('모든 필드를 채워주세요.')),
                            );
                            return;
                          }
                          final appData = AppDataProvider.of(context);
                          if (categoryToEdit == null) {
                            appData.addCategory(Category(
                              id: DateTime.now().toIso8601String(),
                              name: _categoryNameController.text,
                              iconCodePoint: _selectedIcon!.codePoint,
                              type: _selectedCategoryType!,
                            ));
                          } else {
                            appData.updateCategory(categoryToEdit.copyWith(
                              name: _categoryNameController.text,
                              iconCodePoint: _selectedIcon!.codePoint,
                              type: _selectedCategoryType!,
                            ));
                          }
                          Navigator.pop(ctx);
                        },
                        child: Text(categoryToEdit == null ? '추가' : '저장'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showCurrencySymbolDialog() async {
    final appData = AppDataProvider.of(context);
    String? selectedSymbol = appData.currencySymbol;

    await showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('통화 기호 설정'),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                RadioListTile<String>(
                  title: const Text('원화 (₩)'),
                  value: '₩',
                  groupValue: selectedSymbol,
                  onChanged: (String? value) {
                    setState(() {
                      selectedSymbol = value;
                    });
                    Navigator.pop(context);
                    appData.setCurrencySymbol(value!);
                  },
                ),
                RadioListTile<String>(
                  title: const Text('달러 (\$)'),
                  value: '\$',
                  groupValue: selectedSymbol,
                  onChanged: (String? value) {