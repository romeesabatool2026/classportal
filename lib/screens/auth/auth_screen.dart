import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/app_colors.dart';
import '../../services/firebase_service.dart';

/// Single auth screen — replaces the old Login + Signup screens.
/// Lets the user choose a role, then triggers Google Sign-In.
/// The role is only used when creating a brand-new Firestore profile;
/// returning users are signed in regardless of what role is selected here.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  String  _selectedRole = 'student';
  bool    _isLoading    = false;
  String? _errorMessage;

  late final AnimationController _animCtrl;
  late final Animation<double>   _fadeAnim;
  late final Animation<Offset>   _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..forward();
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.10), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  // ── Google Sign-In ─────────────────────────────────────────────────────────
  Future<void> _handleGoogleSignIn() async {
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      await FirebaseService.instance.signInWithGoogle(_selectedRole);
      // AuthGate stream drives navigation — nothing else needed here
    } on Exception catch (e) {
      final msg = e.toString();
      if (mounted) {
        setState(() => _errorMessage = msg.contains('cancelled')
            ? 'Sign-in cancelled. Please try again.'
            : 'Sign-in failed. Check your internet connection.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 64),
                  _buildLogo(),
                  const SizedBox(height: 48),
                  _buildWelcomeText(),
                  const SizedBox(height: 36),
                  _buildRoleSelector(),
                  const SizedBox(height: 36),
                  if (_errorMessage != null) ...[
                    _buildErrorBanner(_errorMessage!),
                    const SizedBox(height: 20),
                  ],
                  _buildGoogleButton(),
                  const SizedBox(height: 24),
                  _buildReturnNote(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Sections ───────────────────────────────────────────────────────────────

  Widget _buildLogo() {
    return Column(
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.45),
                blurRadius: 28,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Icon(Icons.school_rounded,
              color: Colors.white, size: 44),
        ),
        const SizedBox(height: 16),
        Text('Class Portal',
            style: GoogleFonts.outfit(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            )),
        const SizedBox(height: 4),
        Text('Your academic hub',
            style: GoogleFonts.outfit(
                fontSize: 13, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildWelcomeText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Welcome! 👋',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            )),
        const SizedBox(height: 6),
        Text(
          'Select your role below, then sign in with Google.\nReturning users will be recognised automatically.',
          style: GoogleFonts.outfit(
              fontSize: 14, color: AppColors.textSecondary, height: 1.55),
        ),
      ],
    );
  }

  Widget _buildRoleSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('I am a…',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            )),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _RoleCard(
                label:      'Student',
                icon:       Icons.menu_book_rounded,
                subtitle:   'View notices, chat\n& timetable',
                isSelected: _selectedRole == 'student',
                color:      AppColors.primary,
                onTap:      () => setState(() => _selectedRole = 'student'),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _RoleCard(
                label:      'Class CR',
                icon:       Icons.campaign_rounded,
                subtitle:   'Post notices &\nmanage class',
                isSelected: _selectedRole == 'cr',
                color:      AppColors.crBadge,
                onTap:      () => setState(() => _selectedRole = 'cr'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color:  AppColors.error.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.error, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: GoogleFonts.outfit(
                    fontSize: 13, color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  Widget _buildGoogleButton() {
    return GestureDetector(
      onTap: _isLoading ? null : _handleGoogleSignIn,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 56,
        decoration: BoxDecoration(
          color: _isLoading ? AppColors.surfaceLight : Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: _isLoading
              ? []
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isLoading) ...[
              const SizedBox(
                width: 22, height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.primary)),
              ),
              const SizedBox(width: 14),
              Text('Signing in…',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  )),
            ] else ...[
              // Google "G" logo built from coloured text — no assets needed
              const _GoogleGIcon(),
              const SizedBox(width: 12),
              Text('Continue with Google',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1F1F1F),
                  )),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReturnNote() {
    return Center(
      child: Text(
        'Only your first sign-in uses the selected role.\nReturning users keep their existing role.',
        textAlign: TextAlign.center,
        style: GoogleFonts.outfit(
            fontSize: 12, color: AppColors.textHint, height: 1.6),
      ),
    );
  }
}

// ─── Role Card ────────────────────────────────────────────────────────────────
class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.label,
    required this.icon,
    required this.subtitle,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  final String     label;
  final IconData   icon;
  final String     subtitle;
  final bool       isSelected;
  final Color      color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.12) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : AppColors.border,
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: color.withOpacity(0.18), blurRadius: 12)]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon,
                    color: isSelected ? color : AppColors.textSecondary,
                    size: 24),
                const Spacer(),
                AnimatedOpacity(
                  opacity: isSelected ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.check_circle_rounded,
                      color: color, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(label,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? color : AppColors.textPrimary,
                )),
            const SizedBox(height: 4),
            Text(subtitle,
                style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.5)),
          ],
        ),
      ),
    );
  }
}

// ─── Google "G" icon (no asset file needed) ───────────────────────────────────
class _GoogleGIcon extends StatelessWidget {
  const _GoogleGIcon();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r  = size.width / 2;

    // Blue arc (top-right)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      -1.1, 1.55, false,
      Paint()..color = const Color(0xFF4285F4)..style = PaintingStyle.stroke
             ..strokeWidth = size.width * 0.18..strokeCap = StrokeCap.butt,
    );
    // Red arc (top-left + bottom-left)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      -1.1 + 1.55, 1.62, false,
      Paint()..color = const Color(0xFFEA4335)..style = PaintingStyle.stroke
             ..strokeWidth = size.width * 0.18..strokeCap = StrokeCap.butt,
    );
    // Yellow arc (bottom-right)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      -1.1 + 1.55 + 1.62, 0.85, false,
      Paint()..color = const Color(0xFFFBBC05)..style = PaintingStyle.stroke
             ..strokeWidth = size.width * 0.18..strokeCap = StrokeCap.butt,
    );
    // Green arc (right)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      -1.1 + 1.55 + 1.62 + 0.85, 0.40, false,
      Paint()..color = const Color(0xFF34A853)..style = PaintingStyle.stroke
             ..strokeWidth = size.width * 0.18..strokeCap = StrokeCap.butt,
    );
    // Horizontal bar of the "G"
    canvas.drawRect(
      Rect.fromLTWH(cx, cy - size.height * 0.09,
          r - size.width * 0.10, size.height * 0.18),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(_GoogleGPainter _) => false;
}
