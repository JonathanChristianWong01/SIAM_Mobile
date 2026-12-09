// ============================================================================
// Kelas semester ini (slide 8)
// Tiga tab: Kelas semester ini | Tugas | Arsip.
// Ringkasan semester + pencarian kelas/dosen + kartu kelas dengan progres.
// ============================================================================

import 'package:flutter/material.dart';

import '../../core/store_scope.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import 'assignment_detail.dart';
import 'class_detail.dart';

class ClassListPage extends StatefulWidget {
  final int initialTab;
  const ClassListPage({super.key, this.initialTab = 0});

  @override
  State<ClassListPage> createState() => _ClassListPageState();
}

class _ClassListPageState extends State<ClassListPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this, initialIndex: widget.initialTab);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final u = store.currentUser;
      if (u == null) return const SizedBox.shrink();
      final scheme = Theme.of(ctx).colorScheme;

      final kelasAktif = store.classesForStudent(u.id, arsip: false);
      final arsip = store.classesForStudent(u.id, arsip: true);

      // Ringkasan semester (slide 8)
      int totalMateri = 0;
      int totalTugas = 0;
      int tugasSelesai = 0;
      for (final k in kelasAktif) {
        totalMateri += store.materialsOf(k.id).length;
        final asg = store.assignmentsOf(k.id);
        totalTugas += asg.length;
        for (final a in asg) {
          if (store.mySubmission(a.id, u.id) != null) tugasSelesai++;
        }
      }
      final progres = totalTugas == 0
          ? 0.0
          : (tugasSelesai / totalTugas).clamp(0.0, 1.0).toDouble();

      // Semua tugas (tab Tugas)
      final semuaTugas = <({Assignment a, Classroom k})>[];
      for (final k in kelasAktif) {
        for (final a in store.assignmentsOf(k.id)) {
          semuaTugas.add((a: a, k: k));
        }
      }
      semuaTugas.sort((x, y) => x.a.tenggat.compareTo(y.a.tenggat));
      final q = _query.trim().toLowerCase();

      return Scaffold(
        appBar: AppBar(
          title: const Text('Kelas'),
          bottom: TabBar(
            controller: _tab,
            tabs: const [
              Tab(text: 'Semester ini'),
              Tab(text: 'Tugas'),
              Tab(text: 'Arsip'),
            ],
          ),
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Cari kelas atau dosen...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                // ---- Tab: Kelas semester ini ----
                ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    // Ringkasan semester
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Icon(Icons.insights, color: scheme.primary, size: 20),
                                const SizedBox(width: 8),
                                const Text('Ringkasan semester',
                                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                const Spacer(),
                                Text(store.currentSemester ?? '-',
                                    style: TextStyle(fontSize: 11.5, color: scheme.outline)),
                              ]),
                              const SizedBox(height: 10),
                              Row(children: [
                                _sumItem(ctx, '${kelasAktif.length}', 'Kelas'),
                                _sumItem(ctx, '$totalMateri', 'Materi'),
                                _sumItem(ctx, '$tugasSelesai/$totalTugas', 'Tugas selesai'),
                                _sumItem(ctx, '${(progres * 100).round()}%', 'Progres'),
                              ]),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progres,
                                  minHeight: 7,
                                  backgroundColor: scheme.surfaceContainerHighest,
                                ),
                              ),
                            ]),
                      ),
                    ),
                    if (kelasAktif.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: EmptyState(
                          icon: Icons.school_outlined,
                          title: 'Belum ada kelas aktif',
                          subtitle: 'Kelas diambil melalui KRS (integrasi SIAKAD).',
                        ),
                      )
                    else
                      ...kelasAktif.where((k) {
                        if (q.isEmpty) return true;
                        final course = store.courseById(k.courseId);
                        final dosen = store.userById(k.dosenId);
                        return (course?.nama.toLowerCase().contains(q) ?? false) ||
                            (course?.kode.toLowerCase().contains(q) ?? false) ||
                            (dosen?.nama.toLowerCase().contains(q) ?? false);
                      }).map((k) {
                        final course = store.courseById(k.courseId)!;
                        final dosen = store.userById(k.dosenId)!;
                        final asg = store.assignmentsOf(k.id);
                        final selesai =
                            asg.where((a) => store.mySubmission(a.id, u.id) != null).length;
                        final materi = store.materialsOf(k.id);
                        return ClassCard(
                          classroom: k,
                          course: course,
                          dosen: dosen,
                          progresTugas: asg.isEmpty ? 0 : selesai / asg.length,
                          progresMateri: materi.isEmpty ? 0 : 1.0,
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      ClassDetailPage(classroomId: k.id))),
                        );
                      }).toList(),
                  ],
                ),

                // ---- Tab: Tugas ----
                ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    if (semuaTugas.isEmpty)
                      const EmptyState(
                        icon: Icons.assignment_outlined,
                        title: 'Belum ada tugas',
                        subtitle: 'Tugas yang dibagikan dosen akan tampil di sini.',
                      )
                    else
                      ...semuaTugas
                          .where((t) =>
                      q.isEmpty ||
                          t.a.judul.toLowerCase().contains(q) ||
                          t.k.ruangan.toLowerCase().contains(q))
                          .map((t) {
                        final sub = store.mySubmission(t.a.id, u.id);
                        final course = store.courseById(t.k.courseId);
                        return Card(
                          margin:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: (sub != null
                                    ? const Color(0xFF17795A)
                                    : scheme.primary)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                sub != null ? Icons.check_circle : Icons.assignment,
                                size: 20,
                                color: sub != null
                                    ? const Color(0xFF17795A)
                                    : scheme.primary,
                              ),
                            ),
                            title: Text(t.a.judul,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 13.5)),
                            subtitle: Text(
                                '${course?.nama ?? ''} • ${assignmentTypeLabel(t.a.jenis)}'
                                    '${t.a.isGroup ? ' • Kelompok' : ''} • '
                                    '${sub != null ? (sub.status == SubmissionStatus.dinilai ? 'Sudah dinilai' : 'Sudah diserahkan') : 'Belum ada pengajuan'}',
                                style: const TextStyle(fontSize: 12)),
                            trailing: sub == null
                                ? CountDownPill(t.a.tenggat)
                                : sub.nilai != null
                                ? StatusChip('Nilai ${store.fmtScore(sub.nilai!)}',
                                color: const Color(0xFF17795A), icon: Icons.grade)
                                : const StatusChip('Menunggu nilai',
                                color: Color(0xFF946200), icon: Icons.hourglass_top),
                            onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => AssignmentDetailPage(
                                        assignmentId: t.a.id))),
                          ),
                        );
                      }).toList(),
                  ],
                ),

                // ---- Tab: Arsip ----
                ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    if (arsip.isEmpty)
                      const EmptyState(
                        icon: Icons.archive_outlined,
                        title: 'Arsip kosong',
                        subtitle: 'Kelas semester lalu akan berpindah ke sini.',
                      )
                    else
                      ...arsip.map((k) {
                        final course = store.courseById(k.courseId)!;
                        final dosen = store.userById(k.dosenId)!;
                        return ClassCard(
                          classroom: k,
                          course: course,
                          dosen: dosen,
                          badge: 'Arsip',
                          onTap: () => showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: Text(course.nama),
                              content: Text(
                                  'Kelas arsip (${k.semester}).\nDosen: ${dosen.nama}\n'
                                      'Nilai akhir: ${store.fmtScore(store.finalGrade(k.id, u.id))}'),
                              actions: [
                                FilledButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Tutup')),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                  ],
                ),
              ],
            ),
          ),
        ]),
      );
    });
  }

  Widget _sumItem(BuildContext ctx, String value, String label) {
    final scheme = Theme.of(ctx).colorScheme;
    return Expanded(
      child: Column(children: [
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        Text(label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10.5, color: scheme.outline)),
      ]),
    );
  }
}