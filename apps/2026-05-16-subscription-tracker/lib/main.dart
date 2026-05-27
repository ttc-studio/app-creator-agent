import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:convert'; // For json.decode/encode in SubscriptionManager

// Screens
import 'package:subscription_tracker/screens/home_screen.dart';
import 'package:subscription_tracker/screens/add_edit_subscription_screen.dart';
import 'package:subscription_tracker/screens/settings_screen.dart';
import 'package:subscription_tracker/screens/subscription_detail_screen.dart';
import 'package:subscription_tracker/screens/statistics_screen.dart';
import 'package:subscription_tracker/screens/archived_subscriptions_screen.dart'; // New
import 'package:subscription_tracker/screens/subscription_reminders_screen.dart'; // New

// Models
import 'package:subscription_tracker/models/subscription.dart';

// Utils
import 'package:subscription_tracker/utils/subscription_manager.dart';

// Widgets
import 'package:subscription_tracker/widgets/ad_banner.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();
  // Ensure portrait mode only
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]).then((_) {
    runApp(const MyApp());
  });
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Locale? _locale;

  @override
  void initState() {
    super.initState();
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final String? langCode = prefs.getString('languageCode');
    if (langCode != null) {
      setState(() {
        _locale = Locale(langCode);
      });
    } else {
      setState(() {
        _locale = const Locale('ko'); // Default to Korean
      });
    }
  }

  void _setLocale(Locale locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('languageCode', locale.languageCode);
    setState(() {
      _locale = locale;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Subscription Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.blueGrey,
        useMaterial3: true,
      ),
      locale: _locale,
      supportedLocales: const [
        Locale('en', ''), // English
        Locale('ko', ''), // Korean
      ],
      localizationsDelegates: const [
        _AppLocalizationsDelegate(),
        // Add other localization delegates if needed (e.g., GlobalMaterialLocalizations.delegate)
        // GlobalMaterialLocalizations.delegate,
        // GlobalWidgetsLocalizations.delegate,
        // GlobalCupertinoLocalizations.delegate,
      ],
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeScreen(),
        '/add_edit': (context) => const AddEditSubscriptionScreen(),
        '/settings': (context) => SettingsScreen(onLocaleChanged: _setLocale),
        '/statistics': (context) => const StatisticsScreen(),
        '/archived': (context) => const ArchivedSubscriptionsScreen(), // New route
        '/reminders': (context) => const SubscriptionRemindersScreen(), // New route
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/detail') {
          final Subscription subscription = settings.arguments as Subscription;
          return MaterialPageRoute(
            builder: (context) => SubscriptionDetailScreen(subscription: subscription),
          );
        }
        return null; // Let `routes` handle other routes
      },
    );
  }
}

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const _AppLocalizationsDelegate delegate = _AppLocalizationsDelegate();

  // Define your localized strings here
  String get appName {
    switch (locale.languageCode) {
      case 'en': return 'Subscription Tracker';
      case 'ko': return '구독 관리자';
      default: return 'Subscription Tracker';
    }
  }

  String get homeTitle {
    switch (locale.languageCode) {
      case 'en': return 'My Subscriptions';
      case 'ko': return '내 구독 서비스';
      default: return 'My Subscriptions';
    }
  }

  String get addSubscription {
    switch (locale.languageCode) {
      case 'en': return 'Add Subscription';
      case 'ko': return '구독 추가';
      default: return 'Add Subscription';
    }
  }

  String get editSubscription {
    switch (locale.languageCode) {
      case 'en': return 'Edit Subscription';
      case 'ko': return '구독 수정';
      default: return 'Edit Subscription';
    }
  }

  String get subscriptionName {
    switch (locale.languageCode) {
      case 'en': return 'Subscription Name';
      case 'ko': return '구독 이름';
      default: return 'Subscription Name';
    }
  }

  String get cost {
    switch (locale.languageCode) {
      case 'en': return 'Cost';
      case 'ko': return '비용';
      default: return 'Cost';
    }
  }

  String get billingCycle {
    switch (locale.languageCode) {
      case 'en': return 'Billing Cycle';
      case 'ko': return '결제 주기';
      default: return 'Billing Cycle';
    }
  }

  String get nextRenewalDate {
    switch (locale.languageCode) {
      case 'en': return 'Next Renewal Date';
      case 'ko': return '다음 갱신일';
      default: return 'Next Renewal Date';
    }
  }

  String get monthly {
    switch (locale.languageCode) {
      case 'en': return 'Monthly';
      case 'ko': return '매월';
      default: return 'Monthly';
    }
  }

  String get yearly {
    switch (locale.languageCode) {
      case 'en': return 'Yearly';
      case 'ko': return '매년';
      default: return 'Yearly';
    }
  }

  String get save {
    switch (locale.languageCode) {
      case 'en': return 'Save';
      case 'ko': return '저장';
      default: return 'Save';
    }
  }

  String get cancel {
    switch (locale.languageCode) {
      case 'en': return 'Cancel';
      case 'ko': return '취소';
      default: return 'Cancel';
    }
  }

  String get delete {
    switch (locale.languageCode) {
      case 'en': return 'Delete';
      case 'ko': return '삭제';
      default: return 'Delete';
    }
  }

  String get confirmDelete {
    switch (locale.languageCode) {
      case 'en': return 'Confirm Delete';
      case 'ko': return '삭제 확인';
      default: return 'Confirm Delete';
    }
  }

  String get deleteMessage(String name) {
    switch (locale.languageCode) {
      case 'en': return 'Are you sure you want to delete "$name"?';
      case 'ko': return '"$name" 구독을 정말 삭제하시겠습니까?';
      default: return 'Are you sure you want to delete "$name"?';
    }
  }

  String get settings {
    switch (locale.languageCode) {
      case 'en': return 'Settings';
      case 'ko': return '설정';
      default: return 'Settings';
    }
  }

  String get language {
    switch (locale.languageCode) {
      case 'en': return 'Language';
      case 'ko': return '언어';
      default: return 'Language';
    }
  }

  String get english {
    switch (locale.languageCode) {
      case 'en': return 'English';
      case 'ko': return '영어';
      default: return 'English';
    }
  }

  String get korean {
    switch (locale.languageCode) {
      case 'en': return 'Korean';
      case 'ko': return '한국어';
      default: return 'Korean';
    }
  }

  String get notificationSettings {
    switch (locale.languageCode) {
      case 'en': return 'Notification Settings';
      case 'ko': return '알림 설정';
      default: return 'Notification Settings';
    }
  }

  String get renewalReminderDays {
    switch (locale.languageCode) {
      case 'en': return 'Renewal Reminder (Days Before)';
      case 'ko': return '갱신 알림 (D-Day 설정)';
      default: return 'Renewal Reminder (Days Before)';
    }
  }

  String get subscriptionDetails {
    switch (locale.languageCode) {
      case 'en': return 'Subscription Details';
      case 'ko': return '구독 상세 정보';
      default: return 'Subscription Details';
    }
  }

  String get statistics {
    switch (locale.languageCode) {
      case 'en': return 'Statistics';
      case 'ko': return '통계';
      default: return 'Statistics';
    }
  }

  String get totalMonthlySpend {
    switch (locale.languageCode) {
      case 'en': return 'Total Monthly Spend';
      case 'ko': return '월별 총 지출';
      default: return 'Total Monthly Spend';
    }
  }

  String get totalAnnualSpend {
    switch (locale.languageCode) {
      case 'en': return 'Total Annual Spend';
      case 'ko': return '연간 총 지출';
      default: return 'Total Annual Spend';
    }
  }

  String get noSubscriptionsYet {
    switch (locale.languageCode) {
      case 'en': return 'No subscriptions yet. Add one!';
      case 'ko': return '아직 구독 서비스가 없습니다. 추가해보세요!';
      default: return 'No subscriptions yet. Add one!';
    }
  }

  String get daysLeft(int days) {
    switch (locale.languageCode) {
      case 'en': return '$days days left';
      case 'ko': return '${days}일 남음';
      default: return '$days days left';
    }
  }

  String get today {
    switch (locale.languageCode) {
      case 'en': return 'Today';
      case 'ko': return '오늘';
      default: return 'Today';
    }
  }

  String get overdue {
    switch (locale.languageCode) {
      case 'en': return 'Overdue';
      case 'ko': return '기한 지남';
      default: return 'Overdue';
    }
  }

  String get date(DateTime date) {
    return DateFormat.yMMMd(locale.languageCode).format(date);
  }

  String get currencySymbol {
    switch (locale.languageCode) {
      case 'en': return '\$';
      case 'ko': return '₩'; // Or specific currency symbol based on user preference/region
      default: return '\$';
    }
  }

  String get cancelSubscription {
    switch (locale.languageCode) {
      case 'en': return 'Cancel Subscription';
      case 'ko': return '구독 취소';
      default: return 'Cancel Subscription';
    }
  }

  String get pauseSubscription {
    switch (locale.languageCode) {
      case 'en': return 'Pause Subscription';
      case 'ko': return '구독 일시 정지';
      default: return 'Pause Subscription';
    }
  }

  String get status {
    switch (locale.languageCode) {
      case 'en': return 'Status';
      case 'ko': return '상태';
      default: return 'Status';
    }
  }

  String get active {
    switch (locale.languageCode) {
      case 'en': return 'Active';
      case 'ko': return '활성';
      default: return 'Active';
    }
  }

  String get canceled {
    switch (locale.languageCode) {
      case 'en': return 'Canceled';
      case 'ko': return '취소됨';
      default: return 'Canceled';
    }
  }

  String get paused {
    switch (locale.languageCode) {
      case 'en': return 'Paused';
      case 'ko': return '일시 정지됨';
      default: return 'Paused';
    }
  }

  String get statusHistory {
    switch (locale.languageCode) {
      case 'en': return 'Status History';
      case 'ko': return '상태 변경 기록';
      default: return 'Status History';
    }
  }

  String get updateStatus {
    switch (locale.languageCode) {
      case 'en': return 'Update Status';
      case 'ko': return '상태 업데이트';
      default: return 'Update Status';
    }
  }

  String get selectNewStatus {
    switch (locale.languageCode) {
      case 'en': return 'Select New Status';
      case 'ko': return '새 상태 선택';
      default: return 'Select New Status';
    }
  }

  // New localizations for additional screens
  String get archivedSubscriptionsTitle {
    switch (locale.languageCode) {
      case 'en': return 'Archived Subscriptions';
      case 'ko': return '보관된 구독 서비스';
      default: return 'Archived Subscriptions';
    }
  }

  String get noArchivedSubscriptions {
    switch (locale.languageCode) {
      case 'en': return 'No archived subscriptions yet.';
      case 'ko': return '보관된 구독 서비스가 없습니다.';
      default: return 'No archived subscriptions yet.';
    }
  }

  String get subscriptionRemindersTitle {
    switch (locale.languageCode) {
      case 'en': return 'Upcoming Reminders';
      case 'ko': return '다가오는 알림';
      default: return 'Upcoming Reminders';
    }
  }

  String get noUpcomingReminders {
    switch (locale.languageCode) {
      case 'en': return 'No upcoming reminders.';
      case 'ko': return '다가오는 알림이 없습니다.';
      default: return 'No upcoming reminders.';
    }
  }

  String get reminderDueInDays(int days) {
    switch (locale.languageCode) {
      case 'en': return 'Reminder due in $days days';
      case 'ko': return '${days}일 후 알림 예정';
      default: return 'Reminder due in $days days';
    }
  }

  String get reminderDueToday {
    switch (locale.languageCode) {
      case 'en': return 'Reminder due today!';
      case 'ko': return '오늘 알림 예정!';
      default: return 'Reminder due today!';
    }
  }
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['en', 'ko'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

// Model classes
// lib/models/subscription.dart
class Subscription {
  String id;
  String name;
  double cost;
  BillingCycle cycle;
  DateTime nextRenewalDate;
  int reminderDaysBefore; // How many days before renewal to remind
  SubscriptionStatus status;
  List<SubscriptionStatusHistoryEntry> statusHistory;

  Subscription({
    required this.id,
    required this.name,
    required this.cost,
    required this.cycle,
    required this.nextRenewalDate,
    this.reminderDaysBefore = 3,
    this.status = SubscriptionStatus.active,
    List<SubscriptionStatusHistoryEntry>? statusHistory,
  }) : statusHistory = statusHistory ?? [
    SubscriptionStatusHistoryEntry(status: SubscriptionStatus.active, timestamp: DateTime.now())
  ];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'cost': cost,
        'cycle': cycle.name,
        'nextRenewalDate': nextRenewalDate.toIso8601String(),
        'reminderDaysBefore': reminderDaysBefore,
        'status': status.name,
        'statusHistory': statusHistory.map((e) => e.toJson()).toList(),
      };

  factory Subscription.fromJson(Map<String, dynamic> json) {
    return Subscription(
      id: json['id'] as String,
      name: json['name'] as String,
      cost: (json['cost'] as num).toDouble(),
      cycle: BillingCycle.values.firstWhere((e) => e.name == json['cycle']),
      nextRenewalDate: DateTime.parse(json['nextRenewalDate'] as String),
      reminderDaysBefore: json['reminderDaysBefore'] as int,
      status: SubscriptionStatus.values.firstWhere((e) => e.name == json['status']),
      statusHistory: (json['statusHistory'] as List<dynamic>?)
          ?.map((e) => SubscriptionStatusHistoryEntry.fromJson(e as Map<String, dynamic>))
          .toList() ?? [],
    );
  }

  Subscription copyWith({
    String? id,
    String? name,
    double? cost,
    BillingCycle? cycle,
    DateTime? nextRenewalDate,
    int? reminderDaysBefore,
    SubscriptionStatus? status,
    List<SubscriptionStatusHistoryEntry>? statusHistory,
  }) {
    return Subscription(
      id: id ?? this.id,
      name: name ?? this.name,
      cost: cost ?? this.cost,
      cycle: cycle ?? this.cycle,
      nextRenewalDate: nextRenewalDate ?? this.nextRenewalDate,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      status: status ?? this.status,
      statusHistory: statusHistory ?? this.statusHistory,
    );
  }
}

enum BillingCycle {
  monthly,
  yearly,
}

enum SubscriptionStatus {
  active,
  canceled,
  paused,
}

class SubscriptionStatusHistoryEntry {
  SubscriptionStatus status;
  DateTime timestamp;

  SubscriptionStatusHistoryEntry({required this.status, required this.timestamp});

  Map<String, dynamic> toJson() => {
    'status': status.name,
    'timestamp': timestamp.toIso8601String(),
  };

  factory SubscriptionStatusHistoryEntry.fromJson(Map<String, dynamic> json) {
    return SubscriptionStatusHistoryEntry(
      status: SubscriptionStatus.values.firstWhere((e) => e.name == json['status']),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}


// Shared Preferences Manager
// lib/utils/subscription_manager.dart
class SubscriptionManager {
  static const _key = 'subscriptions';

  Future<List<Subscription>> loadSubscriptions() async {
    final prefs = await SharedPreferences.getInstance();
    final String? subscriptionsString = prefs.getString(_key);
    if (subscriptionsString == null) {
      return [];
    }
    final List<String> subscriptionJsonList = List<String>.from(
      (json.decode(subscriptionsString) as List<dynamic>).map((e) => e as String)
    );
    return subscriptionJsonList
        .map((e) => Subscription.fromJson(json.decode(e) as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveSubscriptions(List<Subscription> subscriptions) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> subscriptionJsonList =
        subscriptions.map((e) => json.encode(e.toJson())).toList();
    await prefs.setString(_key, json.encode(subscriptionJsonList));
  }

  Future<void> addSubscription(Subscription subscription) async {
    final List<Subscription> subscriptions = await loadSubscriptions();
    subscriptions.add(subscription);
    await saveSubscriptions(subscriptions);
  }

  Future<void> updateSubscription(Subscription updatedSubscription) async {
    final List<Subscription> subscriptions = await loadSubscriptions();
    final int index =
        subscriptions.indexWhere((sub) => sub.id == updatedSubscription.id);
    if (index != -1) {
      subscriptions[index] = updatedSubscription;
      await saveSubscriptions(subscriptions);
    }
  }

  Future<void> deleteSubscription(String id) async {
    final List<Subscription> subscriptions = await loadSubscriptions();
    subscriptions.removeWhere((sub) => sub.id == id);
    await saveSubscriptions(subscriptions);
  }
}


// Admob Banner Ad Widget
// lib/widgets/ad_banner.dart
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;

  final String _adUnitId = 'ca-app-pub-3940256099942544/6300978111'; // Test Banner Ad Unit ID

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
          debugPrint('BannerAd failed to load: $err');
          ad.dispose();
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
      return const SizedBox.shrink(); // Hide if ad is not loaded
    }
  }
}

// Screens
// lib/screens/home_screen.dart
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Subscription> _subscriptions = [];
  final SubscriptionManager _subscriptionManager = SubscriptionManager();

  @override
  void initState() {
    super.initState();
    _loadSubscriptions();
  }

  Future<void> _loadSubscriptions() async {
    final List<Subscription> subscriptions =
        await _subscriptionManager.loadSubscriptions();
    setState(() {
      _subscriptions = subscriptions.where((sub) => sub.status == SubscriptionStatus.active).toList();
      _subscriptions.sort((a, b) => a.nextRenewalDate.compareTo(b.nextRenewalDate));
    });
  }

  Future<void> _deleteSubscription(String id) async {
    await _subscriptionManager.deleteSubscription(id);
    _loadSubscriptions(); // Reload after deletion
  }

  Future<void> _showDeleteConfirmationDialog(
      BuildContext context, Subscription subscription) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // User must tap button!
      builder: (BuildContext dialogContext) {
        final localizations = AppLocalizations.of(dialogContext);
        return AlertDialog(
          title: Text(localizations.confirmDelete),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text(localizations.deleteMessage(subscription.name)),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(localizations.cancel),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () {
                _deleteSubscription(subscription.id);
                Navigator.of(dialogContext).pop();
              },
              child: Text(localizations.delete),
            ),
          ],
        );
      },
    );
  }

  Color _getRenewalDateColor(DateTime renewalDate) {
    final now = DateTime.now();
    final diff = renewalDate.difference(now);
    if (diff.isNegative) {
      return Colors.red; // Overdue
    } else if (diff.inDays <= 7) {
      return Colors.orange; // Due soon (within 7 days)
    }
    return Colors.green; // Active
  }

  String _getRenewalStatusText(BuildContext context, DateTime renewalDate) {
    final localizations = AppLocalizations.of(context);
    final now = DateTime.now();
    final diff = renewalDate.difference(now);
    if (diff.isNegative) {
      return localizations.overdue;
    } else if (diff.inDays == 0) {
      return localizations.today;
    } else {
      return localizations.daysLeft(diff.inDays + 1); // +1 because diff.inDays truncates
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.homeTitle),
        actions: [
          // New: Reminders Screen
          IconButton(
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () {
              Navigator.pushNamed(context, '/reminders');
            },
            tooltip: localizations.subscriptionRemindersTitle,
          ),
          IconButton(
            icon: const Icon(Icons.archive_outlined), // New: Archived Subscriptions
            onPressed: () {
              Navigator.pushNamed(context, '/archived');
            },
            tooltip: localizations.archivedSubscriptionsTitle,
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () {
              Navigator.pushNamed(context, '/statistics');
            },
            tooltip: localizations.statistics,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.pushNamed(context, '/settings');
            },
            tooltip: localizations.settings,
          ),
        ],
      ),
      body: _subscriptions.isEmpty
          ? Center(
              child: Text(
                localizations.noSubscriptionsYet,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
            )
          : ListView.builder(
              itemCount: _subscriptions.length,
              itemBuilder: (context, index) {
                final subscription = _subscriptions[index];
                final renewalColor = _getRenewalDateColor(subscription.nextRenewalDate);
                final renewalStatusText = _getRenewalStatusText(context, subscription.nextRenewalDate);

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(Icons.payments, color: Theme.of(context).colorScheme.onPrimaryContainer),
                    ),
                    title: Text(
                      subscription.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          '${localizations.currencySymbol}${subscription.cost.toStringAsFixed(2)} '
                          '(${subscription.cycle == BillingCycle.monthly ? localizations.monthly : localizations.yearly})',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              '${localizations.nextRenewalDate}: ',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            Text(
                              localizations.date(subscription.nextRenewalDate),
                              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                                fontWeight: FontWeight.bold,
                                color: renewalColor,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: renewalColor.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                renewalStatusText,
                                style: Theme.of(context).textTheme.bodySmall!.copyWith(color: renewalColor),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.more_vert),
                      onPressed: () {
                        // Navigate to detail or show options
                        Navigator.pushNamed(
                          context,
                          '/detail',
                          arguments: subscription,
                        ).then((_) => _loadSubscriptions()); // Refresh on return
                      },
                    ),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        '/add_edit',
                        arguments: subscription,
                      ).then((_) => _loadSubscriptions()); // Refresh on return
                    },
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pushNamed(context, '/add_edit')
              .then((_) => _loadSubscriptions()); // Refresh on return
        },
        icon: const Icon(Icons.add),
        label: Text(localizations.addSubscription),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      bottomNavigationBar: const SafeArea(
        child: AdBanner(), // AdMob banner at the bottom
      ),
    );
  }
}

// lib/screens/add_edit_subscription_screen.dart
class AddEditSubscriptionScreen extends StatefulWidget {
  final Subscription? subscription;

  const AddEditSubscriptionScreen({super.key, this.subscription});

  @override
  State<AddEditSubscriptionScreen> createState() =>
      _AddEditSubscriptionScreenState();
}

class _AddEditSubscriptionScreenState extends State<AddEditSubscriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _costController;
  late BillingCycle _selectedCycle;
  late DateTime _selectedRenewalDate;
  late int _reminderDaysBefore;

  final SubscriptionManager _subscriptionManager = SubscriptionManager();

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.subscription?.name ?? '');
    _costController = TextEditingController(
        text: widget.subscription?.cost.toStringAsFixed(2) ?? '');
    _selectedCycle = widget.subscription?.cycle ?? BillingCycle.monthly;
    _selectedRenewalDate = widget.subscription?.nextRenewalDate ?? DateTime.now();
    _reminderDaysBefore = widget.subscription?.reminderDaysBefore ?? 3;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _costController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedRenewalDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null && picked != _selectedRenewalDate) {
      setState(() {
        _selectedRenewalDate = picked;
      });
    }
  }

  void _saveSubscription() async {
    if (_formKey.currentState!.validate()) {
      final String name = _nameController.text;
      final double cost = double.parse(_costController.text);

      if (widget.subscription == null) {
        // Add new subscription
        final newSubscription = Subscription(
          id: DateTime.now().millisecondsSinceEpoch.toString(), // Unique ID
          name: name,
          cost: cost,
          cycle: _selectedCycle,
          nextRenewalDate: _selectedRenewalDate,
          reminderDaysBefore: _reminderDaysBefore,
        );
        await _subscriptionManager.addSubscription(newSubscription);
      } else {
        // Update existing subscription
        final updatedSubscription = widget.subscription!.copyWith(
          name: name,
          cost: cost,
          cycle: _selectedCycle,
          nextRenewalDate: _selectedRenewalDate,
          reminderDaysBefore: _reminderDaysBefore,
        );
        await _subscriptionManager.updateSubscription(updatedSubscription);
      }
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.subscription == null
            ? localizations.addSubscription
            : localizations.editSubscription),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: localizations.subscriptionName,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return localizations.subscriptionName; // Generic error, could be more specific
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _costController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: '${localizations.cost} (${localizations.currencySymbol})',
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return localizations.cost; // Generic error
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              InputDecorator(
                decoration: InputDecoration(
                  labelText: localizations.billingCycle,
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<BillingCycle>(
                    isExpanded: true,
                    value: _selectedCycle,
                    onChanged: (BillingCycle? newValue) {
                      setState(() {
                        _selectedCycle = newValue!;
                      });
                    },
                    items: <BillingCycle>[
                      BillingCycle.monthly,
                      BillingCycle.yearly,
                    ].map<DropdownMenuItem<BillingCycle>>(
                        (BillingCycle value) {
                      return DropdownMenuItem<BillingCycle>(
                        value: value,
                        child: Text(value == BillingCycle.monthly
                            ? localizations.monthly
                            : localizations.yearly),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => _selectDate(context),
                child: AbsorbPointer(
                  child: TextFormField(
                    decoration: InputDecoration(
                      labelText: localizations.nextRenewalDate,
                      border: const OutlineInputBorder(),
                      suffixIcon: const Icon(Icons.calendar_today),
                    ),
                    controller: TextEditingController(
                        text: localizations.date(_selectedRenewalDate)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              InputDecorator(
                decoration: InputDecoration(
                  labelText: localizations.renewalReminderDays,
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: _reminderDaysBefore,
                    onChanged: (int? newValue) {
                      setState(() {
                        _reminderDaysBefore = newValue!;
                      });
                    },
                    items: <int>[1, 3, 5, 7, 14, 30].map<DropdownMenuItem<int>>(
                        (int value) {
                      return DropdownMenuItem<int>(
                        value: value,
                        child: Text('$value ${localizations.daysLeft(value).split(' ')[1]}'), // Assuming 'X days left' format
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saveSubscription,
                  icon: const Icon(Icons.save),
                  label: Text(localizations.save),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    textStyle: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const SafeArea(
        child: AdBanner(),
      ),
    );
  }
}

// lib/screens/settings_screen.dart
class SettingsScreen extends StatefulWidget {
  final ValueChanged<Locale> onLocaleChanged;

  const SettingsScreen({super.key, required this.onLocaleChanged});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Locale _currentLocale;
  int _reminderDays = 3; // Default reminder days

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final String? langCode = prefs.getString('languageCode');
    final int? reminderDays = prefs.getInt('reminderDays');

    setState(() {
      _currentLocale = Locale(langCode ?? 'ko'); // Default to Korean
      _reminderDays = reminderDays ?? 3; // Default to 3 days
    });
  }

  Future<void> _saveLanguage(Locale locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('languageCode', locale.languageCode);
    setState(() {
      _currentLocale = locale;
    });
    widget.onLocaleChanged(locale); // Notify parent to rebuild MaterialApp
  }

  Future<void> _saveReminderDays(int days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('reminderDays', days);
    setState(() {
      _reminderDays = days;
    });
    // In a real app, this would also trigger a notification manager to update pending notifications.
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.settings),
      ),
      body: ListView(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              localizations.language,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          RadioListTile<Locale>(
            title: Text(localizations.korean),
            value: const Locale('ko'),
            groupValue: _currentLocale,
            onChanged: (Locale? value) {
              if (value != null) {
                _saveLanguage(value);
              }
            },
          ),
          RadioListTile<Locale>(
            title: Text(localizations.english),
            value: const Locale('en'),
            groupValue: _currentLocale,
            onChanged: (Locale? value) {
              if (value != null) {
                _saveLanguage(value);
              }
            },
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              localizations.notificationSettings,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          ListTile(
            title: Text(localizations.renewalReminderDays),
            trailing: DropdownButton<int>(
              value: _reminderDays,
              onChanged: (int? newValue) {
                if (newValue != null) {
                  _saveReminderDays(newValue);
                }
              },
              items: <int>[1, 3, 5, 7, 14, 30]
                  .map<DropdownMenuItem<int>>((int value) {
                return DropdownMenuItem<int>(
                  value: value,
                  child: Text('$value ${localizations.daysLeft(value).split(' ')[1]}'),
                );
              }).toList(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const SafeArea(
        child: AdBanner(),
      ),
    );
  }
}

// lib/screens/subscription_detail_screen.dart
class SubscriptionDetailScreen extends StatefulWidget {
  final Subscription subscription;

  const SubscriptionDetailScreen({super.key, required this.subscription});

  @override
  State<SubscriptionDetailScreen> createState() => _SubscriptionDetailScreenState();
}

class _SubscriptionDetailScreenState extends State<SubscriptionDetailScreen> {
  late Subscription _currentSubscription;
  final SubscriptionManager _subscriptionManager = SubscriptionManager();

  @override
  void initState() {
    super.initState();
    _currentSubscription = widget.subscription;
  }

  Future<void> _updateSubscriptionStatus(SubscriptionStatus newStatus) async {
    final newHistoryEntry = SubscriptionStatusHistoryEntry(
      status: newStatus,
      timestamp: DateTime.now(),
    );

    final updatedHistory = List<SubscriptionStatusHistoryEntry>.from(_currentSubscription.statusHistory)
      ..add(newHistoryEntry);

    final updatedSubscription = _currentSubscription.copyWith(
      status: newStatus,
      statusHistory: updatedHistory,
    );

    await _subscriptionManager.updateSubscription(updatedSubscription);
    setState(() {
      _currentSubscription = updatedSubscription;
    });
  }

  String _getStatusText(BuildContext context, SubscriptionStatus status) {
    final localizations = AppLocalizations.of(context);
    switch (status) {
      case SubscriptionStatus.active: return localizations.active;
      case SubscriptionStatus.canceled: return localizations.canceled;
      case SubscriptionStatus.paused: return localizations.paused;
    }
  }

  Widget _buildStatusChip(BuildContext context, SubscriptionStatus status) {
    Color chipColor;
    Color textColor;
    final localizations = AppLocalizations.of(context);

    switch (status) {
      case SubscriptionStatus.active:
        chipColor = Theme.of(context).colorScheme.primaryContainer;
        textColor = Theme.of(context).colorScheme.onPrimaryContainer;
        break;
      case SubscriptionStatus.canceled:
        chipColor = Theme.of(context).colorScheme.errorContainer;
        textColor = Theme.of(context).colorScheme.onErrorContainer;
        break;
      case SubscriptionStatus.paused:
        chipColor = Theme.of(context).colorScheme.tertiaryContainer;
        textColor = Theme.of(context).colorScheme.onTertiaryContainer;
        break;
    }

    return Chip(
      label: Text(_getStatusText(context, status)),
      backgroundColor: chipColor,
      labelStyle: TextStyle(color: textColor),
    );
  }

  Future<void> _showStatusUpdateDialog() async {
    final localizations = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(localizations.updateStatus),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: SubscriptionStatus.values.map((status) {
              return RadioListTile<SubscriptionStatus>(
                title: Text(_getStatusText(dialogContext, status)),
                value: status,
                groupValue: _currentSubscription.status,
                onChanged: (SubscriptionStatus? value) {
                  if (value != null && value != _currentSubscription.status) {
                    _updateSubscriptionStatus(value);
                  }
                  Navigator.of(dialogContext).pop();
                },
              );
            }).toList(),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(localizations.cancel),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.subscriptionDetails),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              await Navigator.pushNamed(
                context,
                '/add_edit',
                arguments: _currentSubscription,
              );
              // After returning from edit screen, reload the subscription
              final refreshedSubscriptions = await _subscriptionManager.loadSubscriptions();
              setState(() {
                _currentSubscription = refreshedSubscriptions.firstWhere((sub) => sub.id == _currentSubscription.id);
              });
            },
            tooltip: localizations.editSubscription,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _currentSubscription.name,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDetailRow(
                      context,
                      localizations.cost,
                      '${localizations.currencySymbol}${_currentSubscription.cost.toStringAsFixed(2)}',
                    ),
                    const Divider(),
                    _buildDetailRow(
                      context,
                      localizations.billingCycle,
                      _currentSubscription.cycle == BillingCycle.monthly
                          ? localizations.monthly
                          : localizations.yearly,
                    ),
                    const Divider(),
                    _buildDetailRow(
                      context,
                      localizations.nextRenewalDate,
                      localizations.date(_currentSubscription.nextRenewalDate),
                    ),
                    const Divider(),
                    _buildDetailRow(
                      context,
                      localizations.renewalReminderDays,
                      '${_currentSubscription.reminderDaysBefore} ${localizations.daysLeft(0).split(' ')[1]}', // Just use 'days'
                    ),
                    const Divider(),
                    _buildDetailRow(
                      context,
                      localizations.status,
                      '', // Status chip will be here
                      trailingWidget: _buildStatusChip(context, _currentSubscription.status),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        icon: const Icon(Icons.change_circle),
                        label: Text(localizations.updateStatus),
                        onPressed: _showStatusUpdateDialog,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              localizations.statusHistory,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Card(
              elevation: 2,
              child: ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _currentSubscription.statusHistory.length,
                itemBuilder: (context, index) {
                  final entry = _currentSubscription.statusHistory[index];
                  return ListTile(
                    leading: _buildStatusChip(context, entry.status),
                    title: Text(localizations.date(entry.timestamp)),
                    subtitle: Text(DateFormat.Hm(localizations.locale.languageCode).format(entry.timestamp)),
                  );
                },
              ),
            ),
            const SizedBox(height: 80), // To make space for FAB and Ad
          ],
        ),
      ),
      bottomNavigationBar: const SafeArea(
        child: AdBanner(),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value, {Widget? trailingWidget}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          if (trailingWidget != null) trailingWidget else Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

// lib/screens/statistics_screen.dart
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  List<Subscription> _subscriptions = [];
  final SubscriptionManager _subscriptionManager = SubscriptionManager();

  @override
  void initState() {
    super.initState();
    _loadSubscriptions();
  }

  Future<void> _loadSubscriptions() async {
    final List<Subscription> allSubscriptions =
        await _subscriptionManager.loadSubscriptions();
    setState(() {
      _subscriptions = allSubscriptions.where((sub) => sub.status == SubscriptionStatus.active).toList();
    });
  }

  double get _totalMonthlySpend {
    return _subscriptions.fold(0.0, (sum, sub) {
      if (sub.cycle == BillingCycle.monthly) {
        return sum + sub.cost;
      } else if (sub.cycle == BillingCycle.yearly) {
        return sum + (sub.cost / 12); // Average yearly cost over 12 months
      }
      return sum;
    });
  }

  double get _totalAnnualSpend {
    return _subscriptions.fold(0.0, (sum, sub) {
      if (sub.cycle == BillingCycle.yearly) {
        return sum + sub.cost;
      } else if (sub.cycle == BillingCycle.monthly) {
        return sum + (sub.cost * 12);
      }
      return sum;
    });
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.statistics),
      ),
      body: _subscriptions.isEmpty
          ? Center(
              child: Text(
                localizations.noSubscriptionsYet,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
            )
          : SingleChildScrollView(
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
                          Text(
                            localizations.totalMonthlySpend,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${localizations.currencySymbol}${_totalMonthlySpend.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            localizations.totalAnnualSpend,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${localizations.currencySymbol}${_totalAnnualSpend.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    '${localizations.homeTitle} (${localizations.active})',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _subscriptions.length,
                    itemBuilder: (context, index) {
                      final sub = _subscriptions[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          title: Text(sub.name),
                          subtitle: Text(
                            '${localizations.currencySymbol}${sub.cost.toStringAsFixed(2)} '
                            '(${sub.cycle == BillingCycle.monthly ? localizations.monthly : localizations.yearly})',
                          ),
                          trailing: Icon(
                            sub.cycle == BillingCycle.monthly
                                ? Icons.calendar_month
                                : Icons.calendar_today,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 80), // For FAB and Ad
                ],
              ),
            ),
      bottomNavigationBar: const SafeArea(
        child: AdBanner(),
      ),
    );
  }
}