import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:agora_token_generator/agora_token_generator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

enum CallJoinResult {
  ok,
  permissionDenied,
  permissionPermanentlyDenied,
  failed,
}

class CallService extends ChangeNotifier {
  static const String appId = '0974069ff1904e61a6cfd121874a9aed';
  static const String appCertificate = 'f1a481e2994949d1932df9a0916a3b50';

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  RtcEngine? _engine;
  String? _callType;
  int? _remoteUid;
  bool _localJoined = false;
  bool _joining = false;
  bool _muted = false;
  bool _speakerOn = true;

  int? get remoteUid => _remoteUid;
  bool get localJoined => _localJoined;
  bool get muted => _muted;
  bool get speakerOn => _speakerOn;
  String? get callType => _callType;
  RtcEngine? get engine => _engine;

  CollectionReference<Map<String, dynamic>> get _calls =>
      _db.collection('calls');

  Stream<QuerySnapshot<Map<String, dynamic>>> incomingCallsStream(
    String userId,
  ) {
    return _calls
        .where('calleeId', isEqualTo: userId)
        .where('status', isEqualTo: 'ringing')
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> callDocStream(
    String chatId,
  ) {
    return _calls.doc(chatId).snapshots();
  }

  Future<CallJoinResult> _checkPermission(Permission permission) async {
    final PermissionStatus status = await permission.status;
    if (status.isGranted) {
      return CallJoinResult.ok;
    }
    if (status.isPermanentlyDenied) {
      return CallJoinResult.permissionPermanentlyDenied;
    }
    final PermissionStatus requested = await permission.request();
    if (requested.isGranted) {
      return CallJoinResult.ok;
    }
    if (requested.isPermanentlyDenied) {
      return CallJoinResult.permissionPermanentlyDenied;
    }
    return CallJoinResult.permissionDenied;
  }

  Future<CallJoinResult> _joinChannel(String chatId, String type) async {
    if (_joining) {
      return CallJoinResult.failed;
    }
    _joining = true;
    final CallJoinResult micResult =
        await _checkPermission(Permission.microphone);
    if (micResult != CallJoinResult.ok) {
      _joining = false;
      return micResult;
    }
    if (type == 'video') {
      final CallJoinResult camResult =
          await _checkPermission(Permission.camera);
      if (camResult != CallJoinResult.ok) {
        _joining = false;
        return camResult;
      }
    }
    try {
      if (_engine == null) {
        _engine = createAgoraRtcEngine();
        await _engine!.initialize(
          const RtcEngineContext(
            appId: appId,
            channelProfile: ChannelProfileType.channelProfileCommunication,
          ),
        );
        await _engine!.enableAudio();
        _engine!.registerEventHandler(
          RtcEngineEventHandler(
            onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
              _localJoined = true;
              _engine?.setEnableSpeakerphone(_speakerOn);
              notifyListeners();
            },
            onUserJoined:
                (RtcConnection connection, int remoteUid, int elapsed) {
              _remoteUid = remoteUid;
              notifyListeners();
            },
            onUserOffline: (
              RtcConnection connection,
              int remoteUid,
              UserOfflineReasonType reason,
            ) {
              if (_remoteUid == remoteUid) {
                _remoteUid = null;
                notifyListeners();
              }
            },
            onLeaveChannel: (RtcConnection connection, RtcStats stats) {
              _localJoined = false;
              _remoteUid = null;
              notifyListeners();
            },
          ),
        );
      }
      if (_localJoined) {
        try {
          await _engine!.leaveChannel();
        } catch (_) {}
        _localJoined = false;
        _remoteUid = null;
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
      _callType = type;
      if (type == 'video') {
        await _engine!.enableVideo();
        await _engine!.startPreview();
      } else {
        await _engine!.disableVideo();
      }
      final String token = RtcTokenBuilder.buildTokenWithUid(
        appId: appId,
        appCertificate: appCertificate,
        channelName: chatId,
        uid: 0,
        tokenExpireSeconds: 3600,
      );
      await _engine!.joinChannel(
        token: token,
        channelId: chatId,
        uid: 0,
        options: const ChannelMediaOptions(),
      );
      _joining = false;
      return CallJoinResult.ok;
    } catch (e) {
      debugPrint('CALL JOIN ERROR: $e');
      _joining = false;
      try {
        await _engine?.leaveChannel();
      } catch (_) {}
      _localJoined = false;
      return CallJoinResult.failed;
    }
  }

  Future<CallJoinResult> startCall({
    required String chatId,
    required String callerId,
    required String callerName,
    required String calleeId,
    required String calleeName,
    required String type,
  }) async {
    final CallJoinResult joined = await _joinChannel(chatId, type);
    if (joined != CallJoinResult.ok) {
      return joined;
    }
    try {
      await _calls.doc(chatId).set(<String, dynamic>{
        'callerId': callerId,
        'callerName': callerName,
        'calleeId': calleeId,
        'calleeName': calleeName,
        'type': type,
        'status': 'ringing',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('CALL SIGNAL ERROR: $e');
      await leaveChannel();
      return CallJoinResult.failed;
    }
    return CallJoinResult.ok;
  }

  Future<CallJoinResult> acceptCall({
    required String chatId,
    required String type,
  }) async {
    final CallJoinResult joined = await _joinChannel(chatId, type);
    if (joined != CallJoinResult.ok) {
      return joined;
    }
    try {
      await _calls.doc(chatId).update(<String, dynamic>{
        'status': 'accepted',
      });
    } catch (_) {}
    return CallJoinResult.ok;
  }

  Future<void> declineCall(String chatId) async {
    try {
      await _calls.doc(chatId).update(<String, dynamic>{
        'status': 'declined',
      });
    } catch (_) {}
  }

  Future<void> endCall(String chatId) async {
    try {
      await _calls.doc(chatId).update(<String, dynamic>{
        'status': 'ended',
      });
    } catch (_) {}
    await leaveChannel();
  }

  Future<void> leaveChannel() async {
    _callType = null;
    _localJoined = false;
    _remoteUid = null;
    if (_engine != null) {
      try {
        await _engine!.leaveChannel();
      } catch (_) {}
    }
  }

  Future<void> toggleMute() async {
    _muted = !_muted;
    await _engine?.muteLocalAudioStream(_muted);
    notifyListeners();
  }

  Future<void> toggleSpeaker() async {
    _speakerOn = !_speakerOn;
    await _engine?.setEnableSpeakerphone(_speakerOn);
    notifyListeners();
  }

  Future<void> switchCamera() async {
    await _engine?.switchCamera();
  }
}