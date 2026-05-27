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

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '릴랙: 영화 & TV 쇼 트래커',
      theme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (ctx) => const WatchlistScreen(),
        '/watchlist': (ctx) => const WatchlistScreen(),
        '/mediadetail': (ctx) => const MediaDetailScreen(),
        '/addeditmedia': (ctx) => const AddEditMediaScreen(),
      },
      debugShowCheckedModeBanner: false,
    );
  }
}

class MediaItem {
  final String id;
  final String title;
  final String type; // 'movie' or 'tv_show'
  String status; // 'wantToWatch', 'watching', 'completed'
  String? posterUrl;
  List<String>? genres;
  double? userRating; // 0.0 ~ 5.0
  String? notes;
  String? currentProgress; // TV Show: "시즌 3, 에피소드 5", Movie: '완료' 여부
  final DateTime addedDate;
  DateTime? watchedDate;

  MediaItem({
    required this.id,
    required this.title,
    required this.type,
    required this.status,
    this.posterUrl,
    this.genres,
    this.userRating,
    this.notes,
    this.currentProgress,
    required this.addedDate,
    this.watchedDate,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'type': type,
      'status': status,
      'posterUrl': posterUrl,
      'genres': genres,
      'userRating': userRating,
      'notes': notes,
      'currentProgress': currentProgress,
      'addedDate': addedDate.toIso8601String(),
      'watchedDate': watchedDate?.toIso8601String(),
    };
  }

  factory MediaItem.fromJson(Map<String, dynamic> json) {
    return MediaItem(
      id: json['id'] as String,
      title: json['title'] as String,
      type: json['type'] as String,
      status: json['status'] as String,
      posterUrl: json['posterUrl'] as String?,
      genres: (json['genres'] as List<dynamic>?)?.map((e) => e as String).toList(),
      userRating: (json['userRating'] as num?)?.toDouble(),
      notes: json['notes'] as String?,
      currentProgress: json['currentProgress'] as String?,
      addedDate: DateTime.parse(json['addedDate'] as String),
      watchedDate: json['watchedDate'] != null ? DateTime.parse(json['watchedDate'] as String) : null,
    );
  }

  MediaItem copyWith({
    String? id,
    String? title,
    String? type,
    String? status,
    String? posterUrl,
    List<String>? genres,
    double? userRating,
    String? notes,
    String? currentProgress,
    DateTime? addedDate,
    DateTime? watchedDate,
  }) {
    return MediaItem(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      status: status ?? this.status,
      posterUrl: posterUrl ?? this.posterUrl,
      genres: genres ?? this.genres,
      userRating: userRating ?? this.userRating,
      notes: notes ?? this.notes,
      currentProgress: currentProgress ?? this.currentProgress,
      addedDate: addedDate ?? this.addedDate,
      watchedDate: watchedDate ?? this.watchedDate,
    );
  }
}

class MediaRepository {
  static const String _mediaItemsKey = 'media_items_json';
  static List<MediaItem> _mediaItems = [];

  static Future<void> loadMediaItems() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(_mediaItemsKey);
    if (jsonString != null) {
      final List<dynamic> jsonList = json.decode(jsonString);
      _mediaItems = jsonList.map((e) => MediaItem.fromJson(e)).toList();
    } else {
      _mediaItems = [];
    }
  }

  static Future<void> saveMediaItems() async {
    final prefs = await SharedPreferences.getInstance();
    final String jsonString = json.encode(_mediaItems.map((e) => e.toJson()).toList());
    await prefs.setString(_mediaItemsKey, jsonString);
  }

  static List<MediaItem> getMediaItems() {
    return List.from(_mediaItems);
  }

  static void addMediaItem(MediaItem item) {
    _mediaItems.add(item);
    saveMediaItems();
  }

  static void updateMediaItem(MediaItem updatedItem) {
    final index = _mediaItems.indexWhere((item) => item.id == updatedItem.id);
    if (index != -1) {
      _mediaItems[index] = updatedItem;
      saveMediaItems();
    }
  }

  static void deleteMediaItem(String id) {
    _mediaItems.removeWhere((item) => item.id == id);
    saveMediaItems();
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

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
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
          debugPrint('BannerAd failed to load: $err');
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
    }
    return const SizedBox.shrink();
  }
}

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<MediaItem> _allMediaItems = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadMediaItems();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadMediaItems() async {
    await MediaRepository.loadMediaItems();
    setState(() {
      _allMediaItems = MediaRepository.getMediaItems();
    });
  }

  List<MediaItem> _getFilteredMediaItems(String status) {
    return _allMediaItems
        .where((item) =>
            item.status == status && item.title.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  void _navigateToDetail(MediaItem item) async {
    await Navigator.of(context).pushNamed('/mediadetail', arguments: item.id);
    _loadMediaItems();
  }

  void _navigateToAddEditMedia({MediaItem? item}) async {
    await Navigator.of(context).pushNamed('/addeditmedia', arguments: item?.id);
    _loadMediaItems();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searchQuery.isEmpty
            ? const Text('내 시청 목록')
            : TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: '제목으로 검색',
                  border: InputBorder.none,
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
        actions: [
          IconButton(
            icon: Icon(_searchQuery.isEmpty ? Icons.search : Icons.close),
            onPressed: () {
              setState(() {
                if (_searchQuery.isNotEmpty) {
                  _searchQuery = '';
                } else {
                  // 검색 필드를 활성화하지만, AppBar title 변경으로 처리
                }
              });
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '보고 싶은'),
            Tab(text: '시청 중'),
            Tab(text: '시청 완료'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildMediaList(_getFilteredMediaItems('wantToWatch')),
                _buildMediaList(_getFilteredMediaItems('watching')),
                _buildMediaList(_getFilteredMediaItems('completed')),
              ],
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToAddEditMedia(),
        label: const Text('새 미디어 추가'),
        icon: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildMediaList(List<MediaItem> items) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.movie_filter, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            const Text(
              '아직 아무것도 없어요!',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const Text(
              '새 미디어를 추가해보세요.',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80), // FAB 공간 확보
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          elevation: 2,
          child: InkWell(
            onTap: () => _navigateToDetail(item),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  item.posterUrl != null && item.posterUrl!.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.network(
                            item.posterUrl!,
                            width: 60,
                            height: 90,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              width: 60,
                              height: 90,
                              color: Colors.grey[200],
                              child: const Icon(Icons.broken_image, size: 30, color: Colors.grey),
                            ),
                          ),
                        )
                      : Container(
                          width: 60,
                          height: 90,
                          color: Colors.grey[200],
                          child: Icon(
                            item.type == 'movie' ? Icons.movie : Icons.tv,
                            size: 30,
                            color: Colors.grey,
                          ),
                        ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: Theme.of(context).textTheme.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.type == 'movie' ? '영화' : 'TV 쇼',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (item.currentProgress != null && item.currentProgress!.isNotEmpty && item.type == 'tv_show')
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(
                              '진행: ${item.currentProgress}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Icon(
                    item.status == 'completed' ? Icons.check_circle : Icons.arrow_forward_ios,
                    color: item.status == 'completed' ? Colors.green : Colors.grey,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class MediaDetailScreen extends StatefulWidget {
  const MediaDetailScreen({super.key});

  @override
  State<MediaDetailScreen> createState() => _MediaDetailScreenState();
}

class _MediaDetailScreenState extends State<MediaDetailScreen> {
  MediaItem? _mediaItem;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadMediaItem();
  }

  Future<void> _loadMediaItem() async {
    final mediaItemId = ModalRoute.of(context)?.settings.arguments as String?;
    if (mediaItemId != null) {
      await MediaRepository.loadMediaItems();
      setState(() {
        _mediaItem = MediaRepository.getMediaItems().firstWhere((item) => item.id == mediaItemId);
      });
    }
  }

  void _updateMediaItem(MediaItem updatedItem) {
    MediaRepository.updateMediaItem(updatedItem);
    setState(() {
      _mediaItem = updatedItem;
    });
    // ScaffoldMessenger.of(context).showSnackBar(
    //   const SnackBar(content: Text('미디어가 업데이트되었습니다.')),
    // );
  }

  void _deleteMediaItem() {
    if (_mediaItem != null) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('미디어 삭제'),
          content: Text('${_mediaItem!.title}을(를) 정말 삭제하시겠습니까?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () {
                MediaRepository.deleteMediaItem(_mediaItem!.id);
                Navigator.of(ctx).pop(); // Close dialog
                Navigator.of(context).pop(); // Go back to watchlist
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${_mediaItem!.title}이(가) 삭제되었습니다.')),
                );
              },
              child: const Text('삭제'),
            ),
          ],
        ),
      );
    }
  }

  void _navigateToEditScreen() async {
    if (_mediaItem != null) {
      await Navigator.of(context).pushNamed('/addeditmedia', arguments: _mediaItem!.id);
      _loadMediaItem(); // Reload data after editing
    }
  }

  void _changeStatus(String newStatus) {
    if (_mediaItem != null) {
      MediaItem updatedItem = _mediaItem!.copyWith(status: newStatus);
      if (newStatus == 'completed') {
        updatedItem.watchedDate = DateTime.now();
      } else {
        updatedItem.watchedDate = null;
      }
      _updateMediaItem(updatedItem);
    }
  }

  void _updateProgress(String progress) {
    if (_mediaItem != null && _mediaItem!.type == 'tv_show') {
      final updatedItem = _mediaItem!.copyWith(currentProgress: progress);
      _updateMediaItem(updatedItem);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_mediaItem == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('미디어 상세 정보')),
        body: const Center(child: CircularProgressIndicator()),
        bottomNavigationBar: const BannerAdWidget(),
      );
    }

    final item = _mediaItem!;
    return Scaffold(
      appBar: AppBar(
        title: Text(item.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _navigateToEditScreen,
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _deleteMediaItem,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: item.posterUrl != null && item.posterUrl!.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              item.posterUrl!,
                              width: MediaQuery.of(context).size.width * 0.6,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                width: MediaQuery.of(context).size.width * 0.6,
                                height: MediaQuery.of(context).size.width * 0.9,
                                color: Colors.grey[200],
                                child: const Icon(Icons.broken_image, size: 60, color: Colors.grey),
                              ),
                            ),
                          )
                        : Container(
                            width: MediaQuery.of(context).size.width * 0.6,
                            height: MediaQuery.of(context).size.width * 0.9,
                            color: Colors.grey[200],
                            child: Icon(
                              item.type == 'movie' ? Icons.movie : Icons.tv,
                              size: 100,
                              color: Colors.grey,
                            ),
                          ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    item.title,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.type == 'movie' ? '영화' : 'TV 쇼',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('상태: ', style: TextStyle(fontWeight: FontWeight.bold)),
                      ChoiceChip(
                        label: const Text('보고 싶은'),
                        selected: item.status == 'wantToWatch',
                        onSelected: (selected) => selected ? _changeStatus('wantToWatch') : null,
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('시청 중'),
                        selected: item.status == 'watching',
                        onSelected: (selected) => selected ? _changeStatus('watching') : null,
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('시청 완료'),
                        selected: item.status == 'completed',
                        onSelected: (selected) => selected ? _changeStatus('completed') : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (item.type == 'tv_show') ...[
                    Text('시청 진행 상황', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    TextFormField(
                      initialValue: item.currentProgress,
                      decoration: InputDecoration(
                        labelText: '예: 시즌 3, 에피소드 5',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.save),
                          onPressed: () {
                            // Save button logic handled by onChanged below or onSubmitted
                            FocusScope.of(context).unfocus(); // Dismiss keyboard
                          },
                        ),
                      ),
                      onChanged: _updateProgress, // Updates on every change
                      onFieldSubmitted: _updateProgress, // Updates when submitted
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (item.genres != null && item.genres!.isNotEmpty) ...[
                    Text('장르', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 4.0,
                      children: item.genres!
                          .map((genre) => Chip(
                                label: Text(genre),
                                visualDensity: VisualDensity.compact,
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (item.userRating != null) ...[
                    Text('내 평점', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Row(
                      children: List.generate(5, (index) {
                        return Icon(
                          index < item.userRating!.round() ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 28,
                        );
                      }),
                      // Text('${item.userRating!.toStringAsFixed(1)} / 5.0'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (item.notes != null && item.notes!.isNotEmpty) ...[
                    Text('메모', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Card(
                      elevation: 0,
                      color: Theme.of(context).colorScheme.surfaceVariant,
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: SizedBox(
                          width: double.infinity,
                          child: Text(item.notes!),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text('추가된 날짜: ${item.addedDate.toLocal().toString().split(' ')[0]}'),
                  if (item.watchedDate != null)
                    Text('시청 완료일: ${item.watchedDate!.toLocal().toString().split(' ')[0]}'),
                ],
              ),
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
    );
  }
}

class AddEditMediaScreen extends StatefulWidget {
  const AddEditMediaScreen({super.key});

  @override
  State<AddEditMediaScreen> createState() => _AddEditMediaScreenState();
}

class _AddEditMediaScreenState extends State<AddEditMediaScreen> {
  final _formKey = GlobalKey<FormState>();
  String _id = '';
  String _title = '';
  String _type = 'movie'; // Default to movie
  String? _posterUrl;
  String _genresInput = '';
  double _userRating = 0.0;
  String? _notes;
  String? _currentProgress; // Only for TV shows
  DateTime _addedDate = DateTime.now();
  DateTime? _watchedDate;
  MediaItem? _existingMediaItem;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mediaItemId = ModalRoute.of(context)?.settings.arguments as String?;
    if (mediaItemId != null) {
      _loadExistingMediaItem(mediaItemId);
    } else {
      _id = DateTime.now().microsecondsSinceEpoch.toString();
    }
  }

  Future<void> _loadExistingMediaItem(String id) async {
    await MediaRepository.loadMediaItems();
    final item = MediaRepository.getMediaItems().firstWhere((element) => element.id == id);
    setState(() {
      _existingMediaItem = item;
      _id = item.id;
      _title = item.title;
      _type = item.type;
      _posterUrl = item.posterUrl;
      _genresInput = item.genres?.join(', ') ?? '';
      _userRating = item.userRating ?? 0.0;
      _notes = item.notes;
      _currentProgress = item.currentProgress;
      _addedDate = item.addedDate;
      _watchedDate = item.watchedDate;
    });
  }

  void _saveForm() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final List<String> genresList =
          _genresInput.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

      MediaItem newOrUpdatedItem = MediaItem(
        id: _id,
        title: _title,
        type: _type,
        status: _existingMediaItem?.status ?? 'wantToWatch', // Keep existing status or default
        posterUrl: _posterUrl?.isEmpty == true ? null : _posterUrl,
        genres: genresList.isEmpty ? null : genresList,
        userRating: _userRating > 0 ? _userRating : null,
        notes: _notes?.isEmpty == true ? null : _notes,
        currentProgress: _type == 'tv_show' && (_currentProgress?.isEmpty == true || _currentProgress == null) ? null : _currentProgress,
        addedDate: _addedDate,
        watchedDate: _watchedDate,
      );

      if (_existingMediaItem != null) {
        MediaRepository.updateMediaItem(newOrUpdatedItem);
        Navigator.of(context).pop();
      } else {
        MediaRepository.addMediaItem(newOrUpdatedItem);
        Navigator.of(context).pop();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${newOrUpdatedItem.title}이(가) 저장되었습니다.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_existingMediaItem == null ? '미디어 추가' : '미디어 편집'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveForm,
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
                      initialValue: _title,
                      decoration: const InputDecoration(labelText: '제목', border: OutlineInputBorder()),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return '제목을 입력해주세요.';
                        }
                        return null;
                      },
                      onSaved: (value) {
                        _title = value!;
                      },
                    ),
                    const SizedBox(height: 16),
                    Text('타입', style: Theme.of(context).textTheme.titleSmall),
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('영화'),
                            value: 'movie',
                            groupValue: _type,
                            onChanged: (value) {
                              setState(() {
                                _type = value!;
                              });
                            },
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('TV 쇼'),
                            value: 'tv_show',
                            groupValue: _type,
                            onChanged: (value) {
                              setState(() {
                                _type = value!;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      initialValue: _posterUrl,
                      decoration: const InputDecoration(labelText: '포스터 이미지 URL (선택 사항)', border: OutlineInputBorder()),
                      keyboardType: TextInputType.url,
                      onSaved: (value) {
                        _posterUrl = value;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      initialValue: _genresInput,
                      decoration: const InputDecoration(
                          labelText: '장르 (쉼표로 구분, 예: 액션, 드라마)', border: OutlineInputBorder()),
                      onSaved: (value) {
                        _genresInput = value ?? '';
                      },
                    ),
                    const SizedBox(height: 16),
                    Text('내 평점: ${_userRating.toStringAsFixed(1)}', style: Theme.of(context).textTheme.titleSmall),
                    Slider(
                      value: _userRating,
                      min: 0.0,
                      max: 5.0,
                      divisions: 10,
                      label: _userRating.toStringAsFixed(1),
                      onChanged: (value) {
                        setState(() {
                          _userRating = value;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      initialValue: _notes,
                      decoration: const InputDecoration(labelText: '메모 (선택 사항)', border: OutlineInputBorder()),
                      maxLines: 3,
                      keyboardType: TextInputType.multiline,
                      onSaved: (value) {
                        _notes = value;
                      },
                    ),
                    if (_type == 'tv_show') ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        initialValue: _currentProgress,
                        decoration: const InputDecoration(
                            labelText: '시청 진행 상황 (예: 시즌 3, 에피소드 5)', border: OutlineInputBorder()),
                        onSaved: (value) {
                          _currentProgress = value;
                        },
                      ),
                    ],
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