// ============================================================================
// Halaman tugas (slide 9):
// status pengajuan, status penilaian, hitung mundur tenggat, lampiran dosen,
// lampiran berkas wajib, komentar pribadi ke dosen, tombol serahkan.
// ============================================================================

import 'package:flutter/material.dart';

import '../../core/store_scope.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';
import 'submit_page.dart';

class AssignmentDetailPage extends StatelessWidget {
  final String assignmentId;
  const AssignmentDetailPage({super.key, required this.assignmentId});

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final a = store.assignmentById(assignmentId);
      if (a == null) {
        return const Scaffold(body: Center(child: Text('Tugas tidak ditemukan')));
      }
      final asg = a;
      final u = store.currentUser;
      if (u == null) return const SizedBox.shrink();
      final k = store.classroomById(asg.classroomId);
      final course = k == null ? null : store.courseById(k.courseId);
      final dosen = k == null ? null : store.userById(k.dosenId);
      final sub = store.mySubmission(asg.id, u.id);
      final scheme = Theme.of(ctx).colorScheme;

      final comments = store.commentsOf(asg.id);

      return Scaffold(
        appBar: AppBar(title: Text(assignmentTypeLabel(asg.jenis))),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 90),
          children: [
            // ---- Header ----
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  StatusChip(assignmentTypeLabel(asg.jenis), color: scheme.primary,
                      icon: Icons.assignment),
                  const SizedBox(width: 6),
                  if (asg.isGroup)
                    const StatusChip('Kelompok', color: Color(0xFF6D4FC2), icon: Icons.group),
                  const SizedBox(width: 6),
                  CountDownPill(asg.tenggat),
                ]),
                const SizedBox(height: 10),
                Text(asg.judul,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(
                    '${course?.nama ?? ''} • ${dosen?.nama ?? ''}',
                    style: TextStyle(color: scheme.outline, fontSize: 13)),
                Text('Tenggat: ${formatDatePanjang(asg.tenggat)} • ${formatTime(asg.tenggat)}',
                    style: TextStyle(color: scheme.outline, fontSize: 12)),
                if (asg.deskripsi.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Text(asg.deskripsi,
                        style: const TextStyle(height: 1.5, fontSize: 13)),
                  ),
                ],
              ]),
            ),

            // ---- Lampiran dosen ----
            if (asg.lampiranDosen.isNotEmpty) ...[
              const SectionHeader('Lampiran dosen'),
              ...asg.lampiranDosen.map((f) => Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    f.toLowerCase().endsWith('.pdf')
                        ? Icons.picture_as_pdf
                        : Icons.attach_file,
                    color: const Color(0xFFBC3B2E),
                  ),
                  title: Text(f, style: const TextStyle(fontSize: 13)),
                  trailing: TextButton.icon(
                    onPressed: () => toast(ctx,
                        'Demo: berkas "$f" diunduh dari storage privat.'),
                    icon: const Icon(Icons.download, size: 18),
                    label: const Text('Unduh'),
                  ),
                ),
              )),
            ],

            // ---- Status pengajuan (slide 9) ----
            const SectionHeader('Pengajuan saya'),
            if (sub == null)
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    const Icon(Icons.hourglass_empty, color: Color(0xFF946200)),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text('Belum ada pengajuan. Minimal satu berkas wajib '
                          'dilampirkan sebelum diserahkan.',
                          style: TextStyle(fontSize: 12.5)),
                    ),
                  ]),
                ),
              )
            else ...[
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(
                        sub.dibatalkan ? Icons.cancel : Icons.check_circle,
                        color: sub.dibatalkan
                            ? scheme.outline
                            : const Color(0xFF17795A),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        sub.dibatalkan
                            ? 'Pengajuan dibatalkan'
                            : 'Sudah diserahkan',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                      const Spacer(),
                      if (sub.status == SubmissionStatus.dinilai)
                        StatusChip('Dinilai', color: const Color(0xFF17795A), icon: Icons.grade)
                      else
                        const StatusChip('Menunggu penilaian',
                            color: Color(0xFF946200), icon: Icons.hourglass_top),
                    ]),
                    const SizedBox(height: 6),
                    Text('Waktu server: ${formatDatePanjang(sub.waktuSubmit)} • ${formatTime(sub.waktuSubmit)}',
                        style: TextStyle(fontSize: 12, color: scheme.outline)),
                    const SizedBox(height: 8),
                    if (sub.berkas.isNotEmpty) ...[
                      const Text('Berkas:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ...sub.berkas.map((f) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(children: [
                          const Icon(Icons.insert_drive_file, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                              child: Text(f,
                                  style: const TextStyle(fontSize: 12.5))),
                        ]),
                      )),
                      const SizedBox(height: 6),
                    ],
                    if (sub.keterangan.isNotEmpty) ...[
                      const Text('Keterangan:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Text(sub.keterangan, style: const TextStyle(fontSize: 12.5)),
                      const SizedBox(height: 6),
                    ],
                    // rincian kelompok (UC09)
                    if (sub.kind == GroupSubmitKind.kelompok) ...[
                      const Divider(height: 14),
                      _GroupBreakdown(sub: sub, store: store),
                    ],
                    // status penilaian (slide 9)
                    if (sub.status == SubmissionStatus.dinilai && sub.nilai != null) ...[
                      const Divider(height: 14),
                      Row(children: [
                        const Text('Nilai: ',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        Text(store.fmtScore(sub.nilai!),
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF17795A))),
                        const SizedBox(width: 6),
                        if (sub.kind == GroupSubmitKind.kelompok)
                          Expanded(
                            child: Text('(nilai kelompok dihitung dari kontribusi)',
                                style: TextStyle(
                                    fontSize: 10.5, color: scheme.outline)),
                          ),
                      ]),
                    ],
                  ]),
                ),
              ),
              if (!sub.dibatalkan && sub.status != SubmissionStatus.dinilai)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Center(
                    child: TextButton.icon(
                      onPressed: () async {
                        final ok = await showConfirm(ctx,
                            title: 'Batalkan pengajuan?',
                            message: 'Pengajuan yang sudah dinilai tidak dapat '
                                'dibatalkan. Yakin?',
                            confirmLabel: 'Batalkan',
                            danger: true);
                        if (!ok) return;
                        final err = store.withdrawSubmission(sub.id, u.id);
                        if (err != null) {
                          toast(ctx, err, error: true);
                        } else {
                          toast(ctx, 'Pengajuan dibatalkan. Anda bisa mengumpulkan ulang.');
                        }
                      },
                      icon: const Icon(Icons.undo, size: 18),
                      label: const Text('Batalkan pengajuan'),
                      style: TextButton.styleFrom(foregroundColor: const Color(0xFFBC3B2E)),
                    ),
                  ),
                ),
            ],

            // ---- Komentar pribadi ke dosen (UC11 / slide 9) ----
            const SectionHeader('Komentar pribadi ke dosen'),
            if (comments.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text('Tanya tanpa grup - pesan hanya Anda dan dosen yang lihat.',
                    style: TextStyle(fontSize: 12, color: scheme.outline)),
              )
            else
              ...comments.map((c) {
                final fromMe = c.fromUserId == u.id;
                final sender = store.userById(c.fromUserId);
                return Align(
                  alignment: fromMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(ctx).size.width * 0.78),
                    margin: EdgeInsets.fromLTRB(16, 4, 16, fromMe ? 0 : 4),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: fromMe ? const Color(0xFF1D4E9E) : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(12),
                        topRight: const Radius.circular(12),
                        bottomLeft: Radius.circular(fromMe ? 12 : 4),
                        bottomRight: Radius.circular(fromMe ? 4 : 12),
                      ),
                      border: fromMe ? null : Border.all(color: scheme.outlineVariant),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (!fromMe && sender != null)
                        Text(sender.nama,
                            style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1D4E9E))),
                      Text(c.pesan,
                          style: TextStyle(
                              fontSize: 13,
                              color: fromMe ? Colors.white : Colors.black87,
                              height: 1.35)),
                      const SizedBox(height: 2),
                      Text(timeAgo(c.waktu),
                          style: TextStyle(
                              fontSize: 9.5,
                              color: fromMe
                                  ? Colors.white70
                                  : scheme.outline)),
                    ]),
                  ),
                );
              }),
          ],
        ),

        // ---- Input komentar + tombol serahkan ----
        bottomNavigationBar: _BottomBar(
          assignment: asg,
          hasSubmission: sub != null && !sub.dibatalkan,
          onSend: (pesan) => store.addAssignmentComment(asg.id, u.id, pesan),
          onSubmit: () async {
            final res = await Navigator.push(
              ctx,
              MaterialPageRoute(
                  builder: (_) => SubmitPage(
                      assignmentId: asg.id, canReuseGroups: true)),
            );
            if (res == true && ctx.mounted) {
              toast(ctx, 'Pengajuan terkirim. Dosen akan menilai.');
            }
          },
          onCancel: sub == null || sub.dibatalkan
              ? null
              : () async {
            final ok = await showConfirm(ctx,
                title: 'Batalkan pengajuan?',
                message: 'Setelah dinilai tidak dapat dibatalkan.',
                confirmLabel: 'Batalkan',
                danger: true);
            if (!ok) return;
            final err = store.withdrawSubmission(sub.id, u.id);
            toast(ctx, err ?? 'Pengajuan dibatalkan.', error: err != null);
          },
        ),
      );
    });
  }
}

class _GroupBreakdown extends StatelessWidget {
  final Submission sub;
  final SiamStore store;
  const _GroupBreakdown({required this.sub, required this.store});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final n = sub.kontribusi.length;
    final ideal = n == 0 ? 100.0 : 100.0 / n;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Kontribusi anggota (ideal ${(ideal).toStringAsFixed(1)}%/orang):',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      ...sub.kontribusi.map((c) {
        final m = store.userById(c.studentId);
        final kurang = ideal - c.persen;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(
              child: Text(
                '${m?.nama ?? c.studentId}${c.keterangan.isEmpty ? '' : ' - ${c.keterangan}'}',
                style: const TextStyle(fontSize: 12),
              ),
            ),
            Text('${c.persen.toStringAsFixed(0)}%',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: kurang > 0
                        ? const Color(0xFFBC3B2E)
                        : const Color(0xFF17795A))),
            if (kurang > 0) ...[
              const SizedBox(width: 4),
              Text('(pengurangan ${(sub.nilai != null ? (kurang).toStringAsFixed(2) : '?')})',
                  style: const TextStyle(fontSize: 10, color: Color(0xFFBC3B2E))),
            ],
          ]),
        );
      }).toList(),
      Text(
        'Skema dScore: skor = dasar - selisih kontribusi di bawah ideal (slide 14).',
        style: TextStyle(fontSize: 10, color: scheme.outline),
      ),
    ]);
  }
}

class _BottomBar extends StatefulWidget {
  final Assignment assignment;
  final bool hasSubmission;
  final ValueChanged<String> onSend;
  final VoidCallback onSubmit;
  final VoidCallback? onCancel;

  const _BottomBar({
    required this.assignment,
    required this.hasSubmission,
    required this.onSend,
    required this.onSubmit,
    this.onCancel,
  });

  @override
  State<_BottomBar> createState() => _BottomBarState();
}

class _BottomBarState extends State<_BottomBar> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8),
          ],
        ),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _ctrl,
              decoration: const InputDecoration(
                hintText: 'Komentar pribadi ke dosen...',
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onSubmitted: (v) {
                if (v.trim().isEmpty) return;
                widget.onSend(v);
                _ctrl.clear();
              },
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: () {
              if (_ctrl.text.trim().isEmpty) return;
              widget.onSend(_ctrl.text);
              _ctrl.clear();
            },
            icon: const Icon(Icons.send, size: 18),
            tooltip: 'Kirim komentar',
          ),
          const SizedBox(width: 6),
          if (!widget.hasSubmission)
            FilledButton(
              onPressed: widget.onSubmit,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              child: Text(widget.assignment.isGroup ? 'Kelompok & serahkan' : 'Serahkan'),
            )
          else
            const SizedBox.shrink(),
        ]),
      ),
    );
  }
}