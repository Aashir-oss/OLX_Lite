import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/ad_model.dart';

class AdsPage {
  const AdsPage({
    required this.ads,
    required this.lastDoc,
    required this.hasMore,
  });

  final List<AdModel> ads;
  final DocumentSnapshot<Map<String, dynamic>>? lastDoc;
  final bool hasMore;
}

class AdService extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String _cloudinaryCloudName = 'e7ne2uvk';
  static const String _cloudinaryPreset = 'olx_lite';

  CollectionReference<Map<String, dynamic>> get _ads =>
      _db.collection('ads');

  Stream<List<AdModel>> getAdsStream() {
    return _ads
        .where('isSold', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      return snapshot.docs.map(AdModel.fromDoc).toList();
    });
  }

  static const int adsPageSize = 15;

  Future<AdsPage> getAdsPage({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    Query<Map<String, dynamic>> query = _ads
        .where('isSold', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .limit(adsPageSize);
    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }
    final QuerySnapshot<Map<String, dynamic>> snapshot =
        await query.get();
    return AdsPage(
      ads: snapshot.docs.map(AdModel.fromDoc).toList(),
      lastDoc: snapshot.docs.isEmpty ? null : snapshot.docs.last,
      hasMore: snapshot.docs.length == adsPageSize,
    );
  }

  Stream<List<AdModel>> getMyAdsStream(String userId) {
    return _ads
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      return snapshot.docs.map(AdModel.fromDoc).toList();
    });
  }

  Stream<List<AdModel>> getSoldAdsStream(String userId) {
    return _ads
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      return snapshot.docs
          .map(AdModel.fromDoc)
          .where((AdModel ad) => ad.isSold)
          .toList();
    });
  }

  Future<AdModel?> getAdById(String adId) async {
    final DocumentSnapshot<Map<String, dynamic>> doc =
        await _ads.doc(adId).get();
    if (!doc.exists) {
      return null;
    }
    return AdModel.fromDoc(doc);
  }

  Future<String> _uploadOneFile({
    required File file,
    required String resourceType,
  }) async {
    if (_cloudinaryCloudName == 'YOUR_CLOUD_NAME') {
      throw Exception(
        'Cloudinary is not set up yet. Open '
        'lib/services/ad_service.dart, fill in _cloudinaryCloudName '
        'and _cloudinaryPreset from your free Cloudinary account.',
      );
    }
    final Uri url = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudinaryCloudName/$resourceType/upload',
    );
    final http.MultipartRequest request =
        http.MultipartRequest('POST', url);
    request.fields['upload_preset'] = _cloudinaryPreset;
    request.files.add(
      await http.MultipartFile.fromPath('file', file.path),
    );
    final http.StreamedResponse response = await request.send();
    final String body = await response.stream.bytesToString();
    if (response.statusCode == 401 || body.contains('Unknown API key')) {
      throw Exception(
        'Cloudinary 401: preset "$_cloudinaryPreset" is not Unsigned, or cloud name "$_cloudinaryCloudName" is wrong. In Cloudinary: Settings > Upload > Upload presets > "$_cloudinaryPreset" > Signing mode = Unsigned, Save. Check Dashboard > Cloud name matches "$_cloudinaryCloudName". Then fully stop the app and run again. Do not send your API key or secret to anyone.',
      );
    }
    if (response.statusCode != 200) {
      throw Exception(
        'Photo/video upload failed (${response.statusCode}): $body',
      );
    }
    final Map<String, dynamic> data =
        jsonDecode(body) as Map<String, dynamic>;
    final String? secureUrl = data['secure_url'] as String?;
    if (secureUrl == null || secureUrl.isEmpty) {
      throw Exception('Upload failed, no URL came back: $body');
    }
    return secureUrl;
  }

  Future<List<String>> uploadImages({
    required String userId,
    required List<File> files,
  }) async {
    final List<Future<String>> jobs = <Future<String>>[];
    for (final File file in files) {
      jobs.add(_uploadOneFile(file: file, resourceType: 'image'));
    }
    return Future.wait(jobs);
  }

  Future<String> uploadVideo({
    required String userId,
    required File file,
  }) async {
    return _uploadOneFile(file: file, resourceType: 'video');
  }

  Future<String> postAd({required AdModel ad}) async {
    final DocumentReference<Map<String, dynamic>> doc = await _ads.add(
      ad.toMap(),
    );
    try {
      await _db.collection('users').doc(ad.userId).set(
        <String, dynamic>{
          'totalAds': FieldValue.increment(1),
        },
        SetOptions(merge: true),
      );
    } catch (_) {
    }
    notifyListeners();
    return doc.id;
  }

  Future<void> toggleFavourite({
    required String userId,
    required String adId,
    required bool isFavourite,
  }) async {
    final DocumentReference<Map<String, dynamic>> ref = _db
        .collection('users')
        .doc(userId)
        .collection('favourites')
        .doc(adId);
    if (isFavourite) {
      await ref.delete();
      notifyListeners();
      return;
    }
    try {
      final DocumentSnapshot<Map<String, dynamic>> adDoc =
          await _ads.doc(adId).get();
      final String adOwnerId = adDoc.data()?['userId'] as String? ?? '';
      if (adOwnerId.isNotEmpty && adOwnerId == userId) {
        await ref.delete();
        notifyListeners();
        return;
      }
    } catch (_) {
      notifyListeners();
      return;
    }
    await ref.set(<String, dynamic>{
      'adId': adId,
      'createdAt': Timestamp.now(),
    });
    notifyListeners();
  }

  Future<void> removeFavourite({
    required String userId,
    required String adId,
  }) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('favourites')
        .doc(adId)
        .delete();
    notifyListeners();
  }

  Stream<List<String>> getFavouriteIdsStream(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('favourites')
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      return snapshot.docs.map((doc) => doc.id).toList();
    });
  }

  Future<void> markAsSold({
    required String adId,
    required String userId,
    required String soldVia,
    bool allowAlreadySold = false,
  }) async {
    await _db.runTransaction((Transaction transaction) async {
      final DocumentReference<Map<String, dynamic>> adRef = _ads.doc(adId);
      final DocumentSnapshot<Map<String, dynamic>> adDoc =
          await transaction.get(adRef);
      if (!adDoc.exists) {
        throw Exception('Ad not found.');
      }
      if (adDoc.data()?['isSold'] as bool? ?? false) {
        if (allowAlreadySold) {
          return;
        }
        throw Exception('This ad is already sold.');
      }
      transaction.update(adRef, <String, dynamic>{
        'isSold': true,
        'soldVia': soldVia,
      });
      transaction.set(
        _db.collection('users').doc(userId),
        <String, dynamic>{
          'soldCount': FieldValue.increment(1),
        },
        SetOptions(merge: true),
      );
    });
    notifyListeners();
  }

  Future<void> removeListing({
    required String adId,
    required String userId,
    required bool wasSold,
    String soldVia = '',
  }) async {
    if (wasSold) {
      await markAsSold(
        adId: adId,
        userId: userId,
        soldVia: soldVia,
        allowAlreadySold: true,
      );
      return;
    }
    await _ads.doc(adId).delete();
    try {
      await _db.collection('users').doc(userId).set(
        <String, dynamic>{
          'totalAds': FieldValue.increment(-1),
        },
        SetOptions(merge: true),
      );
    } catch (_) {}
    notifyListeners();
  }
}