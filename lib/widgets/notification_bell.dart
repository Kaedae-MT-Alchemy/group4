import 'package:flutter/material.dart';

import '../employer/employer_models.dart';
import '../employer/employer_service.dart';
import '../theme/app_theme.dart';

/// Bell icon with an unread count. Opens the latest notifications
/// (payment confirmed, order shipped, course approved, new enquiry...).
///
/// Who the messages are for:
///  - [adminFeed] true  : alerts for every administrator
///  - [uid] not empty   : a staff member's own messages
///  - otherwise         : messages for the login [email]
///
/// [onSelect] receives the item's `link` (for example "payments") so the
/// app can open the matching screen.
class NotificationBell extends StatelessWidget {
  final String email;
  final String uid;
  final bool adminFeed;
  final void Function(String link)? onSelect;

  const NotificationBell({
    super.key,
    this.email = '',
    this.uid = '',
    this.adminFeed = false,
    this.onSelect,
  });

  Stream<List<NotificationRecord>> _stream() {
    final s = EmployerService.instance;
    if (adminFeed) return s.adminNotifications();
    if (uid.isNotEmpty) return s.notificationsForUid(uid);
    return s.notificationsFor(email);
  }

  @override
  Widget build(BuildContext context) {
    if (!adminFeed && uid.isEmpty && email.isEmpty) return const SizedBox.shrink();
    return StreamBuilder<List<NotificationRecord>>(
      stream: _stream(),
      builder: (context, snap) {
        final list = snap.data ?? const <NotificationRecord>[];
        final shown = list.take(8).toList();
        final unread = list.where((n) => !n.read).toList();

        return PopupMenuButton<int>(
          tooltip: 'Notifications',
          offset: const Offset(0, 48),
          constraints: const BoxConstraints(minWidth: 300, maxWidth: 360),
          onSelected: (i) {
            if (i >= 0 && i < shown.length) onSelect?.call(shown[i].link);
          },
          onOpened: () {
            // Opening the list counts as reading it.
            for (final n in unread) {
              EmployerService.instance.markRead(n.id).catchError((_) {});
            }
          },
          icon: Badge(
            isLabelVisible: unread.isNotEmpty,
            label: Text('${unread.length}'),
            child: const Icon(Icons.notifications_none_rounded,
                color: AppTheme.darkText),
          ),
          itemBuilder: (context) {
            if (shown.isEmpty) {
              return const [
                PopupMenuItem<int>(
                  enabled: false,
                  child: Text('No notifications yet'),
                ),
              ];
            }
            return [
              for (var i = 0; i < shown.length; i++)
                PopupMenuItem<int>(
                  value: i,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shown[i].title,
                        style: TextStyle(
                          fontWeight:
                              shown[i].read ? FontWeight.w600 : FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        shown[i].body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.greyText),
                      ),
                    ],
                  ),
                ),
            ];
          },
        );
      },
    );
  }
}
