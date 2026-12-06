import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/rating_model.dart';

// Rating + Best Seller logic.
//
// Rule, as agreed:
// - A buyer can rate a seller only after that ad is sold,
//   only once per ad, and never his own ad.
// - Stars are 1 to 5.
// - Seller's average rating = ratingSum / ratingCount.
// - Best Seller = average rating is exactly 5.0
//   (5 star) and the seller has at least 1 rating.
//   If a later rating drops the average below 5, the
//   badge turns off again automatically.
//   To change the rule later, change only the one line
//   marked BEST SELLER RULE below.
class RatingService extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _ratings =>
      _db.collection('ratings');

  String _ratingDocId({required String adId, required String buyerId}) {
    return '${adId}_$buyerId';
  }

  Future<bool> hasRated({
    required String adId,
    required String buyerId,
  }) async {
    final DocumentSnapshot<Map<String, dynamic>> doc = await _ratings
        .doc(_ratingDocId(adId: adId, buyerId: buyerId))
        .get();
    return doc.exists;
  }

  Future<void> submitRating({
    required String sellerId,
    required String buyerId,
    required String buyerName,
    required String adId,
    required String adTitle,
    required int rating,
  }) async {
    if (rating < 1 || rating > 5) {
      throw Exception('Rating must be 1 to 5 stars.');
    }
    if (sellerId.isEmpty || buyerId.isEmpty || adId.isEmpty) {
      throw Exception('Missing seller, buyer or ad.');
    }
    if (sellerId == buyerId) {
      throw Exception('You cannot rate yourself.');
    }

    // STEP 2 — ONE transaction for the whole rating.
    // The problem before: the code checked "already rated",
    // then created the rating, then read the seller totals
    // back and worked out the average. If two buyers rated
    // at the same moment, both passed the check, and both
    // read the SAME old totals, so one rating was lost from
    // the average. Now the check, the create, the totals
    // and the average all happen in one step. If two rate
    // at once, Firestore runs the second one again with
    // the fresh totals, so nothing is lost.
    // Rule inside a transaction: all reads first, then
    // all writes. That is why the three .get() calls are
    // at the top and the two .set() calls are at the bottom.
    bool isBestSeller = false;
    await _db.runTransaction((Transaction transaction) async {
      final DocumentReference<Map<String, dynamic>> adRef =
          _db.collection('ads').doc(adId);
      final DocumentReference<Map<String, dynamic>> ratingRef =
          _ratings.doc(_ratingDocId(adId: adId, buyerId: buyerId));
      final DocumentReference<Map<String, dynamic>> sellerRef =
          _db.collection('users').doc(sellerId);

      final DocumentSnapshot<Map<String, dynamic>> adDoc =
          await transaction.get(adRef);
      final DocumentSnapshot<Map<String, dynamic>> ratingDoc =
          await transaction.get(ratingRef);
      final DocumentSnapshot<Map<String, dynamic>> sellerDoc =
          await transaction.get(sellerRef);

      // Only a sold ad can be rated. This stops a buyer
      // rating a seller before the deal is done.
      if (!adDoc.exists ||
          (adDoc.data()?['isSold'] as bool? ?? false) == false) {
        throw Exception(
          'You can rate the seller only after the ad is sold.',
        );
      }
      // One rating per buyer per ad.
      if (ratingDoc.exists) {
        throw Exception('You already rated this seller for this ad.');
      }

      // New totals, worked out from the totals INSIDE the
      // transaction, so they can never be stale.
      final Map<String, dynamic> data =
          sellerDoc.data() ?? <String, dynamic>{};
      final int ratingSum =
          (data['ratingSum'] as num? ?? 0).toInt() + rating;
      final int ratingCount =
          (data['ratingCount'] as num? ?? 0).toInt() + 1;
      final double average = ratingSum / ratingCount;
      // BEST SELLER RULE: average is 5 star.
      isBestSeller = average == 5.0;

      final RatingModel ratingModel = RatingModel(
        id: _ratingDocId(adId: adId, buyerId: buyerId),
        sellerId: sellerId,
        buyerId: buyerId,
        buyerName: buyerName,
        adId: adId,
        adTitle: adTitle,
        rating: rating,
        createdAt: DateTime.now(),
      );
      transaction.set(ratingRef, ratingModel.toMap());
      transaction.set(
        sellerRef,
        <String, dynamic>{
          'ratingSum': ratingSum,
          'ratingCount': ratingCount,
          'rating': average,
          'isBestSeller': isBestSeller,
        },
        SetOptions(merge: true),
      );
    });

    // Keep old ads in step too, so Home shows the badge
    // on them as well, not only on new ads.
    // This stays OUTSIDE the transaction: a transaction
    // cannot run a query (all the seller's ads) and write
    // the results. The badge on the user doc above is
    // already correct, so this is only a catch-up.
    try {
      final QuerySnapshot<Map<String, dynamic>> ads = await _db
          .collection('ads')
          .where('userId', isEqualTo: sellerId)
          .get();
      final WriteBatch batch = _db.batch();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in ads.docs) {
        batch.update(doc.reference, <String, dynamic>{
          'sellerIsBestSeller': isBestSeller,
        });
      }
      await batch.commit();
    } catch (_) {
      // Badge on the user doc is already saved above.
      // Old ads will catch up on the next post.
    }
    notifyListeners();
  }

  // All ratings for one seller, newest first in the app.
  // No orderBy here, so no Firestore composite index is needed.
  Stream<List<RatingModel>> getSellerRatingsStream(String sellerId) {
    return _ratings
        .where('sellerId', isEqualTo: sellerId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<RatingModel> ratings =
          snapshot.docs.map(RatingModel.fromDoc).toList();
      ratings.sort(
        (RatingModel a, RatingModel b) => b.createdAt.compareTo(a.createdAt),
      );
      return ratings;
    });
  }
}