import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../core/app_colors.dart';
import '../../models/notice_model.dart';
import '../../models/user_model.dart';
import '../../services/firebase_service.dart';

class NoticeboardScreen extends StatelessWidget {
  const NoticeboardScreen({super.key, required this.user});
  final AppUser user;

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
        title: Text('Noticeboard',
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            )),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      // ── RBAC: FAB only for CR ──────────────────────────────────────────────
      floatingActionButton: user.isCR
          ? FloatingActionButton.extended(
              onPressed: () => _showAddNoticeSheet(context),
              backgroundColor: AppColors.primary,
              elevation: 6,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: Text('Post Notice',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  )),
            )
          : null, // ← completely hidden for students
      body: StreamBuilder<List<Notice>>(
        stream: FirebaseService.instance.noticesStream(),
        builder: (context, snap) {
          // Loading
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                  strokeWidth: 2.5, color: AppColors.primary),
            );
          }
          // Error
          if (snap.hasError) {
            return _ErrorState(message: snap.error.toString());
          }
          // Empty
          if (!snap.hasData || snap.data!.isEmpty) {
            return _EmptyNotices(isCR: user.isCR);
          }
          // List
          final notices = snap.data!;
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: notices.length,
            itemBuilder: (context, i) => _NoticeCard(
              notice: notices[i],
              isCR: user.isCR,
              currentUid: user.uid,
              onDelete: () => _confirmDelete(context, notices[i].id),
            ),
          );
        },
      ),
    );
  }

  // ── Add Notice bottom sheet ───────────────────────────────────────────────
  void _showAddNoticeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddNoticeSheet(author: user),
    );
  }

  // ── Delete confirmation ───────────────────────────────────────────────────
  Future<void> _confirmDelete(BuildContext context, String noticeId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Notice',
            style: GoogleFonts.outfit(
                color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        content: Text('This notice will be permanently removed.',
            style:
                GoogleFonts.outfit(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel',
                style:
                    GoogleFonts.outfit(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete',
                style: GoogleFonts.outfit(
                    color: AppColors.error, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await FirebaseService.instance.deleteNotice(noticeId);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Notice Card
// ─────────────────────────────────────────────────────────────────────────────
class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.notice,
    required this.isCR,
    required this.currentUid,
    required this.onDelete,
  });

  final Notice    notice;
  final bool      isCR;
  final String    currentUid;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isOwner = isCR && notice.authorId == currentUid;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top accent bar + title ────────────────────────────────────
            Container(
              decoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(16)),
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.campaign_rounded,
                      color: Colors.white70, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(notice.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        )),
                  ),
                  if (isOwner)
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: Colors.white60, size: 20),
                      onPressed: onDelete,
                    ),
                ],
              ),
            ),
            // ── Content ───────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Text(notice.content,
                  style: GoogleFonts.outfit(
                      fontSize: 14, color: AppColors.textSecondary,
                      height: 1.55)),
            ),
            // ── Footer: author + date ────────────────────────────────────
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFF151823),
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_outline_rounded,
                      size: 14, color: AppColors.textHint),
                  const SizedBox(width: 5),
                  Text(notice.authorName,
                      style: GoogleFonts.outfit(
                          fontSize: 12, color: AppColors.textHint)),
                  const Spacer(),
                  const Icon(Icons.access_time_rounded,
                      size: 13, color: AppColors.textHint),
                  const SizedBox(width: 5),
                  Text(
                    DateFormat('d MMM yyyy · hh:mm a')
                        .format(notice.timestamp),
                    style: GoogleFonts.outfit(
                        fontSize: 11, color: AppColors.textHint),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Add Notice bottom sheet (CR only)
// ─────────────────────────────────────────────────────────────────────────────
class _AddNoticeSheet extends StatefulWidget {
  const _AddNoticeSheet({required this.author});
  final AppUser author;

  @override
  State<_AddNoticeSheet> createState() => _AddNoticeSheetState();
}

class _AddNoticeSheetState extends State<_AddNoticeSheet> {
  final _formKey    = GlobalKey<FormState>();
  final _titleCtrl  = TextEditingController();
  final _contentCtrl = TextEditingController();
  bool  _isLoading  = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await FirebaseService.instance.postNotice(
        title:   _titleCtrl.text.trim(),
        content: _contentCtrl.text.trim(),
        author:  widget.author,
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to post notice. Try again.',
              style: GoogleFonts.outfit(color: Colors.white)),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      margin: const EdgeInsets.all(12),
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomPad),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text('Post a Notice',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              )),
          const SizedBox(height: 4),
          Text('This will be visible to all students immediately.',
              style: GoogleFonts.outfit(
                  fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 20),
          Form(
            key: _formKey,
            child: Column(
              children: [
                // Title
                TextFormField(
                  controller: _titleCtrl,
                  style: GoogleFonts.outfit(
                      color: AppColors.textPrimary, fontSize: 15),
                  decoration: _inputDecoration('Notice Title',
                      Icons.title_rounded),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Title is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                // Content
                TextFormField(
                  controller: _contentCtrl,
                  maxLines: 4,
                  style: GoogleFonts.outfit(
                      color: AppColors.textPrimary, fontSize: 14),
                  decoration: _inputDecoration('Notice Content (details…)',
                      Icons.description_outlined),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Content is required';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Post button
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: _isLoading ? null : AppColors.primaryGradient,
              color: _isLoading ? AppColors.surfaceLight : null,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _isLoading ? null : _post,
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 52,
                  child: Center(
                    child: _isLoading
                        ? const SizedBox(
                            width: 22, height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.send_rounded,
                                  color: Colors.white, size: 18),
                              const SizedBox(width: 8),
                              Text('Post Notice',
                                  style: GoogleFonts.outfit(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  )),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle:
          GoogleFonts.outfit(color: AppColors.textSecondary, fontSize: 14),
      prefixIcon:
          Icon(icon, color: AppColors.textSecondary, size: 20),
      filled:    true,
      fillColor: AppColors.background,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: AppColors.primary, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5)),
      errorStyle:
          GoogleFonts.outfit(color: AppColors.error, fontSize: 12),
    );
  }
}

// ─── Empty / Error states ──────────────────────────────────────────────────────
class _EmptyNotices extends StatelessWidget {
  const _EmptyNotices({required this.isCR});
  final bool isCR;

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
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(Icons.notifications_none_rounded,
                size: 40, color: AppColors.textHint),
          ),
          const SizedBox(height: 16),
          Text('No Notices Yet',
              style: GoogleFonts.outfit(
                fontSize: 17, fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              )),
          const SizedBox(height: 6),
          Text(
            isCR
                ? 'Tap the button below to post your first notice'
                : 'Your CR hasn\'t posted any notices yet',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
                fontSize: 13, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text('Failed to load notices',
                style: GoogleFonts.outfit(
                    fontSize: 16, color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                    fontSize: 12, color: AppColors.textHint)),
          ],
        ),
      ),
    );
  }
}
