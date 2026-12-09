// ============================================================================
// Kehadiran, izin, dan pengaduan absen (slide 11 + UC03/04/05)
// - Ringkasan: hadir, izin, sakit, alpa, sisa jatah (batas 4 alpa).
// - Riwayat per pertemuan + tombol absen (kode dinamis) saat sesi berlangsung.
// - Izin saya (status + balasan dosen) & ajukan izin baru.
// - Banding saya & ajukan banding (alpa -> hadir/izin/sakit bila diterima).
// ============================================================================

import 'package:flutter/material.dart';

import '../../core/store_scope.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';

class AttendanceCenterPage extends StatelessWidget {
  const AttendanceCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final u = store.currentUser;
      if (u == null) return const SizedBox.shrink();
      final scheme = Theme.of(ctx).colorScheme;

      // Kumpulkan semua sesi mahasiswa (urut waktu)
      final semuaSesi = <ClassSession>[];
      for (final k in store.classesForStudent(u.id)) {
        semuaSesi.addAll(store.sessionsOf(k.id));
      }
      semuaSesi.sort((a, b) => a.mulai.compareTo(b.mulai));

      int hadir = 0, izin = 0, sakit = 0, alpa = 0;
      final riwayat = <({ClassSession s, Attendance? a, Classroom k})>[];
      for (final s in semuaSesi) {
        final k = store.classroomById(s.classroomId);
        if (k == null) continue;
        final a = store.attendanceFor(s.id, u.id);
        riwayat.add((s: s, a: a, k: k));
        if (a != null) {
          switch (a.status) {
            case AttendanceStatus.hadir:
              hadir++;
            case AttendanceStatus.izin:
              izin++;
            case AttendanceStatus.sakit:
              sakit++;
            case AttendanceStatus.alpa:
              alpa++;
          }
        }
      }
      final sisaJatah = maxAlpa - alpa;

      final izinSaya = store.izinOfStudent(u.id);
      final bandingSaya = store.bandingOfStudent(u.id);

      return DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Kehadiran & Izin'),
            bottom: const TabBar(tabs: [
              Tab(text: 'Riwayat'),
              Tab(text: 'Izin'),
              Tab(text: 'Banding'),
            ]),
          ),
          body: TabBarView(children: [
            // ---- Riwayat ----
            ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(children: [
                      Row(children: [
                        _stat(ctx, 'Hadir', hadir, const Color(0xFF17795A)),
                        _stat(ctx, 'Izin', izin, const Color(0xFF2C6BB2)),
                        _stat(ctx, 'Sakit', sakit, const Color(0xFF946200)),
                        _stat(ctx, 'Alpa', alpa, const Color(0xFFBC3B2E)),
                      ]),
                      const Divider(height: 20),
                      Row(children: [
                        Icon(
                          sisaJatah <= 1
                              ? Icons.warning_amber_rounded
                              : Icons.shield_outlined,
                          color: sisaJatah <= 1
                              ? const Color(0xFFBC3B2E)
                              : const Color(0xFF17795A),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            sisaJatah > 0
                                ? 'Sisa jatah ketidakhadiran: $sisaJatah dari $maxAlpa '
                                '(batas kebijakan kehadiran).'
                                : 'Jatah ketidakhadiran habis ($alpa/$maxAlpa).',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ]),
                    ]),
                  ),
                ),
                const SectionHeader('Per pertemuan'),
                ...riwayat.where((r) => r.s.mulai.isBefore(DateTime.now())).map((r) {
                  final course = store.courseById(r.k.courseId);
                  final a = r.a;
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
                    child: ListTile(
                      dense: true,
                      leading: a == null
                          ? const Icon(Icons.help_outline, color: Color(0xFF9CA3AF))
                          : AttendanceBadge(a.status),
                      title: Text(
                          '${course?.nama ?? ''} - pertemuan ke-${r.s.ke}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                      subtitle: Text(formatDatePendek(r.s.mulai),
                          style: const TextStyle(fontSize: 11)),
                      trailing: _RiwayatTrailing(session: r.s, status: a?.status),
                    ),
                  );
                }).toList(),
              ],
            ),

            // ---- Izin ----
            ListView(
              padding: const EdgeInsets.only(bottom: 80),
              children: [
                if (izinSaya.isEmpty)
                  const EmptyState(
                    icon: Icons.event_available_outlined,
                    title: 'Belum ada pengajuan izin',
                    subtitle: 'Izin diajukan dari kartu jadwal sampai 1 jam '
                        'sebelum kelas dan dibalas dosen.',
                  )
                else
                  ...izinSaya.map((p) {
                    final s = store.sessionById(p.sessionId);
                    final k = store.classroomById(p.classroomId);
                    final course = k == null ? null : store.courseById(k.courseId);
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                              child: Text(
                                  '${course?.nama ?? ''} - pertemuan ke-${s?.ke ?? '?'}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800, fontSize: 13)),
                            ),
                            StatusChip(requestStatusLabel(p.status),
                                color: p.status == RequestStatus.diterima
                                    ? const Color(0xFF17795A)
                                    : p.status == RequestStatus.ditolak
                                    ? const Color(0xFFBC3B2E)
                                    : const Color(0xFF946200)),
                          ]),
                          const SizedBox(height: 4),
                          Text('${permissionTypeLabel(p.tipe)} • ${formatDatePendek(p.waktuAjukan)}',
                              style: TextStyle(fontSize: 11.5, color: scheme.outline)),
                          const SizedBox(height: 6),
                          Text(p.alasan, style: const TextStyle(fontSize: 12.5, height: 1.4)),
                          if (p.lampiran.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text('Lampiran: ${p.lampiran.join(', ')}',
                                  style: TextStyle(fontSize: 11, color: scheme.outline)),
                            ),
                          if (p.balasanDosen != null && p.balasanDosen!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFBBF7D0)),
                              ),
                              child: Text('Balasan dosen: ${p.balasanDosen}',
                                  style: const TextStyle(fontSize: 12)),
                            ),
                          ],
                        ]),
                      ),
                    );
                  }).toList(),
              ],
            ),

            // ---- Banding ----
            ListView(
              padding: const EdgeInsets.only(bottom: 80),
              children: [
                if (bandingSaya.isEmpty)
                  const EmptyState(
                    icon: Icons.gavel_outlined,
                    title: 'Belum ada pengaduan absen',
                    subtitle: 'Lupa absen? Ajukan banding dengan alasan - jika '
                        'dosen menerima, alpa berubah menjadi hadir/izin/sakit.',
                  )
                else
                  ...bandingSaya.map((b) {
                    final s = store.sessionById(b.sessionId);
                    final k = s == null ? null : store.classroomById(s.classroomId);
                    final course = k == null ? null : store.courseById(k.courseId);
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                              child: Text(
                                  '${course?.nama ?? ''} - pertemuan ke-${s?.ke ?? '?'}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800, fontSize: 13)),
                            ),
                            StatusChip(requestStatusLabel(b.status),
                                color: b.status == RequestStatus.diterima
                                    ? const Color(0xFF17795A)
                                    : b.status == RequestStatus.ditolak
                                    ? const Color(0xFFBC3B2E)
                                    : const Color(0xFF946200)),
                          ]),
                          const SizedBox(height: 6),
                          Text(b.alasan, style: const TextStyle(fontSize: 12.5, height: 1.4)),
                          if (b.status == RequestStatus.diterima && b.putusanStatus != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: AttendanceBadge(b.putusanStatus!),
                            ),
                          if (b.balasanDosen != null && b.balasanDosen!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text('Balasan dosen: ${b.balasanDosen}',
                                  style: TextStyle(fontSize: 11.5, color: scheme.outline)),
                            ),
                        ]),
                      ),
                    );
                  }).toList(),
              ],
            ),
          ]),

          // Builder menyediakan context yang berada DI DALAM
          // DefaultTabController. AnimatedBuilder memperbarui FAB ketika tab
          // berubah, tanpa memanggil DefaultTabController.of(context) dari
          // context AttendanceCenterPage yang berada di luarnya.
          floatingActionButton: Builder(
            builder: (tabContext) {
              final tabs = DefaultTabController.of(tabContext);
              return AnimatedBuilder(
                animation: tabs,
                builder: (context, _) {
                  if (tabs.index == 1) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 60),
                      child: FloatingActionButton.extended(
                        onPressed: () => _ajukanIzin(ctx, store, u.id),
                        icon: const Icon(Icons.add),
                        label: const Text('Ajukan izin'),
                      ),
                    );
                  }
                  if (tabs.index == 2) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 60),
                      child: FloatingActionButton.extended(
                        onPressed: () => _ajukanBanding(ctx, store, u.id),
                        icon: const Icon(Icons.gavel),
                        label: const Text('Ajukan banding'),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              );
            },
          ),
        ),
      );
    });
  }

  Widget _stat(BuildContext ctx, String label, int v, Color color) {
    return Expanded(
      child: Column(children: [
        Text('$v',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
        Text(label,
            style: TextStyle(
                fontSize: 11,
                color: Theme.of(ctx).colorScheme.outline)),
      ]),
    );
  }

  Future<void> _ajukanIzin(BuildContext ctx, SiamStore store, String studentId) async {
    // pilih sesi mendatang yang masih boleh diajukan izin
    final kelas = store.classesForStudent(studentId);
    final opsi = <({ClassSession s, Classroom k})>[];
    for (final k in kelas) {
      for (final s in store.sessionsOf(k.id)) {
        if (s.mulai.isAfter(DateTime.now())) opsi.add((s: s, k: k));
      }
    }
    if (opsi.isEmpty) {
      toast(ctx, 'Tidak ada sesi mendatang.', error: true);
      return;
    }
    final dipilih = await showModalBottomSheet<({ClassSession s, Classroom k})>(
      context: ctx,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Pilih pertemuan yang tidak Anda hadiri',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
            ...opsi.map((o) {
              final course = store.courseById(o.k.courseId);
              final can = store.canSubmitIzin(o.s);
              return ListTile(
                leading: Icon(can ? Icons.event_available : Icons.lock_clock,
                    color: can ? const Color(0xFF17795A) : const Color(0xFFBC3B2E)),
                title: Text('${course?.nama ?? ''} - pertemuan ke-${o.s.ke}',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                subtitle: Text(
                    '${formatDatePanjang(o.s.mulai)} • ${rentangWaktu(o.s.mulai, o.k.durasiMenit)}'
                        '${can ? '' : ' (jendela izin tertutup)'}',
                    style: const TextStyle(fontSize: 11.5)),
                onTap: can ? () => Navigator.pop(c, o) : null,
              );
            }).toList(),
          ],
        ),
      ),
    );
    if (dipilih == null) return;
    if (!ctx.mounted) return;

    final hasil = await showModalBottomSheet<_IzinHasil>(
      context: ctx,
      isScrollControlled: true,
      builder: (c) => _FormIzin(
        item: (session: dipilih.s, classroom: dipilih.k),
        submit: (tipe, alasan, lampiran) => store.submitIzin(
          classroomId: dipilih.k.id,
          sessionId: dipilih.s.id,
          studentId: studentId,
          tipe: tipe,
          alasan: alasan,
          lampiran: lampiran,
        ),
      ),
    );
    if (hasil?.error == null && hasil != null && ctx.mounted) {
      toast(ctx, 'Izin terkirim ke dosen.');
    } else if (hasil?.error != null && ctx.mounted) {
      toast(ctx, hasil!.error!, error: true);
    }
  }

  Future<void> _ajukanBanding(BuildContext ctx, SiamStore store, String studentId) async {
    // sesi alpa / tanpa catatan yang belum dibanding
    final kelas = store.classesForStudent(studentId);
    final opsi = <ClassSession>[];
    for (final k in kelas) {
      for (final s in store.sessionsOf(k.id)) {
        if (s.mulai.isAfter(DateTime.now())) continue;
        final a = store.attendanceFor(s.id, studentId);
        final sudah = store.data.appeals.any((b) =>
        b.sessionId == s.id && b.studentId == studentId);
        if (sudah) continue;
        if (a == null || a.status == AttendanceStatus.alpa) opsi.add(s);
      }
    }
    if (opsi.isEmpty) {
      toast(ctx, 'Tidak ada sesi alpa yang bisa dibanding.', error: true);
      return;
    }

    // Langkah 1: pilih pertemuan
    final s = await showModalBottomSheet<ClassSession>(
      context: ctx,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Banding pertemuan mana?',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
            ...opsi.map((sesi) => ListTile(
              leading: const Icon(Icons.gavel, color: Color(0xFF6D4FC2)),
              title: Text(_labelSesi(store, sesi),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              onTap: () => Navigator.pop(c, sesi),
            )),
          ],
        ),
      ),
    );
    if (s == null || !ctx.mounted) return;

    // Langkah 2: alasan (min 10 karakter)
    final ctrl = TextEditingController();
    final alasan = await showDialog<String>(
      context: ctx,
      builder: (c) => AlertDialog(
        title: const Text('Alasan banding'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_labelSesi(store, s),
              style: TextStyle(fontSize: 12.5, color: Theme.of(c).colorScheme.outline)),
          const SizedBox(height: 10),
          TextField(
            controller: ctrl,
            maxLines: 3,
            autofocus: true,
            decoration: const InputDecoration(
                labelText: 'Alasan (min. 10 karakter)',
                hintText: 'Contoh: lupa presensi karena sedang presentasi...'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(c, ctrl.text.trim()),
            child: const Text('Kirim banding'),
          ),
        ],
      ),
    );
    if (alasan == null || !ctx.mounted) return;
    final err =
    store.submitBanding(sessionId: s.id, studentId: studentId, alasan: alasan);
    if (err != null) {
      toast(ctx, err, error: true);
    } else {
      toast(ctx, 'Banding terkirim ke dosen.');
    }
  }

  String _labelSesi(SiamStore store, ClassSession s) {
    final k = store.classroomById(s.classroomId);
    final course = k == null ? null : store.courseById(k.courseId);
    return '${course?.nama ?? ''} - P${s.ke} (${formatDatePendek(s.mulai)})';
  }
}

class _IzinHasil {
  final String? error;
  const _IzinHasil([this.error]);
}

class _FormIzin extends StatefulWidget {
  final ({ClassSession session, Classroom classroom}) item;
  final String? Function(PermissionType tipe, String alasan, List<String> lampiran)
  submit;

  const _FormIzin({required this.item, required this.submit});

  @override
  State<_FormIzin> createState() => _FormIzinState();
}

class _FormIzinState extends State<_FormIzin> {
  PermissionType _tipe = PermissionType.izin;
  final _alasan = TextEditingController();

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final course = context.store.courseById(widget.item.classroom.courseId);
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Izin - ${course?.nama ?? ''} P${widget.item.session.ke}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 12),
          DropdownButtonFormField<PermissionType>(
            initialValue: _tipe,
            decoration: const InputDecoration(labelText: 'Jenis'),
            items: PermissionType.values
                .map((t) => DropdownMenuItem(value: t, child: Text(permissionTypeLabel(t))))
                .toList(),
            onChanged: (v) => setState(() => _tipe = v ?? _tipe),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _alasan,
            maxLines: 3,
            decoration: const InputDecoration(
                labelText: 'Alasan (min. 10 karakter)', alignLabelWithHint: true),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final err =
              widget.submit(_tipe, _alasan.text, const <String>[]);
              Navigator.pop(context, _IzinHasil(err));
            },
            child: const Text('Kirim izin'),
          ),
        ],
      ),
    );
  }
}

/// Trailing riwayat: tombol absen bila sesi masih berlangsung & belum tercatat.
class _RiwayatTrailing extends StatelessWidget {
  final ClassSession session;
  final AttendanceStatus? status;
  const _RiwayatTrailing({required this.session, this.status});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final now = DateTime.now();
    final k = store.classroomById(session.classroomId);
    if (k == null) return const SizedBox.shrink();
    final end = session.mulai.add(Duration(minutes: k.durasiMenit));
    final berlangsung = session.mulai.isBefore(now) && end.isAfter(now);
    if (!berlangsung || status != null || !session.sesiDibuka) return const SizedBox.shrink();

    return TextButton(
      onPressed: () async {
        final ctrl = TextEditingController();
        final code = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Absen kehadiran'),
            content: TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 6),
              decoration: const InputDecoration(
                  counterText: '', hintText: 'Kode dari dosen', prefixIcon: Icon(Icons.qr_code_2)),
              autofocus: true,
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                  child: const Text('Hadirkan')),
            ],
          ),
        );
        if (code == null || code.isEmpty || !context.mounted) return;
        final err = store.checkIn(session.id, code, store.currentUser!.id);
        toast(context, err ?? 'Presensi tercatat: Hadir.', error: err != null);
      },
      child: const Text('Absen'),
    );
  }
}