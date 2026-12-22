import 'package:flutter/material.dart';

import '../core/theme/clubes_theme.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/tone.dart';

/// A school buys Clubes. This screen has to answer one question for a
/// head teacher: "what will this cost me, and what do I get?"
///
/// Everything is priced PER CLASS PER YEAR in naira (never per student per
/// term), so it never lands as a per-pupil levy on a school fee bill and scales
/// cleanly from a 3-class school to a 60-class boarding house without a sales
/// call. A principal can see the exact annual number in 30 seconds and check
/// it against the school's budget.
class SchoolPricingScreen extends StatefulWidget {
  const SchoolPricingScreen({super.key});

  @override
  State<SchoolPricingScreen> createState() => _SchoolPricingScreenState();
}

class _SchoolPricingScreenState extends State<SchoolPricingScreen> {
  int _classes = 6;
  int _students = 270;
  int _teacherPhones = 6;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final softText = dark ? Colors.white70 : C.inkSoft;
    final mutedText = dark ? Colors.white54 : C.muted;
    return Scaffold(
      appBar: AppBar(
        title: Text('For schools', style: C.h3.copyWith(fontSize: 15)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(C.s16, C.s8, C.s16, C.s28),
        physics: const BouncingScrollPhysics(),
        children: [
          // -------------------------------------------------- the headline
          LeafCard(
            tone: Tone.blue,
            radius: C.rLg,
            soft: 0,
            padding: const EdgeInsets.all(C.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ONE PRICE. PER CLASS. PER YEAR.',
                    style: C.eyebrow.copyWith(color: softText)),
                const SizedBox(height: C.s10),
                Text('Less than one textbook', style: C.h1(26)),
                const SizedBox(height: C.s6),
                Text(
                  'Priced per class, billed once a year. No licence keys, no '
                  'device upfront, and the teacher is never the one paying.',
                  style: C.bodySm.copyWith(color: softText),
                ),
              ],
            ),
          ),

          const SizedBox(height: C.s20),

          // ----------------------------------------------- the size slider
          LeafCard(
            radius: C.rLg,
            soft: 1,
            padding: const EdgeInsets.all(C.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('HOW MANY CLASSES?',
                    style: C.eyebrow.copyWith(color: mutedText)),
                const SizedBox(height: C.s10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$_classes class${_classes == 1 ? '' : 'es'}',
                        style: C.h3.copyWith(fontSize: 18),
                      ),
                    ),
                    Text(
                      '$_students students · $_teacherPhones teachers',
                      style: C.labelSm.copyWith(color: mutedText),
                    ),
                  ],
                ),
                Slider(
                  value: _classes.toDouble(),
                  min: 1,
                  max: 60,
                  divisions: 59,
                  onChanged: (v) => setState(() {
                    _classes = v.round();
                    // A class is about 45 students, and a school needs
                    // roughly one teacher per class.
                    _students = _classes * 45;
                    _teacherPhones = _classes.clamp(1, 60);
                  }),
                ),
                const SizedBox(height: C.s4),
                Row(
                  children: [
                    Text('1', style: C.labelSm.copyWith(color: mutedText)),
                    const Spacer(),
                    Text('60', style: C.labelSm.copyWith(color: mutedText)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: C.s20),

          // ------------------------------------------------ the price box
          _PriceBox(
            classes: _classes,
            students: _students,
            teacherPhones: _teacherPhones,
          ),

          const SizedBox(height: C.s20),

          // ----------------------------------------------- what is included
          Text('What every school gets', style: C.h3),
          const SizedBox(height: C.s12),
          const _Feature(
            icon: Icons.document_scanner_rounded,
            tone: Tone.blue,
            title: 'Mark from a photo',
            body:
                'Photograph the exercise book. The AI reads the handwriting, '
                'drafts the mark and the feedback, and the teacher confirms '
                'it. The teacher never types.',
          ),
          const _Feature(
            icon: Icons.psychology_alt_rounded,
            tone: Tone.pink,
            title: 'A tutor for every student',
            body:
                'Every topic in the scheme of work becomes a guided lesson, a '
                'simulation and a quiz, in the student\'s own language.',
          ),
          const _Feature(
            icon: Icons.pie_chart_rounded,
            tone: Tone.mint,
            title: 'Coverage the head teacher can read',
            body:
                'One screen: what the class covered, who is behind, and the '
                'gap to close before the next test.',
          ),
          const _Feature(
            icon: Icons.offline_bolt_rounded,
            tone: Tone.sun,
            title: 'Works with weak data',
            body:
                'Lessons download once and run offline. Low-data mode is on '
                'by default on metered connections.',
          ),
          const _Feature(
            icon: Icons.translate_rounded,
            tone: Tone.blue,
            title: 'Clear, accessible global English',
            body:
                'Plain, welcoming explanations tailored to each learner\'s age band '
                'and club materials.',
          ),

          const SizedBox(height: C.s20),

          // --------------------------------------------------- comparison
          Text('Against what schools already spend',
              style: C.h3),
          const SizedBox(height: C.s12),
          const _Comparison(),
          const SizedBox(height: C.s20),

          // ----------------------------------------------- the call to act
          FilledButton.icon(
            onPressed: () => _showStartSheet(context),
            style: FilledButton.styleFrom(
              backgroundColor: C.blue,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 54),
            ),
            icon: const Icon(Icons.rocket_launch_rounded, size: 20),
            label: const Text('Start with one class — free'),
          ),
          const SizedBox(height: C.s10),
          Center(
            child: Text(
              'One term free. No card. Cancel in two taps.',
              style: C.labelSm.copyWith(color: mutedText),
            ),
          ),
        ],
      ),
    );
  }

  void _showStartSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _StartSheet(students: _students),
    );
  }
}

/// The price, worked out in front of the user.
class _PriceBox extends StatelessWidget {
  const _PriceBox({
    required this.classes,
    required this.students,
    required this.teacherPhones,
  });

  final int classes;
  final int students;
  final int teacherPhones;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Priced per CLASS, billed annually.
    //
    // The research changed this. Per-student-per-term pricing is a levy
    // parents can see on a school bill, and it makes the school the
    // collector — which is exactly the fight a head teacher does not
    // need. Our cost tracks CLASSES, SUBJECTS and ASSIGNMENTS, not
    // enrolment, so per-class pricing is also the honest number. And it
    // is annual, because "one term" reads as a subscription and
    // "one year" reads as a decision.
    const perClass = 25_000;
    final annualTotal = classes * perClass;

    return LeafCard(
      tone: Tone.sun,
      radius: C.rLg,
      soft: 2,
      padding: const EdgeInsets.all(C.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('YOUR PRICE THIS YEAR',
              style: C.eyebrow.copyWith(
                color: dark ? Colors.white70 : C.inkSoft,
              )),
          const SizedBox(height: C.s10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₦${_format(annualTotal)}',
                style: C.h1(38),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('per year',
                    style: C.bodySm.copyWith(
                      color: dark ? Colors.white70 : C.inkSoft,
                    )),
              ),
            ],
          ),
          const SizedBox(height: C.s4),
          Text(
            '₦${_format(perClass)} per class · $teacherPhones teacher phones '
            'included · $students students',
            style: C.bodySm.copyWith(
              color: dark ? Colors.white70 : C.inkSoft,
            ),
          ),

          const SizedBox(height: C.s16),
          const Divider(),
          const SizedBox(height: C.s12),

          // The comparison that actually persuades a principal.
          _Line(
            label: 'Clubes, per class per year',
            value: '₦${_format(perClass)}',
            highlight: true,
          ),
          _Line(
            label: 'A new exercise book (set of 3), per student',
            value: '₦3,000',
          ),
          _Line(
            label: 'One extra lesson teacher, per year',
            value: '₦150,000+',
          ),
          _Line(
            label: 'A shared exam-prep subscription, per student',
            value: '₦5,000+',
          ),
        ],
      ),
    );
  }

  static String _format(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.highlight = false});
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final checkColor = dark ? C.mint : const Color(0xFF167E5B);
    return Padding(
      padding: const EdgeInsets.only(bottom: C.s8),
      child: Row(
        children: [
          Icon(
            highlight ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 15,
            color: highlight
                ? checkColor
                : (dark ? Colors.white54 : C.muted),
          ),
          const SizedBox(width: C.s8),
          Expanded(
            child: Text(
              label,
              style: C.labelSm.copyWith(
                color: dark ? Colors.white70 : C.inkSoft,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: C.label.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: highlight
                  ? (dark ? Colors.white : C.ink)
                  : (dark ? Colors.white70 : C.inkSoft),
            ),
          ),
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({
    required this.icon,
    required this.tone,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Tone tone;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: C.s12),
      child: LeafCard(
        tone: tone,
        radius: C.rMd,
        soft: 2,
        padding: const EdgeInsets.all(C.s14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tone.base,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                size: 18,
                color: (tone == Tone.sun || tone == Tone.mint || tone == Tone.pink)
                    ? C.ink
                    : Colors.white,
              ),
            ),
            const SizedBox(width: C.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: C.h3.copyWith(fontSize: 15)),
                  const SizedBox(height: 3),
                  Text(
                    body,
                    style: C.bodySm.copyWith(
                      color: dark ? Colors.white70 : C.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Comparison extends StatelessWidget {
  const _Comparison();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final good = dark ? C.mint : const Color(0xFF167E5B);
    final bad = dark ? C.pink : const Color(0xFFB82962);
    return LeafCard(
      radius: C.rLg,
      soft: 0,
      padding: const EdgeInsets.all(C.s16),
      child: Column(
        children: [
          _CompareRow(
            a: 'Clubes',
            b: 'Extra teacher',
            iconA: Icons.check_circle_rounded,
            iconB: Icons.close_rounded,
            colorA: good,
            colorB: bad,
          ),
          const Divider(height: C.s20),
          _CompareRow(
            a: '₦25,000 / class / year',
            b: '₦150,000+ / year',
            iconA: Icons.check_circle_rounded,
            iconB: Icons.close_rounded,
            colorA: good,
            colorB: bad,
          ),
          const Divider(height: C.s20),
          _CompareRow(
            a: 'Works offline',
            b: 'Needs a teacher',
            iconA: Icons.check_circle_rounded,
            iconB: Icons.close_rounded,
            colorA: good,
            colorB: bad,
          ),
          const Divider(height: C.s20),
          _CompareRow(
            a: 'Every student, every topic',
            b: 'One student at a time',
            iconA: Icons.check_circle_rounded,
            iconB: Icons.close_rounded,
            colorA: good,
            colorB: bad,
          ),
        ],
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.a,
    required this.b,
    required this.iconA,
    required this.iconB,
    required this.colorA,
    required this.colorB,
  });

  final String a;
  final String b;
  final IconData iconA;
  final IconData iconB;
  final Color colorA;
  final Color colorB;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Icon(iconA, size: 15, color: colorA),
        const SizedBox(width: 6),
        Expanded(
          child: Text(a,
              style: C.labelSm.copyWith(
                color: dark ? Colors.white : C.ink,
                fontWeight: FontWeight.w700,
              )),
        ),
        Icon(iconB, size: 15, color: colorB),
        const SizedBox(width: 6),
        Expanded(
          child: Text(b,
              style: C.labelSm.copyWith(
                color: dark ? Colors.white70 : C.muted,
                fontWeight: FontWeight.w500,
              )),
        ),
      ],
    );
  }
}

/// The start sheet: collect just enough to begin, nothing more.
class _StartSheet extends StatefulWidget {
  const _StartSheet({required this.students});
  final int students;

  @override
  State<_StartSheet> createState() => _StartSheetState();
}

class _StartSheetState extends State<_StartSheet> {
  final _name = TextEditingController();
  final _code = TextEditingController();
  bool _agree = false;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.only(
        left: C.s16,
        right: C.s16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + C.s20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Start free for one class', style: C.h2),
          const SizedBox(height: 4),
          Text(
            'One term, one class, no card. We will help you set it up.',
            style: C.bodySm.copyWith(
              color: dark ? Colors.white54 : C.muted,
            ),
          ),
          const SizedBox(height: C.s16),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'School name',
              prefixIcon: Icon(Icons.school_rounded, size: 18),
            ),
          ),
          const SizedBox(height: C.s8),
          TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              hintText: 'Class (e.g. SS2 Physics)',
              prefixIcon: Icon(Icons.groups_rounded, size: 18),
            ),
          ),
          const SizedBox(height: C.s12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Checkbox(
                  value: _agree,
                  onChanged: (v) => setState(() => _agree = v ?? false),
                  activeColor: C.blue,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const SizedBox(width: C.s10),
              Expanded(
                child: Text(
                  'I am a teacher or administrator, and I am authorised to '
                  'start a trial for this class.',
                  style: C.bodySm.copyWith(
                    color: dark ? Colors.white70 : C.inkSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: C.s16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _agree
                  ? () {
                      final school = _name.text.trim();
                      final klass = _code.text.trim();
                      final who = [
                        if (klass.isNotEmpty) klass,
                        if (school.isNotEmpty) school,
                      ].join(' · ');
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              who.isEmpty
                                  ? 'Free term requested — we will send your class join link on WhatsApp.'
                                  : 'Free term requested for $who — join link coming on WhatsApp.',
                            ),
                          ),
                        );
                    }
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: C.blue,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 52),
              ),
              child: const Text('Start the free term'),
            ),
          ),
        ],
      ),
    );
  }
}
