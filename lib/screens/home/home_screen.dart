import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../core/app_colors.dart';
import '../../models/notice_model.dart';
import '../../models/user_model.dart';
import '../../services/firebase_service.dart';
import '../chat/chat_screen.dart';
import '../noticeboard/noticeboard_screen.dart';
import '../profile/profile_screen.dart';
import '../timetable/timetable_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.user});
  final AppUser user;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // ── Logout ────────────────────────────────────────────────────────────────
  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Sign Out',
            style: GoogleFonts.outfit(
                color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to sign out?',
            style: GoogleFonts.outfit(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel',
                style: GoogleFonts.outfit(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Sign Out',
                style: GoogleFonts.outfit(
                    color: AppColors.error, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (confirmed == true) await FirebaseService.instance.signOut();
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: 24),
                _buildAttendanceCard(),
                const SizedBox(height: 28),
                _buildSectionTitle('Quick Access'),
                const SizedBox(height: 14),
                _buildNavGrid(),
                const SizedBox(height: 28),
                _buildSectionTitle('Recent Notices'),
                const SizedBox(height: 14),
                _buildRecentNotices(),
                const SizedBox(height: 20),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // ── Sliver AppBar with gradient header ────────────────────────────────────
  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 180,
      pinned: true,
      backgroundColor: const Color(0xFF131629),
      elevation: 0,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1E2040), Color(0xFF131629)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 60, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$_greeting 👋',
                            style: GoogleFonts.outfit(
                                fontSize: 14, color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        Text(widget.user.name,
                            style: GoogleFonts.outfit(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            )),
                        const SizedBox(height: 8),
                        _RoleBadge(isCR: widget.user.isCR),
                      ],
                    ),
                  ),
                  // Logout button
                  GestureDetector(
                    onTap: _logout,
                    child: Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.surface.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(Icons.logout_rounded,
                          color: AppColors.textSecondary, size: 20),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Attendance card with arc painter ─────────────────────────────────────
  Widget _buildAttendanceCard() {
    final pct = widget.user.attendancePercentage;
    final status = pct >= 75 ? 'On Track ✓' : 'Needs Improvement ⚠';
    final statusColor = pct >= 75 ? AppColors.success : AppColors.warning;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E2040), Color(0xFF191C34)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.12),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Arc chart
          SizedBox(
            width: 100,
            height: 100,
            child: CustomPaint(
              painter: _AttendanceArcPainter(percentage: pct),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${pct.toInt()}%',
                        style: GoogleFonts.outfit(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        )),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Attendance Summary',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    )),
                const SizedBox(height: 6),
                Text('Current semester attendance',
                    style: GoogleFonts.outfit(
                        fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor.withOpacity(0.35)),
                  ),
                  child: Text(status,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      )),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Quick navigation 2x2 grid ─────────────────────────────────────────────
  Widget _buildNavGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 14,
      mainAxisSpacing: 14,
      childAspectRatio: 1.25,
      children: [
        _NavCard(
          title: 'Noticeboard',
          subtitle: 'Class announcements',
          icon: Icons.campaign_rounded,
          gradient: AppColors.navNoticeboard,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => NoticeboardScreen(user: widget.user),
            ),
          ),
        ),
        _NavCard(
          title: 'Timetable',
          subtitle: 'Weekly schedule',
          icon: Icons.calendar_today_rounded,
          gradient: AppColors.navTimetable,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TimetableScreen(user: widget.user),
            ),
          ),
        ),
        _NavCard(
          title: 'Class Chat',
          subtitle: 'Group messaging',
          icon: Icons.chat_bubble_outline_rounded,
          gradient: AppColors.navChat,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatScreen(user: widget.user),
            ),
          ),
        ),
        _NavCard(
          title: 'Profile',
          subtitle: 'Your account info',
          icon: Icons.person_outline_rounded,
          gradient: AppColors.navProfile,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProfileScreen(user: widget.user),
            ),
          ),
        ),
      ],
    );
  }

  // _showComingSoon removed — all screens now implemented in Step 4.

  // ── Recent notices (last 3 from stream) ──────────────────────────────────
  Widget _buildRecentNotices() {
    return StreamBuilder<List<Notice>>(
      stream: FirebaseService.instance.noticesStream(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary));
        }
        if (!snap.hasData || snap.data!.isEmpty) {
          return _EmptyState(
            icon: Icons.notifications_none_rounded,
            message: 'No notices yet',
            sub: widget.user.isCR
                ? 'Tap the Noticeboard to post one'
                : 'Check back soon',
          );
        }
        final notices = snap.data!.take(3).toList();
        return Column(
          children: notices
              .map((n) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _RecentNoticeCard(notice: n),
                  ))
              .toList(),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title,
        style: GoogleFonts.outfit(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.isCR});
  final bool isCR;

  @override
  Widget build(BuildContext context) {
    final color = isCR ? AppColors.crBadge : AppColors.success;
    final label = isCR ? '★ Class CR' : 'Student';
    final icon  = isCR ? Icons.star_rounded : Icons.school_rounded;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 5),
          Text(label,
              style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color)),
        ],
      ),
    );
  }
}

class _NavCard extends StatelessWidget {
  const _NavCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  final String    title;
  final String    subtitle;
  final IconData  icon;
  final List<Color> gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [gradient[0].withOpacity(0.18), gradient[1].withOpacity(0.10)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: gradient[0].withOpacity(0.35)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: gradient,
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.outfit(
                      fontSize: 14, fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    )),
                Text(subtitle,
                    style: GoogleFonts.outfit(
                        fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentNoticeCard extends StatelessWidget {
  const _RecentNoticeCard({required this.notice});
  final Notice notice;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 3, height: 48,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(4),
              )),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(notice.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                        fontSize: 14, fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 3),
                Text(notice.content,
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                        fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(DateFormat('MMM d').format(notice.timestamp),
              style: GoogleFonts.outfit(
                  fontSize: 11, color: AppColors.textHint)),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message, required this.sub});
  final IconData icon;
  final String   message;
  final String   sub;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: AppColors.textHint),
          const SizedBox(height: 10),
          Text(message,
              style: GoogleFonts.outfit(
                  fontSize: 15, fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text(sub,
              style: GoogleFonts.outfit(
                  fontSize: 12, color: AppColors.textHint)),
        ],
      ),
    );
  }
}

// ─── Circular arc painter for attendance ─────────────────────────────────────
class _AttendanceArcPainter extends CustomPainter {
  const _AttendanceArcPainter({required this.percentage});
  final double percentage;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = (size.width / 2) - 8;
    const strokeWidth = 9.0;

    // Background track
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: radius),
      -math.pi / 2,
      2 * math.pi,
      false,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    // Progress arc
    final sweep = 2 * math.pi * (percentage / 100).clamp(0.0, 1.0);
    final shader = const LinearGradient(
      colors: [AppColors.primary, AppColors.accent],
    ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: radius));

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: radius),
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_AttendanceArcPainter old) =>
      old.percentage != percentage;
}
