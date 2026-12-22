import 'package:flutter/material.dart';

/// A topic or discipline a student wants the community to teach.
enum LearningRequestStatus { open, planned, created }

/// What kind of push-style notice landed in the feed.
enum NotificationKind { newRequest, requestFulfilled, suggestedClub, requestSupported }

/// A single entry in the notification feed. Serialises fully to JSON so the
/// feed survives an app restart.
///
/// Icons are stored by *name*, never by codePoint: constructing IconData at
/// runtime breaks icon font tree-shaking, so the allowed set lives in one
/// const map and every IconData in the app stays a compile-time constant.
const Map<String, IconData> kNotificationIcons = <String, IconData>{
  'bell': Icons.notifications_rounded,
  'party': Icons.celebration_rounded,
  'campaign': Icons.campaign_rounded,
  'fire': Icons.local_fire_department_rounded,
  'recommend': Icons.recommend_rounded,
  'bulb': Icons.lightbulb_rounded,
  'star': Icons.star_rounded,
  'school': Icons.school_rounded,
  'science': Icons.science_rounded,
  'sports': Icons.sports_esports_rounded,
};

IconData _iconFromCode(int? code) {
  for (final entry in kNotificationIcons.entries) {
    if (entry.value.codePoint == code) return entry.value;
  }
  return kNotificationIcons['bell']!;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    required this.createdAt,
    required this.icon,
    this.read = false,
    this.targetId,
  });

  final String id;
  final String title;
  final String body;
  final NotificationKind kind;
  final DateTime createdAt;
  final bool read;

  /// Request / club id the notification points at, when it has one.
  final String? targetId;
  final IconData icon;

  AppNotification copyWith({bool? read}) => AppNotification(
        id: id,
        title: title,
        body: body,
        kind: kind,
        createdAt: createdAt,
        icon: icon,
        read: read ?? this.read,
        targetId: targetId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'kind': kind.name,
        'created_at': createdAt.toIso8601String(),
        'read': read,
        'target_id': targetId,
        'icon_code_point': icon.codePoint,
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final kind = NotificationKind.values.firstWhere(
      (k) => k.name == (json['kind'] as String?),
      orElse: () => NotificationKind.newRequest,
    );
    return AppNotification(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      kind: kind,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
              DateTime.now(),
      read: json['read'] as bool? ?? false,
      targetId: json['target_id'] as String?,
      icon: _iconFromCode(json['icon_code_point'] as int?),
    );
  }
}

/// One student request ("we want a Classical Physics club!").
class LearningRequest {
  const LearningRequest({
    required this.id,
    required this.topic,
    required this.discipline,
    required this.why,
    required this.requesterName,
    this.supporters = 1,
    this.status = LearningRequestStatus.open,
    required this.createdAt,
    this.createdClubId,
    this.createdClubTitle,
    this.createdByMentor,
    this.supporterNames = const [],
  });

  final String id;
  final String topic;
  final String discipline;
  final String why;
  final String requesterName;
  final int supporters;
  final LearningRequestStatus status;
  final DateTime createdAt;

  /// Filled once a mentor turns the request into a club.
  final String? createdClubId;
  final String? createdClubTitle;
  final String? createdByMentor;
  final List<String> supporterNames;

  LearningRequest copyWith({
    int? supporters,
    LearningRequestStatus? status,
    String? createdClubId,
    String? createdClubTitle,
    String? createdByMentor,
    List<String>? supporterNames,
  }) =>
      LearningRequest(
        id: id,
        topic: topic,
        discipline: discipline,
        why: why,
        requesterName: requesterName,
        supporters: supporters ?? this.supporters,
        status: status ?? this.status,
        createdAt: createdAt,
        createdClubId: createdClubId ?? this.createdClubId,
        createdClubTitle: createdClubTitle ?? this.createdClubTitle,
        createdByMentor: createdByMentor ?? this.createdByMentor,
        supporterNames: supporterNames ?? this.supporterNames,
      );

  String get statusLabel => switch (status) {
        LearningRequestStatus.open => 'Open',
        LearningRequestStatus.planned => 'Planned',
        LearningRequestStatus.created => 'Club created',
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'topic': topic,
        'discipline': discipline,
        'why': why,
        'requester_name': requesterName,
        'supporters': supporters,
        'status': status.name,
        'created_at': createdAt.toIso8601String(),
        'created_club_id': createdClubId,
        'created_club_title': createdClubTitle,
        'created_by_mentor': createdByMentor,
        'supporter_names': supporterNames,
      };

  /// Never throws on a bad row — a malformed field degrades to a default.
  factory LearningRequest.fromJson(Map<String, dynamic> json) {
    final status = LearningRequestStatus.values.firstWhere(
      (s) => s.name == (json['status'] as String?),
      orElse: () => LearningRequestStatus.open,
    );
    return LearningRequest(
      id: json['id'] as String? ?? '',
      topic: json['topic'] as String? ?? '',
      discipline: json['discipline'] as String? ?? 'Other',
      why: json['why'] as String? ?? '',
      requesterName: json['requester_name'] as String? ?? 'Student',
      supporters: (json['supporters'] as num?)?.toInt() ?? 1,
      status: status,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
              DateTime.now(),
      createdClubId: json['created_club_id'] as String?,
      createdClubTitle: json['created_club_title'] as String?,
      createdByMentor: json['created_by_mentor'] as String?,
      supporterNames: (json['supporter_names'] as List<dynamic>?)
              ?.whereType<String>()
              .toList() ??
          const [],
    );
  }
}
