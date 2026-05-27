import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:math';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.system;
  bool _onboardingCompleted = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final String? appTheme = prefs.getString('appTheme');
    final bool? onboardingCompleted = prefs.getBool('onboardingCompleted');

    setState(() {
      _themeMode = appTheme == 'dark' ? ThemeMode.dark : (appTheme == 'light' ? ThemeMode.light : ThemeMode.system);
      _onboardingCompleted = onboardingCompleted ?? false;
    });
  }

  void _changeTheme(ThemeMode themeMode) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _themeMode = themeMode;
    });
    await prefs.setString('appTheme', themeMode == ThemeMode.dark ? 'dark' : (themeMode == ThemeMode.light ? 'light' : 'system'));
  }

  void _setOnboardingCompleted(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _onboardingCompleted = completed;
    });
    await prefs.setBool('onboardingCompleted', completed);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '워드와이즈: 오늘의 단어',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.light),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      initialRoute: _onboardingCompleted ? '/' : '/onboarding',
      routes: {
        '/': (context) => HomeScreen(changeTheme: _changeTheme, currentTheme: _themeMode),
        '/onboarding': (context) => OnboardingScreen(onOnboardingComplete: () => _setOnboardingCompleted(true)),
        '/worddetail': (context) => const WordDetailScreen(),
        '/wordlist': (context) => const WordListScreen(),
        '/quiz': (context) => const QuizScreen(),
      },
    );
  }
}

class Word {
  final String id;
  final String word;
  final String? phonetic;
  final String? pronunciationUrl;
  final String definition;
  final String? exampleSentence;
  final List<String>? synonyms;
  final List<String>? antonyms;
  final DateTime addedDate;
  int masteryLevel; // 0-5
  DateTime? lastReviewed;
  DateTime? nextReview;
  bool isLearned;

  Word({
    required this.id,
    required this.word,
    this.phonetic,
    this.pronunciationUrl,
    required this.definition,
    this.exampleSentence,
    this.synonyms,
    this.antonyms,
    required this.addedDate,
    this.masteryLevel = 0,
    this.lastReviewed,
    this.nextReview,
    this.isLearned = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'word': word,
      'phonetic': phonetic,
      'pronunciationUrl': pronunciationUrl,
      'definition': definition,
      'exampleSentence': exampleSentence,
      'synonyms': synonyms,
      'antonyms': antonyms,
      'addedDate': addedDate.toIso8601String(),
      'masteryLevel': masteryLevel,
      'lastReviewed': lastReviewed?.toIso8601String(),
      'nextReview': nextReview?.toIso8601String(),
      'isLearned': isLearned,
    };
  }

  factory Word.fromJson(Map<String, dynamic> json) {
    return Word(
      id: json['id'],
      word: json['word'],
      phonetic: json['phonetic'],
      pronunciationUrl: json['pronunciationUrl'],
      definition: json['definition'],
      exampleSentence: json['exampleSentence'],
      synonyms: (json['synonyms'] as List<dynamic>?)?.map((e) => e as String).toList(),
      antonyms: (json['antonyms'] as List<dynamic>?)?.map((e) => e as String).toList(),
      addedDate: DateTime.parse(json['addedDate']),
      masteryLevel: json['masteryLevel'],
      lastReviewed: json['lastReviewed'] != null ? DateTime.parse(json['lastReviewed']) : null,
      nextReview: json['nextReview'] != null ? DateTime.parse(json['nextReview']) : null,
      isLearned: json['isLearned'],
    );
  }
}

class DailyWordEntry {
  final DateTime date;
  final String wordId;

  DailyWordEntry({required this.date, required this.wordId});

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String().split('T')[0],
      'wordId': wordId,
    };
  }

  factory DailyWordEntry.fromJson(Map<String, dynamic> json) {
    return DailyWordEntry(
      date: DateTime.parse(json['date']),
      wordId: json['wordId'],
    );
  }
}

class WordManager {
  static const String _wordsKey = 'words';
  static const String _dailyWordsKey = 'dailyWords';

  static Future<List<Word>> loadWords() async {
    final prefs = await SharedPreferences.getInstance();
    final String? wordsJson = prefs.getString(_wordsKey);
    if (wordsJson == null) {
      return [];
    }
    final List<dynamic> jsonList = jsonDecode(wordsJson);
    return jsonList.map((json) => Word.fromJson(json)).toList();
  }

  static Future<void> saveWords(List<Word> words) async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> jsonList = words.map((word) => word.toJson()).toList();
    await prefs.setString(_wordsKey, jsonEncode(jsonList));
  }

  static Future<List<DailyWordEntry>> loadDailyWords() async {
    final prefs = await SharedPreferences.getInstance();
    final String? dailyWordsJson = prefs.getString(_dailyWordsKey);
    if (dailyWordsJson == null) {
      return [];
    }
    final List<dynamic> jsonList = jsonDecode(dailyWordsJson);
    return jsonList.map((json) => DailyWordEntry.fromJson(json)).toList();
  }

  static Future<void> saveDailyWords(List<DailyWordEntry> dailyWords) async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> jsonList = dailyWords.map((entry) => entry.toJson()).toList();
    await prefs.setString(_dailyWordsKey, jsonEncode(jsonList));
  }

  static Word _generateRandomWord() {
    final random = Random();
    final List<Map<String, String>> predefinedWords = [
      {
        "word": "Serendipity",
        "definition": "우연히, 그리고 뜻밖에 좋은 일을 발견하는 능력",
        "example": "Finding that antique watch at the flea market was pure serendipity.",
        "phonetic": "/ˌsɛrənˈdɪpɪti/",
        "synonyms": "chance, fate, luck",
        "antonyms": "misfortune, bad luck"
      },
      {
        "word": "Ephemeral",
        "definition": "수명이 짧은; 단명하는",
        "example": "The beauty of a cherry blossom is ephemeral.",
        "phonetic": "/ɪˈfɛmərəl/",
        "synonyms": "short-lived, transient",
        "antonyms": "eternal, permanent"
      },
      {
        "word": "Mellifluous",
        "definition": "듣기 좋은; 감미로운",
        "example": "Her mellifluous voice captivated the audience.",
        "phonetic": "/mɛˈlɪfluəs/",
        "synonyms": "harmonious, sweet-sounding",
        "antonyms": "cacophonous, harsh"
      },
      {
        "word": "Obfuscate",
        "definition": "애매하게 만들다; 혼란스럽게 하다",
        "example": "The lawyer tried to obfuscate the facts with complex terminology.",
        "phonetic": "/ˈɒbfəskeɪt/",
        "synonyms": "obscure, confuse",
        "antonyms": "clarify, elucidate"
      },
      {
        "word": "Panacea",
        "definition": "만병통치약; 모든 문제의 해결책",
        "example": "There is no single panacea for all the world's problems.",
        "phonetic": "/ˌpænəˈsiːə/",
        "synonyms": "cure-all, universal remedy",
        "antonyms": "poison, disease"
      },
      {
        "word": "Quintessential",
        "definition": "본질적인; 전형적인",
        "example": "He was the quintessential rock star, with long hair and a leather jacket.",
        "phonetic": "/ˌkwɪntəˈsɛnʃəl/",
        "synonyms": "typical, archetypal",
        "antonyms": "untypical, abnormal"
      },
      {
        "word": "Ubiquitous",
        "definition": "어디에나 있는; 아주 흔한",
        "example": "Mobile phones have become ubiquitous in modern society.",
        "phonetic": "/juːˈbɪkwɪtəs/",
        "synonyms": "omnipresent, pervasive",
        "antonyms": "rare, scarce"
      },
      {
        "word": "Vacillate",
        "definition": "흔들리다; 망설이다",
        "example": "She vacillated between the two options for a long time.",
        "phonetic": "/ˈvæsɪleɪt/",
        "synonyms": "waver, hesitate",
        "antonyms": "decide, resolve"
      },
      {
        "word": "Zephyr",
        "definition": "서풍; 미풍",
        "example": "A gentle zephyr rustled the leaves in the trees.",
        "phonetic": "/ˈzɛfər/",
        "synonyms": "breeze, gust",
        "antonyms": "gale, storm"
      },
      {
        "word": "Capricious",
        "definition": "변덕스러운; 예측할 수 없는",
        "example": "The weather in spring can be very capricious.",
        "phonetic": "/kəˈprɪʃəs/",
        "synonyms": "fickle, whimsical",
        "antonyms": "stable, consistent"
      },
      {
        "word": "Benevolent",
        "definition": "자비로운; 인자한",
        "example": "The benevolent king was loved by all his subjects.",
        "phonetic": "/bəˈnɛvələnt/",
        "synonyms": "kind, compassionate",
        "antonyms": "malevolent, cruel"
      },
      {
        "word": "Deleterious",
        "definition": "해로운; 유해한",
        "example": "Smoking has many deleterious effects on health.",
        "phonetic": "/ˌdɛlɪˈtɪəriəs/",
        "synonyms": "harmful, detrimental",
        "antonyms": "beneficial, helpful"
      },
      {
        "word": "Empathy",
        "definition": "공감; 감정이입",
        "example": "She had a deep empathy for the plight of refugees.",
        "phonetic": "/ˈɛmpəθi/",
        "synonyms": "understanding, compassion",
        "antonyms": "apathy, indifference"
      },
      {
        "word": "Fidelity",
        "definition": "충실함; 성실함",
        "example": "The novel explores the themes of love and marital fidelity.",
        "phonetic": "/fɪˈdɛlɪti/",
        "synonyms": "loyalty, faithfulness",
        "antonyms": "disloyalty, treachery"
      },
      {
        "word": "Gregarious",
        "definition": "사교적인; 군집성의",
        "example": "Dolphins are gregarious creatures, often seen in large pods.",
        "phonetic": "/ɡrɪˈɡɛəriəs/",
        "synonyms": "sociable, outgoing",
        "antonyms": "reclusive, unsociable"
      },
    ];
    final selectedWord = predefinedWords[random.nextInt(predefinedWords.length)];
    return Word(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      word: selectedWord['word']!,
      definition: selectedWord['definition']!,
      exampleSentence: selectedWord['example']!,
      phonetic: selectedWord['phonetic'],
      synonyms: selectedWord['synonyms']?.split(', ') ?? [],
      antonyms: selectedWord['antonyms']?.split(', ') ?? [],
      addedDate: DateTime.now(),
    );
  }

  static Future<Word> fetchDailyWord(DateTime date) async {
    final today = DateTime(date.year, date.month, date.day);
    final prefs = await SharedPreferences.getInstance();
    final String? lastDailyWordFetchDateStr = prefs.getString('lastDailyWordFetchDate');
    final DateTime? lastDailyWordFetchDate = lastDailyWordFetchDateStr != null ? DateTime.parse(lastDailyWordFetchDateStr) : null;

    List<DailyWordEntry> dailyWords = await loadDailyWords();
    List<Word> allWords = await loadWords();

    DailyWordEntry? todayEntry = dailyWords.firstWhereOrNull((entry) =>
        entry.date.year == today.year &&
        entry.date.month == today.month &&
        entry.date.day == today.day);

    if (todayEntry != null) {
      Word? word = allWords.firstWhereOrNull((w) => w.id == todayEntry.wordId);
      if (word != null) {
        return word;
      }
    }

    // New day or word not found, generate a new one
    Word newWord = _generateRandomWord();
    allWords.add(newWord); // Add new word to overall words list
    await saveWords(allWords);

    dailyWords.add(DailyWordEntry(date: today, wordId: newWord.id));
    await saveDailyWords(dailyWords);

    await prefs.setString('lastDailyWordFetchDate', today.toIso8601String());

    return newWord;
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

class BannerAdWidget extends StatefulWidget {
  final String adUnitId;

  const BannerAdWidget({super.key, required this.adUnitId});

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
        onAdFailedToLoad: (ad, error) {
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

class HomeScreen extends StatefulWidget {
  final Function(ThemeMode) changeTheme;
  final ThemeMode currentTheme;

  const HomeScreen({super.key, required this.changeTheme, required this.currentTheme});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Word? _dailyWord;
  final PageController _pageController = PageController(initialPage: 1); // 0 for yesterday, 1 for today, 2 for tomorrow
  DateTime _currentDisplayDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadDailyWord(_currentDisplayDate);
  }

  Future<void> _loadDailyWord(DateTime date) async {
    final word = await WordManager.fetchDailyWord(date);
    setState(() {
      _dailyWord = word;
      _currentDisplayDate = date;
    });
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final displayDate = DateTime(date.year, date.month, date.day);

    if (displayDate.isAtSameMomentAs today) {
      return '오늘';
    } else if (displayDate.isAtSameMomentAs today.subtract(const Duration(days: 1))) {
      return '어제';
    } else if (displayDate.isAtSameMomentAs today.add(const Duration(days: 1))) {
      return '내일';
    } else {
      return '${date.month}월 ${date.day}일';
    }
  }

  void _navigateToWordDetail(Word word) async {
    final updatedWord = await Navigator.of(context).pushNamed(
      '/worddetail',
      arguments: word,
    ) as Word?;
    if (updatedWord != null) {
      _updateWordInList(updatedWord);
    }
  }

  Future<void> _updateWordInList(Word updatedWord) async {
    List<Word> allWords = await WordManager.loadWords();
    int index = allWords.indexWhere((w) => w.id == updatedWord.id);
    if (index != -1) {
      allWords[index] = updatedWord;
      await WordManager.saveWords(allWords);
      setState(() {
        if (_dailyWord?.id == updatedWord.id) {
          _dailyWord = updatedWord;
        }
      });
    }
  }

  Future<void> _addOrRemoveWord(Word word) async {
    List<Word> allWords = await WordManager.loadWords();
    int index = allWords.indexWhere((w) => w.id == word.id);
    if (index != -1) {
      Word currentWord = allWords[index];
      currentWord.isLearned = !currentWord.isLearned;
      await WordManager.saveWords(allWords);
      setState(() {
        _dailyWord = currentWord;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(currentWord.isLearned ? '단어장에 추가되었습니다.' : '단어장에서 제거되었습니다.'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('오늘의 단어'),
        leading: Builder(
          builder: (BuildContext context) {
            return IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () {
                _showSettingsSheet(context);
              },
            );
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.of(context).pushNamed('/wordlist');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _dailyWord == null
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.sentiment_dissatisfied, size: 48, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('오늘의 단어를 불러오는 중...', style: TextStyle(fontSize: 18)),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Text(_formatDate(_currentDisplayDate.subtract(const Duration(days: 1))), style: const TextStyle(fontSize: 16, color: Colors.grey)),
                            Text(_formatDate(_currentDisplayDate), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            Text(_formatDate(_currentDisplayDate.add(const Duration(days: 1))), style: const TextStyle(fontSize: 16, color: Colors.grey)),
                          ],
                        ),
                      ),
                      Expanded(
                        child: PageView.builder(
                          controller: _pageController,
                          onPageChanged: (index) {
                            if (index == 0) {
                              _currentDisplayDate = _currentDisplayDate.subtract(const Duration(days: 1));
                              _loadDailyWord(_currentDisplayDate);
                              _pageController.jumpToPage(1);
                            } else if (index == 2) {
                              _currentDisplayDate = _currentDisplayDate.add(const Duration(days: 1));
                              _loadDailyWord(_currentDisplayDate);
                              _pageController.jumpToPage(1);
                            }
                          },
                          itemBuilder: (context, index) {
                            return _buildWordCard(context, _dailyWord!);
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                        child: ElevatedButton(
                          onPressed: () => _navigateToWordDetail(_dailyWord!),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('단어 학습 시작', style: TextStyle(fontSize: 18)),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                        child: OutlinedButton(
                          onPressed: () => _addOrRemoveWord(_dailyWord!),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            _dailyWord!.isLearned ? '단어장에서 제거' : '단어장에 추가',
                            style: const TextStyle(fontSize: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          const BannerAdWidget(adUnitId: 'ca-app-pub-3940256099942544/6300978111'),
        ],
      ),
    );
  }

  Widget _buildWordCard(BuildContext context, Word word) {
    return Center(
      child: Card(
        margin: const EdgeInsets.all(16.0),
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                word.word,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              if (word.phonetic != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    word.phonetic!,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                word.definition,
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              if (word.exampleSentence != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Text(
                    '"${word.exampleSentence!}"',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontStyle: FontStyle.italic, color: Colors.grey[700]),
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: word.masteryLevel / 5,
                color: Theme.of(context).colorScheme.primary,
                backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
              ),
              const SizedBox(height: 4),
              Text('학습 수준: ${word.masteryLevel} / 5', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }

  void _showSettingsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext bc) {
        return SettingsBottomSheet(
          changeTheme: widget.changeTheme,
          currentTheme: widget.currentTheme,
        );
      },
    );
  }
}

class SettingsBottomSheet extends StatefulWidget {
  final Function(ThemeMode) changeTheme;
  final ThemeMode currentTheme;

  const SettingsBottomSheet({super.key, required this.changeTheme, required this.currentTheme});

  @override
  State<SettingsBottomSheet> createState() => _SettingsBottomSheetState();
}

class _SettingsBottomSheetState extends State<SettingsBottomSheet> {
  String? _notificationTime;
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();
    _loadNotificationTime();
  }

  Future<void> _loadNotificationTime() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationTime = prefs.getString('notificationTime');
      if (_notificationTime != null) {
        final parts = _notificationTime!.split(':');
        _selectedTime = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
      }
    });
  }

  Future<void> _setNotificationTime(TimeOfDay time) async {
    final prefs = await SharedPreferences.getInstance();
    final String timeString = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    await prefs.setString('notificationTime', timeString);
    setState(() {
      _notificationTime = timeString;
      _selectedTime = time;
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('알림 시간이 $timeString으로 설정되었습니다.')),
      );
    }
  }

  Future<void> _clearNotificationTime() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('notificationTime');
    setState(() {
      _notificationTime = null;
      _selectedTime = null;
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('알림 시간이 해제되었습니다.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '설정',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.brightness_6),
              title: const Text('앱 테마'),
              trailing: DropdownButton<ThemeMode>(
                value: widget.currentTheme,
                onChanged: (ThemeMode? newValue) {
                  if (newValue != null) {
                    widget.changeTheme(newValue);
                  }
                },
                items: const <DropdownMenuItem<ThemeMode>>[
                  DropdownMenuItem<ThemeMode>(
                    value: ThemeMode.system,
                    child: Text('시스템 기본값'),
                  ),
                  DropdownMenuItem<ThemeMode>(
                    value: ThemeMode.light,
                    child: Text('밝은 테마'),
                  ),
                  DropdownMenuItem<ThemeMode>(
                    value: ThemeMode.dark,
                    child: Text('어두운 테마'),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.notifications),
              title: const Text('단어 학습 알림'),
              subtitle: Text(_notificationTime != null ? '매일 $_notificationTime' : '설정 안됨'),
              onTap: () async {
                final TimeOfDay? picked = await showTimePicker(
                  context: context,
                  initialTime: _selectedTime ?? TimeOfDay.now(),
                );
                if (picked != null && picked != _selectedTime) {
                  _setNotificationTime(picked);
                }
              },
              trailing: _notificationTime != null
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: _clearNotificationTime,
                    )
                  : null,
            ),
            const SizedBox(height: 16),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('닫기'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onOnboardingComplete;

  const OnboardingScreen({super.key, required this.onOnboardingComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, String>> _onboardingPages = [
    {
      'title': '매일 새로운 단어 학습',
      'description': '매일 엄선된 새로운 영어 단어를 만나보세요. 발음, 뜻, 예문까지 완벽하게 학습할 수 있습니다.',
      'image': 'assets/images/onboarding1.png', // Placeholder
    },
    {
      'title': '나만의 단어장 관리',
      'description': '학습 중인 단어와 마스터한 단어를 효율적으로 관리하고 언제든 복습할 수 있습니다.',
      'image': 'assets/images/onboarding2.png', // Placeholder
    },
    {
      'title': '재미있는 퀴즈로 복습',
      'description': '다양한 퀴즈를 통해 학습한 단어를 복습하고 어휘 실력을 점검해보세요.',
      'image': 'assets/images/onboarding3.png', // Placeholder
    },
    {
      'title': '맞춤형 학습 진행',
      'description': '학습 기록과 진행 상황을 한눈에 확인하고, 알림 설정을 통해 꾸준히 학습할 수 있습니다.',
      'image': 'assets/images/onboarding4.png', // Placeholder
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _onboardingPages.length,
              onPageChanged: (int page) {
                setState(() {
                  _currentPage = page;
                });
              },
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Placeholder for image
                      Icon(Icons.lightbulb_outline, size: 100, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(height: 40),
                      Text(
                        _onboardingPages[index]['title']!,
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        _onboardingPages[index]['description']!,
                        style: Theme.of(context).textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 30.0),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _onboardingPages.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 4.0),
                      height: 8.0,
                      width: _currentPage == index ? 24.0 : 8.0,
                      decoration: BoxDecoration(
                        color: _currentPage == index ? Theme.of(context).colorScheme.primary : Colors.grey,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (_currentPage < _onboardingPages.length - 1) {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeIn,
                        );
                      } else {
                        widget.onOnboardingComplete();
                        Navigator.of(context).pushReplacementNamed('/');
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      _currentPage == _onboardingPages.length - 1 ? '시작하기' : '다음',
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ),
                if (_currentPage < _onboardingPages.length - 1)
                  TextButton(
                    onPressed: () {
                      widget.onOnboardingComplete();
                      Navigator.of(context).pushReplacementNamed('/');
                    },
                    child: const Text('건너뛰기'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


class WordDetailScreen extends StatefulWidget {
  const WordDetailScreen({super.key});

  @override
  State<WordDetailScreen> createState() => _WordDetailScreenState();
}

class _WordDetailScreenState extends State<WordDetailScreen> {
  Word? _word;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _word = ModalRoute.of(context)?.settings.arguments as Word?;
    if (_word == null) {
      // Handle case where word is not passed, e.g., navigate back or show error
      // For this exercise, we assume it's always passed.
      // In a real app, might fetch a default word or show an error.
    }
  }

  void _changeMasteryLevel(int level) async {
    if (_word == null) return;
    setState(() {
      _word!.masteryLevel = level;
      _word!.lastReviewed = DateTime.now();
      if (level == 5) {
        _word!.isLearned = true;
        _word!.nextReview = null;
      } else if (level > 0) {
        _word!.isLearned = true; // Mark as learned if mastery level is above 0
        _word!.nextReview = DateTime.now().add(Duration(days: level * 2)); // Simple SRS
      } else {
        _word!.isLearned = false;
        _word!.nextReview = null;
      }
    });
    List<Word> allWords = await WordManager.loadWords();
    int index = allWords.indexWhere((w) => w.id == _word!.id);
    if (index != -1) {
      allWords[index] = _word!;
      await WordManager.saveWords(allWords);
    }
    if (context.mounted) {
      Navigator.pop(context, _word); // Pass updated word back to previous screen
    }
  }

  void _toggleWordLearned() async {
    if (_word == null) return;
    setState(() {
      _word!.isLearned = !_word!.isLearned;
      if (!_word!.isLearned) {
        _word!.masteryLevel = 0;
        _word!.lastReviewed = null;
        _word!.nextReview = null;
      } else if (_word!.masteryLevel == 0) {
        _word!.masteryLevel = 1; // Set to 1 if added to wordbook and mastery is 0
        _word!.lastReviewed = DateTime.now();
        _word!.nextReview = DateTime.now().add(const Duration(days: 2));
      }
    });
    List<Word> allWords = await WordManager.loadWords();
    int index = allWords.indexWhere((w) => w.id == _word!.id);
    if (index != -1) {
      allWords[index] = _word!;
      await WordManager.saveWords(allWords);
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_word!.isLearned ? '단어장에 추가되었습니다.' : '단어장에서 제거되었습니다.'),
          duration: const Duration(seconds: 1),
        ),
      );
      Navigator.pop(context, _word); // Pass updated word back to previous screen
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_word == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('단어 상세')),
        body: const Center(child: Text('단어를 불러올 수 없습니다.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_word!.word),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context, _word); // Ensure the updated word is passed back
          },
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _word!.word,
                        style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.volume_up),
                        onPressed: () {
                          // Implement pronunciation playback
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('발음 재생 기능은 아직 구현되지 않았습니다.')),
                          );
                        },
                      ),
                    ],
                  ),
                  if (_word!.phonetic != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        _word!.phonetic!,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey),
                      ),
                    ),
                  const SizedBox(height: 24),
                  Text(
                    '뜻:',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      _word!.definition,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                  if (_word!.exampleSentence != null) ...[
                    const SizedBox(height: 24),
                    Text(
                      '예문:',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        _word!.exampleSentence!,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
                      ),
                    ),
                  ],
                  if (_word!.synonyms != null && _word!.synonyms!.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      '동의어:',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        _word!.synonyms!.join(', '),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ],
                  if (_word!.antonyms != null && _word!.antonyms!.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      '반의어:',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        _word!.antonyms!.join(', '),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    '학습 수준:',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Slider(
                    value: _word!.masteryLevel.toDouble(),
                    min: 0,
                    max: 5,
                    divisions: 5,
                    label: _word!.masteryLevel.toString(),
                    onChanged: (double value) {
                      _changeMasteryLevel(value.toInt());
                    },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(
                      6,
                      (index) => Text('$index', style: Theme.of(context).textTheme.bodySmall),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _changeMasteryLevel(5),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            foregroundColor: Theme.of(context).colorScheme.onPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text('마스터', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _changeMasteryLevel(min(5, _word!.masteryLevel + 1)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text('잘했어요', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _changeMasteryLevel(max(0, _word!.masteryLevel - 1)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text('다시 보기', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _toggleWordLearned,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: _word!.isLearned ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.primary),
                        foregroundColor: _word!.isLearned ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.primary,
                      ),
                      child: Text(
                        _word!.isLearned ? '단어장에서 제거' : '단어장에 추가',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const BannerAdWidget(adUnitId: 'ca-app-pub-3940256099942544/6300978111'),
        ],
      ),
    );
  }
}

class WordListScreen extends StatefulWidget {
  const WordListScreen({super.key});

  @override
  State<WordListScreen> createState() => _WordListScreenState();
}

enum WordFilter { all, learning, mastered, reviewNeeded }
enum WordSort { addedDate, alphabetical, masteryLevel, nextReview }

class _WordListScreenState extends State<WordListScreen> with SingleTickerProviderStateMixin {
  List<Word> _words = [];
  WordFilter _currentFilter = WordFilter.all;
  WordSort _currentSort = WordSort.addedDate;
  String _searchQuery = '';
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_handleTabSelection);
    _loadWords();
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabSelection);
    _tabController.dispose();
    super.dispose();
  }

  void _handleTabSelection() {
    setState(() {
      _currentFilter = WordFilter.values[_tabController.index];
    });
    _loadWords();
  }

  Future<void> _loadWords() async {
    List<Word> allWords = await WordManager.loadWords();
    setState(() {
      _words = allWords;
    });
  }

  List<Word> _getFilteredAndSortedWords() {
    List<Word> filteredWords = _words.where((word) {
      bool matchesFilter = true;
      if (_currentFilter == WordFilter.learning) {
        matchesFilter = word.isLearned && word.masteryLevel < 5;
      } else if (_currentFilter == WordFilter.mastered) {
        matchesFilter = word.isLearned && word.masteryLevel == 5;
      } else if (_currentFilter == WordFilter.reviewNeeded) {
        final now = DateTime.now();
        matchesFilter = word.isLearned && word.masteryLevel < 5 && word.nextReview != null && word.nextReview!.isBefore(now);
      }
      return matchesFilter && word.word.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    filteredWords.sort((a, b) {
      switch (_currentSort) {
        case WordSort.addedDate:
          return b.addedDate.compareTo(a.addedDate);
        case WordSort.alphabetical:
          return a.word.compareTo(b.word);
        case WordSort.masteryLevel:
          return b.masteryLevel.compareTo(a.masteryLevel);
        case WordSort.nextReview:
          if (a.nextReview == null && b.nextReview == null) return 0;
          if (a.nextReview == null) return 1;
          if (b.nextReview == null) return -1;
          return a.nextReview!.compareTo(b.nextReview!);
      }
    });
    return filteredWords;
  }

  void _navigateToWordDetail(Word word) async {
    final updatedWord = await Navigator.of(context).pushNamed(
      '/worddetail',
      arguments: word,
    ) as Word?;
    if (updatedWord != null) {
      await _loadWords(); // Reload all words to reflect changes
    }
  }

  Future<void> _deleteWord(Word word) async {
    List<Word> allWords = await WordManager.loadWords();
    allWords.removeWhere((w) => w.id == word.id);
    await WordManager.saveWords(allWords);
    await _loadWords();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('단어가 삭제되었습니다.'), duration: Duration(seconds: 1)),
      );
    }
  }

  Future<void> _addWord() async {
    final TextEditingController wordController = TextEditingController();
    final TextEditingController definitionController = TextEditingController();
    final TextEditingController exampleController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('새 단어 추가'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: wordController,
              decoration: const InputDecoration(labelText: '단어'),
            ),
            TextField(
              controller: definitionController,
              decoration: const InputDecoration(labelText: '뜻'),
            ),
            TextField(
              controller: exampleController,
              decoration: const InputDecoration(labelText: '예문 (선택 사항)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (wordController.text.isNotEmpty && definitionController.text.isNotEmpty) {
                final newWord = Word(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  word: wordController.text,
                  definition: definitionController.text,
                  exampleSentence: exampleController.text.isNotEmpty ? exampleController.text : null,
                  addedDate: DateTime.now(),
                  isLearned: true, // Automatically add to wordbook
                );
                List<Word> allWords = await WordManager.loadWords();
                allWords.add(newWord);
                await WordManager.saveWords(allWords);
                if (context.mounted) {
                  Navigator.pop(context);
                }
                await _loadWords();
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('단어와 뜻을 입력해주세요.')),
                  );
                }
              }
            },
            child: const Text('추가'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredWords = _getFilteredAndSortedWords();

    return Scaffold(
      appBar: AppBar(
        title: const Text('나만의 단어장'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sort),
            onPressed: () {
              _showSortOptions(context);
            },
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              _showFilterOptions(context);
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: '모든 단어'),
            Tab(text: '학습 중'),
            Tab(text: '마스터'),
            Tab(text: '복습 필요'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: '단어 검색...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
          Expanded(
            child: filteredWords.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.book_outlined, size: 48, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isNotEmpty ? '검색 결과가 없습니다.' : '단어장에 단어가 없습니다.',
                          style: const TextStyle(fontSize: 18),
                        ),
                        if (_searchQuery.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: ElevatedButton(
                              onPressed: _addWord,
                              child: const Text('새 단어 추가'),
                            ),
                          )
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredWords.length,
                    itemBuilder: (context, index) {
                      final word = filteredWords[index];
                      return Dismissible(
                        key: Key(word.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (direction) {
                          _deleteWord(word);
                        },
                        child: Card(
                          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: ListTile(
                            title: Text(word.word, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(word.definition, maxLines: 1, overflow: TextOverflow.ellipsis),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('수준: ${word.masteryLevel}'),
                                if (word.nextReview != null && word.masteryLevel < 5)
                                  Text(
                                    '복습: ${_formatNextReviewDate(word.nextReview!)}',
                                    style: TextStyle(fontSize: 12, color: word.nextReview!.isBefore(DateTime.now()) ? Colors.red : Colors.grey),
                                  ),
                              ],
                            ),
                            onTap: () => _navigateToWordDetail(word),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const BannerAdWidget(adUnitId: 'ca-app-pub-3940256099942544/6300978111'),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addWord,
        child: const Icon(Icons.add),
      ),
    );
  }

  String _formatNextReviewDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final reviewDate = DateTime(date.year, date.month, date.day);

    if (reviewDate.isAtSameMomentAs today) {
      return '오늘';
    } else if (reviewDate.isAtSameMomentAs today.add(const Duration(days: 1))) {
      return '내일';
    } else if (reviewDate.isBefore(today)) {
      return '기한 지남';
    } else {
      return '${date.month}/${date.day}';
    }
  }

  void _showSortOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext bc) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                title: Text('정렬', style: Theme.of(context).textTheme.headlineSmall),
              ),
              RadioListTile<WordSort>(
                title: const Text('최근 추가된 단어'),
                value: WordSort.addedDate,
                groupValue: _currentSort,
                onChanged: (WordSort? value) {
                  if (value != null) {
                    setState(() {
                      _currentSort = value;
                    });
                    Navigator.pop(context);
                  }
                },
              ),
              RadioListTile<WordSort>(
                title: const Text('알파벳 순'),
                value: WordSort.alphabetical,
                groupValue: _currentSort,
                onChanged: (WordSort? value) {
                  if (value != null) {
                    setState(() {
                      _currentSort = value;
                    });
                    Navigator.pop(context);
                  }
                },
              ),
              RadioListTile<WordSort>(
                title: const Text('학습 수준'),
                value: WordSort.masteryLevel,
                groupValue: _currentSort,
                onChanged: (WordSort? value) {
                  if (value != null) {
                    setState(() {
                      _currentSort = value;
                    });
                    Navigator.pop(context);
                  }
                },
              ),
              RadioListTile<WordSort>(
                title: const Text('다음 복습일'),
                value: WordSort.nextReview,
                groupValue: _currentSort,
                onChanged: (WordSort? value) {
                  if (value != null) {
                    setState(() {
                      _currentSort = value;
                    });
                    Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showFilterOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext bc) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                title: Text('필터', style: Theme.of(context).textTheme.headlineSmall),
              ),
              RadioListTile<WordFilter>(
                title: const Text('모든 단어'),
                value: WordFilter.all,
                groupValue: _currentFilter,
                onChanged: (WordFilter? value) {
                  if (value != null) {
                    setState(() {
                      _currentFilter = value;
                      _tabController.index = value.index;
                    });
                    Navigator.pop(context);
                  }
                },
              ),
              RadioListTile<WordFilter>(
                title: const Text('학습 중인 단어'),
                value: WordFilter.learning,
                groupValue: _currentFilter,
                onChanged: (WordFilter? value) {
                  if (value != null) {
                    setState(() {
                      _currentFilter = value;
                      _tabController.index = value.index;
                    });
                    Navigator.pop(context);
                  }
                },
              ),
              RadioListTile<WordFilter>(
                title: const Text('마스터한 단어'),
                value: WordFilter.mastered,
                groupValue: _currentFilter,
                onChanged: (WordFilter? value) {
                  if (value != null) {
                    setState(() {
                      _currentFilter = value;
                      _tabController.index = value.index;
                    });
                    Navigator.pop(context);
                  }
                },
              ),
              RadioListTile<WordFilter>(
                title: const Text('복습 필요한 단어'),
                value: WordFilter.reviewNeeded,
                groupValue: _currentFilter,
                onChanged: (WordFilter? value) {
                  if (value != null) {
                    setState(() {
                      _currentFilter = value;
                      _tabController.index = value.index;
                    });
                    Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

enum QuizType { multipleChoice, definitionMatch, fillInTheBlank }

class _QuizScreenState extends State<QuizScreen> {
  List<Word> _quizWords = [];
  int _currentQuestionIndex = 0;
  int _correctAnswers = 0;
  bool _quizStarted = false;
  bool _answerSubmitted = false;
  String? _selectedAnswer;
  QuizType _currentQuizType = QuizType.multipleChoice;

  @override
  void initState() {
    super.initState();
    _loadQuizWords();
  }

  Future<void> _loadQuizWords() async {
    List<Word> allWords = await WordManager.loadWords();
    // Only use words that are learned and not mastered, or review needed
    List<Word> eligibleWords = allWords.where((word) => word.isLearned && word.masteryLevel < 5).toList();

    // Select up to 10 words for the quiz
    eligibleWords.shuffle(Random());
    setState(() {
      _quizWords = eligibleWords.take(10).toList();
    });
  }

  void _startQuiz() {
    if (_quizWords.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('퀴즈를 시작할 단어가 없습니다. 단어장에 단어를 추가하거나 학습하세요.')),
      );
      return;
    }
    setState(() {
      _quizStarted = true;
      _currentQuestionIndex = 0;
      _correctAnswers = 0;
      _answerSubmitted = false;
      _selectedAnswer = null;
      _quizWords.shuffle(Random()); // Shuffle words for quiz order
    });
  }

  void _submitAnswer(String? answer) {
    if (_answerSubmitted) return;
    setState(() {
      _selectedAnswer = answer;
      _answerSubmitted = true;
      if (_currentQuizType == QuizType.multipleChoice && _quizWords[_currentQuestionIndex].definition == answer) {
        _correctAnswers++;
      } else if (_currentQuizType == QuizType.definitionMatch && _quizWords[_currentQuestionIndex].word == answer) {
        _correctAnswers++;
      }
      // For fill-in-the-blank, actual check happens at submission, not here
    });
  }

  void _nextQuestion() {
    setState(() {
      _currentQuestionIndex++;
      _answerSubmitted = false;
      _selectedAnswer = null;
    });
    if (_currentQuestionIndex >= _quizWords.length) {
      _showQuizResult();
    }
  }

  void _showQuizResult() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('퀴즈 결과'),
        content: Text('총 ${_quizWords.length}문제 중 $_correctAnswers개 맞췄습니다!'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              setState(() {
                _quizStarted = false;
              });
              _loadQuizWords(); // Reload words for next quiz
            },
            child: const Text('새 퀴즈 시작'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to word list
            },
            child: const Text('단어장으로 돌아가기'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuizQuestion() {
    if (_quizWords.isEmpty || _currentQuestionIndex >= _quizWords.length) {
      return const Center(child: Text('퀴즈 단어가 없습니다.'));
    }

    final Word currentWord = _quizWords[_currentQuestionIndex];
    final Random random = Random();

    List<String> options = [];
    String questionText = '';
    String correctAnswer = '';

    if (_currentQuizType == QuizType.multipleChoice) {
      // Word to Definition (Multiple Choice)
      questionText = '다음 단어의 뜻은? "${currentWord.word}"';
      correctAnswer = currentWord.definition;
      options.add(currentWord.definition);

      // Add incorrect options from other words
      List<String> otherDefinitions = _quizWords
          .where((w) => w.id != currentWord.id)
          .map((w) => w.definition)
          .toList();
      otherDefinitions.shuffle(random);
      options.addAll(otherDefinitions.take(3)); // Get 3 other definitions
      options.shuffle(random);
    } else if (_currentQuizType == QuizType.definitionMatch) {
      // Definition to Word (Multiple Choice)
      questionText = '다음 뜻을 가진 단어는? "${currentWord.definition}"';
      correctAnswer = currentWord.word;
      options.add(current