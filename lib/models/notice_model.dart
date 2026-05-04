import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a notice/announcement posted by a CR.
class Notice {
  final String id;
  final String title;
  final String content;
  final DateTime timestamp;
  final String authorId;
  final String authorName;

  const Notice({
    required this.id,
    required this.title,
    required this.content,
    required this.timestamp,
    required this.authorId,
    required this.authorName,
  });

  // ── Firestore Serialization ──────────────────────────────────────────────

  factory Notice.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Notice(
      id: doc.id,
      title: data['title'] as String? ?? '',
      content: data['content'] as String? ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      authorId: data['authorId'] as String? ?? '',
      authorName: data['authorName'] as String? ?? 'CR',
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'content': content,
        'timestamp': Timestamp.fromDate(timestamp),
        'authorId': authorId,
        'authorName': authorName,
      };
}
