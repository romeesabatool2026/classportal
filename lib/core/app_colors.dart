import 'package:flutter/material.dart';

abstract final class AppColors {
  // ── Backgrounds ────────────────────────────────────────────────────────────
  static const background   = Color(0xFF0F1117);
  static const surface      = Color(0xFF1A1D27);
  static const surfaceLight = Color(0xFF22253A);

  // ── Brand ──────────────────────────────────────────────────────────────────
  static const primary      = Color(0xFF5B6AF7);
  static const primaryLight = Color(0xFF7C8BFF);
  static const accent       = Color(0xFF9B59F5);

  // ── Text ───────────────────────────────────────────────────────────────────
  static const textPrimary   = Colors.white;
  static const textSecondary = Color(0xFF8B8FA8);
  static const textHint      = Color(0xFF5A5D72);

  // ── Borders ────────────────────────────────────────────────────────────────
  static const border      = Color(0xFF2A2D3E);
  static const borderLight = Color(0xFF353849);

  // ── Status ─────────────────────────────────────────────────────────────────
  static const success = Color(0xFF4EC9A0);
  static const warning = Color(0xFFF5A623);
  static const error   = Color(0xFFE74C5E);
  static const crBadge = Color(0xFFF5A623); // amber for CR role badge

  // ── Gradients ──────────────────────────────────────────────────────────────
  static const primaryGradient = LinearGradient(
    colors: [primary, accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const headerGradient = LinearGradient(
    colors: [Color(0xFF1E2040), Color(0xFF0F1117)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // ── Quick-nav card palettes ─────────────────────────────────────────────────
  static const navNoticeboard = [Color(0xFF5B6AF7), Color(0xFF7C8BFF)];
  static const navTimetable   = [Color(0xFF9B59F5), Color(0xFFBB6BF7)];
  static const navChat        = [Color(0xFF1DB9AA), Color(0xFF4EC9A0)];
  static const navProfile     = [Color(0xFFF5A623), Color(0xFFF7C257)];
}
