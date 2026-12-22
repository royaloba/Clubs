import 'package:clubes/core/config/app_config.dart';
import 'package:clubes/models/models.dart';
import 'package:clubes/models/portal.dart';
import 'package:clubes/models/tone.dart';
import 'package:clubes/services/backend_gateway.dart';
import 'package:clubes/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

/// Locks in production brand, role, accountability, and club-scoped invariants.
void main() {
  Club sampleClub(String id, String title) => Club(
        id: id,
        title: title,
        focus: 'Hands-on $title studio.',
        mentor: const Person(
          id: 'm_1',
          name: 'Engr. Emeka Okafor',
          role: UserRole.mentor,
          verified: true,
        ),
        tone: Tone.blue,
        category: 'Engineering',
        rating: 4.9,
      );

  group('Brand and roles', () {
    test('the AI assistant is Lucy and only 3 production roles exist', () {
      expect(AppConfig.assistantName, 'Lucy');
      expect(LucyGateway.name, 'Lucy');
      expect(UserRole.values, [UserRole.student, UserRole.mentor, UserRole.parent]);
      expect(UserRoleX.fromName('partner'), UserRole.student);
      expect(UserRole.values.map((r) => r.label).contains('Partner'), isFalse);
    });
  });

  group('Zero mock data at startup', () {
    test('fresh AppState starts empty until hydrated from Supabase', () {
      final state = AppState(testMode: true);
      expect(state.clubs, isEmpty);
      expect(state.xp, 0);
      expect(state.streakWeeks, 0);
      expect(state.logEntries, isEmpty);
      expect(state.quests, isEmpty);
    });
  });

  group('Club-scoped lesson material', () {
    test('Tutor / Assess outline derives from club materials', () {
      final club = sampleClub('c_mech', 'Mechatronics');
      final state = AppState(testMode: true)
        ..clubs = [club]
        ..activeClubId = club.id;
      state.addMaterial(
        ClubMaterial(
          id: 'mat_1',
          title: 'Control Systems Notes',
          kind: MaterialKind.document,
          uploadedAt: DateTime(2026, 11, 25),
          sections: const ['Sensors', 'Feedback Loops', 'Actuators'],
        ),
        clubId: club.id,
      );

      final outline = state.lessonOutline(club.id);
      expect(outline, const ['Sensors', 'Feedback Loops', 'Actuators']);
      expect(
        LucyGateway.tutorModules(clubTitle: 'Mechatronics', sections: outline).length,
        outline.length,
      );
      expect(LucyGateway.assessConcepts(outline), outline);
    });

    test('a club with no material still returns a clean title fallback', () {
      final club = sampleClub('c_aero', 'Aerospace Engineering');
      final state = AppState(testMode: true)
        ..clubs = [club]
        ..activeClubId = club.id
        ..materials = const [];
      final outline = state.lessonOutline(club.id);
      expect(outline, const ['Aerospace Engineering']);
    });
  });

  group('Mentor accountability', () {
    test('a review is stored and updates the club rating', () {
      final club = sampleClub('c_bio', 'Biomedical Engineering');
      final state = AppState(testMode: true)
        ..clubs = [club]
        ..activeClubId = club.id;
      final before = state.ratingForClub(club.id);
      state.addMentorReview(
        clubId: club.id,
        mentorId: club.mentor.id,
        mentorName: club.mentor.name,
        stars: 5,
        comment: 'Clear explanations',
      );
      expect(state.reviewsForClub(club.id).length, 1);
      expect(state.reviewsForMentor(club.mentor.id).length, 1);
      expect(state.ratingForClub(club.id), greaterThanOrEqualTo(before));
    });

    test('a report goes into the safety queue with category tags', () {
      final club = sampleClub('c_mech', 'Mechatronics');
      final state = AppState(testMode: true)
        ..clubs = [club]
        ..activeClubId = club.id;
      state.addMentorReport(
        clubId: club.id,
        mentorId: club.mentor.id,
        mentorName: club.mentor.name,
        categories: const [
          MentorReportCategory.unresponsive,
          MentorReportCategory.lateGrading,
        ],
        comment: 'No feedback for two weeks',
        reporterRole: UserRole.parent,
      );
      expect(state.mentorReports.length, 1);
      expect(state.mentorReports.first.status, 'open');
      expect(state.mentorReports.first.categories.length, 2);
      expect(state.mentorReports.first.reporterRole, UserRole.parent);
    });
  });
}
