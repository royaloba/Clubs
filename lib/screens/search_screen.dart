import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import 'club_card.dart';
import 'club_detail_screen.dart';

/// Filter-driven club search. Every filter maps to a field the mentor
/// actually sets, so a search result is never a dead end.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  String _category = 'All';
  String _price = 'Any';
  bool _onlySpots = false;

  static const _priorityCategories = [
    'Biomedical Engineering',
    'Mechatronics',
    'Aerospace Engineering',
    'AI Engineering',
  ];

  List<String> _categoriesFor(List<Club> clubs) {
    final present = clubs.map((c) => c.category).where((c) => c.isNotEmpty).toSet();
    final ordered = <String>['All'];
    for (final p in _priorityCategories) {
      if (present.remove(p)) ordered.add(p);
    }
    final rest = present.toList()..sort();
    ordered.addAll(rest);
    return ordered;
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<Club> _filter(List<Club> all) {
    final q = _query.text.trim().toLowerCase();
    return all.where((c) {
      if (_category != 'All' && c.category != _category) return false;
      if (_price == 'Free' && !c.isFree) return false;
      if (_price == 'Paid' && c.isFree) return false;
      if (_onlySpots && c.isFull) return false;
      if (q.isEmpty) return true;
      return c.title.toLowerCase().contains(q) ||
          c.focus.toLowerCase().contains(q) ||
          c.category.toLowerCase().contains(q) ||
          c.mentor.name.toLowerCase().contains(q) ||
          c.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final categories = _categoriesFor(state.clubs);
    final results = _filter(state.clubs);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search'),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          children: [
            // ---------------------------------------------------------- head
            Padding(
              padding: const EdgeInsets.fromLTRB(C.s16, C.s8, C.s16, 0),
              child: TextField(
                controller: _query,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Try "robot" or "aerospace"',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _query.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _query.clear();
                            setState(() {});
                          },
                        ),
                ),
              ),
            ),

            // ------------------------------------------------------- filters
            const SizedBox(height: C.s12),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: C.s16),
                children: [
                  _FilterChip(
                    label: 'Category: $_category',
                    active: _category != 'All',
                    onTap: () => _pickCategory(categories),
                  ),
                  const SizedBox(width: C.s8),
                  _FilterChip(
                    label: 'Price: $_price',
                    active: _price != 'Any',
                    onTap: () => setState(() {
                      _price = _price == 'Any'
                          ? 'Free'
                          : (_price == 'Free' ? 'Paid' : 'Any');
                    }),
                  ),
                  const SizedBox(width: C.s8),
                  _FilterChip(
                    label: 'Has space',
                    active: _onlySpots,
                    icon: Icons.event_seat_rounded,
                    onTap: () => setState(() => _onlySpots = !_onlySpots),
                  ),
                ],
              ),
            ),

            const SizedBox(height: C.s12),

            // ------------------------------------------------------- results
            Expanded(
              child: results.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No clubs match',
                      body: 'Try removing a filter or a different word.',
                      action: OutlinedButton(
                        onPressed: () {
                          _query.clear();
                          setState(() {
                            _category = 'All';
                            _price = 'Any';
                            _onlySpots = false;
                          });
                        },
                        child: const Text('Clear all filters'),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                          C.s16, C.s12, C.s16, C.s24),
                      itemCount: results.length,
                      separatorBuilder: (_, _) => const SizedBox(height: C.s12),
                      itemBuilder: (context, i) {
                        final club = results[i];
                        return ClubCard(
                          club: club,
                          index: i,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ClubDetailScreen(clubId: club.id),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCategory(List<String> categories) async {
    final scheme = Theme.of(context).colorScheme;
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(C.s16, 0, C.s16, C.s8),
              child: Row(
                children: [
                  Text('Category',
                      style: C.h2.copyWith(color: scheme.onSurface)),
                ],
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: categories.length,
                itemBuilder: (context, i) {
                  final c = categories[i];
                  return ListTile(
                    title: Text(c, style: C.body.copyWith(color: scheme.onSurface)),
                    trailing: c == _category
                        ? Icon(Icons.check_rounded, color: scheme.primary)
                        : null,
                    onTap: () => Navigator.of(ctx).pop(c),
                  );
                },
              ),
            ),
            const SizedBox(height: C.s8),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _category = picked);
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Material(
      color: active ? C.blue : (dark ? C.darkCard : C.surface),
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: C.s14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active
                  ? C.blue
                  : (dark ? C.darkLineStrong : C.lineStrong),
              width: 1.4,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: active ? Colors.white : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: C.label.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
