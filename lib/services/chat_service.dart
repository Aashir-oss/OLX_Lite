import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/chat_model.dart';

class ChatService extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection('chats');

  Future<String> getUserName(String userId) async {
    if (userId.isEmpty) {
      return '';
    }
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc =
          await _db.collection('users').doc(userId).get();
      final Map<String, dynamic>? data = doc.data();
      final String name = (data?['name'] as String?)?.trim() ?? '';
      if (name.isNotEmpty && name != 'OLX Lite User') {
        return name;
      }
      return name;
    } catch (_) {
      return '';
    }
  }

  String chatIdFor({required String adId, required String buyerId}) {
    return '${adId}_$buyerId';
  }

  Future<String> createChat({
    required String adId,
    required String adTitle,
    required String buyerId,
    required String buyerName,
    required String sellerId,
    required String sellerName,
  }) async {
    final String chatId = chatIdFor(adId: adId, buyerId: buyerId);
    final DocumentReference<Map<String, dynamic>> doc = _chats.doc(chatId);
    final DocumentSnapshot<Map<String, dynamic>> existing = await doc.get();
    if (!existing.exists) {
      await doc.set(<String, dynamic>{
        'adId': adId,
        'adTitle': adTitle,
        'buyerId': buyerId,
        'buyerName': buyerName,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'participants': <String>[buyerId, sellerId],
        'unreadCounts': <String, dynamic>{buyerId: 0, sellerId: 0},
        'lastMessage': '',
        'lastMessageAt': Timestamp.now(),
        'createdAt': Timestamp.now(),
      });
    } else {
      final Map<String, dynamic> data = existing.data() ?? <String, dynamic>{};
      if (data['participants'] == null) {
        await doc.update(<String, dynamic>{
          'participants': <String>[buyerId, sellerId],
        });
      }
    }
    return chatId;
  }

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String senderName,
    required String text,
  }) async {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }
    await _chats.doc(chatId).collection('messages').add(
      <String, dynamic>{
        'senderId': senderId,
        'senderName': senderName,
        'text': trimmed,
        'type': 'text',
        'createdAt': Timestamp.now(),
      },
    );
    final Map<String, dynamic> updates = <String, dynamic>{
      'lastMessage': trimmed,
      'lastMessageAt': Timestamp.now(),
    };
    try {
      final DocumentSnapshot<Map<String, dynamic>> chatDoc =
          await _chats.doc(chatId).get();
      final Map<String, dynamic> data =
          chatDoc.data() ?? <String, dynamic>{};
      final List<dynamic> participants =
          (data['participants'] as List<dynamic>?) ?? <dynamic>[];
      for (final Object? participant in participants) {
        if (participant is String && participant != senderId) {
          updates['unreadCounts.$participant'] = FieldValue.increment(1);
        }
      }
    } catch (_) {}
    await _chats.doc(chatId).update(updates);
    notifyListeners();
  }

  Future<void> sendCallLog({
    required String chatId,
    required String senderId,
    required String senderName,
    required String text,
  }) async {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }
    await _chats.doc(chatId).collection('messages').add(
      <String, dynamic>{
        'senderId': senderId,
        'senderName': senderName,
        'text': trimmed,
        'type': 'call',
        'createdAt': Timestamp.now(),
      },
    );
    final Map<String, dynamic> updates = <String, dynamic>{
      'lastMessage': trimmed,
      'lastMessageAt': Timestamp.now(),
    };
    try {
      final DocumentSnapshot<Map<String, dynamic>> chatDoc =
          await _chats.doc(chatId).get();
      final Map<String, dynamic> data =
          chatDoc.data() ?? <String, dynamic>{};
      final List<dynamic> participants =
          (data['participants'] as List<dynamic>?) ?? <dynamic>[];
      for (final Object? participant in participants) {
        if (participant is String && participant != senderId) {
          updates['unreadCounts.$participant'] = FieldValue.increment(1);
        }
      }
    } catch (_) {}
    await _chats.doc(chatId).update(updates);
    notifyListeners();
  }

  Future<void> deleteChat(String chatId) async {
    final CollectionReference<Map<String, dynamic>> messages =
        _chats.doc(chatId).collection('messages');
    QuerySnapshot<Map<String, dynamic>> snapshot =
        await messages.limit(500).get();
    while (snapshot.docs.isNotEmpty) {
      final WriteBatch batch = _db.batch();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      snapshot = await messages.limit(500).get();
    }
    await _chats.doc(chatId).delete();
    notifyListeners();
  }

  Future<void> markChatRead({
    required String chatId,
    required String userId,
  }) async {
    try {
      await _chats.doc(chatId).update(<String, dynamic>{
        'unreadCounts.$userId': 0,
      });
    } catch (_) {}
  }

  Stream<int> getTotalUnreadStream(String userId) {
    return getChatsStream(userId).map((List<ChatModel> chats) {
      int total = 0;
      for (final ChatModel chat in chats) {
        total += chat.unreadCountFor(userId);
      }
      return total;
    });
  }

  Stream<List<ChatModel>> getChatsStream(String userId) {
    return _chats
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<ChatModel> chats =
          snapshot.docs.map(ChatModel.fromDoc).toList();
      chats.sort(
        (ChatModel a, ChatModel b) =>
            b.lastMessageAt.compareTo(a.lastMessageAt),
      );
      return chats;
    });
  }

  Stream<List<ChatMessageModel>> getMessagesStream(String chatId) {
    return _chats
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      return snapshot.docs.map(ChatMessageModel.fromDoc).toList();
    });
  }
}