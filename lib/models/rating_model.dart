import 'package:cloud_firestore/cloud_firestore.dart';
class RatingModel {
  final String id;
  final String sellerId;
  final String buyerId;
  final String buyerName;
  final String adId;
  final String adTitle;
  final int rating;
  final DateTime createdAt;

  const RatingModel({
    required this.id,
    required this.sellerId,
    required this.buyerId,
    required this.buyerName,
    required this.adId,
    required this.adTitle,
    required this.rating,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'sellerId': sellerId,
      'buyerId': buyerId,
      'buyerName': buyerName,
      'adId': adId,
      'adTitle': adTitle,
      'rating': rating,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory RatingModel.fromMap(String id, Map<String, dynamic> map) {
    DateTime readDate(Object? value) {
      if (value is Timestamp) {
        return value.toDate();
      }
      if (value is DateTime) {
        return value;
      }
      return DateTime.now();
    }

    return RatingModel(
      id: id,
      sellerId: map['sellerId'] as String? ?? '',
      buyerId: map['buyerId'] as String? ?? '',
      buyerName: map['buyerName'] as String? ?? '',
      adId: map['adId'] as String? ?? '',
      adTitle: map['adTitle'] as String? ?? '',
      rating: (map['rating'] as num? ?? 0).toInt(),
      createdAt: readDate(map['createdAt']),
    );
  }

  factory RatingModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return RatingModel.fromMap(doc.id, doc.data() ?? <String, dynamic>{});
  }
}