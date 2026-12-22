import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/widgets/game_ui.dart';
import '../models/learning_request.dart';
import '../screens/requests_screen.dart';
import '../state/requests_state.dart';

/// The bell in the app header: bounce button + unread badge, tap opens the
/// notification feed as a rounded bottom sheet.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) {
    final st = context.watch<RequestsState>();
    final unread = st.unreadCount;
    return GameIconButton(
      icon: Icons.notifications_rounded,
      size: size,
      badge: unread,
      onTap: () => _openFeed(context),
    );
  }

  void _openFeed(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: N.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(C.rXl)),
      ),
      isScrollControlled: true,
      builder: (sheetContext) {
        return Consumer<RequestsState>(
          builder: (context, state, _) {
            final items = state.notifications;
            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(sheetContext).size.height * 0.62,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(C.s20, C.s16, C.s20, C.s8),
                      child: Row(
                        children: [
                          Text('Notifications', style: C.h3.copyWith(color: N.fg(context))),
                          const Spacer(),
                          if (state.unreadCount > 0)
                            GestureDetector(
                              onTap: state.markAllRead,
                              child: Padding(
                                padding: const EdgeInsets.all(C.s4),
                                child: Text('Mark all read',
                                    style: C.label.copyWith(color: C.blue)),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Divider(color: N.line(context), height: 1),
                    if (items.isEmpty)
                      Expanded(
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.notifications_none_rounded,
                                  size: 40, color: N.muted(context)),
                              const SizedBox(height: C.s8),
                              Text('All quiet for now',
                                  style: C.body.copyWith(color: N.muted(context))),
                            ],
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: C.s8),
                          itemCount: items.length,
                          separatorBuilder: (_, _) =>
                              Divider(color: N.line(context), height: 1, indent: 68),
                          itemBuilder: (context, i) {
                            final n = items[i];
                            return _NotificationTile(
                              notification: n,
                              onTap: () =>
                                  _onNotificationTap(context, sheetContext, n),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _onNotificationTap(
    BuildContext context,
    BuildContext sheetContext,
    AppNotification n,
  ) {
    context.read<RequestsState>().markRead(n.id);
    final navigates = n.kind == NotificationKind.requestFulfilled ||
        n.kind == NotificationKind.suggestedClub;
    if (navigates) {
      Navigator.of(sheetContext).pop();
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const RequestsScreen()),
      );
    }
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  String get _timeLabel {
    final d = DateTime.now().difference(notification.createdAt);
    if (d.inMinutes < 1) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final n = notification;
    return ListTile(
      onTap: onTap,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: C.s20, vertical: C.s2),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: N.chip(context),
          shape: BoxShape.circle,
        ),
        child: Icon(n.icon, size: 22, color: N.fg(context)),
      ),
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              n.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: C.label.copyWith(
                color: N.fg(context),
                fontWeight: n.read ? FontWeight.w600 : FontWeight.w800,
              ),
            ),
          ),
          Text(_timeLabel, style: C.labelSm.copyWith(color: N.muted(context))),
          if (!n.read) ...[
            const SizedBox(width: C.s6),
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: C.pink,
              ),
            ),
          ],
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: C.s2),
        child: Text(
          n.body,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: C.bodySm.copyWith(color: N.muted(context)),
        ),
      ),
    );
  }
}
