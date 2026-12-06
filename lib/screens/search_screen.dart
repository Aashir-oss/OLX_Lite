import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/ad_model.dart';
import '../services/ad_service.dart';
import 'ad_detail_screen.dart';
import 'categories_screen.dart';
import 'filters_screen.dart';

class SearchScreen extends StatefulWidget {
  final String initialQuery;
  final String initialCategory;
  final String initialCity;

  const SearchScreen({
    super.key,
    this.initialQuery = '',
    this.initialCategory = '',
    this.initialCity = 'All Pakistan',
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const Color darkBlue = Color(0xFF002F34);
  static const Color teal = Color(0xFF00A49F);
  static const Color orange = Color(0xFFFF6F00);

  late final TextEditingController _searchController;
  late String _query;
  late FilterSettings _filters;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    _searchController = TextEditingController(text: widget.initialQuery);
    _filters = FilterSettings(
      category: widget.initialCategory,
      city: widget.initialCity,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _timeAgo(DateTime date) {
    final Duration diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} min ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} h ago';
    }
    return '${diff.inDays} d ago';
  }

  Future<void> _openFilters() async {
    FocusScope.of(context).unfocus();
    final FilterSettings? chosen =
        await Navigator.of(context).push<FilterSettings>(
      MaterialPageRoute<FilterSettings>(
        builder: (BuildContext context) =>
            FiltersScreen(initial: _filters),
      ),
    );
    if (chosen != null && mounted) {
      setState(() {
        _filters = chosen;
      });
    }
  }

  void _openAdDetail(AdModel ad) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => AdDetailScreen(ad: ad),
      ),
    );
  }

  void _openCategories() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const CategoriesScreen(),
      ),
    );
  }

  String _appliedText() {
    final List<String> parts = <String>[];
    if (_filters.category.isNotEmpty) {
      parts.add(_filters.category);
    }
    if (_filters.city != 'All Pakistan') {
      parts.add(_filters.city);
    }
    if (_filters.condition.isNotEmpty) {
      parts.add(_filters.condition);
    }
    if (_filters.minPrice != null || _filters.maxPrice != null) {
      final String min = _filters.minPrice == null
          ? ''
          : 'Rs ${_filters.minPrice!.toStringAsFixed(0)}';
      final String max = _filters.maxPrice == null
          ? ''
          : 'Rs ${_filters.maxPrice!.toStringAsFixed(0)}';
      parts.add('$min - $max');
    }
    return parts.join(' • ');
  }

  String _pageTitle() {
    if (_query.trim().isNotEmpty) {
      return 'Results for "$_query"';
    }
    if (_filters.category.isNotEmpty) {
      return _filters.category;
    }
    return 'All Ads';
  }

  Widget _adRow(AdModel ad) {
    return InkWell(
      onTap: () => _openAdDetail(ad),
      borderRadius: BorderRadius.circular(8),
      child: Card(
        color: const Color(0xFFF2F2F2),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    if (ad.images.isNotEmpty)
                      Image.network(
                        ad.images.first,
                        fit: BoxFit.cover,
                        errorBuilder: (
                          BuildContext context,
                          Object error,
                          StackTrace? stackTrace,
                        ) {
                          return const Center(
                            child: Text(
                              'PHOTO',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                          );
                        },
                      )
                    else
                      const Center(
                        child: Text(
                          'NO PHOTO',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    if (ad.videoUrl.isNotEmpty)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'VIDEO',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    if (ad.isSold)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: orange,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'SOLD',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (ad.sellerIsBestSeller)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: orange,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'BEST SELLER',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    if (ad.sellerIsBestSeller) const SizedBox(height: 4),
                    Text(
                      'Rs ${ad.price.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ad.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${ad.city} - ${_timeAgo(ad.createdAt)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${ad.category} • ${ad.condition}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool keyboardOpen =
        MediaQuery.of(context).viewInsets.bottom > 0;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          _pageTitle(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TextField(
              controller: _searchController,
              onChanged: (String value) {
                setState(() {
                  _query = value;
                });
              },
              onSubmitted: (String value) {
                FocusScope.of(context).unfocus();
                setState(() {
                  _query = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search mobiles, cars, bikes...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _query = '';
                          });
                        },
                      ),
                filled: true,
                fillColor: const Color(0xFFF2F2F2),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _openCategories,
                    icon: const Icon(Icons.grid_view),
                    label: const Text('All Categories'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: darkBlue,
                      side: const BorderSide(color: darkBlue),
                      minimumSize: const Size(double.infinity, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _openFilters,
                    icon: const Icon(Icons.tune),
                    label: const Text('Filters'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!keyboardOpen)
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: FilterSettings.sorts.length,
                  separatorBuilder: (BuildContext context, int index) {
                    return const SizedBox(width: 8);
                  },
                  itemBuilder: (BuildContext context, int index) {
                    final String sort = FilterSettings.sorts[index];
                    final bool isSelected = sort == _filters.sort;
                    return ChoiceChip(
                      label: Text(sort),
                      selected: isSelected,
                      selectedColor: const Color(0xFFE8F5F5),
                      onSelected: (bool chosen) {
                        if (chosen) {
                          setState(() {
                            _filters = _filters.copyWith(sort: sort);
                          });
                        }
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 12),
            if (!_filters.isDefault || _query.trim().isNotEmpty)
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _appliedText().isEmpty
                          ? 'Search: "$_query"'
                          : 'Applied: ${_appliedText()}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _query = '';
                        _filters = const FilterSettings();
                      });
                    },
                    child: const Text(
                      'Clear All',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 4),
            Expanded(
              child: Consumer<AdService>(
                builder: (
                  BuildContext context,
                  AdService adService,
                  Widget? child,
                ) {
                  return StreamBuilder<List<AdModel>>(
                    stream: adService.getAdsStream(),
                    builder: (
                      BuildContext context,
                      AsyncSnapshot<List<AdModel>> snapshot,
                    ) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text('Something went wrong. Try again.'),
                        );
                      }
                      final List<AdModel> ads = FilterSettings.apply(
                        snapshot.data ?? <AdModel>[],
                        _filters,
                        query: _query,
                      );
                      if (ads.isEmpty) {
                        return SingleChildScrollView(
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                const SizedBox(height: 24),
                                const Icon(
                                  Icons.search_off,
                                  size: 64,
                                  color: Colors.grey,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No ads found',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Try a different word, category or city.',
                                  style: TextStyle(color: Colors.grey),
                                ),
                                const SizedBox(height: 16),
                                OutlinedButton(
                                  onPressed: () {
                                    FocusScope.of(context).unfocus();
                                    _searchController.clear();
                                    setState(() {
                                      _query = '';
                                      _filters = const FilterSettings();
                                    });
                                  },
                                  child: const Text('Clear All Filters'),
                                ),
                                const SizedBox(height: 24),
                              ],
                            ),
                          ),
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '${ads.length} ad${ads.length == 1 ? '' : 's'} found'
                            '${_filters.city == 'All Pakistan' ? '' : ' in ${_filters.city}'}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: ListView.separated(
                              itemCount: ads.length,
                              separatorBuilder: (
                                BuildContext context,
                                int index,
                              ) {
                                return const SizedBox(height: 12);
                              },
                              itemBuilder: (
                                BuildContext context,
                                int index,
                              ) {
                                return _adRow(ads[index]);
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}