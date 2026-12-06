import 'package:flutter/material.dart';

import '../models/ad_model.dart';
import '../services/location_service.dart';

class FilterSettings {
  final String category;
  final String city;
  final double? minPrice;
  final double? maxPrice;
  final String condition;
  final String sort;

  // category '' means: no category chosen, show mixed categories.
  // There is NO 'All' option anywhere now. One category at a
  // time only - pick one, or leave it empty for mixed ads.
  // Same for condition: '' means any condition.
  const FilterSettings({
    this.category = '',
    this.city = 'All Pakistan',
    this.minPrice,
    this.maxPrice,
    this.condition = '',
    this.sort = 'Newest',
  });

  static const List<String> categories = <String>[
    'Mobiles',
    'Vehicles',
    'Property',
    'Electronics',
    'Fashion',
    'Furniture',
    'Jobs',
    'Animals',
    'Services',
  ];

  static const List<String> browseCategories = <String>[
    'Mobiles',
    'Vehicles',
    'Property',
    'Electronics',
    'Fashion',
    'Furniture',
    'Jobs',
    'Animals',
    'Services',
  ];

  static const List<String> conditions = <String>[
    'New',
    'Used',
    'Almost New',
    'Refurbished',
  ];

  static const List<String> sorts = <String>[
    'Newest',
    'Price: Low to High',
    'Price: High to Low',
  ];

  static double maxPriceForCategory(String category) {
    if (category == 'Mobiles') {
      return 1000000;
    }
    return 100000000;
  }

  static String maxPriceLabel(String category) {
    if (category == 'Mobiles') {
      return '10 lac';
    }
    return '10 crore';
  }

  FilterSettings copyWith({
    String? category,
    String? city,
    double? minPrice,
    double? maxPrice,
    String? condition,
    String? sort,
  }) {
    return FilterSettings(
      category: category ?? this.category,
      city: city ?? this.city,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      condition: condition ?? this.condition,
      sort: sort ?? this.sort,
    );
  }

  bool get isDefault {
    return category.isEmpty &&
        city == 'All Pakistan' &&
        minPrice == null &&
        maxPrice == null &&
        condition.isEmpty &&
        sort == 'Newest';
  }

  static bool matchesCategory(String adCategory, String selected) {
    if (selected.isEmpty) {
      return true;
    }
    final String ad = adCategory.trim().toLowerCase();
    final String want = selected.trim().toLowerCase();
    if (ad.isEmpty) {
      return false;
    }
    if (want == 'vehicles') {
      return ad == 'vehicles' ||
          ad == 'cars' ||
          ad == 'bikes' ||
          ad.contains('vehicle') ||
          ad.contains('car') ||
          ad.contains('bike');
    }
    return ad.contains(want) || want.contains(ad);
  }

  static List<AdModel> apply(
    List<AdModel> ads,
    FilterSettings settings, {
    String query = '',
  }) {
    final String q = query.trim().toLowerCase();
    List<AdModel> filtered = ads.where((AdModel ad) {
      if (ad.isSold) {
        return false;
      }
      if (!matchesCategory(ad.category, settings.category)) {
        return false;
      }
      if (settings.city != 'All Pakistan' &&
          ad.city.toLowerCase() != settings.city.toLowerCase()) {
        return false;
      }
      if (settings.condition.isNotEmpty &&
          ad.condition.toLowerCase() !=
              settings.condition.toLowerCase()) {
        return false;
      }
      if (settings.minPrice != null && ad.price < settings.minPrice!) {
        return false;
      }
      if (settings.maxPrice != null && ad.price > settings.maxPrice!) {
        return false;
      }
      if (q.isNotEmpty) {
        final String haystack =
            '${ad.title} ${ad.description} ${ad.category} ${ad.city}'
                .toLowerCase();
        if (!haystack.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();
    if (settings.sort == 'Price: Low to High') {
      filtered.sort((AdModel a, AdModel b) => a.price.compareTo(b.price));
    } else if (settings.sort == 'Price: High to Low') {
      filtered.sort((AdModel a, AdModel b) => b.price.compareTo(a.price));
    } else {
      filtered.sort(
        (AdModel a, AdModel b) => b.createdAt.compareTo(a.createdAt),
      );
    }
    return filtered;
  }
}

class FiltersScreen extends StatefulWidget {
  final FilterSettings initial;

  const FiltersScreen({super.key, required this.initial});

  @override
  State<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends State<FiltersScreen> {
  late String _category;
  late String _city;
  late String _condition;
  late String _sort;
  final TextEditingController _minController = TextEditingController();
  final TextEditingController _maxController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _category = widget.initial.category;
    _city = widget.initial.city;
    _condition = widget.initial.condition;
    _sort = widget.initial.sort;
    if (widget.initial.minPrice != null) {
      _minController.text =
          widget.initial.minPrice!.toStringAsFixed(0);
    }
    if (widget.initial.maxPrice != null) {
      _maxController.text =
          widget.initial.maxPrice!.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  double? _readPrice(TextEditingController controller) {
    final String text = controller.text.trim().replaceAll(',', '');
    if (text.isEmpty) {
      return null;
    }
    return double.tryParse(text);
  }

  void _setPriceRange(double? min, double? max) {
    setState(() {
      _minController.text =
          min == null ? '' : min.toStringAsFixed(0);
      _maxController.text =
          max == null ? '' : max.toStringAsFixed(0);
    });
  }

  double? _cappedMax(double? max) {
    if (max == null) {
      return null;
    }
    final double limit = FilterSettings.maxPriceForCategory(_category);
    return max > limit ? limit : max;
  }

  FilterSettings _current() {
    return FilterSettings(
      category: _category,
      city: _city,
      minPrice: _readPrice(_minController),
      maxPrice: _cappedMax(_readPrice(_maxController)),
      condition: _condition,
      sort: _sort,
    );
  }

  void _clearAll() {
    setState(() {
      _category = '';
      _city = 'All Pakistan';
      _condition = '';
      _sort = 'Newest';
      _minController.clear();
      _maxController.clear();
    });
  }

  List<(String, double?, double?)> _priceRanges() {
    if (_category == 'Mobiles') {
      return <(String, double?, double?)>[
        ('Under 50k', null, 50000),
        ('50k - 2 lac', 50000, 200000),
        ('2 lac - 10 lac', 200000, 1000000),
      ];
    }
    if (_category == 'Vehicles') {
      return <(String, double?, double?)>[
        ('Under 10 lac', null, 1000000),
        ('10 lac - 50 lac', 1000000, 5000000),
        ('50 lac - 10 crore', 5000000, 100000000),
      ];
    }
    return <(String, double?, double?)>[
      ('Under 10k', null, 10000),
      ('10k - 50k', 10000, 50000),
      ('50k - 100k', 50000, 100000),
      ('1 lac - 10 lac', 100000, 1000000),
      ('10 lac - 10 crore', 1000000, 100000000),
    ];
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _chipRow({
    required List<String> options,
    required String selected,
    required void Function(String value) onSelected,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((String option) {
        final bool isSelected = option == selected;
        return ChoiceChip(
          label: Text(option),
          selected: isSelected,
          selectedColor: const Color(0xFFE8F5F5),
          onSelected: (bool chosen) {
            if (chosen) {
              onSelected(option);
            }
          },
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double priceLimit =
        FilterSettings.maxPriceForCategory(_category);
    final List<(String, double?, double?)> priceRanges = _priceRanges();
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Filters'),
      ),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Refine your search - free',
              style: TextStyle(color: Colors.grey),
            ),
            _sectionTitle('Price (Rs)'),
            Text(
              'Max price for ${_category.isEmpty ? 'every category' : _category}: Rs ${priceLimit.toStringAsFixed(0)} (${FilterSettings.maxPriceLabel(_category)})',
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _minController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Min 50,000',
                      labelText: 'Min',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _maxController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Max ${priceLimit.toStringAsFixed(0)}',
                      labelText: 'Max',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: priceRanges.map((range) {
                return ChoiceChip(
                  label: Text(range.$1),
                  selected: false,
                  selectedColor: const Color(0xFFE8F5F5),
                  onSelected: (bool chosen) {
                    if (chosen) {
                      _setPriceRange(range.$2, range.$3);
                    }
                  },
                );
              }).toList(),
            ),
            _sectionTitle('Area / City'),
            _chipRow(
              options: const <String>[
                'All Pakistan',
                'Multan',
                'Lahore',
                'Karachi',
                'Islamabad',
                'Rawalpindi',
                'Faisalabad',
              ],
              selected: _city,
              onSelected: (String value) {
                setState(() {
                  _city = value;
                });
              },
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: LocationService.cities.contains(_city)
                  ? _city
                  : 'All Pakistan',
              decoration: const InputDecoration(
                labelText: 'Or pick any city',
              ),
              items: LocationService.cities.map((String city) {
                return DropdownMenuItem<String>(
                  value: city,
                  child: Text(city),
                );
              }).toList(),
              onChanged: (String? value) {
                if (value != null) {
                  setState(() {
                    _city = value;
                  });
                }
              },
            ),
            _sectionTitle('Category'),
            _chipRow(
              options: FilterSettings.categories,
              selected: _category,
              onSelected: (String value) {
                setState(() {
                  _category = value;
                  final double? max = _readPrice(_maxController);
                  if (max != null) {
                    final double limit =
                        FilterSettings.maxPriceForCategory(_category);
                    if (max > limit) {
                      _maxController.text = limit.toStringAsFixed(0);
                    }
                  }
                });
              },
            ),
            _sectionTitle('Condition'),
            _chipRow(
              options: FilterSettings.conditions,
              selected: _condition,
              onSelected: (String value) {
                setState(() {
                  _condition = value;
                });
              },
            ),
            _sectionTitle('Sort by'),
            _chipRow(
              options: FilterSettings.sorts,
              selected: _sort,
              onSelected: (String value) {
                setState(() {
                  _sort = value;
                });
              },
            ),
            const SizedBox(height: 24),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      _clearAll();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Clear All'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      Navigator.of(context).pop<FilterSettings>(
                        _current(),
                      );
                    },
                    child: const Text('Show Results'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'No paid filters. All filters are free.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}