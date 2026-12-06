import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String city;
  final String photoUrl;
  final DateTime createdAt;
  final DateTime memberSince;
  final int totalAds;
  final int soldCount;
  // rating is the AVERAGE, 0 to 5, e.g. 5.0, 4.5, 4.0.
  // ratingSum / ratingCount = rating.
  // Best Seller = rating is 5.0 and ratingCount is at least 1.
  final double rating;
  final int ratingCount;
  final int ratingSum;
  final bool isBestSeller;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.city,
    required this.photoUrl,
    required this.createdAt,
    required this.memberSince,
    this.totalAds = 0,
    this.soldCount = 0,
    this.rating = 0,
    this.ratingCount = 0,
    this.ratingSum = 0,
    this.isBestSeller = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'city': city,
      'photoUrl': photoUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'memberSince': Timestamp.fromDate(memberSince),
      'totalAds': totalAds,
      'soldCount': soldCount,
      'rating': rating,
      'ratingCount': ratingCount,
      'ratingSum': ratingSum,
      'isBestSeller': isBestSeller,
    };
  }

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    DateTime readDate(Object? value) {
      if (value is Timestamp) {
        return value.toDate();
      }
      if (value is DateTime) {
        return value;
      }
      return DateTime.now();
    }

    return UserModel(
      uid: uid,
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      city: map['city'] as String? ?? '',
      photoUrl: map['photoUrl'] as String? ?? '',
      createdAt: readDate(map['createdAt']),
      memberSince: readDate(map['memberSince']),
      totalAds: (map['totalAds'] as num? ?? 0).toInt(),
      soldCount: (map['soldCount'] as num? ?? 0).toInt(),
      rating: (map['rating'] as num? ?? 0).toDouble(),
      ratingCount: (map['ratingCount'] as num? ?? 0).toInt(),
      ratingSum: (map['ratingSum'] as num? ?? 0).toInt(),
      isBestSeller: map['isBestSeller'] as bool? ?? false,
    );
  }

  factory UserModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return UserModel.fromMap(doc.id, doc.data() ?? <String, dynamic>{});
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? phone,
    String? city,
    String? photoUrl,
    DateTime? createdAt,
    DateTime? memberSince,
    int? totalAds,
    int? soldCount,
    double? rating,
    int? ratingCount,
    int? ratingSum,
    bool? isBestSeller,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
      memberSince: memberSince ?? this.memberSince,
      totalAds: totalAds ?? this.totalAds,
      soldCount: soldCount ?? this.soldCount,
      rating: rating ?? this.rating,
      ratingCount: ratingCount ?? this.ratingCount,
      ratingSum: ratingSum ?? this.ratingSum,
      isBestSeller: isBestSeller ?? this.isBestSeller,
    );
  }
}