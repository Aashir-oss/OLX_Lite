import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../models/ad_model.dart';
import '../models/chat_model.dart';
import '../services/ad_service.dart';
import '../services/call_service.dart';
import '../services/chat_service.dart';
import '../theme/app_theme.dart';
import 'ad_detail_screen.dart';
import 'call_screen.dart';

class ChatDetailScreen extends StatefulWidget {
  final String chatId;
  final String adId;
  final String adTitle;
  final String otherName;
  final String otherId;
  final String sellerId;

  const ChatDetailScreen({
    super.key,
    required this.chatId,
    required this.adId,
    required this.adTitle,
    required this.otherName,
    required this.otherId,
    required this.sellerId,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final Future<AdModel?> _adFuture;
  String? _lastMarkedMessageId;
  bool _sending = false;
  String _otherName = '';

  @override
  void initState() {
    super.initState();
    _otherName = widget.otherName;
    _adFuture = Provider.of<AdService>(context, listen: false)
        .getAdById(widget.adId);
    _loadOtherName();
  }

  Future<void> _loadOtherName() async {
    final String meId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (widget.otherId.isEmpty || widget.otherId == meId) {
      return;
    }
    final String realName =
        await Provider.of<ChatService>(context, listen: false)
            .getUserName(widget.otherId);
    if (realName.isEmpty || !mounted) {
      return;
    }
    if (realName != _otherName) {
      setState(() {
        _otherName = realName;
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _startCall(String type) async {
    final User? me = FirebaseAuth.instance.currentUser;
    if (me == null) {
      return;
    }
    final CallService callService =
        Provider.of<CallService>(context, listen: false);
    final CallJoinResult result = await callService.startCall(
      chatId: widget.chatId,
      callerId: me.uid,
      callerName: me.displayName ?? 'OLX Lite User',
      calleeId: widget.otherId,
      calleeName: _otherName,
      type: type,
    );
    if (!mounted) {
      return;
    }
    if (result == CallJoinResult.ok) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext context) => CallScreen(
            chatId: widget.chatId,
            otherName: _otherName,
            type: type,
            isCaller: true,
          ),
        ),
      );
      return;
    }
    if (result == CallJoinResult.permissionPermanentlyDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Microphone permission is blocked. Allow it in Settings to call.',
          ),
          action: SnackBarAction(
            label: 'Settings',
            onPressed: () => openAppSettings(),
          ),
        ),
      );
      return;
    }
    if (result == CallJoinResult.permissionDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Call needs microphone permission. Allow it and try again.',
          ),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not start the call. Check your connection.'),
      ),
    );
  }

  Future<void> _sendText(String text) async {
    final User? me = FirebaseAuth.instance.currentUser;
    final String trimmed = text.trim();
    if (me == null || trimmed.isEmpty || _sending) {
      return;
    }
    setState(() {
      _sending = true;
    });
    try {
      await Provider.of<ChatService>(context, listen: false).sendMessage(
        chatId: widget.chatId,
        senderId: me.uid,
        senderName: me.displayName ?? 'OLX Lite User',
        text: trimmed,
      );
      _scrollToBottom();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not send. Try again.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  Future<void> _send() async {
    final String text = _messageController.text;
    _messageController.clear();
    await _sendText(text);
  }

  String _time(DateTime date) {
    final String hour = date.hour.toString().padLeft(2, '0');
    final String minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _dateLabel(DateTime date) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime yesterday = today.subtract(const Duration(days: 1));
    final DateTime day = DateTime(date.year, date.month, date.day);
    if (_isSameDay(day, today)) {
      return 'Today';
    }
    if (_isSameDay(day, yesterday)) {
      return 'Yesterday';
    }
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Widget _datePill(DateTime date) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFE8E8E8),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          _dateLabel(date),
          style: const TextStyle(
            color: AppTheme.textGrey,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _adPreviewCard(AdModel ad) {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (BuildContext context) => AdDetailScreen(ad: ad),
          ),
        );
      },
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          border: Border.all(color: AppTheme.borderGrey),
        ),
        child: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ad.images.isNotEmpty
                  ? Image.network(
                      ad.images.first,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (
                        BuildContext context,
                        Object error,
                        StackTrace? stackTrace,
                      ) {
                        return Container(
                          width: 64,
                          height: 64,
                          color: AppTheme.background,
                          child: const Icon(
                            Icons.image,
                            color: AppTheme.hintGrey,
                          ),
                        );
                      },
                    )
                  : Container(
                      width: 64,
                      height: 64,
                      color: AppTheme.background,
                      child: const Icon(
                        Icons.image,
                        color: AppTheme.hintGrey,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    ad.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.ink,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Rs ${ad.price.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: AppTheme.hintGrey,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final User? me = FirebaseAuth.instance.currentUser;
    if (me == null) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(title: Text(_otherName)),
        body: const Center(child: Text('Please login first.')),
      );
    }
    final bool isBuyer = me.uid != widget.sellerId;
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(_otherName),
            Text(
              widget.adTitle,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textGrey,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            onPressed: () => _startCall('voice'),
            icon: const Icon(Icons.call),
            tooltip: 'Voice call',
          ),
          IconButton(
            onPressed: () => _startCall('video'),
            icon: const Icon(Icons.videocam),
            tooltip: 'Video call',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: <Widget>[
            FutureBuilder<AdModel?>(
              future: _adFuture,
              builder: (
                BuildContext context,
                AsyncSnapshot<AdModel?> snapshot,
              ) {
                final AdModel? ad = snapshot.data;
                if (ad == null) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _adPreviewCard(ad),
                );
              },
            ),
            Expanded(
              child: Consumer<ChatService>(
                builder: (
                  BuildContext context,
                  ChatService chatService,
                  Widget? child,
                ) {
                  return StreamBuilder<List<ChatMessageModel>>(
                    stream: chatService.getMessagesStream(widget.chatId),
                    builder: (
                      BuildContext context,
                      AsyncSnapshot<List<ChatMessageModel>> snapshot,
                    ) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text('Something went wrong. Try again.'),
                        );
                      }
                      final List<ChatMessageModel> messages =
                          snapshot.data ?? <ChatMessageModel>[];
                      if (messages.isNotEmpty) {
                        final ChatMessageModel last = messages.last;
                        if (last.senderId != me.uid &&
                            last.id != _lastMarkedMessageId) {
                          _lastMarkedMessageId = last.id;
                          Provider.of<ChatService>(context, listen: false)
                              .markChatRead(
                            chatId: widget.chatId,
                            userId: me.uid,
                          );
                        }
                      }
                      if (messages.isEmpty) {
                        return const Center(
                          child: Text(
                            'Say hello. Ask about price, location or condition.',
                            style: TextStyle(color: AppTheme.textGrey),
                            textAlign: TextAlign.center,
                          ),
                        );
                      }
                      _scrollToBottom();
                      final List<Object> items = <Object>[];
                      DateTime? lastDay;
                      for (final ChatMessageModel message in messages) {
                        final DateTime day = DateTime(
                          message.createdAt.year,
                          message.createdAt.month,
                          message.createdAt.day,
                        );
                        if (lastDay == null || !_isSameDay(day, lastDay)) {
                          items.add(day);
                          lastDay = day;
                        }
                        items.add(message);
                      }
                      return ListView.builder(
                        controller: _scrollController,
                        itemCount: items.length,
                        itemBuilder: (BuildContext context, int index) {
                          final Object item = items[index];
                          if (item is DateTime) {
                            return _datePill(item);
                          }
                          final ChatMessageModel message =
                              item as ChatMessageModel;
                          if (message.isCallLog) {
                            final bool isMissed = message.text
                                .toLowerCase()
                                .contains('missed');
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8E8E8),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Icon(
                                        isMissed
                                            ? Icons.call_missed
                                            : Icons.call,
                                        size: 14,
                                        color: isMissed
                                            ? Colors.red
                                            : AppTheme.textGrey,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          '${message.text}  ${_time(message.createdAt)}',
                                          style: const TextStyle(
                                            color: AppTheme.textGrey,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }
                          final bool isMine =
                              message.senderId == me.uid;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Align(
                              alignment: isMine
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.of(context).size.width * 0.75,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isMine
                                      ? AppTheme.primary
                                      : Colors.white,
                                  border: isMine
                                      ? null
                                      : Border.all(
                                          color: AppTheme.borderGrey,
                                        ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      message.text,
                                      style: TextStyle(
                                        color: isMine
                                            ? Colors.white
                                            : AppTheme.ink,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _time(message.createdAt),
                                      style: TextStyle(
                                        color: isMine
                                            ? Colors.white70
                                            : AppTheme.hintGrey,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            if (isBuyer)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      for (final String question in <String>[
                        'Is it available?',
                        'Hello?',
                        'How are you?',
                        "What's your location?",
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            label: Text(question),
                            onPressed: _sending
                                ? null
                                : () => _sendText(question),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'Write a message...',
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: AppTheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send, color: Colors.white),
                    tooltip: 'Send',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}