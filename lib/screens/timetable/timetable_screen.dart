import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/app_colors.dart';
import '../../models/timetable_model.dart';
import '../../models/user_model.dart';
import '../../services/firebase_service.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key, required this.user});
  final AppUser user;

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  static const _days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday',
  ];

  late String _selectedDay;

  @override
  void initState() {
    super.initState();
    // Default to today's weekday (fallback to Monday on weekends)
    final weekday = DateTime.now().weekday; // 1=Mon … 7=Sun
    _selectedDay = (weekday >= 1 && weekday <= 5) ? _days[weekday - 1] : _days[0];
  }

  // ── Add-entry sheet (CR only) ─────────────────────────────────────────────
  void _showAddEntrySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddEntrySheet(defaultDay: _selectedDay),
    );
  }

  // ── Delete confirmation ───────────────────────────────────────────────────
  Future<void> _confirmDelete(String entryId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Remove Class',
            style: GoogleFonts.outfit(
                color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        content: Text('Remove this class from the timetable?',
            style: GoogleFonts.outfit(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel',
                style: GoogleFonts.outfit(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Remove',
                style: GoogleFonts.outfit(
                    color: AppColors.error, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await FirebaseService.instance.deleteTimetableEntry(entryId);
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
        title: Text('Timetable',
            style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      floatingActionButton: widget.user.isCR
          ? FloatingActionButton.extended(
              onPressed: _showAddEntrySheet,
              backgroundColor: AppColors.primary,
              elevation: 6,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: Text('Add Class',
                  style: GoogleFonts.outfit(
                      color: Colors.white, fontWeight: FontWeight.w600)),
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Day selector ────────────────────────────────────────────────
          _DaySelector(
            days: _days,
            selectedDay: _selectedDay,
            onSelected: (d) => setState(() => _selectedDay = d),
          ),
          // ── Schedule for selected day ───────────────────────────────────
          Expanded(
            child: StreamBuilder<List<TimetableEntry>>(
              stream: FirebaseService.instance.timetableForDay(_selectedDay),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: AppColors.primary));
                }
                if (snap.hasError) {
                  return _CenterMessage(
                    icon: Icons.cloud_off_rounded,
                    message: 'Failed to load timetable',
                    color: AppColors.error,
                  );
                }
                final entries = snap.data ?? [];
                if (entries.isEmpty) {
                  return _CenterMessage(
                    icon: Icons.event_busy_rounded,
                    message: 'No classes on $_selectedDay',
                    sub: widget.user.isCR ? 'Tap + to add a class' : 'Enjoy your free day! 🎉',
                    color: AppColors.textHint,
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  itemCount: entries.length,
                  itemBuilder: (_, i) => _TimetableCard(
                    entry: entries[i],
                    index: i,
                    isCR: widget.user.isCR,
                    onDelete: () => _confirmDelete(entries[i].id),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Day Selector ─────────────────────────────────────────────────────────────
class _DaySelector extends StatelessWidget {
  const _DaySelector({
    required this.days,
    required this.selectedDay,
    required this.onSelected,
  });

  final List<String> days;
  final String       selectedDay;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: days.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final day = days[i];
          final isSelected = day == selectedDay;
          return GestureDetector(
            onTap: () => onSelected(day),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                gradient: isSelected ? AppColors.primaryGradient : null,
                color: isSelected ? null : AppColors.surface,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: isSelected ? Colors.transparent : AppColors.border,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        )
                      ]
                    : [],
              ),
              child: Text(
                day.substring(0, 3), // Mon, Tue …
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── Timetable Entry Card ─────────────────────────────────────────────────────
class _TimetableCard extends StatelessWidget {
  const _TimetableCard({
    required this.entry,
    required this.index,
    required this.isCR,
    required this.onDelete,
  });

  final TimetableEntry entry;
  final int           index;
  final bool          isCR;
  final VoidCallback  onDelete;

  // Rotate through a few gradient pairs for visual variety
  static const _gradients = [
    AppColors.navNoticeboard,
    AppColors.navTimetable,
    AppColors.navChat,
    AppColors.navProfile,
  ];

  @override
  Widget build(BuildContext context) {
    final grad = _gradients[index % _gradients.length];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            // Time strip
            Container(
              width: 72,
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: grad,
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter),
                borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(16)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: entry.time.split('–').map((t) => Text(
                  t.trim(),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white),
                )).toList(),
              ),
            ),
            // Subject + room
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.subject,
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        )),
                    if (entry.room != null && entry.room!.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(Icons.room_outlined,
                              size: 13, color: AppColors.textHint),
                          const SizedBox(width: 4),
                          Text(entry.room!,
                              style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // Delete (CR only)
            if (isCR)
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.textHint, size: 20),
                onPressed: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Add Entry Bottom Sheet ───────────────────────────────────────────────────
class _AddEntrySheet extends StatefulWidget {
  const _AddEntrySheet({required this.defaultDay});
  final String defaultDay;

  @override
  State<_AddEntrySheet> createState() => _AddEntrySheetState();
}

class _AddEntrySheetState extends State<_AddEntrySheet> {
  static const _days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday',
  ];

  final _formKey     = GlobalKey<FormState>();
  final _subjectCtrl = TextEditingController();
  final _timeCtrl    = TextEditingController();
  final _roomCtrl    = TextEditingController();
  bool   _isLoading  = false;
  late String _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = widget.defaultDay;
  }

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _timeCtrl.dispose();
    _roomCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final entry = TimetableEntry(
        id:        '',
        dayOfWeek: _selectedDay,
        subject:   _subjectCtrl.text.trim(),
        time:      _timeCtrl.text.trim(),
        room:      _roomCtrl.text.trim().isEmpty ? null : _roomCtrl.text.trim(),
      );
      await FirebaseService.instance.addTimetableEntry(entry);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to add class. Try again.',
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
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      margin: const EdgeInsets.all(12),
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4)),
            ),
          ),
          const SizedBox(height: 18),
          Text('Add Class',
              style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 18),
          Form(
            key: _formKey,
            child: Column(
              children: [
                // Day dropdown
                DropdownButtonFormField<String>(
                  value: _selectedDay,
                  dropdownColor: AppColors.surfaceLight,
                  style: GoogleFonts.outfit(
                      color: AppColors.textPrimary, fontSize: 15),
                  decoration: _deco('Day of Week', Icons.calendar_today_rounded),
                  items: _days
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedDay = v!),
                ),
                const SizedBox(height: 12),
                // Subject
                TextFormField(
                  controller: _subjectCtrl,
                  style: GoogleFonts.outfit(
                      color: AppColors.textPrimary, fontSize: 15),
                  decoration:
                      _deco('Subject Name', Icons.menu_book_rounded),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Subject is required'
                      : null,
                ),
                const SizedBox(height: 12),
                // Time
                TextFormField(
                  controller: _timeCtrl,
                  style: GoogleFonts.outfit(
                      color: AppColors.textPrimary, fontSize: 15),
                  decoration: _deco(
                      'Time  (e.g. 09:00 AM – 10:00 AM)',
                      Icons.access_time_rounded),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Time is required'
                      : null,
                ),
                const SizedBox(height: 12),
                // Room (optional)
                TextFormField(
                  controller: _roomCtrl,
                  style: GoogleFonts.outfit(
                      color: AppColors.textPrimary, fontSize: 15),
                  decoration: _deco(
                      'Room / Lab (optional)', Icons.room_outlined),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Save button
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: _isLoading ? null : AppColors.primaryGradient,
              color: _isLoading ? AppColors.surfaceLight : null,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _isLoading ? null : _save,
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 52,
                  child: Center(
                    child: _isLoading
                        ? const SizedBox(
                            width: 22, height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: Colors.white))
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.check_rounded,
                                  color: Colors.white, size: 18),
                              const SizedBox(width: 8),
                              Text('Save Class',
                                  style: GoogleFonts.outfit(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white)),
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

  InputDecoration _deco(String label, IconData icon) => InputDecoration(
        labelText: label,
        labelStyle:
            GoogleFonts.outfit(color: AppColors.textSecondary, fontSize: 14),
        prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 20),
        filled:    true,
        fillColor: AppColors.background,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: AppColors.primary, width: 1.5)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.error)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: AppColors.error, width: 1.5)),
        errorStyle:
            GoogleFonts.outfit(color: AppColors.error, fontSize: 12),
      );
}

// ─── Helper widget ────────────────────────────────────────────────────────────
class _CenterMessage extends StatelessWidget {
  const _CenterMessage({
    required this.icon,
    required this.message,
    required this.color,
    this.sub,
  });

  final IconData icon;
  final String   message;
  final Color    color;
  final String?  sub;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 48, color: color),
          const SizedBox(height: 12),
          Text(message,
              style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary)),
          if (sub != null) ...[
            const SizedBox(height: 6),
            Text(sub!,
                style: GoogleFonts.outfit(
                    fontSize: 13, color: AppColors.textHint)),
          ],
        ],
      ),
    );
  }
}
