import 'package:flutter/material.dart';

import '../models/portal.dart';

/// Legal policies for Clubes (Terms, Privacy, and NDPA 2023 Child Data Protection).
///
/// Mocked talent leaderboards, company recruitment tracks, and recruitment
/// disclaimers have been removed.
class PortalData {
  PortalData._();

  static const String defaultChildName = 'Student';

  static const List<LegalSection> legalSections = [
    LegalSection(
      id: 'terms',
      title: 'Terms of Service',
      icon: Icons.description_outlined,
      paragraphs: [
        'Clubes provides teacher-led learning clubs with AI-assisted Tutor, Imagine, and Assess tools grounded in mentor materials.',
        'All spaces are group clubs supervised by verified teachers. Private student-to-student direct messaging is never enabled.',
        'Teachers remain solely responsible for confirming official student marks; AI-generated reviews are clearly marked drafts.',
      ],
    ),
    LegalSection(
      id: 'privacy',
      title: 'Privacy Policy',
      icon: Icons.privacy_tip_outlined,
      paragraphs: [
        'We collect only the information needed to authenticate accounts, connect parents with their children, and deliver club lessons.',
        'Student chats, assessments, and submitted exercise-book photos are protected by Row-Level Security in Supabase and are never sold to third parties.',
        'You may request account or data deletion at any time through your school administrator or parent account.',
      ],
    ),
    LegalSection(
      id: 'child',
      title: 'Child Data Protection',
      icon: Icons.verified_user_outlined,
      paragraphs: [
        'Learners under 18 require verifiable parental or guardian consent before posting in group chats.',
        'Students under 18 can explore clubs and complete Tutor, Imagine, and Assess lessons while chat remains read-only until a linked parent approves.',
        'Parents can link their child using the 6-character code in the child\'s Profile tab and revoke or grant chat access at any time.',
        'Photographed exercise books strip camera location metadata (EXIF) before upload and are visible only to the student, their linked parent, and their club teacher.',
      ],
    ),
  ];

  // Empty lists retained only if any legacy reference imports them.
  static const List<CompanyTrack> companyTracks = [];
  static const List<TalentCandidate> topTalent = [];
  static const List<KidsTrack> kidsTracks = [];
  static const List<TrendingTopic> trendingTopics = [];
  static const List<String> coreTracks = [];
  static const String companiesPitch = '';
  static const String kidsPitch = '';
}
