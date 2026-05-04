import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../core/app_colors.dart';
import '../../models/chat_message_model.dart';
import '../../models/user_model.dart';
import '../../services/firebase_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.user});
  final AppUser user;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _msgCtrl      = TextEditingController();
  final _scrollCtrl   = ScrollController();
  bool  _isSending    = false;
  // Track whether the user has something typed to control send-button state
  bool  _hasText      = false;

  @override
  void initState() {
    super.initState();
    _msgCtrl.addListener(() {
      final has = _msgCtrl.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // ── Scroll to bottom after frame ──────────────────────────────────────────
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ── Send message ──────────────────────────────────────────────────────────
  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _isSending) return;
    _msgCtrl.clear();
    setState(() => _isSending = true);
    try {
      await FirebaseService.instance.sendMessage(
        text:   text,
        sender: widget.user,
      );
      _scrollToBottom();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to send. Try again.',
              style: GoogleFonts.outfit(color: Colors.white)),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Class Chat',
                style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary)),
            Text('Group · All members',
                style: GoogleFonts.outfit(
                    fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.groups_rounded,
                color: Colors.white, size: 18),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Message list ──────────────────────────────────────────────
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: FirebaseService.instance.chatStream(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: AppColors.primary));
                }
                if (snap.hasError) {
                  return Center(
                    child: Text('Failed to load chat.',
                        style: GoogleFonts.outfit(
                            color: AppColors.textSecondary)),
                  );
                }

                final messages = snap.data ?? [];

                if (messages.isEmpty) {
                  return _EmptyChatState(
                      userName: widget.user.name);
                }

                // Auto-scroll when new messages arrive
                _scrollToBottom();

                return ListView.builder(
                  controller: _scrollCtrl,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  itemCount: messages.length,
                  itemBuilder: (_, i) {
                    final msg     = messages[i];
                    final isMe    = msg.senderId == widget.user.uid;
                    final showDate = i == 0 ||
                        !_isSameDay(
                            messages[i - 1].timestamp, msg.timestamp);
                    return Column(
                      children: [
                        if (showDate) _DateDivider(date: msg.timestamp),
                        _ChatBubble(
                          message: msg,
                          isMe:    isMe,
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          // ── Input bar ─────────────────────────────────────────────────
          _MessageInputBar(
            controller: _msgCtrl,
            hasText:    _hasText,
            isSending:  _isSending,
            onSend:     _send,
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// ─── Chat Bubble ──────────────────────────────────────────────────────────────
class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message, required this.isMe});

  final ChatMessage message;
  final bool        isMe;

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(18);
    const tightRadius = Radius.circular(4);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Avatar (other users only)
          if (!isMe) ...[
            _Avatar(name: message.senderName, size: 30),
            const SizedBox(width: 8),
          ],
          // Bubble
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                // Sender name (others only)
                if (!isMe)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 3),
                    child: Text(
                      message.senderName,
                      style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryLight),
                    ),
                  ),
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.72,
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: isMe ? AppColors.primaryGradient : null,
                    color:    isMe ? null : AppColors.surface,
                    borderRadius: BorderRadius.only(
                      topLeft:     radius,
                      topRight:    radius,
                      bottomLeft:  isMe ? radius : tightRadius,
                      bottomRight: isMe ? tightRadius : radius,
                    ),
                    border: isMe
                        ? null
                        : Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    message.text,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: isMe
                          ? Colors.white
                          : AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                ),
                // Timestamp
                Padding(
                  padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
                  child: Text(
                    DateFormat('hh:mm a').format(message.timestamp),
                    style: GoogleFonts.outfit(
                        fontSize: 10, color: AppColors.textHint),
                  ),
                ),
              ],
            ),
          ),
          // Spacer for own messages
          if (isMe) const SizedBox(width: 4),
        ],
      ),
    );
  }
}

// ─── Date Divider ─────────────────────────────────────────────────────────────
class _DateDivider extends StatelessWidget {
  const _DateDivider({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final label = _formatDate(date);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const Expanded(child: Divider(color: AppColors.border)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(label,
                style: GoogleFonts.outfit(
                    fontSize: 11, color: AppColors.textHint)),
          ),
          const Expanded(child: Divider(color: AppColors.border)),
        ],
      ),
    );
  }

  String _formatDate(DateTime d) {
    final now   = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day   = DateTime(d.year, d.month, d.day);
    if (day == today) return 'Today';
    if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return DateFormat('d MMM yyyy').format(d);
  }
}

// ─── Message Input Bar ────────────────────────────────────────────────────────
class _MessageInputBar extends StatelessWidget {
  const _MessageInputBar({
    required this.controller,
    required this.hasText,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool                  hasText;
  final bool                  isSending;
  final VoidCallback          onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          12, 10, 12, 10 + MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Text field
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                ),
                child: TextField(
                  controller:  controller,
                  maxLines:    null,
                  textCapitalization: TextCapitalization.sentences,
                  style: GoogleFonts.outfit(
                      color: AppColors.textPrimary, fontSize: 15),
                  decoration: InputDecoration(
                    hintText:  'Type a message…',
                    hintStyle: GoogleFonts.outfit(
                        color: AppColors.textHint, fontSize: 15),
                    border:          InputBorder.none,
                    contentPadding:  const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                  onSubmitted: (_) => onSend(),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Send button
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width:  48,
              height: 48,
              decoration: BoxDecoration(
                gradient: hasText ? AppColors.primaryGradient : null,
                color:    hasText ? null : AppColors.surfaceLight,
                shape:    BoxShape.circle,
                boxShadow: hasText
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        )
                      ]
                    : [],
              ),
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap:       hasText ? onSend : null,
                  customBorder: const CircleBorder(),
                  child: isSending
                      ? const Padding(
                          padding: EdgeInsets.all(13),
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: Colors.white),
                        )
                      : Icon(
                          Icons.send_rounded,
                          size:  20,
                          color: hasText
                              ? Colors.white
                              : AppColors.textHint,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Avatar (initials) ────────────────────────────────────────────────────────
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, this.size = 36});
  final String name;
  final double size;

  String get _initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width:  size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        shape:    BoxShape.circle,
      ),
      child: Center(
        child: Text(_initials,
            style: GoogleFonts.outfit(
              fontSize: size * 0.38,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            )),
      ),
    );
  }
}

// ─── Empty chat state ─────────────────────────────────────────────────────────
class _EmptyChatState extends StatelessWidget {
  const _EmptyChatState({required this.userName});
  final String userName;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(Icons.chat_bubble_outline_rounded,
                size: 36, color: AppColors.textHint),
          ),
          const SizedBox(height: 16),
          Text('No messages yet',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              )),
          const SizedBox(height: 6),
          Text('Say hi to start the conversation, $userName!',
              style: GoogleFonts.outfit(
                  fontSize: 13, color: AppColors.textHint)),
        ],
      ),
    );
  }
}
