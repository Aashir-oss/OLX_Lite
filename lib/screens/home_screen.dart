import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../models/ad_model.dart';
import '../models/avatar.dart';
import '../models/user_model.dart';
import '../services/ad_service.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import 'ad_detail_screen.dart';
import 'categories_screen.dart';
import 'location_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const List<String> popularSearches = <String>[
    'iPhone 13',
    'iPhone 12',
    'Samsung Galaxy',
    'Honda CD 70',
    'Toyota Corolla',
    'Honda Civic',
    'Sofa set',
    'Dining table',
    'Laptop HP',
    'Dell laptop',
    'LED TV',
    'Washing machine',
    'Fridge',
    'Air conditioner',
    'Dress',
    'Shoes',
    'Watch',
    'Camera',
  ];

  static const List<String> categories = <String>[
    'Mobiles',
    'Cars',
    'Bikes',
    'Furniture',
    'Fashion',
    'Electronics',
  ];

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _listening = false;
  String _searchQuery = '';
  String _selectedCity = 'Multan';
  String _chip = 'All';
  int _recPage = 0;

  List<AdModel> _ads = <AdModel>[];
  bool _loadingAds = true;
  bool _loadingMoreAds = false;
  bool _hasMoreAds = true;
  DocumentSnapshot<Map<String, dynamic>>? _lastAdDoc;
  String _adsError = '';

  @override
  void initState() {
    super.initState();
    _loadFirstPage();
  }

  @override
  void dispose() {
    _speech.stop();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _loadingAds = true;
      _adsError = '';
      _recPage = 0;
    });
    try {
      final AdsPage page =
          await Provider.of<AdService>(context, listen: false).getAdsPage();
      if (!mounted) {
        return;
      }
      setState(() {
        _ads = page.ads;
        _lastAdDoc = page.lastDoc;
        _hasMoreAds = page.hasMore;
        _loadingAds = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _adsError = 'Could not load ads. Check internet and try again.';
        _loadingAds = false;
      });
    }
  }

  Future<void> _loadMoreAds() async {
    if (_loadingMoreAds || !_hasMoreAds) {
      return;
    }
    setState(() {
      _loadingMoreAds = true;
    });
    try {
      final AdsPage page =
          await Provider.of<AdService>(context, listen: false)
              .getAdsPage(startAfter: _lastAdDoc);
      if (!mounted) {
        return;
      }
      setState(() {
        _ads = <AdModel>[..._ads, ...page.ads];
        _lastAdDoc = page.lastDoc;
        _hasMoreAds = page.hasMore;
        _loadingMoreAds = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingMoreAds = false;
      });
    }
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) {
        setState(() {
          _listening = false;
        });
      }
      return;
    }
    final bool available = await _speech.initialize(
      onStatus: (String status) {
        if ((status == 'done' || status == 'notListening') && mounted) {
          setState(() {
            _listening = false;
          });
        }
      },
    );
    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Voice search is not available on this device.'),
          ),
        );
      }
      return;
    }
    setState(() {
      _listening = true;
    });
    await _speech.listen(
      onResult: (SpeechRecognitionResult result) async {
        final String words = result.recognizedWords;
        if (words.isNotEmpty) {
          _searchController.text = words;
          if (mounted) {
            setState(() {
              _searchQuery = words;
            });
          }
        }
        if (result.finalResult && words.isNotEmpty) {
          await _speech.stop();
          if (!mounted) {
            return;
          }
          setState(() {
            _listening = false;
          });
          _searchFocus.unfocus();
          _openSearch(query: words);
        }
      },
    );
  }

  List<String> _suggestions(List<AdModel> ads) {
    final String q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) {
      return <String>[];
    }
    final List<String> all = <String>[
      ...popularSearches,
      ...categories,
      ...ads.map((AdModel ad) => ad.title),
    ];
    final List<String> seen = <String>[];
    final List<String> startsWith = <String>[];
    final List<String> contains = <String>[];
    for (final String item in all) {
      final String lower = item.toLowerCase();
      if (lower == q || seen.contains(lower)) {
        continue;
      }
      seen.add(lower);
      if (lower.startsWith(q)) {
        startsWith.add(item);
      } else if (lower.contains(q)) {
        contains.add(item);
      }
    }
    return <String>[...startsWith, ...contains].take(8).toList();
  }

  List<AdModel> _visibleAds(List<AdModel> ads) {
    List<AdModel> visible =
        LocationService.filterByCity(ads, _selectedCity);
    final String q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      visible = visible
          .where(
            (AdModel ad) =>
                ad.title.toLowerCase().contains(q) ||
                ad.category.toLowerCase().contains(q) ||
                ad.description.toLowerCase().contains(q),
          )
          .toList();
    }
    final DateTime now = DateTime.now();
    final int seed = now.year * 10000 + now.month * 100 + now.day;
    visible.shuffle(Random(seed));
    return visible;
  }

  List<AdModel> _chipFiltered(List<AdModel> ads) {
    switch (_chip) {
      case 'Mobiles':
        return ads
            .where((AdModel ad) => ad.category == 'Mobiles')
            .toList();
      case 'Cars':
        return ads
            .where(
              (AdModel ad) =>
                  ad.category == 'Vehicles' &&
                  ad.details['vehicleType'] == 'Car',
            )
            .toList();
      case 'Bikes':
        return ads
            .where(
              (AdModel ad) =>
                  ad.category == 'Vehicles' &&
                  ad.details['vehicleType'] == 'Motorcycle',
            )
            .toList();
      default:
        return ads;
    }
  }

  String _formatPrice(double price) {
    final String digits = price.toInt().toString();
    if (digits.length <= 3) {
      return 'Rs $digits';
    }
    final String lastThree = digits.substring(digits.length - 3);
    String rest = digits.substring(0, digits.length - 3);
    final List<String> groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) {
      groups.insert(0, rest);
    }
    return 'Rs ${groups.join(',')},$lastThree';
  }

  Future<void> _openLocationPicker() async {
    final String? chosen = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (BuildContext context) =>
            LocationScreen(currentCity: _selectedCity),
      ),
    );
    if (chosen != null && chosen.isNotEmpty && mounted) {
      setState(() {
        _selectedCity = chosen;
      });
    }
  }

  void _applySuggestion(String suggestion) {
    _searchController.text = suggestion;
    setState(() {
      _searchQuery = suggestion;
    });
    _searchFocus.unfocus();
  }

  void _openSearch({String query = '', String category = ''}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => SearchScreen(
          initialQuery: query,
          initialCategory: category,
          initialCity: _selectedCity,
        ),
      ),
    );
  }

  void _openAdDetail(AdModel ad) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => AdDetailScreen(ad: ad),
      ),
    );
  }

  void _openCategories() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const CategoriesScreen(),
      ),
    );
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const ProfileScreen(),
      ),
    );
  }

  Widget _profileButton() {
    final User? me = FirebaseAuth.instance.currentUser;
    if (me == null) {
      return InkWell(
        onTap: _openProfile,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppTheme.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.person,
            color: Colors.white,
            size: 24,
          ),
        ),
      );
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(me.uid)
          .snapshots(),
      builder: (
        BuildContext context,
        AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>> snapshot,
      ) {
        Widget avatar = Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppTheme.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.person,
            color: Colors.white,
            size: 24,
          ),
        );
        final Map<String, dynamic>? data = snapshot.data?.data();
        if (data != null) {
          final UserModel user = UserModel.fromMap(me.uid, data);
          if (user.photoUrl.isNotEmpty) {
            avatar = Avatars.widget(
              photoUrl: user.photoUrl,
              name: user.name,
              radius: 20,
              fontSize: 20,
            );
          }
        }
        return InkWell(
          onTap: _openProfile,
          customBorder: const CircleBorder(),
          child: avatar,
        );
      },
    );
  }

  Widget _header() {
    return Row(
      children: <Widget>[
        const Text(
          'OLX Lite',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: AppTheme.primary,
          ),
        ),
        Expanded(
          child: InkWell(
            onTap: _openLocationPicker,
            borderRadius: BorderRadius.circular(8),
            child: Column(
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const <Widget>[
                    Text(
                      'Location',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textGrey,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 14,
                      color: AppTheme.textGrey,
                    ),
                  ],
                ),
                Text(
                  '$_selectedCity, Pakistan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
        _profileButton(),
      ],
    );
  }

  Widget _searchRow() {
    return TextField(
      controller: _searchController,
      focusNode: _searchFocus,
      onChanged: (String value) {
        setState(() {
          _searchQuery = value;
        });
      },
      onSubmitted: (String value) {
        setState(() {
          _searchQuery = value;
        });
        _searchFocus.unfocus();
        _openSearch(query: value);
      },
      decoration: InputDecoration(
        hintText: 'Search any item',
        hintStyle: const TextStyle(color: AppTheme.hintGrey),
        prefixIcon: const Icon(
          Icons.search,
          color: AppTheme.hintGrey,
        ),
        suffixIcon: _searchQuery.isEmpty
            ? IconButton(
                icon: Icon(
                  Icons.mic,
                  color: _listening ? Colors.red : AppTheme.ink,
                ),
                onPressed: _toggleListening,
              )
            : IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                  });
                },
              ),
        filled: true,
        fillColor: AppTheme.borderGrey,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _sectionHeading(String title, VoidCallback onViewAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.ink,
            ),
          ),
        ),
        InkWell(
          onTap: onViewAll,
          child: const Text(
            'View All',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _chips() {
    const List<Map<String, Object?>> chips = <Map<String, Object?>>[
      {'label': 'All', 'icon': null},
      {'label': 'Bikes', 'icon': Icons.motorcycle},
      {'label': 'Cars', 'icon': Icons.directions_car},
      {'label': 'Mobiles', 'icon': Icons.phone_android},
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < chips.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 8),
            _chipButton(
              chips[i]['label'] as String,
              chips[i]['icon'] as IconData?,
            ),
          ],
        ],
      ),
    );
  }

  Widget _chipButton(String label, IconData? icon) {
    final bool selected = _chip == label;
    return InkWell(
      onTap: () {
        setState(() {
          _chip = label;
        });
      },
      borderRadius: BorderRadius.circular(28),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: selected ? null : Border.all(color: AppTheme.borderGrey),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(
                icon,
                size: 18,
                color: selected ? Colors.white : AppTheme.hintGrey,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight:
                    selected ? FontWeight.bold : FontWeight.normal,
                color: selected ? Colors.white : AppTheme.textGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recommendedCarousel(
    List<AdModel> ads,
    Set<String> favouriteIds,
    String? userId,
  ) {
    final List<AdModel> rec = ads.take(8).toList();
    if (rec.isEmpty) {
      return const SizedBox.shrink();
    }
    final int pages = (rec.length / 2).ceil();
    final double cardWidth =
        (MediaQuery.of(context).size.width - 32 - 12) / 2;
    final double cardHeight = cardWidth / 0.80;
    return Column(
      children: <Widget>[
        SizedBox(
          height: cardHeight,
          child: PageView.builder(
            itemCount: pages,
            onPageChanged: (int index) {
              setState(() {
                _recPage = index;
              });
            },
            itemBuilder: (BuildContext context, int page) {
              final List<AdModel> pair =
                  rec.skip(page * 2).take(2).toList();
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (int i = 0; i < pair.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(
                      child: _adCard(pair[i], favouriteIds, userId),
                    ),
                  ],
                  if (pair.length == 1)
                    const Expanded(child: SizedBox.shrink()),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            for (int i = 0; i < pages; i++)
              Container(
                width: _recPage == i ? 16 : 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: _recPage == i
                      ? AppTheme.primary
                      : AppTheme.hintGrey,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _adsSection() {
    if (_loadingAds) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    if (_adsError.isNotEmpty) {
      return Center(
        child: Column(
          children: <Widget>[
            Text(_adsError),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _loadFirstPage,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    final List<AdModel> ads = _visibleAds(_ads);
    final List<AdModel> gridAds = _chipFiltered(ads);
    final String? userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      return _adsColumn(ads, gridAds, <String>{}, null);
    }
    return StreamBuilder<List<String>>(
      stream: Provider.of<AdService>(context, listen: false)
          .getFavouriteIdsStream(userId),
      builder: (
        BuildContext context,
        AsyncSnapshot<List<String>> snapshot,
      ) {
        return _adsColumn(
          ads,
          gridAds,
          <String>{...(snapshot.data ?? <String>[])},
          userId,
        );
      },
    );
  }

  Widget _adsColumn(
    List<AdModel> ads,
    List<AdModel> gridAds,
    Set<String> favouriteIds,
    String? userId,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _recommendedCarousel(ads, favouriteIds, userId),
        const SizedBox(height: 20),
        _sectionHeading('All Categories', _openCategories),
        const SizedBox(height: 12),
        _chips(),
        const SizedBox(height: 12),
        if (gridAds.isEmpty && _chip != 'All')
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'No ${_chip.toLowerCase()} ads yet.',
                style: const TextStyle(color: AppTheme.textGrey),
              ),
            ),
          )
        else
          _adsGrid(gridAds, favouriteIds, userId),
        if (_hasMoreAds) ...<Widget>[
          const SizedBox(height: 16),
          Center(
            child: _loadingMoreAds
                ? const CircularProgressIndicator()
                : OutlinedButton(
                    onPressed: _loadMoreAds,
                    child: const Text('Load more ads'),
                  ),
          ),
        ] else if (gridAds.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'No more ads',
              style: TextStyle(color: AppTheme.textGrey),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<String> suggestions = _suggestions(_ads);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadFirstPage,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _header(),
                const SizedBox(height: 12),
                _searchRow(),
                if (_searchQuery.trim().isNotEmpty &&
                    suggestions.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  const Text(
                    'Suggestions',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textGrey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 180,
                    child: ListView.separated(
                      itemCount: suggestions.length,
                      separatorBuilder: (
                        BuildContext context,
                        int index,
                      ) {
                        return const Divider(
                          height: 1,
                          color: AppTheme.borderGrey,
                        );
                      },
                      itemBuilder: (
                        BuildContext context,
                        int index,
                      ) {
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.search,
                            size: 20,
                            color: AppTheme.hintGrey,
                          ),
                          title: Text(
                            suggestions[index],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppTheme.ink),
                          ),
                          onTap: () => _applySuggestion(
                            suggestions[index],
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                _sectionHeading('OLX Recommended', () => _openSearch()),
                const SizedBox(height: 12),
                _adsSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _adsGrid(
    List<AdModel> ads,
    Set<String> favouriteIds,
    String? userId,
  ) {
    if (ads.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                Icons.store,
                size: 64,
                color: AppTheme.hintGrey,
              ),
              SizedBox(height: 12),
              Text(
                'No ads yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.ink,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Be the first to post an ad.',
                style: TextStyle(color: AppTheme.textGrey),
              ),
            ],
          ),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.80,
      ),
      itemCount: ads.length,
      itemBuilder: (BuildContext context, int index) {
        return _adCard(ads[index], favouriteIds, userId);
      },
    );
  }

  Widget _adCard(
    AdModel ad,
    Set<String> favouriteIds,
    String? userId,
  ) {
    final bool isFavourite = favouriteIds.contains(ad.id);
    return InkWell(
      onTap: () => _openAdDetail(ad),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFB8CFB3),
          borderRadius: BorderRadius.circular(16),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              height: 72,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                    child: ad.images.isNotEmpty
                        ? Image.network(
                            ad.images.first,
                            fit: BoxFit.cover,
                            loadingBuilder: (
                              BuildContext context,
                              Widget child,
                              ImageChunkEvent? loadingProgress,
                            ) {
                              if (loadingProgress == null) {
                                return child;
                              }
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            },
                            errorBuilder: (
                              BuildContext context,
                              Object error,
                              StackTrace? stackTrace,
                            ) {
                              return Container(
                                color: AppTheme.background,
                                alignment: Alignment.center,
                                child: const Text(
                                  'PHOTO',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.hintGrey,
                                  ),
                                ),
                              );
                            },
                          )
                        : Container(
                            color: AppTheme.background,
                            alignment: Alignment.center,
                            child: const Text(
                              'NO PHOTO',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.hintGrey,
                              ),
                            ),
                          ),
                  ),
                  if (ad.sellerIsBestSeller)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.badgeYellow,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Featured',
                          style: TextStyle(
                            color: AppTheme.ink,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  if (userId != null && ad.userId != userId)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () async {
                          try {
                            await Provider.of<AdService>(
                              context,
                              listen: false,
                            ).toggleFavourite(
                              userId: userId,
                              adId: ad.id,
                              isFavourite: isFavourite,
                            );
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Could not save favourite.',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isFavourite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            size: 18,
                            color: isFavourite
                                ? AppTheme.primary
                                : AppTheme.ink,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    _formatPrice(ad.price),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ad.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textGrey,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.location_on,
                          size: 12,
                          color: AppTheme.textGrey,
                        ),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            ad.city,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textGrey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}