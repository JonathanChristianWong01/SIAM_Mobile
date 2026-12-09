// ============================================================================
// Beranda Dosen (User 2 - slide 12 & 17)
// Hanya menampilkan kelas yang diampu. Ringkasan "yang perlu ditindak":
// izin masuk, banding masuk, pengumpulan belum dinilai.
// ============================================================================

import 'package:flutter/material.dart';

import '../../core/store_scope.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import 'lecturer_class.dart';

class LecturerHomePage extends StatelessWidget {
  const LecturerHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final dosen = store.activeDosen;
      if (dosen == null) return const SizedBox.shrink();
      final scheme = Theme.of(ctx).colorScheme;
      final kelas = store.classesForDosen(dosen.id);
      final impersonating = store.impersonatedDosenId != null &&
          store.currentUser?.role == Role.mahasiswa;

      // ringkasan tindakan
      final izinMenunggu = store.izinForDosen(dosen.id)
          .where((p) => p.status == RequestStatus.menunggu)
          .length;
      final bandingMenunggu = store.bandingForDosen(dosen.id)
          .where((p) => p.status == RequestStatus.menunggu)
          .length;
      int belumDinilai = 0;
      for (final k in kelas) {
        for (final a in store.assignmentsOf(k.id)) {
          for (final s in store.submissionsOfAssignment(a.id)) {
            if (s.status == SubmissionStatus.diserahkan) belumDinilai++;
          }
        }
      }

      return Scaffold(
        body: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: const BoxDecoration(
                color: SIAM.navy,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Avatar(user: dosen, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(labelSapaan(),
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
                        Text(dosen.nama,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w900)),
                        Text('Dosen • NIDN ${dosen.nidn ?? dosen.username}',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.75), fontSize: 11.5)),
                      ]),
                    ),
                    if (impersonating)
                      TextButton(
                        onPressed: () => store.exitDosenMode(),
                        style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: Colors.white.withValues(alpha: 0.15)),
                        child: const Text('Keluar dari siam dosen',
                            style: TextStyle(fontSize: 11.5)),
                      ),
                  ]),
                  const SizedBox(height: 14),
                  Row(children: [
                    _stat(ctx, Colors.white, '$izinMenunggu', 'Izin masuk', Icons.event_available),
                    _stat(ctx, Colors.white, '$bandingMenunggu', 'Banding', Icons.gavel),
                    _stat(ctx, Colors.white, '$belumDinilai', 'Belum dinilai', Icons.grading),
                    _stat(ctx, Colors.white, '${kelas.length}', 'Kelas diampu', Icons.co_present),
                  ]),
                ]),
              ),
            ),

            const SectionHeader('Kelas yang diampu'),
            if (kelas.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: EmptyState(
                  icon: Icons.co_present_outlined,
                  title: 'Belum ada kelas',
                  subtitle: 'Penugasan kelas diatur oleh admin/BAAK (master data).',
                ),
              )
            else
              ...kelas.map((k) {
                final course = store.courseById(k.courseId);
                final jumlahPeserta = store.studentsOf(k.id).length;
                return ClassCard(
                  classroom: k,
                  course: course!,
                  dosen: dosen,
                  progresTugas: 1.0,
                  progresMateri: store.materialsOf(k.id).isEmpty ? 0 : 1.0,
                  badge: '$jumlahPeserta mahasiswa',
                  onTap: () => Navigator.push(
                      ctx,
                      MaterialPageRoute(
                          builder: (_) =>
                              LecturerClassPage(classroomId: k.id))),
                );
              }).toList(),

            // Jadwal mengajar hari ini (usulan blueprint)
            const SectionHeader('Jadwal mengajar terdekat'),
            Builder(builder: (c2) {
              final now = DateTime.now();
              final items = <({ClassSession s, Classroom k, String chip})>[];
              for (final k in kelas) {
                for (final s in store.sessionsOf(k.id)) {
                  if (s.mulai.isAfter(now) &&
                      s.mulai.isBefore(now.add(const Duration(days: 14)))) {
                    final chip = isSameDay(s.mulai, now)
                        ? 'Hari ini'
                        : '${kNamaHari[s.mulai.weekday]}';
                    items.add((s: s, k: k, chip: chip));
                    if (items.length >= 4) break;
                  }
                }
              }
              items.sort((a, b) => a.s.mulai.compareTo(b.s.mulai));
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text('Tidak ada pertemuan dalam 14 hari ke depan.',
                      style: TextStyle(fontSize: 12.5, color: scheme.outline)),
                );
              }
              return Column(
                children: items
                    .take(4)
                    .map((t) {
                  final course = store.courseById(t.k.courseId);
                  return Card(
                    margin:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: ListTile(
                      dense: true,
                      leading: StatusChip(t.chip, color: scheme.primary),
                      title: Text(
                          '${course?.nama ?? ''} - pertemuan ke-${t.s.ke}',
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                      subtitle: Text(
                          '${formatDatePendek(t.s.mulai)} • ${formatTime(t.s.mulai)} • ${t.k.ruangan}',
                          style: const TextStyle(fontSize: 11.5)),
                      onTap: () => Navigator.push(
                          c2,
                          MaterialPageRoute(
                              builder: (_) => LecturerClassPage(
                                  classroomId: t.k.id, initialTab: 1))),
                    ),
                  );
                })
                    .toList(),
              );
            }),
          ],
        ),
      );
    });
  }

  Widget _stat(BuildContext ctx, Color color, String value, String label, IconData icon) {
    return Expanded(
      child: Column(children: [
        Icon(icon, color: color.withValues(alpha: 0.9), size: 18),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
        Text(label,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 9.5)),
      ]),
    );
  }
}