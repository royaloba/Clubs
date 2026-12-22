import 'package:flutter/material.dart';

import '../core/theme/clubes_theme.dart';

/// One hands-on "Imagine" lab: a graphical sandbox where a learner plays
/// with the parameters of an abstract concept and sees a real-world use.
class ImagineLab {
  final String id;
  final String title;
  final String discipline;
  final String concept;
  final String realWorld;
  final String blurb;
  final IconData icon;
  final Color color;

  /// Names of the interactive parameters the learner can turn, in order.
  final List<String> knobs;

  const ImagineLab({
    required this.id,
    required this.title,
    required this.discipline,
    required this.concept,
    required this.realWorld,
    required this.blurb,
    required this.icon,
    required this.color,
    required this.knobs,
  });
}

/// The catalogue of labs. Deliberately static data — no network, no keys:
/// exploration must work on a bus with no signal.
class ImagineLabCatalog {
  ImagineLabCatalog._();

  static const List<ImagineLab> labs = [
    ImagineLab(
      id: 'lab_projectile',
      title: 'Projectile Motion',
      discipline: 'Classical Physics',
      concept: 'Projectile Motion',
      realWorld: 'Basketball arcs and water fountains follow the same curve',
      blurb: 'Launch at an angle and watch gravity bend the path.',
      icon: Icons.sports_basketball_rounded,
      color: C.blue,
      knobs: ['Launch angle', 'Launch speed'],
    ),
    ImagineLab(
      id: 'lab_seesaw',
      title: 'Forces & Balance',
      discipline: 'Classical Physics',
      concept: 'Forces & Balance',
      realWorld: 'A see-saw at the playground, or weighing fruit at a market',
      blurb: 'Move the weights until the beam levels out.',
      icon: Icons.balance_rounded,
      color: C.pink,
      knobs: ['Left mass', 'Right mass', 'Left distance'],
    ),
    ImagineLab(
      id: 'lab_waves',
      title: 'Waves & Sound',
      discipline: 'Physics of Sound',
      concept: 'Waves & Sound',
      realWorld: 'A guitar string, or tuning a radio to a station',
      blurb: 'Stretch and shake a wave until it looks and sounds right.',
      icon: Icons.graphic_eq_rounded,
      color: C.mint,
      knobs: ['Amplitude', 'Frequency'],
    ),
    ImagineLab(
      id: 'lab_circuit',
      title: 'Electric Circuits',
      discipline: 'Electricity',
      concept: 'Electric Circuits',
      realWorld: 'A torch: battery, bulb, switch and the wire between them',
      blurb: 'Flip the switch and tune resistance to light the lamp.',
      icon: Icons.lightbulb_rounded,
      color: C.sun,
      knobs: ['Voltage', 'Resistance', 'Switch'],
    ),
    ImagineLab(
      id: 'lab_fractions',
      title: 'Fractions',
      discipline: 'Mathematics',
      concept: 'Fractions',
      realWorld: 'Slicing a pizza so everyone gets a fair share',
      blurb: 'Drag the splitter to shade an exact slice of the whole.',
      icon: Icons.pie_chart_rounded,
      color: C.blue,
      knobs: ['Slices', 'Splitter'],
    ),
    ImagineLab(
      id: 'lab_geometry',
      title: 'Geometry in Buildings',
      discipline: 'Mathematics',
      concept: 'Geometry in Buildings',
      realWorld: 'Estimating roof tiles before a builder buys them',
      blurb: 'Raise the walls, pitch the roof, read the area.',
      icon: Icons.home_work_rounded,
      color: C.pink,
      knobs: ['Wall height', 'Roof pitch'],
    ),
    ImagineLab(
      id: 'lab_loops',
      title: 'Coding Loops',
      discipline: 'Computer Science',
      concept: 'Coding Loops',
      realWorld: 'A dance routine: "repeat this move 6 times"',
      blurb: 'Set the repeat count and watch the walker run the loop.',
      icon: Icons.repeat_rounded,
      color: C.mint,
      knobs: ['Repeats'],
    ),
  ];

  static ImagineLab? byId(String id) {
    for (final l in labs) {
      if (l.id == id) return l;
    }
    return null;
  }

  static ImagineLab? byConcept(String concept) {
    for (final l in labs) {
      if (l.concept == concept) return l;
    }
    return null;
  }
}
