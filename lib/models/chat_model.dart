import 'package:cloud_firestore/cloud_firestore.dart';

class ChatModel {
  final String id;
  final String adId;
  final String adTitle;
  final String buyerId;
  final String buyerName;
  final String sellerId;
  final String sellerName;
  final String lastMessage;
  final DateTime lastMessageAt;
  final DateTime createdAt;
  final Map<String, int> unreadCounts;

  const ChatModel({
    required this.id,
    required this.adId,
    required this.adTitle,
    required this.buyerId,
    required this.buyerName,
    required this.sellerId,
    required this.sellerName,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.createdAt,
    this.unreadCounts = const <String, int>{},
  });

  String otherName(String myId) {
    return myId == buyerId ? sellerName : buyerName;
  }

  String otherId(String myId) {
    return myId == buyerId ? sellerId : buyerId;
  }

  int unreadCountFor(String userId) {
    return unreadCounts[userId] ?? 0;
  }

  factory ChatModel.fromMap(String id, Map<String, dynamic> map) {
    DateTime readDate(Object? value) {
      if (value is Timestamp) {
        return value.toDate();
      }
      if (value is DateTime) {
        return value;
      }
      return DateTime.now();
    }

    final Map<String, dynamic> rawCounts =
        (map['unreadCounts'] as Map<String, dynamic>?) ??
            <String, dynamic>{};
    final Map<String, int> unreadCounts = <String, int>{};
    rawCounts.forEach((String key, Object? value) {
      if (value is int) {
        unreadCounts[key] = value;
      } else if (value is num) {
        unreadCounts[key] = value.toInt();
      }
    });

    return ChatModel(
      id: id,
      adId: map['adId'] as String? ?? '',
      adTitle: map['adTitle'] as String? ?? '',
      buyerId: map['buyerId'] as String? ?? '',
      buyerName: map['buyerName'] as String? ?? '',
      sellerId: map['sellerId'] as String? ?? '',
      sellerName: map['sellerName'] as String? ?? '',
      lastMessage: map['lastMessage'] as String? ?? '',
      lastMessageAt: readDate(map['lastMessageAt']),
      createdAt: readDate(map['createdAt']),
      unreadCounts: unreadCounts,
    );
  }

  factory ChatModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return ChatModel.fromMap(doc.id, doc.data() ?? <String, dynamic>{});
  }
}

class ChatMessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime createdAt;
  final String type;

  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.createdAt,
    this.type = 'text',
  });

  bool get isCallLog => type == 'call';

  factory ChatMessageModel.fromMap(String id, Map<String, dynamic> map) {
    final Object? value = map['createdAt'];
    DateTime createdAt;
    if (value is Timestamp) {
      createdAt = value.toDate();
    } else if (value is DateTime) {
      createdAt = value;
    } else {
      createdAt = DateTime.now();
    }
    return ChatMessageModel(
      id: id,
      senderId: map['senderId'] as String? ?? '',
      senderName: map['senderName'] as String? ?? '',
      text: map['text'] as String? ?? '',
      createdAt: createdAt,
      type: map['type'] as String? ?? 'text',
    );
  }

  factory ChatMessageModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return ChatMessageModel.fromMap(doc.id, doc.data() ?? <String, dynamic>{});
  }
}