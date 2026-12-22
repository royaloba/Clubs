import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/learning_request.dart';

/// Offline-first state for topic requests and the notification feed.
///
/// Everything lives in SharedPreferences as JSON — the whole feature works
/// with zero network, which is the point of the demo: request a topic,
/// "everyone" hears about it, a mentor fulfils it, requesters get told the
/// club exists and everyone else gets a suggestion.
class RequestsState extends ChangeNotifier {
  // ignore: prefer_initializing_formals
  RequestsState({SharedPreferences? prefs}) : _prefs = prefs {
    _restore();
    if (_requests.isEmpty) _seed();
  }

  final SharedPreferences? _prefs;

  static const _requestsKey = 'clubes_requests_v1';
  static const _notificationsKey = 'clubes_notifications_v1';

  List<LearningRequest> _requests = [];
  List<AppNotification> _notifications = [];

  // ------------------------------------------------------------- getters
  List<LearningRequest> get requests =>
      List.unmodifiable(_requests);

  List<AppNotification> get notifications =>
      List.unmodifiable(_notifications);

  int get unreadCount =>
      _notifications.where((n) => !n.read).length;

  /// Most-supported first, open requests ahead of the rest so the hub
  /// always leads with "what the community wants right now".
  List<LearningRequest> get trending {
    final sorted = [..._requests]..sort((a, b) {
        final openA = a.status == LearningRequestStatus.open ? 0 : 1;
        final openB = b.status == LearningRequestStatus.open ? 0 : 1;
        if (openA != openB) return openA - openB;
        return b.supporters - a.supporters;
      });
    return sorted;
  }

  // -------------------------------------------------------------- actions
  /// Creates a request and broadcasts a [NotificationKind.newRequest]
  /// notification to every app user.
  Future<void> submit({
    required String topic,
    required String discipline,
    required String why,
    required String requesterName,
  }) async {
    final cleanTopic = topic.trim();
    if (cleanTopic.isEmpty) return;
    final req = LearningRequest(
      id: 'req_${DateTime.now().millisecondsSinceEpoch}',
      topic: cleanTopic,
      discipline: discipline,
      why: why.trim(),
      requesterName: requesterName.trim().isEmpty
          ? 'A student'
          : requesterName.trim(),
      supporters: 1,
      supporterNames: [requesterName.trim().isEmpty ? 'A student' : requesterName.trim()],
      status: LearningRequestStatus.open,
      createdAt: DateTime.now(),
    );
    _requests = [req, ..._requests];
    _broadcast(
      kind: NotificationKind.newRequest,
      title: 'New topic requested',
      body: 'New topic requested by ${req.requesterName}: ${req.topic}',
      icon: Icons.campaign_rounded,
      targetId: req.id,
    );
    await _persist();
    notifyListeners();
  }

  /// Adds the current user's support to a request and lets the requester
  /// know their ask is gathering momentum.
  void support(String id) {
    final i = _requests.indexWhere((r) => r.id == id);
    if (i < 0) return;
    final r = _requests[i];
    if (r.supporterNames.contains('You')) return;
    final updated = r.copyWith(
      supporters: r.supporters + 1,
      supporterNames: [...r.supporterNames, 'You'],
    );
    _requests = [..._requests]..[i] = updated;
    _push(
      AppNotification(
        id: 'noti_${DateTime.now().microsecondsSinceEpoch}',
        title: 'Support for "${r.topic}"',
        body: 'Your request "${r.topic}" just gained a supporter — '
            'now at ${updated.supporters}.',
        kind: NotificationKind.requestSupported,
        createdAt: DateTime.now(),
        icon: Icons.local_fire_department_rounded,
        targetId: r.id,
      ),
    );
    _persistRequests();
    notifyListeners();
  }

  /// A mentor turned a request into a club. The people who asked get a
  /// "you asked for this" note; everyone else gets it as a suggestion.
  void fulfill({
    required String requestId,
    required String clubTitle,
    required String mentorName,
    String? clubId,
  }) {
    final i = _requests.indexWhere((r) => r.id == requestId);
    if (i < 0) return;
    final r = _requests[i];
    final updated = r.copyWith(
      status: LearningRequestStatus.created,
      createdClubId: clubId,
      createdClubTitle: clubTitle,
      createdByMentor: mentorName,
    );
    _requests = [..._requests]..[i] = updated;

    final audience = {r.requesterName, ...r.supporterNames};
    _push(
      AppNotification(
        id: 'noti_${DateTime.now().microsecondsSinceEpoch}_f',
        title: 'Your request is now a club',
        body: '${r.topic} is now a club: $clubTitle — you asked for this.',
        kind: NotificationKind.requestFulfilled,
        createdAt: DateTime.now(),
        icon: Icons.celebration_rounded,
        targetId: r.id,
      ),
    );
    _broadcast(
      kind: NotificationKind.suggestedClub,
      title: 'You might like this',
      body: 'You might like $clubTitle — created from the "${r.topic}" '
          'request by $mentorName.',
      icon: Icons.recommend_rounded,
      targetId: r.id,
    );
    _persistRequests();
    _persistNotifications();
    debugPrint('fulfill: requesters notified ($audience) • suggested to the '
        'rest of the community');
    notifyListeners();
  }

  /// Clubs the learner is likely to want, based on interest overlap with
  /// the request's discipline/topic. Falls back to the most-supported
  /// open requests so the rail is never empty.
  List<LearningRequest> suggestionsFor(Set<String> interests) {
    final keys = interests
        .map((e) => e.toLowerCase().trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final matches = <LearningRequest>[];
    for (final r in _requests) {
      if (r.status == LearningRequestStatus.created) continue;
      final d = r.discipline.toLowerCase();
      final t = r.topic.toLowerCase();
      final hit = keys.any((k) => d.contains(k) || k.contains(d) ||
          t.contains(k) || k.contains(t));
      if (hit) matches.add(r);
    }
    matches.sort((a, b) => b.supporters - a.supporters);
    if (matches.length >= 3) return matches.take(4).toList();
    final fallback = _requests
        .where((r) =>
            r.status == LearningRequestStatus.open &&
            !matches.contains(r))
        .toList()
      ..sort((a, b) => b.supporters - a.supporters);
    return [...matches, ...fallback].take(4).toList();
  }

  // ---------------------------------------------------------- read state
  void markAllRead() {
    if (unreadCount == 0) return;
    _notifications = [
      for (final n in _notifications) n.copyWith(read: true),
    ];
    _persistNotifications();
    notifyListeners();
  }

  void markRead(String id) {
    _notifications = [
      for (final n in _notifications)
        if (n.id == id) n.copyWith(read: true) else n,
    ];
    _persistNotifications();
    notifyListeners();
  }

  void clearNotifications() {
    _notifications = [];
    _persistNotifications();
    notifyListeners();
  }

  // ------------------------------------------------------------- internals
  void _push(AppNotification n) => _notifications = [n, ..._notifications];

  /// Broadcast = same as push here (offline single-device demo), but the
  /// semantic is "this goes to every app user", not just the requester.
  void _broadcast({
    required NotificationKind kind,
    required String title,
    required String body,
    required IconData icon,
    String? targetId,
  }) {
    _push(
      AppNotification(
        id: 'noti_${DateTime.now().microsecondsSinceEpoch}_$kind',
        title: title,
        body: body,
        kind: kind,
        createdAt: DateTime.now(),
        icon: icon,
        targetId: targetId,
      ),
    );
  }

  void _persistRequests() =>
      _prefs?.setString(_requestsKey, jsonEncode(
          [for (final r in _requests) r.toJson()]));

  void _persistNotifications() =>
      _prefs?.setString(_notificationsKey, jsonEncode(
          [for (final n in _notifications) n.toJson()]));

  Future<void> _persist() async {
    _persistRequests();
    _persistNotifications();
  }

  void _restore() {
    final p = _prefs;
    if (p == null) return;
    try {
      final raw = p.getString(_requestsKey);
      if (raw != null) {
        final list = jsonDecode(raw) as List<dynamic>;
        _requests = [
          for (final e in list)
            LearningRequest.fromJson((e as Map).cast<String, dynamic>()),
        ];
      }
    } catch (_) {
      _requests = [];
    }
    try {
      final raw = p.getString(_notificationsKey);
      if (raw != null) {
        final list = jsonDecode(raw) as List<dynamic>;
        _notifications = [
          for (final e in list)
            AppNotification.fromJson((e as Map).cast<String, dynamic>()),
        ];
      }
    } catch (_) {
      _notifications = [];
    }
  }

  /// First-run catalogue: six asks across disciplines, statuses and
  /// supporter counts, one already fulfilled so the "suggested to others"
  /// flow is visible immediately.
  void _seed() {
    final now = DateTime.now();
    _requests = [
      LearningRequest(
        id: 'req_classical',
        topic: 'Classical Physics',
        discipline: 'Classical Physics',
        why: 'I want to understand how things move and fall before the '
            'quantum stuff gets weird.',
        requesterName: 'Ada O.',
        supporters: 34,
        supporterNames: const [
          'Ada O.', 'Kemi', 'Tunde', 'Zainab', 'Ife', 'Musa', 'Chidi',
        ],
        status: LearningRequestStatus.open,
        createdAt: now.subtract(const Duration(days: 9, hours: 3)),
      ),
      LearningRequest(
        id: 'req_quantum',
        topic: 'Quantum Mechanics for Beginners',
        discipline: 'Other',
        why: 'Superposition sounds cool but I have no idea where to start.',
        requesterName: 'Tunde',
        supporters: 21,
        supporterNames: const ['Tunde', 'Ada O.', 'Ngozi', 'Bola'],
        status: LearningRequestStatus.planned,
        createdAt: now.subtract(const Duration(days: 6, hours: 8)),
      ),
      LearningRequest(
        id: 'req_marine',
        topic: 'Marine Biology',
        discipline: 'Biology',
        why: 'We live near the ocean and I want to know what lives down '
            'there.',
        requesterName: 'Zainab',
        supporters: 17,
        supporterNames: const ['Zainab', 'Musa', 'Emeka'],
        status: LearningRequestStatus.open,
        createdAt: now.subtract(const Duration(days: 4, hours: 2)),
      ),
      LearningRequest(
        id: 'req_chess',
        topic: 'Chess Tactics',
        discipline: 'Chess',
        why: 'I keep losing to forks. Teach me to see them coming.',
        requesterName: 'Chidi',
        supporters: 12,
        supporterNames: const ['Chidi', 'Kemi'],
        status: LearningRequestStatus.open,
        createdAt: now.subtract(const Duration(days: 3, hours: 5)),
      ),
      LearningRequest(
        id: 'req_electronics',
        topic: 'Intro to Electronics',
        discipline: 'Robotics',
        why: 'I want to build a light sensor for my robot without frying '
            'the board.',
        requesterName: 'Musa',
        supporters: 9,
        supporterNames: const ['Musa', 'Tunde'],
        status: LearningRequestStatus.open,
        createdAt: now.subtract(const Duration(days: 2, hours: 1)),
      ),
      LearningRequest(
        id: 'req_writing',
        topic: 'Creative Writing for Games',
        discipline: 'Literature',
        why: 'Every game I love started as somebody\u2019s notebook story.',
        requesterName: 'Ngozi',
        supporters: 6,
        supporterNames: const ['Ngozi', 'Bola', 'Ada O.'],
        status: LearningRequestStatus.created,
        createdAt: now.subtract(const Duration(days: 12)),
        createdClubId: 'c_write',
        createdClubTitle: 'Story Lab: Writing for Games',
        createdByMentor: 'Ife A.',
      ),
    ];
    _persistRequests();
  }
}
