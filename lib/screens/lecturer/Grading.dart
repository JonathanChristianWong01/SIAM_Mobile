// ============================================================================
// Menilai tugas (slide 14 / UC10)
// - Hanya yang sudah dikumpulkan yang bisa dinilai.
// - Tugas kelompok: dosen menilai sekali (ketua); anggota dengan kontribusi
//   >= rata-rata (100/n) mendapat nilai sama, kurang dikurangi selisihnya.
// - Setelah dinilai: nilai tampil di sisi mahasiswa + notifikasi (real-time).
// ============================================================================

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

import '../../core/store_scope.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';

class GradingPage extends StatelessWidget {
  final String assignmentId;
  const GradingPage({super.key, required this.assignmentId});

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final a = store.assignmentById(assignmentId);
      if (a == null) {
        return const Scaffold(body: Center(child: Text('Tugas tidak ditemukan')));
      }
      final asg = a;
      final k = store.classroomById(asg.classroomId);
      final course = k == null ? null : store.courseById(k.courseId);
      final subs = store.submissionsOfAssignment(asg.id);
      final peserta = k == null ? <AppUser>[] : store.studentsOf(k.id);
      final scheme = Theme.of(ctx).colorScheme;

      return Scaffold(
        appBar: AppBar(title: Text('Penilaian - ${asg.judul}')),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${course?.nama ?? ''} • ${assignmentTypeLabel(asg.jenis)}'
                        '${asg.isGroup ? ' • Kelompok' : ''}',
                        style: TextStyle(fontSize: 12, color: scheme.outline)),
                    const SizedBox(height: 4),
                    Text('${subs.length} dari ${peserta.length} mahasiswa telah mengumpulkan',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    Text('Tenggat ${formatDatePanjang(asg.tenggat)}',
                        style: TextStyle(fontSize: 12, color: scheme.outline)),
                  ]),
                ),
              ),
            ),
            if (subs.isEmpty)
              const EmptyState(
                icon: Icons.inbox,
                title: 'Belum ada pengumpulan',
                subtitle: 'Tugas bisa dinilai setelah mahasiswa mengumpulkan.',
              ),
            ...subs.map((s) => _SubmissionCard(sub: s, store: store, assignment: asg)),
            if (peserta.length > subs.length) ...[
              const SectionHeader('Belum mengumpulkan'),
              ...peserta.where((p) =>
              !subs.any((s) =>
              s.studentId == p.id ||
                  s.groupLeaderId == p.id ||
                  s.kontribusi.any((c) => c.studentId == p.id))).map((p) => ListTile(
                dense: true,
                leading: Avatar(user: p, size: 32),
                title: Text(p.nama, style: const TextStyle(fontSize: 12.5)),
                trailing: const StatusChip('Belum', color: Color(0xFF9CA3AF)),
              )),
            ],
          ],
        ),
      );
    });
  }
}

class _SubmissionCard extends StatefulWidget {
  final Submission sub;
  final SiamStore store;
  final Assignment assignment;
  const _SubmissionCard({required this.sub, required this.store, required this.assignment});

  @override
  State<_SubmissionCard> createState() => _SubmissionCardState();
}

class _SubmissionCardState extends State<_SubmissionCard> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _nilai() async {
    final v = double.tryParse(_ctrl.text.replaceAll(',', '.'));
    if (v == null || v < 0 || v > 100) {
      toast(context, 'Nilai harus angka 0-100.', error: true);
      return;
    }
    final isGroup = widget.sub.kind == GroupSubmitKind.kelompok;
    final ok = await showConfirm(
      context,
      title: isGroup ? 'Nilai kelompok?' : 'Nilai pengumpulan?',
      message: isGroup
          ? 'Nilai dasar ${v.toStringAsFixed(0)} dihitung per anggota dengan '
          'rumus kontribusi (slide 14). Nilai langsung tampil di sisi '
          'mahasiswa + notifikasi.'
          : 'Nilai ${v.toStringAsFixed(2)} akan tersimpan dan langsung terlihat '
          'oleh mahasiswa.',
      confirmLabel: 'Nilai',
    );
    if (!ok) return;
    widget.store.gradeSubmission(
        widget.sub.id, v, widget.store.activeDosen?.id ?? '');
    if (mounted) {
      toast(context, 'Nilai tersimpan - mahasiswa menerima notifikasi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = widget.sub;
    final isGroup = s.kind == GroupSubmitKind.kelompok;
    final scheme = Theme.of(context).colorScheme;

    final nama = isGroup
        ? 'Kelompok ${store.groupsOfAssignment(widget.assignment.id)
        .where((g) => g.id == s.groupId)
        .map((g) => g.nama)
        .firstOrNull ?? '(kelompok)'}'
        : (store.userById(s.studentId ?? '')?.nama ?? 'Mahasiswa');
    final avatarUser = isGroup
        ? store.userById(s.groupLeaderId ?? '')
        : store.userById(s.studentId ?? '');

    final n = s.kontribusi.length;
    final ideal = n == 0 ? 100.0 : 100.0 / n;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (avatarUser != null) Avatar(user: avatarUser, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(nama,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                Text('Diserahkan ${formatDatePendek(s.waktuSubmit)} • ${formatTime(s.waktuSubmit)}',
                    style: TextStyle(fontSize: 11, color: scheme.outline)),
              ]),
            ),
            if (s.status == SubmissionStatus.dinilai)
              StatusChip('Dinilai: ${store.fmtScore(s.nilai ?? 0)}',
                  color: const Color(0xFF17795A), icon: Icons.grade),
          ]),
          const SizedBox(height: 8),
          if (s.berkas.isNotEmpty)
            Wrap(spacing: 6, runSpacing: 6, children: s.berkas
                .map((f) => StatusChip(f.split('/').last,
                color: const Color(0xFF1D4E9E), icon: Icons.attach_file))
                .toList()),
          if (s.keterangan.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('"${s.keterangan}"',
                style: TextStyle(
                    fontSize: 12, color: scheme.outline, fontStyle: FontStyle.italic)),
          ],
          if (isGroup && s.kontribusi.isNotEmpty) ...[
            const Divider(height: 16),
            Text('Kontribusi (ideal ${ideal.toStringAsFixed(1)}%/orang):',
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
            ...s.kontribusi.map((c) {
              final m = store.userById(c.studentId);
              final skorAnggota = s.nilai == null
                  ? null
                  : (ideal - c.persen <= 0
                  ? s.nilai!
                  : (s.nilai! - (ideal - c.persen)).clamp(0, 100));
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(children: [
                  Expanded(
                    child: Text('${m?.nama ?? c.studentId} - ${c.persen.toStringAsFixed(0)}%'
                        '${c.keterangan.isEmpty ? '' : ' (${c.keterangan})'}',
                        style: const TextStyle(fontSize: 11.5)),
                  ),
                  if (skorAnggota != null)
                    Text('=> ${skorAnggota.toStringAsFixed(2)}',
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: skorAnggota >= (s.nilai ?? 0)
                                ? const Color(0xFF17795A)
                                : const Color(0xFFBC3B2E))),
                ]),
              );
            }).toList(),
            Text('dScore = max(0, dasar - selisih kontribusi < ideal), 2 desimal.',
                style: TextStyle(fontSize: 10, color: scheme.outline)),
          ],
          const SizedBox(height: 10),
          Row(children: [
            SizedBox(
              width: 110,
              child: TextField(
                controller: _ctrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'Nilai (0-100)',
                  hintText: s.nilai?.toStringAsFixed(0) ?? '85',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _nilai,
                icon: const Icon(Icons.grade, size: 18),
                label: Text(s.status == SubmissionStatus.dinilai
                    ? 'Ubah nilai'
                    : 'Nilai sekarang'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}