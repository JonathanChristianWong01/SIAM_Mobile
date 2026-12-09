// ============================================================================
// Jadwal matkul lengkap (slide 4)
// Tabel Senin - Minggu: jam, kode, matkul, SKS, kelas, ruang, dosen,
// tautan materi. Hari ini diberi chip.
// ============================================================================

import 'package:flutter/material.dart';

import '../../core/store_scope.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import 'class_detail.dart';
import 'material_detail.dart';

class ScheduleFullPage extends StatelessWidget {
  const ScheduleFullPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final u = store.currentUser;
      if (u == null) return const SizedBox.shrink();
      final now = DateTime.now();
      final senin = now.subtract(Duration(days: now.weekday - 1));
      final seninHari = DateTime(senin.year, senin.month, senin.day);
      final kelas = store.classesForStudent(u.id);

      // petakan sesi per weekday
      final perHari = <int, List<_Slot>>{};
      for (final k in kelas) {
        final course = store.courseById(k.courseId);
        final dosen = store.userById(k.dosenId);
        if (course == null || dosen == null) continue;
        final semuaSesi = store.sessionsOf(k.id);
        for (int i = 0; i < k.jumlahPertemuan && i < semuaSesi.length; i++) {
          final sesi = semuaSesi[i];
          if (sesi.mulai.isBefore(seninHari) ||
              sesi.mulai.isAfter(seninHari.add(const Duration(days: 6, hours: 23)))) {
            continue;
          }
          // materi terdekat sesi ini
          final mats = store.materialsOf(k.id)
              .where((m) => m.sessionId == sesi.id)
              .toList();
          perHari.putIfAbsent(sesi.mulai.weekday, () => []).add(_Slot(
            sesi: sesi,
            k: k,
            course: course,
            dosen: dosen,
            materi: mats.isEmpty ? null : mats.first,
          ));
        }
      }
      for (final list in perHari.values) {
        list.sort((a, b) => a.sesi.mulai.compareTo(b.sesi.mulai));
      }

      return Scaffold(
        appBar: AppBar(
          title: const Text('Jadwal mata kuliah'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(28),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Minggu ${formatDatePendek(seninHari)} - ${formatDatePendek(seninHari.add(const Duration(days: 6)))}',
                style: TextStyle(fontSize: 12, color: Theme.of(ctx).colorScheme.outline),
              ),
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            for (int d = 1; d <= 7; d++)
              _HariSection(
                weekday: d,
                tanggal: seninHari.add(Duration(days: d - 1)),
                slots: perHari[d] ?? const [],
                isToday: d == now.weekday,
              ),
          ],
        ),
      );
    });
  }
}

class _Slot {
  final ClassSession sesi;
  final Classroom k;
  final Course course;
  final AppUser dosen;
  final CourseMaterial? materi;
  _Slot({required this.sesi, required this.k, required this.course,
    required this.dosen, this.materi});
}

class _HariSection extends StatelessWidget {
  final int weekday;
  final DateTime tanggal;
  final List<_Slot> slots;
  final bool isToday;
  const _HariSection({required this.weekday, required this.tanggal,
    required this.slots, required this.isToday});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: Row(children: [
          Text('${kNamaHari[weekday]}, ${tanggal.day} ${kNamaBulanPendek[tanggal.month]}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(width: 8),
          if (isToday)
            const StatusChip('Hari ini', color: Color(0xFFBC3B2E)),
          const Spacer(),
          Text('${slots.length} kuliah',
              style: TextStyle(fontSize: 11, color: scheme.outline)),
        ]),
      ),
      if (slots.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text('Tidak ada jadwal',
              style: TextStyle(fontSize: 12, color: scheme.outline)),
        )
      else
        ...slots.map((s) {
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(children: [
                Container(
                  width: 62,
                  alignment: Alignment.center,
                  child: Column(children: [
                    Text(formatTime(s.sesi.mulai),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 13)),
                    Text('P${s.sesi.ke}',
                        style: TextStyle(fontSize: 10.5, color: scheme.outline)),
                  ]),
                ),
                Container(width: 3, height: 44,
                    decoration: BoxDecoration(
                        color: avatarColor(s.dosen.avatarHue),
                        borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.course.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13)),
                    Text('${s.course.kode} • ${s.course.sks} SKS • ${s.k.kodeKelas} • ${s.k.ruangan}',
                        style: TextStyle(fontSize: 11, color: scheme.outline)),
                    Text(s.dosen.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: scheme.outline)),
                  ]),
                ),
                IconButton(
                  tooltip: 'Buka kelas',
                  icon: const Icon(Icons.menu_book, size: 20),
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => ClassDetailPage(classroomId: s.k.id))),
                ),
                IconButton(
                  tooltip: s.materi == null
                      ? 'Materi pertemuan ini belum ada'
                      : 'Tautan materi',
                  icon: Icon(Icons.link,
                      size: 20,
                      color: s.materi == null ? scheme.outlineVariant : scheme.primary),
                  onPressed: s.materi == null
                      ? null
                      : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              MaterialDetailPage(materialId: s.materi!.id))),
                ),
              ]),
            ),
          );
        }).toList(),
    ]);
  }
}