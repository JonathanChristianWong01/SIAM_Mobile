// ============================================================================
// Di dalam kelas (slide 8): tiga tab Kursus (materi & tugas), Peserta, Nilai.
// ============================================================================

import 'package:flutter/material.dart';

import '../../core/store_scope.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';
import 'assignment_detail.dart';
import 'material_detail.dart';
import 'notes_center.dart';

class ClassDetailPage extends StatelessWidget {
  final String classroomId;
  const ClassDetailPage({super.key, required this.classroomId});

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final k = store.classroomById(classroomId);
      if (k == null) {
        return const Scaffold(body: Center(child: Text('Kelas tidak ditemukan')));
      }
      final course = store.courseById(k.courseId)!;
      final dosen = store.userById(k.dosenId)!;
      final u = store.currentUser;
      final scheme = Theme.of(ctx).colorScheme;

      return DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(course.nama, style: const TextStyle(fontSize: 16)),
                Text('${course.kode} • ${course.sks} SKS • Kelas ${k.kodeKelas}',
                    style: TextStyle(fontSize: 11, color: scheme.outline, fontWeight: FontWeight.normal)),
              ],
            ),
            bottom: TabBar(tabs: const [
              Tab(text: 'Kursus'),
              Tab(text: 'Peserta'),
              Tab(text: 'Nilai'),
            ]),
          ),
          body: TabBarView(children: [
            _KursusTab(classroom: k, dosen: dosen),
            _PesertaTab(classroom: k, currentStudentId: u?.id ?? ''),
            if (u != null) _NilaiTab(classroom: k, studentId: u.id) else const SizedBox.shrink(),
          ]),
        ),
      );
    });
  }
}

// ---------------------------------------------------------------------------
// Tab Kursus: materi + tugas + pengumuman
// ---------------------------------------------------------------------------

class _KursusTab extends StatelessWidget {
  final Classroom classroom;
  final AppUser dosen;
  const _KursusTab({required this.classroom, required this.dosen});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final u = store.currentUser;
    if (u == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;

    final materi = store.materialsOf(classroom.id);
    final tugas = store.assignmentsOf(classroom.id);
    final pengumuman = store.announcementsOf(classroom.id);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // Header dosen
        ListTile(
          leading: Avatar(user: dosen),
          title: Text(dosen.nama, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(
              'Dosen pengampu${dosen.gelar != null ? ' • ${dosen.gelar}' : ''}'),
        ),
        const Divider(indent: 16, endIndent: 16),

        if (pengumuman.isNotEmpty) ...[
          const SectionHeader('Pengumuman'),
          ...pengumuman.take(2).map((p) => Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            color: const Color(0xFFEFF6FF),
            child: ListTile(
              leading: const Icon(Icons.campaign, color: Color(0xFF1D4E9E)),
              title: Text(p.judul,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              subtitle: Text(p.isi, style: const TextStyle(fontSize: 12)),
              trailing: Text(timeAgo(p.waktu),
                  style: TextStyle(fontSize: 10.5, color: scheme.outline)),
            ),
          )),
        ],

        const SectionHeader('Materi'),
        if (materi.isEmpty)
          const _Empty('Belum ada materi di kelas ini.')
        else
          ...materi.map((m) => Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ListTile(
              leading: Icon(
                m.tipe == 'pdf' ? Icons.picture_as_pdf : Icons.description,
                color: m.tipe == 'pdf'
                    ? const Color(0xFFBC3B2E)
                    : const Color(0xFF1D4E9E),
              ),
              title: Text(m.judul,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              subtitle: Text(formatDatePendek(m.tanggal),
                  style: const TextStyle(fontSize: 11.5)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => MaterialDetailPage(materialId: m.id))),
            ),
          )),

        const SectionHeader('Tugas'),
        if (tugas.isEmpty)
          const _Empty('Belum ada tugas di kelas ini.')
        else
          ...tugas.map((a) {
            final sub = store.mySubmission(a.id, u.id);
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: Icon(
                  sub != null ? Icons.check_circle : Icons.assignment,
                  color: sub != null ? const Color(0xFF17795A) : scheme.primary,
                ),
                title: Text(a.judul,
                    style:
                    const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                subtitle: Text(
                    '${assignmentTypeLabel(a.jenis)}${a.isGroup ? ' • Kelompok' : ''} • '
                        'Tenggat ${formatDatePendek(a.tenggat)} • ${countdown(a.tenggat)}',
                    style: const TextStyle(fontSize: 11.5)),
                trailing: sub == null
                    ? null
                    : sub.status == SubmissionStatus.dinilai
                    ? StatusChip('Nilai ${store.fmtScore(sub.nilai ?? 0)}',
                    color: const Color(0xFF17795A))
                    : const StatusChip('Terkirim', color: Color(0xFF2C6BB2)),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => AssignmentDetailPage(assignmentId: a.id))),
              ),
            );
          }).toList(),

        const SectionHeader('Catatan saya di kelas ini'),
        Builder(builder: (ctx) {
          final notes = store.notesOfClassroom(u.id, classroom.id);
          return Column(children: [
            if (notes.isEmpty)
              const _Empty('Belum ada catatan. Buat dari materi atau tombol Note di beranda.')
            else
              ...notes.map((n) => Card(
                margin:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.edit_note, color: Color(0xFF946200)),
                  title: Text(n.judul,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: Text(n.teks.isEmpty ? '(kosong)' : n.teks,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5)),
                  onTap: () => Navigator.push(
                      ctx,
                      MaterialPageRoute(
                          builder: (_) => NoteEditorPage(note: n))),
                ),
              )),
          ]);
        }),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Tab Peserta
// ---------------------------------------------------------------------------

class _PesertaTab extends StatelessWidget {
  final Classroom classroom;
  final String currentStudentId;
  const _PesertaTab({required this.classroom, required this.currentStudentId});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final scheme = Theme.of(context).colorScheme;
    final peserta = store.studentsOf(classroom.id);
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: peserta.length,
      itemBuilder: (c, i) {
        final m = peserta[i];
        final persen = store.attendancePercent(classroom.id, m.id);
        return ListTile(
          leading: Avatar(user: m, size: 38),
          title: Text(m.nama,
              style: TextStyle(
                  fontSize: 13.5,
                  fontWeight:
                  m.id == currentStudentId ? FontWeight.w800 : FontWeight.w500)),
          subtitle: Text('Kehadiran: ${persen.toStringAsFixed(0)}%',
              style: const TextStyle(fontSize: 11.5)),
          trailing: m.id == currentStudentId
              ? const StatusChip('Anda', color: Color(0xFF1D4E9E))
              : Text('Alpa: ${_alpaOf(store, classroom.id, m.id)}',
              style: TextStyle(fontSize: 11, color: scheme.outline)),
        );
      },
    );
  }

  int _alpaOf(SiamStore store, String classroomId, String studentId) {
    int n = 0;
    for (final s in store.sessionsOf(classroomId)) {
      final a = store.attendanceFor(s.id, studentId);
      if (a != null && a.status == AttendanceStatus.alpa) n++;
    }
    return n;
  }
}

// ---------------------------------------------------------------------------
// Tab Nilai (mahasiswa): komponen + akhir
// ---------------------------------------------------------------------------

class _NilaiTab extends StatelessWidget {
  final Classroom classroom;
  final String studentId;
  const _NilaiTab({required this.classroom, required this.studentId});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final scheme = Theme.of(context).colorScheme;
    final akhir = store.finalGrade(classroom.id, studentId);
    final items = store.gradesOf(classroom.id, studentId);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // Kartu nilai akhir
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: SIAM.navy,
          ),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Nilai akhir (terbobot RPS)',
                    style: const TextStyle(
                        color: Color(0xD9FFFFFF),
                        fontSize: 12,
                        letterSpacing: 0.2)),
                const SizedBox(height: 2),
                Text(akhir > 0 ? store.fmtScore(akhir) : 'Belum ada',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        fontFeatures: [FontFeature.tabularFigures()])),
                Text(
                    akhir >= 60 ? 'Status: LULUS' : akhir > 0 ? 'Status: belum mencapai KKTM 60' : '',
                    style: const TextStyle(
                        color: Color(0xD9FFFFFF), fontSize: 11.5)),
              ]),
            ),
            const Icon(Icons.workspace_premium,
                size: 42, color: Color(0x59FFFFFF)),
          ]),
        ),

        const SectionHeader('Bobot komponen (dinormalisasi)'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              for (final k in GradeComponent.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    SizedBox(
                        width: 60,
                        child: Text(gradeComponentLabel(k),
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (classroom.skema.weightOf(k) / 40).clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: scheme.surfaceContainerHighest,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                        width: 52,
                        child: Text('${classroom.skema.weightOf(k).toStringAsFixed(2).replaceAll('.', ',')}%',
                            style: const TextStyle(fontSize: 11.5), textAlign: TextAlign.end)),
                  ]),
                ),
              const Divider(height: 16),
              Text(
                'Bobot mentah ${classroom.skema.tugas.toStringAsFixed(0)}/'
                    '${classroom.skema.kuis.toStringAsFixed(0)}/'
                    '${classroom.skema.uts.toStringAsFixed(0)}/'
                    '${classroom.skema.uas.toStringAsFixed(0)}/'
                    '${classroom.skema.absen.toStringAsFixed(0)} '
                    '(total ${classroom.skema.total.toStringAsFixed(0)}) disetarakan menjadi 100% (slide 15).',
                style: TextStyle(fontSize: 11, color: scheme.outline, height: 1.4),
              ),
            ]),
          ),
        ),

        const SectionHeader('Rincian nilai'),
        if (items.isEmpty)
          const _Empty('Nilai akan tampil setelah dosen menilai tugas/kuis.')
        else
          Card(
            child: Column(children: items.map((g) {
              return ListTile(
                dense: true,
                title: Text(g.label.isEmpty ? gradeComponentLabel(g.komponen) : g.label,
                    style: const TextStyle(fontSize: 13)),
                subtitle: Text(gradeComponentLabel(g.komponen),
                    style: const TextStyle(fontSize: 11)),
                trailing: Text(store.fmtScore(g.skor),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              );
            }).toList()),
          ),

        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Nilai belum lengkap diperlakukan nol pada perhitungan produksi; '
                'di demo ini hanya komponen yang sudah ada yang dihitung (DEC05).',
            style: TextStyle(fontSize: 11, color: scheme.outline, height: 1.4),
          ),
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  final String text;
  const _Empty(this.text);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Row(children: [
        Icon(Icons.info_outline, size: 18, color: scheme.outline),
        const SizedBox(width: 8),
        Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 12, color: scheme.outline, height: 1.35))),
      ]),
    );
  }
}