import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../models/ad_model.dart';

class LocationService {
  LocationService._();

  static String lastDetectError = '';

  static const List<String> cities = <String>[
    'All Pakistan',
    'Abbottabad',
    'Attock',
    'Badin',
    'Bahawalpur',
    'Bahawalnagar',
    'Bannu',
    'Bhakkar',
    'Chakwal',
    'Charsadda',
    'Chiniot',
    'Chitral',
    'Dadu',
    'Dera Ghazi Khan',
    'Dera Ismail Khan',
    'Faisalabad',
    'Gilgit',
    'Gujranwala',
    'Gujrat',
    'Gwadar',
    'Hafizabad',
    'Haripur',
    'Hyderabad',
    'Islamabad',
    'Jacobabad',
    'Jhang',
    'Jhelum',
    'Karachi',
    'Kasur',
    'Khanewal',
    'Khushab',
    'Kohat',
    'Kotli',
    'Lahore',
    'Larkana',
    'Layyah',
    'Lodhran',
    'Mandi Bahauddin',
    'Mardan',
    'Mianwali',
    'Mirpur',
    'Mirpur Khas',
    'Multan',
    'Muzaffarabad',
    'Muzaffargarh',
    'Narowal',
    'Nawabshah',
    'Nowshera',
    'Okara',
    'Peshawar',
    'Quetta',
    'Rahim Yar Khan',
    'Rajanpur',
    'Rawalpindi',
    'Sahiwal',
    'Sargodha',
    'Sheikhupura',
    'Sialkot',
    'Skardu',
    'Sukkur',
    'Swat',
    'Thatta',
    'Toba Tek Singh',
    'Turbat',
    'Vehari',
  ];

  static Future<String?> getCurrentCity() async {
    lastDetectError = '';
    try {
      final bool serviceEnabled =
      await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        lastDetectError =
        'Location is off. Turn on Location in your phone settings, then try again.';
        return null;
      }
      LocationPermission permission =
      await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        lastDetectError =
        'Location permission was denied. Allow Location for OLX Lite in Settings > Apps > OLX Lite > Permissions > Location, then try again.';
        return null;
      }
      if (permission == LocationPermission.deniedForever) {
        lastDetectError =
        'Location permission is blocked forever. Open Settings > Apps > OLX Lite > Permissions > Location and allow it, then try again.';
        await Geolocator.openAppSettings();
        return null;
      }
      Position? position = await Geolocator.getLastKnownPosition();
      position ??= await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      ).timeout(
        const Duration(seconds: 20),
        onTimeout: () => throw Exception('GPS timed out'),
      );
      final List<Placemark> places = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (places.isEmpty) {
        lastDetectError =
        'Could not find a city name for your location. Pick a city from the list below.';
        return null;
      }
      final Placemark place = places.first;
      final String? city = place.locality ??
          place.subAdministrativeArea ??
          place.subLocality ??
          place.administrativeArea ??
          place.name;
      if (city == null || city.isEmpty) {
        lastDetectError =
        'Could not find a city name for your location. Pick a city from the list below.';
        return null;
      }
      return city;
    } catch (e) {
      lastDetectError =
      'Could not get your location right now. Check internet and GPS, then try again. Pick a city from the list below if it still fails.';
      return null;
    }
  }

  static List<AdModel> sortAdsByLocation(
      List<AdModel> ads,
      String selectedCity,
      ) {
    final List<AdModel> sorted = List<AdModel>.from(ads);
    sorted.sort((AdModel a, AdModel b) {
      if (selectedCity == 'All Pakistan') {
        return b.createdAt.compareTo(a.createdAt);
      }
      final bool aIsNear =
          a.city.toLowerCase() == selectedCity.toLowerCase();
      final bool bIsNear =
          b.city.toLowerCase() == selectedCity.toLowerCase();
      if (aIsNear && !bIsNear) {
        return -1;
      }
      if (!aIsNear && bIsNear) {
        return 1;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return sorted;
  }

  static List<AdModel> filterByCity(
      List<AdModel> ads,
      String selectedCity,
      ) {
    if (selectedCity == 'All Pakistan') {
      return ads;
    }
    return ads
        .where(
          (AdModel ad) =>
      ad.city.toLowerCase() == selectedCity.toLowerCase(),
    )
        .toList();
  }
}
