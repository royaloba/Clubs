import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/widgets/animated_logo.dart';
import '../core/widgets/game_ui.dart';
import '../models/learning_request.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../state/requests_state.dart';
import '../widgets/notification_bell.dart';

const _disciplines = [
  'Classical Physics',
  'Mathematics',
  'Computer Science',
  'Music',
  'Design',
  'Robotics',
  'Literature',
  'Biology',
  'Chemistry',
  'Business',
  'Chess',
  'Other',
];

IconData disciplineIcon(String discipline) => switch (
      discipline.toLowerCase()) {
      'classical physics' => Icons.rocket_launch_rounded,
      'mathematics' => Icons.calculate_rounded,
      'computer science' => Icons.terminal_rounded,
      'music' => Icons.music_note_rounded,
      'design' => Icons.design_services_rounded,
      'robotics' => Icons.precision_manufacturing_rounded,
      'literature' => Icons.menu_book_rounded,
      'biology' => Icons.eco_rounded,
      'chemistry' => Icons.science_rounded,
      'business' => Icons.storefront_rounded,
      'chess' => Icons.psychology_alt_rounded,
      _ => Icons.lightbulb_rounded,
    };

/// Gameified hub where students ask for topics/disciplines they want to
/// learn, mentors turn the loudest asks into clubs, and the notification
/// feed keeps everyone in the loop.
class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key, this.initialQuery, this.embedded = false});

  final String? initialQuery;
  final bool embedded;

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  static const _filters = ['All', 'Open', 'Created', 'Mine'];

  String _filter = 'All';
  String _query = '';
  bool _celebrating = false;

  late final TextEditingController _searchCtrl;
  late final TextEditingController _topicCtrl = TextEditingController();
  late final TextEditingController _whyCtrl = TextEditingController();
  String _discipline = _disciplines.first;
  String? _topicError;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialQuery?.trim() ?? '';
    _query = initial;
    _searchCtrl = TextEditingController(text: initial);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _topicCtrl.dispose();
    _whyCtrl.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ helpers
  bool _isMine(LearningRequest r, AppState app) =>
      r.requesterName == app.user.name ||
      r.supporterNames.contains('You');

  List<LearningRequest> _filtered(RequestsState st, AppState app) {
    final q = _query.trim().toLowerCase();
    return st.trending.where((r) {
      final okFilter = switch (_filter) {
        'Open' => r.status == LearningRequestStatus.open,
        'Created' => r.status == LearningRequestStatus.created,
        'Mine' => _isMine(r, app),
        _ => true,
      };
      if (!okFilter) return false;
      if (q.isEmpty) return true;
      return r.topic.toLowerCase().contains(q) ||
          r.discipline.toLowerCase().contains(q) ||
          r.why.toLowerCase().contains(q);
    }).toList();
  }

  void _showRequestForm() {
    setState(() => _celebrating = false);
    _topicCtrl.clear();
    _whyCtrl.clear();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: N.surface(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(C.rXl)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(C.s24),
                  child: _celebrating
                      ? _successBody()
                      : _formBody(sheetContext, setSheetState),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _formBody(BuildContext sheetContext, void Function(void Function()) setSheetState) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Request a topic', style: C.h2.copyWith(color: N.fg(context))),
        const SizedBox(height: C.s4),
        Text(
          'Tell the community what you want to learn — everyone hears it.',
          style: C.bodySm.copyWith(color: N.muted(context)),
        ),
        const SizedBox(height: C.s16),
        TextField(
          controller: _topicCtrl,
          autofocus: true,
          style: C.body.copyWith(color: N.fg(context)),
          decoration: const InputDecoration(
            hintText: 'e.g. Classical Physics',
          ),
        ),
        if (_topicError != null)
          Padding(
            padding: const EdgeInsets.only(top: C.s6, left: C.s12),
            child: Text(_topicError!,
                style: C.labelSm.copyWith(color: C.danger)),
          ),
        const SizedBox(height: C.s12),
        DropdownButtonFormField<String>(
          initialValue: _discipline,
          dropdownColor: N.surface(context),
          style: C.body.copyWith(color: N.fg(context)),
          decoration: const InputDecoration(hintText: 'Discipline'),
          items: [
            for (final d in _disciplines)
              DropdownMenuItem(value: d, child: Text(d)),
          ],
          onChanged: (v) {
            if (v != null) setSheetState(() => _discipline = v);
          },
        ),
        const SizedBox(height: C.s12),
        TextField(
          controller: _whyCtrl,
          maxLines: 2,
          style: C.body.copyWith(color: N.fg(context)),
          decoration: const InputDecoration(
            hintText: 'Why do you want this?',
          ),
        ),
        const SizedBox(height: C.s20),
        BouncePress(
          onTap: () async {
            if (_topicCtrl.text.trim().isEmpty) {
              setSheetState(() => _topicError = 'Give your request a topic');
              return;
            }
            setSheetState(() => _topicError = null);
            final app = context.read<AppState>();
            await context.read<RequestsState>().submit(
                  topic: _topicCtrl.text,
                  discipline: _discipline,
                  why: _whyCtrl.text,
                  requesterName: app.user.name,
                );
            setSheetState(() => _celebrating = true);
            Future.delayed(const Duration(milliseconds: 1600), () {
              if (sheetContext.mounted) Navigator.of(sheetContext).pop();
            });
          },
          child: Container(
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: N.fg(context),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text('Submit request',
                style: C.label.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: N.isDark(context) ? C.darkBg : C.paper,
                )),
          ),
        ),
        const SizedBox(height: C.s6),
        Center(
          child: Text('Offline-first · no account needed',
              style: C.labelSm.copyWith(color: N.muted(context))),
        ),
      ],
    );
  }

  Widget _successBody() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: C.s8),
        SizedBox(
          height: 140,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Positioned.fill(child: Center(child: ConfettiBurst())),
              Icon(Icons.mark_email_unread_rounded,
                  size: 56, color: C.mint),
            ],
          ),
        ),
        const SizedBox(height: C.s12),
        Text('Request sent!',
            textAlign: TextAlign.center,
            style: C.h2.copyWith(color: N.fg(context))),
        const SizedBox(height: C.s6),
        Text(
          'Everyone with the app has been notified. Supporters will pile '
          'on and a mentor can turn it into a club.',
          textAlign: TextAlign.center,
          style: C.body.copyWith(color: N.muted(context)),
        ),
        const SizedBox(height: C.s20),
      ],
    );
  }

  // ------------------------------------------------------------- mentor
  void _showCreateClubSheet(LearningRequest r) {
    final titleCtrl = TextEditingController(text: r.topic);
    bool asCourse = true;
    final app = context.read<AppState>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: N.surface(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(C.rXl)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(C.s24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Create from request',
                          style: C.h2.copyWith(color: N.fg(context))),
                      const SizedBox(height: C.s4),
                      Text(
                        '"${r.topic}" — ${r.supporters} learners asked for '
                        'this.',
                        style: C.bodySm.copyWith(color: N.muted(context)),
                      ),
                      const SizedBox(height: C.s16),
                      TextField(
                        controller: titleCtrl,
                        style: C.body.copyWith(color: N.fg(context)),
                        decoration:
                            const InputDecoration(hintText: 'Club title'),
                      ),
                      const SizedBox(height: C.s8),
                      Container(
                        decoration: BoxDecoration(
                          color: N.chip(context),
                          borderRadius: BorderRadius.circular(C.rMd),
                        ),
                        child: SwitchListTile(
                          value: asCourse,
                          onChanged: (v) => setSheetState(() => asCourse = v),
                          activeThumbColor: C.blue,
                          title: Text(asCourse ? 'Course' : 'Club',
                              style: C.label.copyWith(color: N.fg(context))),
                          subtitle: Text(
                            asCourse
                                ? 'Structured, week by week'
                                : 'Free-form study group',
                            style: C.labelSm.copyWith(color: N.muted(context)),
                          ),
                        ),
                      ),
                      const SizedBox(height: C.s16),
                      BouncePress(
                        onTap: () {
                          final title = titleCtrl.text.trim().isEmpty
                              ? r.topic
                              : titleCtrl.text.trim();
                          app.createClubFromRequest(
                            title: title,
                            category: r.discipline,
                            focus: r.why,
                            isCourse: asCourse,
                          );
                          context.read<RequestsState>().fulfill(
                                requestId: r.id,
                                clubTitle: title,
                                mentorName: app.user.name,
                              );
                          Navigator.of(sheetContext).pop();
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 4),
                              content: Text(
                                '"$title" created — requesters notified • '
                                'added to your clubs',
                              ),
                            ),
                          );
                        },
                        child: Container(
                          height: 54,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: C.blue,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text('Create & notify',
                              style: C.label.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              )),
                        ),
                      ),
                      const SizedBox(height: C.s8),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(titleCtrl.dispose);
  }

  // -------------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final st = context.watch<RequestsState>();
    final wide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: N.bg(context),
      body: SafeArea(
        child: _content(app, st, wide),
      ),
    );
  }

  Widget _content(AppState app, RequestsState st, bool wide) {
    final items = _filtered(st, app);
    final suggestions = st.suggestionsFor(app.interests);
    final openRequests = st.requests
        .where((r) => r.status == LearningRequestStatus.open)
        .toList();

    final header = _header(app);

    final mainColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heroCard(),
        const SizedBox(height: C.s20),
        GameSectionTitle(title: 'Trending requests'),
        const SizedBox(height: C.s10),
        _filterBar(),
        const SizedBox(height: C.s12),
        if (items.isEmpty)
          _emptyState()
        else
          for (final r in items) ...[
            _requestRow(r, app),
            const SizedBox(height: C.s10),
          ],
        if (!wide) ...[
          const SizedBox(height: C.s24),
          _suggestionsRail(suggestions),
        ],
        const SizedBox(height: C.s40),
      ],
    );

    final railColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (app.role == UserRole.mentor) ...[
          _mentorQueue(openRequests, app),
          const SizedBox(height: C.s16),
        ],
        _suggestionsRail(suggestions),
        const SizedBox(height: C.s40),
      ],
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: C.s20),
      child: wide
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                const SizedBox(height: C.s20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: mainColumn),
                    const SizedBox(width: C.s24),
                    SizedBox(
                      width: 320,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(),
                        child: railColumn,
                      ),
                    ),
                  ],
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                const SizedBox(height: C.s20),
                mainColumn,
              ],
            ),
    );
  }

  Widget _header(AppState app) {
    return Padding(
      padding: const EdgeInsets.only(top: C.s10),
      child: Row(
        children: [
          if (!widget.embedded) ...[
            GameIconButton(
              icon: Icons.arrow_back_rounded,
              size: 38,
              onTap: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: C.s12),
          ],
          const ClubesMark(size: 30),
          const SizedBox(width: C.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Requests', style: C.h2.copyWith(color: N.fg(context))),
                Text('Ask for a topic or mentor one',
                    style: C.labelSm.copyWith(color: N.muted(context))),
              ],
            ),
          ),
          const SizedBox(width: C.s8),
          const NotificationBell(),
        ],
      ),
    );
  }

  Widget _heroCard() {
    return Container(
      padding: const EdgeInsets.all(C.s24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [C.blue, C.blueDeep],
        ),
        borderRadius: C.leaf(C.rLg, soft: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('MISSING SOMETHING?',
              style: C.eyebrow.copyWith(color: C.sunTint)),
          const SizedBox(height: C.s6),
          Text(
            'Ask for the topic.\nThe community answers.',
            style: C.h2.copyWith(color: Colors.white, height: 1.15),
          ),
          const SizedBox(height: C.s16),
          BouncePress(
            onTap: _showRequestForm,
            child: Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: C.s24),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: C.sun,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add_circle_rounded,
                      color: C.ink, size: 22),
                  const SizedBox(width: C.s8),
                  Text('Request a topic',
                      style: C.label.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: C.ink,
                      )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterBar() {
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                for (final f in _filters) ...[
                  BouncePress(
                    onTap: () => setState(() => _filter = f),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: C.s14, vertical: C.s8),
                      decoration: BoxDecoration(
                        color: _filter == f ? N.fg(context) : N.chip(context),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        f,
                        style: C.label.copyWith(
                          color:
                              _filter == f ? (N.isDark(context) ? C.darkBg : C.paper) : N.muted(context),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: C.s8),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: C.s8),
        SizedBox(
          width: 144,
          height: 38,
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            style: C.label.copyWith(color: N.fg(context)),
            textAlignVertical: TextAlignVertical.center,
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search_rounded, size: 18, color: N.muted(context)),
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 34, minHeight: 34),
              suffixIcon: _query.isEmpty
                  ? null
                  : GestureDetector(
                      onTap: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                      child: Icon(Icons.close_rounded,
                          size: 16, color: N.muted(context)),
                    ),
              suffixIconConstraints:
                  const BoxConstraints(minWidth: 28, minHeight: 28),
              isDense: true,
              filled: true,
              fillColor: N.chip(context),
              contentPadding: EdgeInsets.zero,
              hintText: 'Search',
              hintStyle: C.labelSm.copyWith(color: N.muted(context)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.all(C.s32),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: N.card(context),
        borderRadius: C.leaf(C.rLg),
        border: Border.all(color: N.line(context)),
      ),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, size: 36, color: N.muted(context)),
          const SizedBox(height: C.s8),
          Text('Nothing matches yet',
              style: C.label.copyWith(color: N.muted(context))),
          const SizedBox(height: C.s4),
          Text('Try another filter — or be the first to ask.',
              style: C.bodySm.copyWith(color: N.muted(context))),
        ],
      ),
    );
  }

  Widget _statusPill(LearningRequest r) {
    final (bg, fg) = switch (r.status) {
      LearningRequestStatus.open => (
          N.isDark(context) ? C.sunTintDeep : C.sunTint,
          N.isDark(context) ? C.sun : C.ink
        ),
      LearningRequestStatus.planned => (
          N.isDark(context) ? C.blueTintDeep : C.blueTint,
          N.isDark(context) ? C.blueTint : C.blueDeep
        ),
      LearningRequestStatus.created => (
          N.isDark(context) ? C.mintTintDeep : C.mintTint,
          N.isDark(context) ? C.mint : C.ink
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: C.s10, vertical: C.s4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(r.statusLabel,
          style: C.labelSm.copyWith(color: fg, fontWeight: FontWeight.w700)),
    );
  }

  Widget _requestRow(LearningRequest r, AppState app) {
    final mine = r.supporterNames.contains('You');
    final pips = (r.supporters / 8).round().clamp(1, 5);
    // Any student or teacher can step up and mentor an open community request.
    final isMentor = app.role != UserRole.parent;

    return Container(
      padding: const EdgeInsets.all(C.s16),
      decoration: BoxDecoration(
        color: N.card(context),
        borderRadius: C.leaf(C.rLg),
        border: Border.all(color: N.line(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: N.chip(context),
              borderRadius: C.leaf(C.rMd, soft: 2),
            ),
            child: Icon(disciplineIcon(r.discipline),
                size: 22, color: N.fg(context)),
          ),
          const SizedBox(width: C.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(r.topic,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: C.h3.copyWith(
                              color: N.fg(context), fontSize: 16.5)),
                    ),
                    const SizedBox(width: C.s8),
                    _statusPill(r),
                  ],
                ),
                if (r.why.isNotEmpty) ...[
                  const SizedBox(height: C.s4),
                  Text(r.why,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: C.bodySm.copyWith(color: N.muted(context))),
                ],
                const SizedBox(height: C.s8),
                Row(
                  children: [
                    Text('${r.supporters} want this',
                        style: C.labelSm.copyWith(color: N.fg(context))),
                    const SizedBox(width: C.s10),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ProgressPips(total: 5, done: pips),
                      ),
                    ),
                  ],
                ),
                if (r.status == LearningRequestStatus.created &&
                    r.createdClubTitle != null) ...[
                  const SizedBox(height: C.s8),
                  Row(
                    children: [
                      Icon(Icons.celebration_rounded,
                          size: 16,
                          color: N.isDark(context)
                              ? C.mint
                              : const Color(0xFF167E5B)),
                      const SizedBox(width: C.s6),
                      Expanded(
                        child: Text(
                          'Now a club: ${r.createdClubTitle}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: C.labelSm.copyWith(color: N.fg(context)),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: C.s12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              BouncePress(
                onTap: mine ? null : () => context.read<RequestsState>().support(r.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: C.s12, vertical: C.s8),
                  decoration: BoxDecoration(
                    color: mine ? N.chip(context) : C.pink,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    mine ? 'Supported' : '+1 Support',
                    style: C.labelSm.copyWith(
                      color: mine ? N.muted(context) : C.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              if (isMentor &&
                  r.status == LearningRequestStatus.open) ...[
                const SizedBox(height: C.s8),
                BouncePress(
                  onTap: () => _showCreateClubSheet(r),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: C.s12, vertical: C.s8),
                    decoration: BoxDecoration(
                      color: N.fg(context),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text('＋ Create club',
                        style: C.labelSm.copyWith(
                          fontWeight: FontWeight.w800,
                          color: N.isDark(context) ? C.darkBg : C.paper,
                        )),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _mentorQueue(List<LearningRequest> open, AppState app) {
    return Container(
      padding: const EdgeInsets.all(C.s16),
      decoration: BoxDecoration(
        color: N.card(context),
        borderRadius: C.leaf(C.rLg),
        border: Border.all(color: N.line(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: GameSectionTitle(title: 'Mentor queue'),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: C.s10, vertical: C.s2),
                decoration: BoxDecoration(
                  color: C.pinkTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text('${open.length} open',
                    style: C.labelSm.copyWith(color: C.ink)),
              ),
            ],
          ),
          const SizedBox(height: C.s10),
          if (open.isEmpty)
            Text('Queue is clear — nice work.',
                style: C.bodySm.copyWith(color: N.muted(context)))
          else
            for (final r in open.take(3)) ...[
              Row(
                children: [
                  Icon(disciplineIcon(r.discipline),
                      size: 18, color: N.muted(context)),
                  const SizedBox(width: C.s8),
                  Expanded(
                    child: Text(r.topic,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: C.label.copyWith(color: N.fg(context))),
                  ),
                  Text('${r.supporters}',
                      style: C.labelSm.copyWith(color: N.muted(context))),
                  const SizedBox(width: C.s8),
                  BouncePress(
                    onTap: () => _showCreateClubSheet(r),
                    child: Icon(Icons.arrow_forward_rounded,
                        size: 18, color: N.fg(context)),
                  ),
                ],
              ),
              if (r != open.last) const SizedBox(height: C.s10),
            ],
        ],
      ),
    );
  }

  Widget _suggestionsRail(List<LearningRequest> suggestions) {
    final primary = Theme.of(context).colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const GameSectionTitle(title: 'Suggested for you'),
        const SizedBox(height: C.s10),
        if (suggestions.isEmpty)
          Container(
            padding: const EdgeInsets.all(C.s16),
            decoration: BoxDecoration(
              color: N.card(context),
              borderRadius: C.leaf(C.rLg),
              border: Border.all(color: N.line(context)),
            ),
            child: Text(
              'Pick a few interests and we\u2019ll match open requests to '
              'you.',
              style: C.bodySm.copyWith(color: N.muted(context)),
            ),
          )
        else
          for (final r in suggestions) ...[
            BouncePress(
              onTap: () {
                _searchCtrl.text = r.topic;
                setState(() {
                  _filter = 'All';
                  _query = r.topic;
                });
              },
              child: Container(
                padding: const EdgeInsets.all(C.s14),
                decoration: BoxDecoration(
                  color: N.card(context),
                  borderRadius: C.leaf(C.rLg, soft: 2),
                  border: Border.all(color: N.line(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: N.chip(context),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(disciplineIcon(r.discipline),
                              size: 18, color: N.fg(context)),
                        ),
                        const SizedBox(width: C.s10),
                        Expanded(
                          child: Text(r.topic,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: C.label.copyWith(
                                  color: N.fg(context), fontSize: 14.5)),
                        ),
                        Text('${r.supporters} want this',
                            style: C.labelSm.copyWith(color: N.muted(context))),
                      ],
                    ),
                    const SizedBox(height: C.s6),
                    Row(
                      children: [
                        Icon(Icons.interests_rounded, size: 14, color: primary),
                        const SizedBox(width: C.s6),
                        Expanded(
                          child: Text(
                            'Matches your interest in ${r.discipline}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: C.labelSm.copyWith(color: N.muted(context)),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            size: 16, color: N.muted(context)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: C.s10),
          ],
      ],
    );
  }
}
