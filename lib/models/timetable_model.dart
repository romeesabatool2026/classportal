import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a single class entry in the weekly timetable.
class TimetableEntry {
  final String id;
  final String dayOfWeek; // e.g. 'Monday', 'Tuesday', …
  final String subject;
  final String time;       // e.g. '09:00 AM – 10:00 AM'
  final String? room;      // optional classroom/room number

  const TimetableEntry({
    required this.id,
    required this.dayOfWeek,
    required this.subject,
    required this.time,
    this.room,
  });

  // ── Firestore Serialization ──────────────────────────────────────────────

  factory TimetableEntry.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TimetableEntry(
      id: doc.id,
      dayOfWeek: data['dayOfWeek'] as String? ?? '',
      subject: data['subject'] as String? ?? '',
      time: data['time'] as String? ?? '',
      room: data['room'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'dayOfWeek': dayOfWeek,
        'subject': subject,
        'time': time,
        if (room != null) 'room': room,
      };
}
