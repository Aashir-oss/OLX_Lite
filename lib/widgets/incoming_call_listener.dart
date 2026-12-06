import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_callkit_incoming/entities/call_event.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:provider/provider.dart';

import '../screens/call_screen.dart';
import '../services/call_service.dart';
import '../services/chat_service.dart';
import '../services/push_service.dart';

class IncomingCallListener extends StatefulWidget {
  const IncomingCallListener({super.key});

  @override
  State<IncomingCallListener> createState() => _IncomingCallListenerState();
}

class _IncomingCallListenerState extends State<IncomingCallListener> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  StreamSubscription<CallEvent?>? _callkitSub;
  bool _showing = false;
  String? _activeChatId;
  String? _activeCallerName;
  String? _activeType;
  Map<String, dynamic>? _activeData;

  @override
  void initState() {
    super.initState();
    _callkitSub = FlutterCallkitIncoming.onEvent.listen(_onCallkitEvent);
    final User? me = FirebaseAuth.instance.currentUser;
    if (me == null) {
      return;
    }
    _sub = Provider.of<CallService>(context, listen: false)
        .incomingCallsStream(me.uid)
        .listen(_onSnapshot);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _callkitSub?.cancel();
    super.dispose();
  }

  void _onSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in snapshot.docs) {
      final Map<String, dynamic> data = doc.data();
      final Timestamp? createdAt = data['createdAt'] as Timestamp?;
      if (createdAt == null) {
        continue;
      }
      if (DateTime.now().difference(createdAt.toDate()).inSeconds > 60) {
        continue;
      }
      if (_activeChatId == doc.id) {
        return;
      }
      _showIncoming(doc.id, data);
      return;
    }
    if (_showing) {
      _hideCallkit();
    }
  }

  Future<void> _showIncoming(
    String chatId,
    Map<String, dynamic> data,
  ) async {
    _showing = true;
    _activeChatId = chatId;
    _activeData = data;
    _activeCallerName = data['callerName'] as String? ?? 'Someone';
    _activeType = data['type'] as String? ?? 'voice';
    await PushService.showCallkitFromData(<String, dynamic>{
      'chatId': chatId,
      'callerName': _activeCallerName,
      'type': _activeType,
    });
  }

  Future<void> _hideCallkit() async {
    _showing = false;
    _activeChatId = null;
    _activeData = null;
    try {
      await FlutterCallkitIncoming.endAllCalls();
    } catch (_) {}
  }

  void _onCallkitEvent(CallEvent? event) {
    if (event == null) {
      return;
    }
    if (event is CallEventActionCallAccept) {
      _accept();
    } else if (event is CallEventActionCallDecline) {
      _decline();
    } else if (event is CallEventActionCallTimeout) {
      _decline();
    } else if (event is CallEventActionCallEnded) {
      _hideCallkit();
    }
  }

  Future<void> _accept() async {
    final String? chatId = _activeChatId;
    final String? callerName = _activeCallerName;
    final String type = _activeType ?? 'voice';
    if (chatId == null || !mounted) {
      return;
    }
    _showing = false;
    final NavigatorState navigator =
        Navigator.of(context, rootNavigator: true);
    final CallService service =
        Provider.of<CallService>(context, listen: false);
    final CallJoinResult result =
        await service.acceptCall(chatId: chatId, type: type);
    if (!mounted) {
      return;
    }
    if (result == CallJoinResult.ok) {
      try {
        await FlutterCallkitIncoming.setCallConnected(chatId);
      } catch (_) {}
      _activeChatId = null;
      _activeData = null;
      navigator.push(
        MaterialPageRoute<void>(
          builder: (BuildContext context) => CallScreen(
            chatId: chatId,
            otherName: callerName ?? 'Someone',
            type: type,
            isCaller: false,
          ),
        ),
      );
    } else {
      _hideCallkit();
    }
  }

  Future<void> _decline() async {
    final String? chatId = _activeChatId;
    final Map<String, dynamic>? data = _activeData;
    final String type = _activeType ?? 'voice';
    if (chatId == null) {
      return;
    }
    _showing = false;
    _activeChatId = null;
    _activeData = null;
    if (data != null) {
      final String callerId = data['callerId'] as String? ?? '';
      final String callerName =
          data['callerName'] as String? ?? 'Someone';
      final String kind = type == 'video' ? 'Video' : 'Voice';
      try {
        await Provider.of<ChatService>(context, listen: false).sendCallLog(
          chatId: chatId,
          senderId: callerId,
          senderName: callerName,
          text: 'Missed $kind call',
        );
      } catch (_) {}
    }
    try {
      await FlutterCallkitIncoming.endAllCalls();
    } catch (_) {}
    if (!mounted) {
      return;
    }
    await Provider.of<CallService>(context, listen: false)
        .declineCall(chatId);
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}