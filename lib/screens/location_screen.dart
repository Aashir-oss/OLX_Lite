import 'package:flutter/material.dart';

import '../services/location_service.dart';

/// Location picker page.
/// Opens from the location row on Home.
/// Returns the chosen city name with Navigator.pop, or null if
/// the user goes back without choosing.
class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key, required this.currentCity});

  final String currentCity;

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _isDetecting = false;
  String _detectMessage = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> get _filteredCities {
    if (_query.trim().isEmpty) {
      return LocationService.cities;
    }
    final String q = _query.trim().toLowerCase();
    return LocationService.cities
        .where((String city) => city.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _isDetecting = true;
      _detectMessage = '';
    });
    final String? city = await LocationService.getCurrentCity();
    if (!mounted) {
      return;
    }
    setState(() {
      _isDetecting = false;
    });
    if (city == null) {
      setState(() {
        _detectMessage = LocationService.lastDetectError.isNotEmpty
            ? LocationService.lastDetectError
            : 'Could not find your location. Turn on GPS and allow location, or pick a city below.';
      });
      return;
    }
    Navigator.of(context).pop(city);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF002F34),
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text('Choose location'),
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
              decoration: InputDecoration(
                hintText: 'Search your city...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFFF2F2F2),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _isDetecting ? null : _useCurrentLocation,
                icon: _isDetecting
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Icon(Icons.my_location),
                label: const Text('Use my current location'),
              ),
            ),
            if (_detectMessage.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                _detectMessage,
                style: const TextStyle(color: Colors.red),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'All cities in Pakistan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _filteredCities.isEmpty
                  ? const Center(
                child: Text(
                  'No city found. Try another name.',
                  style: TextStyle(color: Colors.grey),
                ),
              )
                  : ListView.separated(
                itemCount: _filteredCities.length,
                separatorBuilder:
                    (BuildContext context, int index) {
                  return const Divider(height: 1);
                },
                itemBuilder: (BuildContext context, int index) {
                  final String city = _filteredCities[index];
                  final bool isSelected =
                      city == widget.currentCity;
                  return ListTile(
                    leading: const Icon(
                      Icons.location_on,
                      color: Color(0xFF00A49F),
                    ),
                    title: Text(city),
                    trailing: isSelected
                        ? const Icon(
                      Icons.check,
                      color: Color(0xFF00A49F),
                    )
                        : null,
                    onTap: () {
                      Navigator.of(context).pop(city);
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
