import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'search_screen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  static const List<Map<String, String>> _categories =
      <Map<String, String>>[
    {'name': 'Mobiles', 'image': 'assets/icons/icon_mobiles.webp'},
    {'name': 'Vehicles', 'image': 'assets/icons/icon_vehicles.webp'},
    {'name': 'Property', 'image': 'assets/icons/icon_property.webp'},
    {'name': 'Electronics', 'image': 'assets/icons/icon_electronics.webp'},
    {'name': 'Fashion', 'image': 'assets/icons/icon_fashion.webp'},
    {'name': 'Furniture', 'image': 'assets/icons/icon_furniture.webp'},
    {'name': 'Jobs', 'image': 'assets/icons/icon_jobs.webp'},
    {'name': 'Animals', 'image': 'assets/icons/icon_animals.webp'},
    {'name': 'Services', 'image': 'assets/icons/icon_services.webp'},
  ];

  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCategory(BuildContext context, String category) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => SearchScreen(
          initialCategory: category,
        ),
      ),
    );
  }

  void _openSearch(String query) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => SearchScreen(
          initialQuery: query,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String q = _query.trim().toLowerCase();
    final List<Map<String, String>> visible = q.isEmpty
        ? _categories
        : _categories
            .where(
              (Map<String, String> category) => category['name']!
                  .toLowerCase()
                  .contains(q),
            )
            .toList();
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.ink,
        elevation: 0,
        title: const Text('Categories'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Pill search, same style as Home. Typing filters
            // the tiles below. Pressing search opens the
            // listing page with that word.
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                border: Border.all(color: AppTheme.borderGrey),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (String value) {
                  setState(() {
                    _query = value;
                  });
                },
                onSubmitted: (String value) {
                  if (value.trim().isNotEmpty) {
                    _openSearch(value.trim());
                  }
                },
                decoration: const InputDecoration(
                  hintText: 'Search categories...',
                  hintStyle: TextStyle(color: AppTheme.hintGrey),
                  prefixIcon: Icon(
                    Icons.search,
                    color: AppTheme.hintGrey,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Choose a category to browse',
              style: TextStyle(
                color: AppTheme.textGrey,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: visible.isEmpty
                  ? Center(
                      child: Text(
                        'No category matches "$_query"',
                        style: const TextStyle(
                          color: AppTheme.textGrey,
                          fontSize: 15,
                        ),
                      ),
                    )
                  : GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.9,
                      ),
                      itemCount: visible.length,
                      itemBuilder: (BuildContext context, int index) {
                        final Map<String, String> category =
                            visible[index];
                        final String name = category['name']!;
                        final String image = category['image']!;
                        return InkWell(
                          onTap: () => _openCategory(context, name),
                          borderRadius: BorderRadius.circular(
                            AppTheme.tileRadius,
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(
                                AppTheme.tileRadius,
                              ),
                              boxShadow: const <BoxShadow>[
                                BoxShadow(
                                  color: Color(0x0A000000),
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              children: <Widget>[
                                ClipRRect(
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(
                                      AppTheme.tileRadius,
                                    ),
                                    topRight: Radius.circular(
                                      AppTheme.tileRadius,
                                    ),
                                  ),
                                  child: Image.asset(
                                    image,
                                    height: 72,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Text(
                                    name,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: AppTheme.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const Text(
              'All categories are free to browse.\nNo featured or paid listings.',
              style: TextStyle(color: AppTheme.textGrey),
            ),
          ],
        ),
      ),
    );
  }
}