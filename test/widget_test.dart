import 'package:clubes/core/theme/clubes_theme.dart';
import 'package:clubes/models/models.dart';
import 'package:clubes/models/tone.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Club model', () {
    test('a free club is not paid and reads as free', () {
      const club = Club(
        id: 'c1',
        title: 'Maverick Aerospace',
        focus: 'How a paper plane actually flies',
        mentor: Person(
          id: 'm1',
          name: 'Tunde Adeyemi',
          role: UserRole.mentor,
        ),
        tone: Tone.pink,
        category: 'Engineering',
        priceNaira: 0,
      );
      expect(club.isFree, isTrue);
      expect(club.isPaid, isFalse);
      expect(club.priceLabel, 'Free');
    });

    test('a paid club shows a naira price per term', () {
      final club = Club(
        id: 'c2',
        title: 'Gearheads Robotics Lab',
        focus: 'Build a line-following robot',
        mentor: const Person(
          id: 'm2',
          name: 'Ife Okafor',
          role: UserRole.mentor,
        ),
        tone: Tone.blue,
        category: 'Robotics',
        priceNaira: 3500,
        isPaid: true,
      );
      expect(club.isPaid, isTrue);
      expect(club.isFree, isFalse);
      expect(club.priceLabel, contains('3,500'));
      expect(club.priceLabel, contains('term'));
    });

    test('a full club reports no spots left', () {
      final club = Club(
        id: 'c3',
        title: 'Full club',
        focus: 'x',
        mentor: const Person(id: 'm3', name: 'A', role: UserRole.mentor),
        tone: Tone.mint,
        category: 'Coding',
        spotsLeft: 0,
      );
      expect(club.isFull, isTrue);
    });
  });

  group('Design system', () {
    test('the leaf radius keeps one corner tighter than the rest', () {
      final r = C.leaf(32, soft: 0);
      expect(r.topLeft, const Radius.circular(32));
      expect(r.topRight, const Radius.circular(8));
      expect(r.bottomLeft, const Radius.circular(32));
      expect(r.bottomRight, const Radius.circular(32));
    });

    test('each brand tone resolves to a distinct base colour', () {
      final bases = Tone.values.map((t) => t.base).toSet();
      expect(bases.length, Tone.values.length);
    });
  });

  group('Mode mapping', () {
    test('each learning mode has its own tone and icon', () {
      final tones = Mode.values.map((m) => m.tone).toSet();
      expect(tones.length, Mode.values.length);
      for (final m in Mode.values) {
        expect(m.label, isNotEmpty);
        expect(m.blurb, isNotEmpty);
      }
    });
  });
}
