import 'package:cloud_firestore/cloud_firestore.dart';

class AdModel {
  final String id;
  final String title;
  final String description;
  final double price;
  final String category;
  final String city;
  final String condition;
  final List<String> images;
  final String videoUrl;
  final String userId;
  final String userName;
  final DateTime createdAt;
  final bool isSold;
  final String soldVia;
  final bool sellerIsBestSeller;
  // Category-specific details, e.g. for Vehicles:
  // kmDriven, fuelAverage, fuelType, transmission, year.
  // Stored as a simple map in Firestore, so old ads
  // without details still load (empty map).
  final Map<String, String> details;

  const AdModel({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.category,
    required this.city,
    required this.condition,
    required this.images,
    this.videoUrl = '',
    required this.userId,
    required this.userName,
    required this.createdAt,
    this.isSold = false,
    this.soldVia = '',
    this.sellerIsBestSeller = false,
    this.details = const <String, String>{},
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'price': price,
      'category': category,
      'city': city,
      'condition': condition,
      'images': images,
      'videoUrl': videoUrl,
      'userId': userId,
      'userName': userName,
      'createdAt': Timestamp.fromDate(createdAt),
      'isSold': isSold,
      'soldVia': soldVia,
      'sellerIsBestSeller': sellerIsBestSeller,
      'details': details,
    };
  }

  factory AdModel.fromMap(String id, Map<String, dynamic> map) {
    final Object? createdAtValue = map['createdAt'];
    DateTime createdAt;
    if (createdAtValue is Timestamp) {
      createdAt = createdAtValue.toDate();
    } else if (createdAtValue is DateTime) {
      createdAt = createdAtValue;
    } else {
      createdAt = DateTime.now();
    }

    final List<dynamic> imageList = map['images'] as List<dynamic>? ?? <dynamic>[];
    final Map<String, dynamic> detailsMap =
        map['details'] as Map<String, dynamic>? ?? <String, dynamic>{};
    final Map<String, String> details = detailsMap.map(
      (String key, dynamic value) =>
          MapEntry<String, String>(key, value.toString()),
    );

    return AdModel(
      id: id,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      price: (map['price'] as num? ?? 0).toDouble(),
      category: map['category'] as String? ?? '',
      city: map['city'] as String? ?? '',
      condition: map['condition'] as String? ?? 'Used',
      images: imageList.map((e) => e.toString()).toList(),
      videoUrl: map['videoUrl'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      userName: map['userName'] as String? ?? '',
      createdAt: createdAt,
      isSold: map['isSold'] as bool? ?? false,
      soldVia: map['soldVia'] as String? ?? '',
      sellerIsBestSeller: map['sellerIsBestSeller'] as bool? ?? false,
      details: details,
    );
  }

  factory AdModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return AdModel.fromMap(doc.id, doc.data() ?? <String, dynamic>{});
  }

  AdModel copyWith({
    String? id,
    String? title,
    String? description,
    double? price,
    String? category,
    String? city,
    String? condition,
    List<String>? images,
    String? videoUrl,
    String? userId,
    String? userName,
    DateTime? createdAt,
    bool? isSold,
    String? soldVia,
    bool? sellerIsBestSeller,
    Map<String, String>? details,
  }) {
    return AdModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      price: price ?? this.price,
      category: category ?? this.category,
      city: city ?? this.city,
      condition: condition ?? this.condition,
      images: images ?? this.images,
      videoUrl: videoUrl ?? this.videoUrl,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      createdAt: createdAt ?? this.createdAt,
      isSold: isSold ?? this.isSold,
      soldVia: soldVia ?? this.soldVia,
      sellerIsBestSeller: sellerIsBestSeller ?? this.sellerIsBestSeller,
      details: details ?? this.details,
    );
  }
}