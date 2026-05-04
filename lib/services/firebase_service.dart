import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'; // kIsWeb
import 'package:google_sign_in/google_sign_in.dart';

import '../models/chat_message_model.dart';
import '../models/notice_model.dart';
import '../models/timetable_model.dart';
import '../models/user_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Top-level FCM background handler (must be a top-level / static function).
// ─────────────────────────────────────────────────────────────────────────────
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase is already initialised by the time this runs.
  // You can add custom logic here (e.g. local notifications).
  print('[FCM BG] title: ${message.notification?.title}');
}

// ─────────────────────────────────────────────────────────────────────────────
// FirebaseService
//
// A single, centralised service class that wraps:
//   • Firebase Auth  (Google Sign-In — web popup + mobile package)
//   • Cloud Firestore (users, notices, timetable, chats)
//   • Firebase Messaging (FCM token management)
//
// NOTE: Firebase Storage excluded (requires Blaze plan).
// ─────────────────────────────────────────────────────────────────────────────
class FirebaseService {
  // Singleton ─────────────────────────────────────────────────────────────────
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  // Firebase references ────────────────────────────────────────────────────────
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // Firestore collection names ─────────────────────────────────────────────────
  static const _users = 'users';
  static const _notices = 'notices';
  static const _timetable = 'timetable';
  static const _chats = 'chats';

  // ═══════════════════════════════════════════════════════════════════════════
  // SECTION 1 – AUTH (Google Sign-In)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Stream that emits whenever the auth state changes (login / logout).
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Convenience getter for the currently signed-in Firebase user.
  User? get currentFirebaseUser => _auth.currentUser;

  /// Unified Google Sign-In for both web and mobile.
  ///
  /// - **Web**: uses [FirebaseAuth.signInWithPopup] (no client-ID config needed).
  /// - **Mobile**: uses the `google_sign_in` package to obtain a credential.
  ///
  /// Logic:
  ///   • If the user's UID does **not** exist in Firestore → new user:
  ///     creates a document using their Google name/email + [selectedRole].
  ///   • If the UID **already exists** → returning user:
  ///     ignores [selectedRole] and loads the stored profile.
  Future<AppUser> signInWithGoogle(String selectedRole) async {
    UserCredential userCredential;

    if (kIsWeb) {
      // ── Web: Firebase Auth popup ─────────────────────────────────────────
      final googleProvider = GoogleAuthProvider()
        ..addScope('email')
        ..addScope('profile');
      userCredential = await _auth.signInWithPopup(googleProvider);
    } else {
      // ── Mobile: google_sign_in package ───────────────────────────────────
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        throw Exception('Google Sign-In was cancelled by the user.');
      }
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken:     googleAuth.idToken,
      );
      userCredential = await _auth.signInWithCredential(credential);
    }

    final firebaseUser = userCredential.user!;
    final uid          = firebaseUser.uid;

    // Check if a Firestore profile already exists
    final doc = await _db.collection(_users).doc(uid).get();

    if (!doc.exists) {
      // ── New user: create profile with the selected role ───────────────────
      final newUser = AppUser(
        uid:   uid,
        name:  firebaseUser.displayName ?? 'User',
        email: firebaseUser.email ?? '',
        role:  selectedRole,
      );
      await _db.collection(_users).doc(uid).set(newUser.toMap());
      await _saveFcmToken(uid);
      return newUser;
    } else {
      // ── Returning user: load existing profile (role is preserved) ─────────
      await _saveFcmToken(uid);
      return AppUser.fromDoc(doc);
    }
  }

  /// Sign out from both Firebase Auth and Google Sign-In (mobile only).
  Future<void> signOut() async {
    if (!kIsWeb) {
      await GoogleSignIn().signOut();
    }
    await _auth.signOut();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SECTION 2 – USERS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Fetch a single user's profile from Firestore.
  Future<AppUser> getUser(String uid) async {
    final doc = await _db.collection(_users).doc(uid).get();
    if (!doc.exists) throw Exception('User profile not found in Firestore.');
    return AppUser.fromDoc(doc);
  }

  /// Real-time stream of the current user's profile (useful for role changes).
  Stream<AppUser> userStream(String uid) {
    return _db
        .collection(_users)
        .doc(uid)
        .snapshots()
        .map((doc) => AppUser.fromDoc(doc));
  }

  /// Update the attendance percentage for a user (CR-side action).
  Future<void> updateAttendance(String uid, double percentage) async {
    await _db.collection(_users).doc(uid).update({
      'attendancePercentage': percentage,
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SECTION 3 – NOTICES
  // ═══════════════════════════════════════════════════════════════════════════

  /// Real-time stream of all notices, newest first.
  Stream<List<Notice>> noticesStream() {
    return _db
        .collection(_notices)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Notice.fromDoc).toList());
  }

  /// Post a new notice (CR only – enforce this in the UI, not here).
  Future<void> postNotice({
    required String title,
    required String content,
    required AppUser author,
  }) async {
    final notice = Notice(
      id: '',
      title: title,
      content: content,
      timestamp: DateTime.now(),
      authorId: author.uid,
      authorName: author.name,
    );
    await _db.collection(_notices).add(notice.toMap());
  }

  /// Delete a notice by its Firestore document ID.
  Future<void> deleteNotice(String noticeId) async {
    await _db.collection(_notices).doc(noticeId).delete();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SECTION 4 – TIMETABLE
  // ═══════════════════════════════════════════════════════════════════════════

  /// Real-time stream of all timetable entries, ordered by day then time.
  Stream<List<TimetableEntry>> timetableStream() {
    return _db
        .collection(_timetable)
        .orderBy('dayOfWeek')
        .snapshots()
        .map((snap) => snap.docs.map(TimetableEntry.fromDoc).toList());
  }

  /// Fetch timetable entries filtered to a specific day.
  Stream<List<TimetableEntry>> timetableForDay(String dayOfWeek) {
    return _db
        .collection(_timetable)
        .where('dayOfWeek', isEqualTo: dayOfWeek)
        .orderBy('time')
        .snapshots()
        .map((snap) => snap.docs.map(TimetableEntry.fromDoc).toList());
  }

  /// Add a new timetable entry (CR only).
  Future<void> addTimetableEntry(TimetableEntry entry) async {
    await _db.collection(_timetable).add(entry.toMap());
  }

  /// Delete a timetable entry.
  Future<void> deleteTimetableEntry(String entryId) async {
    await _db.collection(_timetable).doc(entryId).delete();
  }

  // SECTION 5 – RESOURCES REMOVED
  // Firebase Storage requires the Blaze billing plan.
  // This section has been intentionally omitted.
  // Re-add by importing firebase_storage and resource_model.dart
  // once billing is enabled on the Firebase project.


  // ═══════════════════════════════════════════════════════════════════════════
  // SECTION 6 – CHAT
  // ═══════════════════════════════════════════════════════════════════════════

  /// Real-time stream of group chat messages, oldest first (for ListView).
  Stream<List<ChatMessage>> chatStream() {
    return _db
        .collection(_chats)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(ChatMessage.fromDoc).toList());
  }

  /// Send a message to the group chat.
  Future<void> sendMessage({
    required String text,
    required AppUser sender,
  }) async {
    final message = ChatMessage(
      messageId: '',
      senderId: sender.uid,
      senderName: sender.name,
      text: text.trim(),
      timestamp: DateTime.now(),
    );
    await _db.collection(_chats).add(message.toMap());
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SECTION 7 – FIREBASE CLOUD MESSAGING (FCM)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Initialise FCM: request permission, register background handler,
  /// and set up foreground message listeners.
  ///
  /// Call this once from `main()` after Firebase.initializeApp().
  Future<void> initFCM() async {
    // Background handler is not supported on Flutter Web.
    // It requires a native isolate / service worker setup.
    if (!kIsWeb) {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    }

    // Request permission (iOS / Web; Android 13+ also needs this)
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('[FCM] Permission granted.');
    }

    // Foreground message listener
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('[FCM FG] title: ${message.notification?.title}');
      // In a real app you would show a SnackBar / local notification here.
    });

    // Notification opened from background state
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('[FCM TAP] opened from background: ${message.notification?.title}');
      // Navigate to the relevant screen based on message.data
    });
  }

  /// Save (or refresh) the FCM token for a given user in Firestore.
  ///
  /// The token is stored under `users/{uid}/fcmToken` so your backend
  /// or a Cloud Function can use it to send targeted push notifications.
  Future<void> _saveFcmToken(String uid) async {
    final token = await _messaging.getToken();
    if (token != null) {
      await _db.collection(_users).doc(uid).update({'fcmToken': token});
    }

    // onTokenRefresh is not supported on web — skip.
    if (!kIsWeb) {
      _messaging.onTokenRefresh.listen((newToken) {
        _db.collection(_users).doc(uid).update({'fcmToken': newToken});
      });
    }
  }

  /// Subscribe the current device to the 'class_notices' topic.
  /// On web this is silently skipped — topic subscriptions require a native
  /// platform (Android / iOS). Use FCM server-side targeting for web instead.
  Future<void> subscribeToClassNotices() async {
    if (!kIsWeb) {
      await _messaging.subscribeToTopic('class_notices');
    } else {
      debugPrint('[FCM] Web platform: skipping topic subscription.');
    }
  }

  Future<void> unsubscribeFromClassNotices() async {
    if (!kIsWeb) {
      await _messaging.unsubscribeFromTopic('class_notices');
    } else {
      debugPrint('[FCM] Web platform: skipping topic unsubscription.');
    }
  }
}
