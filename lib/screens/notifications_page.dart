import 'package:flutter/material.dart';

import '../core/store_scope.dart';
import '../core/utils.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/common.dart';
import 'student/class_detail.dart';
import 'student/assignment_detail.dart';

/// UC12 - Notifikasi & pengumuman: unik + status baca.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  IconData _iconFor(NotifKind k) => switch (k) {
    NotifKind.tugasBaru => Icons.assignment_add,
    NotifKind.nilaiMasuk => Icons.grade,
    NotifKind.izin => Icons.event_available,
    NotifKind.banding => Icons.gavel,
    NotifKind.pengumuman => Icons.campaign,
    NotifKind.sistem => Icons.info_outline,
  };

  Color _colorFor(NotifKind k) => switch (k) {
    NotifKind.tugasBaru => const Color(0xFFD97706),
    NotifKind.nilaiMasuk => const Color(0xFF0E9F6E),
    NotifKind.izin => const Color(0xFF2563EB),
    NotifKind.banding => const Color(0xFF7C3AED),
    NotifKind.pengumuman => const Color(0xFF1E5AA8),
    NotifKind.sistem => const Color(0xFF6B7280),
  };

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final u = store.currentUser;
      if (u == null) return const SizedBox.shrink();
      final list = store.notificationsOf(u.id);
      final unread = store.unreadCount(u.id);

      return Scaffold(
        appBar: AppBar(
          title: const Text('Notifikasi'),
          actions: [
            if (unread > 0)
              TextButton(
                onPressed: () => store.markAllRead(u.id),
                child: const Text('Tandai semua'),
              ),
          ],
        ),
        body: list.isEmpty
            ? const EmptyState(
          icon: Icons.notifications_none,
          title: 'Belum ada notifikasi',
          subtitle: 'Notifikasi tugas, nilai, izin, dan pengumuman '
              'akan tampil di sini secara real-time.',
        )
            : ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: list.length,
          separatorBuilder: (_, __) => const Divider(height: 1, indent: 70),
          itemBuilder: (c, i) {
            final n = list[i];
            final color = _colorFor(n.kind);
            return ListTile(
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_iconFor(n.kind), color: color, size: 21),
              ),
              title: Row(children: [
                Expanded(
                  child: Text(n.judul,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                          n.isRead ? FontWeight.w500 : FontWeight.w800)),
                ),
                if (!n.isRead)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                        color: color, shape: BoxShape.circle),
                  ),
              ]),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(n.pesan,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5)),
                const SizedBox(height: 2),
                Text('${notifKindLabel(n.kind)} • ${timeAgo(n.waktu)}',
                    style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(c).colorScheme.outline)),
              ]),
              isThreeLine: true,
              onTap: () {
                store.markNotificationRead(n.id);
                _openTarget(c, store, n);
              },
            );
          },
        ),
      );
    });
  }

  void _openTarget(BuildContext c, SiamStore store, AppNotification n) {
    final a = store.assignmentById(n.refId ?? '');
    if (a != null) {
      Navigator.push(
          c,
          MaterialPageRoute(
              builder: (_) => AssignmentDetailPage(assignmentId: a.id)));
      return;
    }
    if (n.classroomId != null) {
      Navigator.push(
          c,
          MaterialPageRoute(
              builder: (_) => ClassDetailPage(classroomId: n.classroomId!)));
    }
  }
}