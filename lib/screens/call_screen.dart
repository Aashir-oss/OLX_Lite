import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/call_service.dart';
import '../services/chat_service.dart';

class CallScreen extends StatefulWidget {
  final String chatId;
  final String otherName;
  final String type;
  final bool isCaller;

  const CallScreen({
    super.key,
    required this.chatId,
    required this.otherName,
    required this.type,
    required this.isCaller,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  Timer? _timer;
  int _seconds = 0;
  bool _ended = false;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _docSub;

  @override
  void initState() {
    super.initState();
    final CallService service =
        Provider.of<CallService>(context, listen: false);
    service.addListener(_onServiceChanged);
    _docSub = service.callDocStream(widget.chatId).listen(_onDoc);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _seconds++;
      });
      if (widget.isCaller &&
          _seconds >= 60 &&
          service.remoteUid == null &&
          !_ended) {
        _endCall();
      }
    });
  }

  void _onServiceChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic>? data = doc.data();
    if (data == null || _ended) {
      return;
    }
    final String status = data['status'] as String? ?? '';
    if (status == 'ended' || status == 'declined') {
      _finish();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _docSub?.cancel();
    Provider.of<CallService>(context, listen: false)
        .removeListener(_onServiceChanged);
    Provider.of<CallService>(context, listen: false).leaveChannel();
    super.dispose();
  }

  String get _timeText {
    final int minutes = _seconds ~/ 60;
    final int seconds = _seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _logCall() async {
    final User? me = FirebaseAuth.instance.currentUser;
    if (me == null) {
      return;
    }
    final CallService service =
        Provider.of<CallService>(context, listen: false);
    final String kind = widget.type == 'video' ? 'Video' : 'Voice';
    final String text = service.remoteUid == null
        ? 'Missed $kind call'
        : '$kind call  ${_timeText}';
    try {
      await Provider.of<ChatService>(context, listen: false).sendCallLog(
        chatId: widget.chatId,
        senderId: me.uid,
        senderName: me.displayName ?? 'OLX Lite User',
        text: text,
      );
    } catch (_) {}
  }

  Future<void> _endCall() async {
    if (_ended) {
      return;
    }
    _ended = true;
    await _logCall();
    await Provider.of<CallService>(context, listen: false)
        .endCall(widget.chatId);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _finish() {
    if (_ended) {
      return;
    }
    _ended = true;
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Widget _controlButton({
    required IconData icon,
    required VoidCallback onPressed,
    Color background = Colors.white24,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(32),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 26),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final CallService service = Provider.of<CallService>(context);
    final bool isVideo = widget.type == 'video';
    final int? remoteUid = service.remoteUid;
    final String statusText = remoteUid == null ? 'Calling...' : _timeText;
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop && !_ended) {
          _ended = true;
          _logCall();
          service.endCall(widget.chatId);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF002F34),
        body: SafeArea(
          child: Stack(
            children: <Widget>[
              if (isVideo && remoteUid != null && service.engine != null)
                Positioned.fill(
                  child: AgoraVideoView(
                    controller: VideoViewController.remote(
                      rtcEngine: service.engine!,
                      canvas: VideoCanvas(uid: remoteUid),
                      connection: RtcConnection(channelId: widget.chatId),
                    ),
                  ),
                ),
              if (!isVideo || remoteUid == null)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      CircleAvatar(
                        radius: 48,
                        backgroundColor: const Color(0xFF618764),
                        child: Text(
                          widget.otherName.isNotEmpty
                              ? widget.otherName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.otherName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isVideo ? 'Video call  $statusText' : statusText,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              if (isVideo && service.engine != null)
                Positioned(
                  top: 16,
                  right: 16,
                  width: 110,
                  height: 150,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AgoraVideoView(
                      controller: VideoViewController(
                        rtcEngine: service.engine!,
                        canvas: const VideoCanvas(uid: 0),
                      ),
                    ),
                  ),
                ),
              if (isVideo && remoteUid != null)
                Positioned(
                  top: 16,
                  left: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black45,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      _timeText,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 32,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    _controlButton(
                      icon: service.muted ? Icons.mic_off : Icons.mic,
                      onPressed: () => service.toggleMute(),
                    ),
                    const SizedBox(width: 20),
                    _controlButton(
                      icon: service.speakerOn
                          ? Icons.volume_up
                          : Icons.volume_off,
                      onPressed: () => service.toggleSpeaker(),
                    ),
                    if (isVideo) ...<Widget>[
                      const SizedBox(width: 20),
                      _controlButton(
                        icon: Icons.cameraswitch,
                        onPressed: () => service.switchCamera(),
                      ),
                    ],
                    const SizedBox(width: 20),
                    _controlButton(
                      icon: Icons.call_end,
                      background: Colors.red,
                      onPressed: _endCall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}