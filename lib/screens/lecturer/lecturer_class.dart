// ============================================================================
// Kelas Dosen (slide 13-16)
// Tab: Kelas (materi/pengumuman) | Absensi (tabel H/I/S/A + kode sesi dinamis +
// izin & pengaduan masuk) | Tugas (monitoring + penilaian) | Nilai (gradebook).
// Semua perubahan langsung terlihat di dashboard mahasiswa (real-time, slide 17).
// ============================================================================

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/store_scope.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';
import 'create_assignment.dart';
import 'grading.dart';

class LecturerClassPage extends StatelessWidget {
  final String classroomId;
  final int initialTab;
  const LecturerClassPage(
      {super.key, required this.classroomId, this.initialTab = 0});

  @override
  Widget build(BuildContext context) =>
      LecturerClassView(classroomId: classroomId, initialTab: initialTab);
}

// ----------------------------------------------------------------------------
// (implementasi sebenarnya - pemisah widget per tab di bawah)
// ----------------------------------------------------------------------------

class LecturerClassView extends StatelessWidget {
  final String classroomId;
  final int initialTab;
  const LecturerClassView(
      {super.key, required this.classroomId, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final k = store.classroomById(classroomId);
    if (k == null) {
      return const Scaffold(body: Center(child: Text('Kelas tidak ditemukan')));
    }
    final course = store.courseById(k.courseId)!;
    final scheme = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 4,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(course.nama, style: const TextStyle(fontSize: 16)),
            Text(
                'Dosen pengampu: ${store.userById(k.dosenId)?.nama ?? '-'} • Kelas ${k.kodeKelas}',
                style: TextStyle(
                    fontSize: 11,
                    color: scheme.outline,
                    fontWeight: FontWeight.normal)),
          ]),
          bottom: TabBar(isScrollable: true, tabs: const [
            Tab(text: 'Kelas'),
            Tab(text: 'Absensi'),
            Tab(text: 'Tugas'),
            Tab(text: 'Nilai'),
            Tab(text: 'Rekap'),
            Tab(text: 'Audit'),
          ]),
        ),
        body: TabBarView(children: [
          _KelasTab(classroomId: classroomId),
          _AbsensiTab(classroomId: classroomId),
          _TugasTab(classroomId: classroomId),
          _NilaiTab(classroomId: classroomId),
          _RekapTab(classroomId: classroomId),
          const _AuditTab(),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab Kelas: materi + pengumuman
// ---------------------------------------------------------------------------

class _KelasTab extends StatelessWidget {
  final String classroomId;
  const _KelasTab({required this.classroomId});

  void _tambahMateri(BuildContext context, SiamStore store) {
    final judul = TextEditingController();
    final isi = TextEditingController();
    String tipe = 'teks';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c2, setS) => Padding(
          padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(c2).viewInsets.bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Publikasikan materi',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 12),
            TextField(
                controller: judul,
                decoration: const InputDecoration(labelText: 'Judul materi')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: tipe,
              decoration: const InputDecoration(labelText: 'Tipe'),
              items: const [
                DropdownMenuItem(value: 'teks', child: Text('Teks / ringkasan')),
                DropdownMenuItem(value: 'pdf', child: Text('Berkas PDF (demo)')),
                DropdownMenuItem(value: 'link', child: Text('Tautan (Zoom/Drive dlsb)')),
              ],
              onChanged: (v) => setS(() => tipe = v ?? 'teks'),
            ),
            const SizedBox(height: 10),
            TextField(
                controller: isi,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Isi / URL')),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () {
                if (judul.text.trim().isEmpty) return;
                store.addMaterial(
                  classroomId: classroomId,
                  judul: judul.text.trim(),
                  tipe: tipe,
                  isi: isi.text.trim(),
                  actorId: store.activeDosen?.id ?? '',
                );
                Navigator.pop(c2);
                toast(c2, 'Materi dipublikasikan - langsung terlihat mahasiswa.');
              },
              child: const Text('Publikasikan'),
            ),
          ]),
        ),
      ),
    );
  }

  void _tambahPengumuman(BuildContext context, SiamStore store) {
    final judul = TextEditingController();
    final isi = TextEditingController();
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Buat pengumuman'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: judul, decoration: const InputDecoration(labelText: 'Judul')),
          const SizedBox(height: 10),
          TextField(
              controller: isi,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Isi')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              if (judul.text.trim().isEmpty) return;
              store.addAnnouncement(
                  classroomId, judul.text, isi.text, store.activeDosen?.id ?? '');
              Navigator.pop(c);
              toast(context, 'Pengumuman terkirim ke semua peserta.');
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final materi = store.materialsOf(classroomId);
    final pengumuman = store.announcementsOf(classroomId);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _tambahMateri(context, store),
        icon: const Icon(Icons.library_add),
        label: const Text('Materi'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 90),
        children: [
          const SectionHeader('Pengumuman'),
          Row(children: [
            const Spacer(),
            TextButton.icon(
              onPressed: () => _tambahPengumuman(context, store),
              icon: const Icon(Icons.campaign, size: 18),
              label: const Text('Buat pengumuman'),
            ),
          ]),
          if (pengumuman.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text('Belum ada pengumuman.',
                  style: TextStyle(fontSize: 12, color: scheme.outline)),
            )
          else
            ...pengumuman.map((p) => Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.campaign, color: Color(0xFF1D4E9E)),
                title: Text(p.judul,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                subtitle: Text(p.isi, style: const TextStyle(fontSize: 11.5)),
                trailing: Text(timeAgo(p.waktu),
                    style: TextStyle(fontSize: 10.5, color: scheme.outline)),
              ),
            )),
          SectionHeader('Materi (${materi.length})'),
          if (materi.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text('Belum ada materi.', style: TextStyle(fontSize: 12)),
            )
          else
            ...materi.map((m) => Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                dense: true,
                leading: Icon(
                    m.tipe == 'pdf' ? Icons.picture_as_pdf : Icons.description,
                    color: const Color(0xFF1D4E9E)),
                title: Text(m.judul,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: Text(formatDatePendek(m.tanggal),
                    style: const TextStyle(fontSize: 11)),
              ),
            )),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab Absensi (slide 13)
// ---------------------------------------------------------------------------

class _AbsensiTab extends StatefulWidget {
  final String classroomId;
  const _AbsensiTab({required this.classroomId});

  @override
  State<_AbsensiTab> createState() => _AbsensiTabState();
}

class _AbsensiTabState extends State<_AbsensiTab> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final sesi = store.sessionsOf(widget.classroomId);
    if (sesi.isEmpty) {
      return const Center(child: Text('Belum ada pertemuan.'));
    }
    if (_selectedIndex >= sesi.length) _selectedIndex = sesi.length - 1;
    final s = sesi[_selectedIndex];
    final now = DateTime.now();
    final k = store.classroomById(widget.classroomId)!;
    final end = s.mulai.add(Duration(minutes: k.durasiMenit));
    final berlangsung = s.mulai.isBefore(now) && end.isAfter(now);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // pilih pertemuan
        SizedBox(
          height: 64,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: sesi.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (c, i) {
              final ss = sesi[i];
              final selected = i == _selectedIndex;
              final lewat = ss.mulai.isBefore(now);
              return ChoiceChip(
                label: Text('P${ss.ke}',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : null)),
                selected: selected,
                backgroundColor: lewat ? const Color(0xFFE5E7EB) : null,
                onSelected: (_) => setState(() => _selectedIndex = i),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
              '${formatDatePanjang(s.mulai)} • ${rentangWaktu(s.mulai, k.durasiMenit)}'
                  '${s.pokokBahasan.isNotEmpty ? ' • ${s.pokokBahasan}' : ''}',
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.outline)),
        ),

        // kontrol sesi + kode dinamis
        _SessionControl(session: s, berlangsung: berlangsung),

        // tabel hadir
        const SectionHeader('Tabel kehadiran (ketuk untuk ubah status)'),
        _AttendanceTable(session: s),

        // izin & banding masuk
        _IzinMasukList(classroomId: widget.classroomId),
        _BandingMasukList(classroomId: widget.classroomId),
      ],
    );
  }
}

class _SessionControl extends StatefulWidget {
  final ClassSession session;
  final bool berlangsung;
  const _SessionControl({required this.session, required this.berlangsung});

  @override
  State<_SessionControl> createState() => _SessionControlState();
}

class _SessionControlState extends State<_SessionControl> {
  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final s = widget.session;
    final opened = s.sesiDibuka;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          if (!opened)
            Row(children: [
              const Icon(Icons.qr_code_2, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Sesi presensi belum dibuka. Buka sesi untuk '
                    'menghasilkan kode presensi dinamis (berlaku 30 detik).',
                    style: TextStyle(fontSize: 12, color: scheme.outline)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
                onPressed: () {
                  store.setSessionOpen(s.id, true, store.activeDosen?.id ?? '');
                  _startTicker();
                  toast(context, 'Sesi dibuka - kode berlaku 30 detik.');
                },
                child: const Text('Buka sesi'),
              ),
            ])
          else ...[
            Row(children: [
              const Icon(Icons.check_circle, color: Color(0xFF17795A), size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Sesi presensi AKTIF',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              ),
              TextButton(
                onPressed: () {
                  store.setSessionOpen(s.id, false, store.activeDosen?.id ?? '');
                  _ticker?.cancel();
                },
                child: const Text('Tutup sesi'),
              ),
            ]),
            const SizedBox(height: 8),
            // kode dinamis + hitung mundur (anti QR prediktif)
            Builder(builder: (c) {
              final code = store.sessionCode(s.id);
              final left = store.codeSecondsLeft();
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF111827),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(children: [
                  Text('KODE PRESENSI',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 10,
                          letterSpacing: 2)),
                  const SizedBox(height: 4),
                  Text(code,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 8)),
                  const SizedBox(height: 4),
                  Text('berlaku $left detik berikutnya',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11)),
                ]),
              );
            }),
            const SizedBox(height: 6),
            Text('Mahasiswa memasukkan kode melalui tombol "Absen" pada kartu '
                'real-time mereka. Satu catatan per mahasiswa per sesi.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10.5, color: scheme.outline, height: 1.35)),
          ],
        ]),
      ),
    );
  }
}

class _AttendanceTable extends StatelessWidget {
  final ClassSession session;
  const _AttendanceTable({required this.session});

  Future<void> _ubahStatus(BuildContext context, SiamStore store, String studentId,
      AttendanceStatus? current) async {
    final peserta = store.userById(studentId)!;
    final dipilih = await showModalBottomSheet<AttendanceStatus>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text('${peserta.nama} - pertemuan ke-${session.ke}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          ...AttendanceStatus.values.map((st) => ListTile(
            leading: AttendanceBadge(st),
            title: Text(attendanceLabel(st)),
            onTap: () => Navigator.pop(c, st),
          )),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (dipilih == null) return;
    store.dosenSetAttendance(session.id, studentId, dipilih,
        store.activeDosen?.id ?? '');
    if (context.mounted) {
      toast(context, 'Status ${peserta.nama} diubah: ${attendanceLabel(dipilih)}. '
          'Mahasiswa langsung melihatnya.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final k = store.classroomById(session.classroomId)!;
    final peserta = store.studentsOf(k.id);
    final now = DateTime.now();
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: peserta.map((m) {
        final a = store.attendanceFor(session.id, m.id);
        final status = a?.status;
        return ListTile(
          dense: true,
          leading: Avatar(user: m, size: 34),
          title: Text(m.nama, style: const TextStyle(fontSize: 13)),
          subtitle: a != null && a.catatan != null
              ? Text(a.catatan!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, color: scheme.outline))
              : null,
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (status == null)
              StatusChip(session.mulai.isAfter(now) ? 'Belum' : 'Tanpa catatan',
                  color: const Color(0xFF9CA3AF))
            else
              AttendanceBadge(status),
            IconButton(
              icon: const Icon(Icons.edit, size: 18),
              tooltip: 'Ubah status',
              onPressed: () => _ubahStatus(context, store, m.id, status),
            ),
          ]),
        );
      }).toList(),
    );
  }
}

class _IzinMasukList extends StatelessWidget {
  final String classroomId;
  const _IzinMasukList({required this.classroomId});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final dosen = store.activeDosen;
    if (dosen == null) return const SizedBox.shrink();
    final semua = store.izinForDosen(dosen.id)
        .where((p) => p.classroomId == classroomId)
        .toList();
    final menunggu = semua.where((p) => p.status == RequestStatus.menunggu).toList();
    final selesai = semua.where((p) => p.status != RequestStatus.menunggu).take(3).toList();
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader('Izin masuk (${menunggu.length} menunggu)'),
        if (menunggu.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Tidak ada izin menunggu.',
                style: TextStyle(fontSize: 12, color: scheme.outline)),
          ),
        ...menunggu.map((p) {
          final m = store.userById(p.studentId);
          final s = store.sessionById(p.sessionId);
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Avatar(user: m!, size: 34),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m.nama,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      Text('P${s?.ke ?? '?'} • ${permissionTypeLabel(p.tipe)} • ${timeAgo(p.waktuAjukan)}',
                          style: TextStyle(fontSize: 11, color: scheme.outline)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 6),
                Text(p.alasan, style: const TextStyle(fontSize: 12.5, height: 1.4)),
                if (p.lampiran.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('Lampiran: ${p.lampiran.join(', ')}',
                        style: TextStyle(fontSize: 11, color: scheme.outline)),
                  ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _putuskan(context, store, p, false),
                      style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFBC3B2E),
                          minimumSize: const Size(0, 40)),
                      child: const Text('Tolak', style: TextStyle(fontSize: 12.5)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _putuskan(context, store, p, true),
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF17795A),
                          minimumSize: const Size(0, 40)),
                      child: const Text('Terima', style: TextStyle(fontSize: 12.5)),
                    ),
                  ),
                ]),
              ]),
            ),
          );
        }).toList(),
        if (selesai.isNotEmpty) ...[
          const Divider(height: 20, indent: 16, endIndent: 16),
          ...selesai.map((p) {
            final m = store.userById(p.studentId);
            return ListTile(
              dense: true,
              leading: Icon(
                  p.status == RequestStatus.diterima
                      ? Icons.check_circle
                      : Icons.cancel,
                  size: 20,
                  color: p.status == RequestStatus.diterima
                      ? const Color(0xFF17795A)
                      : const Color(0xFFBC3B2E)),
              title: Text('${m?.nama ?? '-'} - ${p.tipe == PermissionType.sakit ? 'Sakit' : 'Izin'}',
                  style: const TextStyle(fontSize: 12.5)),
              subtitle: Text(
                  '${requestStatusLabel(p.status)}${p.balasanDosen != null && p.balasanDosen!.isNotEmpty ? ' • "${p.balasanDosen}"' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11)),
            );
          }).toList(),
        ],
      ],
    );
  }

  Future<void> _putuskan(BuildContext context, SiamStore store,
      PermissionRequest p, bool diterima) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(diterima ? 'Terima izin?' : 'Tolak izin?'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(diterima
              ? 'Presensi mahasiswa otomatis diubah menjadi ${p.tipe == PermissionType.sakit ? 'Sakit' : 'Izin'} dan balasan terkirim.'
              : 'Presensi tetap tanpa perubahan. Berikan balasan (opsional).',
              style: const TextStyle(fontSize: 12.5)),
          const SizedBox(height: 10),
          TextField(
              controller: ctrl,
              maxLines: 2,
              decoration:
              const InputDecoration(labelText: 'Balasan ke mahasiswa (opsional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            style: diterima
                ? FilledButton.styleFrom(backgroundColor: const Color(0xFF17795A))
                : null,
            child: Text(diterima ? 'Terima' : 'Tolak'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    store.decideIzin(p.id, diterima, ctrl.text, store.activeDosen?.id ?? '');
    if (context.mounted) {
      toast(context, diterima
          ? 'Izin diterima - presensi mahasiswa diperbarui otomatis.'
          : 'Izin ditolak - balasan terkirim.');
    }
  }
}

class _BandingMasukList extends StatelessWidget {
  final String classroomId;
  const _BandingMasukList({required this.classroomId});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final dosen = store.activeDosen;
    if (dosen == null) return const SizedBox.shrink();
    final semua = store
        .bandingForDosen(dosen.id)
        .where((b) => store.sessionById(b.sessionId)?.classroomId == classroomId)
        .toList();
    final menunggu = semua.where((b) => b.status == RequestStatus.menunggu).toList();
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader('Pengaduan absen masuk (${menunggu.length} menunggu)'),
        if (menunggu.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Tidak ada pengaduan menunggu.',
                style: TextStyle(fontSize: 12, color: scheme.outline)),
          ),
        ...menunggu.map((b) {
          final m = store.userById(b.studentId);
          final s = store.sessionById(b.sessionId);
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Avatar(user: m!, size: 34),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m.nama,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      Text('P${s?.ke ?? '?'} • banding alpa • ${timeAgo(b.waktuAjukan)}',
                          style: TextStyle(fontSize: 11, color: scheme.outline)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 6),
                Text(b.alasan, style: const TextStyle(fontSize: 12.5, height: 1.4)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  // jika diterima -> pilih status baru
                  ...AttendanceStatus.values
                      .where((st) => st != AttendanceStatus.alpa)
                      .map((st) => OutlinedButton(
                    onPressed: () => _putuskan(context, store, b, true, st),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding:
                        const EdgeInsets.symmetric(horizontal: 12)),
                    child: Text(attendanceLabel(st),
                        style: const TextStyle(fontSize: 11.5)),
                  )),
                  OutlinedButton(
                    onPressed: () => _putuskan(context, store, b, false, null),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFBC3B2E),
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 12)),
                    child: const Text('Tolak', style: TextStyle(fontSize: 11.5)),
                  ),
                ]),
              ]),
            ),
          );
        }).toList(),
      ],
    );
  }

  Future<void> _putuskan(BuildContext context, SiamStore store, Appeal b,
      bool diterima, AttendanceStatus? status) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(diterima
            ? 'Terima banding → ${attendanceLabel(status!)}?'
            : 'Tolak banding?'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
              diterima
                  ? 'Catatan alpa mahasiswa berubah menjadi ${attendanceLabel(status!)} secara konsisten (transaksi atomik + audit).'
                  : 'Presensi tetap alpa. Balasan opsional.',
              style: const TextStyle(fontSize: 12.5)),
          const SizedBox(height: 10),
          TextField(
              controller: ctrl,
              maxLines: 2,
              decoration:
              const InputDecoration(labelText: 'Balasan (opsional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            style: diterima
                ? FilledButton.styleFrom(backgroundColor: const Color(0xFF17795A))
                : null,
            child: Text(diterima ? 'Terima' : 'Tolak'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    store.decideBanding(b.id, diterima, status, ctrl.text, store.activeDosen?.id ?? '');
    if (context.mounted) {
      toast(context, diterima
          ? 'Banding diterima - alpa berubah menjadi ${attendanceLabel(status!)}.'
          : 'Banding ditolak.');
    }
  }
}

// ---------------------------------------------------------------------------
// Tab Tugas (slide 16): monitoring + buat tugas
// ---------------------------------------------------------------------------

class _TugasTab extends StatelessWidget {
  final String classroomId;
  const _TugasTab({required this.classroomId});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final asg = store.assignmentsOf(classroomId);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final res = await Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => CreateAssignmentPage(classroomId: classroomId)));
          if (res == true && context.mounted) {
            toast(context, 'Tugas dibagikan - langsung muncul di sisi mahasiswa.');
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Buat tugas'),
      ),
      body: asg.isEmpty
          ? const EmptyState(
        icon: Icons.assignment_outlined,
        title: 'Belum ada tugas',
        subtitle: 'Buat tugas seperti Google Classroom: judul, jenis, tenggat.',
      )
          : ListView.builder(
        padding: const EdgeInsets.only(bottom: 90),
        itemCount: asg.length,
        itemBuilder: (c, i) {
          final a = asg[i];
          final subs = store.submissionsOfAssignment(a.id);
          final dinilai = subs.where((s) => s.status == SubmissionStatus.dinilai).length;
          final peserta = store.studentsOf(classroomId).length;
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.assignment, color: scheme.primary),
              ),
              title: Text(a.judul,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              subtitle: Text(
                  '${assignmentTypeLabel(a.jenis)}${a.isGroup ? ' • Kelompok' : ''} • '
                      'tenggat ${formatDatePendek(a.tenggat)}',
                  style: const TextStyle(fontSize: 11.5)),
              trailing: Column(mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${subs.length}/$peserta',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                    Text('mengumpulkan',
                        style: TextStyle(fontSize: 9.5, color: scheme.outline)),
                    const SizedBox(height: 2),
                    Text('$dinilai dinilai',
                        style: TextStyle(fontSize: 9.5,
                            color: dinilai == subs.length && subs.isNotEmpty
                                ? const Color(0xFF17795A)
                                : scheme.outline)),
                  ]),
              onTap: () => Navigator.push(
                  c,
                  MaterialPageRoute(
                      builder: (_) => GradingPage(assignmentId: a.id))),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab Nilai (slide 15): gradebook berbobot
// ---------------------------------------------------------------------------

class _NilaiTab extends StatelessWidget {
  final String classroomId;
  const _NilaiTab({required this.classroomId});

  Future<void> _editSel(BuildContext context, SiamStore store, AppUser m,
      GradeComponent k, String refId, String label, double? current) async {
    final ctrl = TextEditingController(
        text: current == null ? '' : current.toStringAsFixed(current == current.roundToDouble() ? 0 : 2));
    final disimpan = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('$label - ${m.nama}'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: const InputDecoration(
              labelText: 'Skor (0-100)',
              helperText: 'Ketuk angka untuk mengubah sendiri (override + audit)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (disimpan != true) return;
    final v = double.tryParse(ctrl.text.replaceAll(',', '.'));
    if (v == null) {
      toast(context, 'Angka tidak valid.', error: true);
      return;
    }
    store.setGradeOverride(classroomId, m.id, k, refId, label, v);
    if (context.mounted) toast(context, 'Nilai ${m.nama} - $label disimpan: ${v.toStringAsFixed(2)}.');
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final k = store.classroomById(classroomId);
    if (k == null) return const SizedBox.shrink();
    final peserta = store.studentsOf(classroomId);
    final scheme = Theme.of(context).colorScheme;

    // kolom tugas: semua tugas di kelas ini
    final tugasKolom = store.assignmentsOf(classroomId);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // bobot ternormalisasi (slide 15)
      Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFBFDBFE)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Bobot (total 80 disetarakan 100%):',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final c in GradeComponent.values)
              StatusChip(
                  '${gradeComponentLabel(c)} ${k.skema.weightOf(c).toStringAsFixed(2).replaceAll('.', ',')}%',
                  color: c == GradeComponent.absen
                      ? const Color(0xFF946200)
                      : const Color(0xFF1D4E9E)),
          ]),
          const SizedBox(height: 6),
          Text('Kolom akhir dihitung otomatis dari penilaian tugas + persen '
              'kehadiran. Sel dapat diedit (override tercatat di audit).',
              style: TextStyle(fontSize: 10.5, color: scheme.outline, height: 1.35)),
        ]),
      ),
      Expanded(
        child: peserta.isEmpty
            ? const Center(child: Text('Belum ada peserta.'))
            : SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: DataTable(
              headingTextStyle: const TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 11),
              dataTextStyle: const TextStyle(fontSize: 11),
              columns: [
                const DataColumn(label: Text('Mahasiswa')),
                ...tugasKolom.asMap().entries.map((e) => DataColumn(
                    label: Tooltip(
                        message: e.value.judul,
                        child: SizedBox(
                            width: 64,
                            child: Text('T${e.key + 1}',
                                overflow: TextOverflow.ellipsis))))),
                const DataColumn(label: Text('Kuis')),
                const DataColumn(label: Text('UTS')),
                const DataColumn(label: Text('UAS')),
                const DataColumn(label: Text('Absen %')),
                const DataColumn(label: Text('Akhir')),
              ],
              rows: peserta.map((m) {
                final akhir = store.finalGrade(classroomId, m.id);
                return DataRow(cells: [
                  DataCell(SizedBox(
                      width: 130,
                      child: Text(m.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600)))),
                  ...tugasKolom.asMap().entries.map((e) {
                    final a = e.value;
                    final items = store.gradesOf(classroomId, m.id)
                        .where((g) => g.komponen == GradeComponent.tugas && g.refId == a.id);
                    final v = items.isEmpty ? null : items.first.skor;
                    return DataCell(InkWell(
                      onTap: () => _editSel(context, store, m,
                          GradeComponent.tugas, a.id, 'Tugas ${e.key + 1}', v),
                      child: SizedBox(
                          width: 64,
                          child: Text(v == null ? '-' : store.fmtScore(v),
                              textAlign: TextAlign.center)),
                    ));
                  }),
                  _selKomponen(context, store, m, GradeComponent.kuis, 'kuis-1', 'Kuis'),
                  _selKomponen(context, store, m, GradeComponent.uts, 'uts', 'UTS'),
                  _selKomponen(context, store, m, GradeComponent.uas, 'uas', 'UAS'),
                  DataCell(SizedBox(
                      width: 56,
                      child: Text(
                          store.attendancePercent(classroomId, m.id) == 0
                              ? '-'
                              : store.attendancePercent(classroomId, m.id)
                              .toStringAsFixed(0),
                          textAlign: TextAlign.center))),
                  DataCell(SizedBox(
                    width: 52,
                    child: Text(
                      akhir > 0 ? store.fmtScore(akhir) : '-',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: akhir >= 60
                            ? const Color(0xFF17795A)
                            : (akhir > 0
                            ? const Color(0xFFBC3B2E)
                            : scheme.outline),
                      ),
                    ),
                  )),
                ]);
              }).toList(),
            ),
          ),
        ),
      ),
    ]);
  }

  DataCell _selKomponen(BuildContext context, SiamStore store, AppUser m,
      GradeComponent k, String refId, String label) {
    final items = store
        .gradesOf(classroomId, m.id)
        .where((g) => g.komponen == k && g.refId == refId);
    final v = items.isEmpty ? null : items.first.skor;
    return DataCell(InkWell(
      onTap: () => _editSel(context, store, m, k, refId, label, v),
      child: SizedBox(
          width: 56,
          child:
          Text(v == null ? '-' : store.fmtScore(v), textAlign: TextAlign.center)),
    ));
  }

}
// ---------------------------------------------------------------------------
// Tab Rekap (Blueprint User-2: "rekap pembelajaran dan pelaporan kelas")
// Ringkasan: pengumpulan & penilaian per tugas, kehadiran per pertemuan,
// sebaran nilai akhir. Read-only - angka sama persis dengan data yang sama
// dengan tab Tugas/Absensi/Nilai (satu dataset, tanpa re-entry).
// ---------------------------------------------------------------------------

class _RekapTab extends StatelessWidget {
  final String classroomId;
  const _RekapTab({required this.classroomId});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final scheme = Theme.of(context).colorScheme;
    final peserta = store.studentsOf(classroomId);
    final asg = store.assignmentsOf(classroomId)
      ..sort((a, b) => a.tenggat.compareTo(b.tenggat));
    final sesi = store.sessionsOf(classroomId)
      ..sort((a, b) => a.ke.compareTo(b.ke));

    // Nilai akhir seluruh peserta (pakai finalGrade - aturan RPS).
    final akhir = <double>[
      for (final m in peserta) store.finalGrade(classroomId, m.id)
    ];
    final rerata =
    akhir.isEmpty ? 0.0 : akhir.reduce((a, b) => a + b) / akhir.length;
    final tertinggi = akhir.isEmpty ? 0.0 : akhir.reduce(max);
    final terendah = akhir.isEmpty ? 0.0 : akhir.reduce(min);
    int bucket(double v) {
      if (v >= 80) return 0; // A
      if (v >= 70) return 1; // B
      if (v >= 60) return 2; // C
      if (v >= 50) return 3; // D
      return 4; // E
    }

    const labels = ['A (>=80)', 'B (70-79)', 'C (60-69)', 'D (50-59)', 'E (<50)'];
    const warna = [
      Color(0xFF17795A),
      Color(0xFF2C6BB2),
      Color(0xFF946200),
      Color(0xFFB25C1E),
      Color(0xFFBC3B2E),
    ];
    final hitB = List<int>.filled(5, 0);
    for (final v in akhir) {
      hitB[bucket(v)]++;
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        // ---- Ringkasan nilai akhir ----
        const SectionHeader('Nilai akhir kelas'),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                _RingkasNilai(label: 'Rata-rata', nilai: rerata, store: store),
                _RingkasNilai(label: 'Tertinggi', nilai: tertinggi, store: store),
                _RingkasNilai(label: 'Terendah', nilai: terendah, store: store),
              ]),
              const SizedBox(height: 12),
              const Text('Sebaran nilai akhir',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (int i = 0; i < 5; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    SizedBox(
                        width: 78,
                        child: Text(labels[i],
                            style: const TextStyle(fontSize: 11))),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: akhir.isEmpty ? 0 : hitB[i] / akhir.length,
                          minHeight: 9,
                          backgroundColor: scheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation(warna[i]),
                        ),
                      ),
                    ),
                    SizedBox(
                        width: 30,
                        child: Text('${hitB[i]}',
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                                fontSize: 11.5, fontWeight: FontWeight.w800))),
                  ]),
                ),
            ]),
          ),
        ),

        // ---- Pengumpulan & penilaian per tugas ----
        const SectionHeader('Pengumpulan & penilaian per tugas'),
        if (asg.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('Belum ada tugas di kelas ini.',
                style: TextStyle(fontSize: 12)),
          )
        else
          for (final a in asg)
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Builder(builder: (c) {
                  final subs =
                  store.submissionsOfAssignment(a.id).where((s) => !s.dibatalkan);
                  final kumpul = subs.length;
                  final dinilai =
                      subs.where((s) => s.status == SubmissionStatus.dinilai).length;
                  final n = peserta.length;
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.judul,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13)),
                        const SizedBox(height: 2),
                        Text(
                            '${assignmentTypeLabel(a.jenis)}'
                                '${a.isGroup ? ' • Kelompok' : ''} • '
                                'tenggat ${formatDatePendek(a.tenggat)}',
                            style: TextStyle(fontSize: 11, color: scheme.outline)),
                        const SizedBox(height: 8),
                        Row(children: [
                          StatusChip('$kumpul/$n mengumpulkan',
                              color: kumpul == n && n > 0
                                  ? const Color(0xFF17795A)
                                  : scheme.primary,
                              icon: Icons.inbox),
                          const SizedBox(width: 6),
                          StatusChip('$dinilai/$n dinilai',
                              color: dinilai == kumpul && kumpul > 0
                                  ? const Color(0xFF17795A)
                                  : const Color(0xFF946200),
                              icon: Icons.grade),
                        ]),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: n == 0 ? 0 : dinilai / n,
                            minHeight: 8,
                            backgroundColor: scheme.surfaceContainerHighest,
                            valueColor: AlwaysStoppedAnimation(
                                dinilai == kumpul && kumpul > 0
                                    ? const Color(0xFF17795A)
                                    : const Color(0xFF2C6BB2)),
                          ),
                        ),
                      ]);
                }),
              ),
            ),

        // ---- Kehadiran per pertemuan ----
        const SectionHeader('Kehadiran per pertemuan'),
        if (sesi.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('Belum ada pertemuan terjadwal.',
                style: TextStyle(fontSize: 12)),
          )
        else
          for (final ses in sesi)
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Builder(builder: (c) {
                  int h = 0, i = 0, s = 0, a = 0;
                  for (final m in peserta) {
                    final att = store.attendanceFor(ses.id, m.id);
                    switch (att?.status) {
                      case AttendanceStatus.hadir:
                        h++;
                      case AttendanceStatus.izin:
                        i++;
                      case AttendanceStatus.sakit:
                        s++;
                      case AttendanceStatus.alpa:
                      case null:
                        a++;
                    }
                  }
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            'Pertemuan ke-${ses.ke} • ${formatDatePendek(ses.mulai)}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 12.5)),
                        if (ses.pokokBahasan.isNotEmpty)
                          Text(ses.pokokBahasan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                              TextStyle(fontSize: 11, color: scheme.outline)),
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, runSpacing: 4, children: [
                          StatusChip('Hadir $h',
                              color: const Color(0xFF17795A)),
                          StatusChip('Izin $i', color: const Color(0xFF2C6BB2)),
                          StatusChip('Sakit $s', color: const Color(0xFF6D4FC2)),
                          StatusChip('Alpa $a', color: const Color(0xFFBC3B2E)),
                        ]),
                      ]);
                }),
              ),
            ),
      ],
    );
  }
}

class _RingkasNilai extends StatelessWidget {
  final String label;
  final double nilai;
  final SiamStore store;
  const _RingkasNilai(
      {required this.label, required this.nilai, required this.store});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 10.5, color: scheme.outline)),
        Text(store.fmtScore(nilai),
            style: const TextStyle(
                fontSize: 19, fontWeight: FontWeight.w800, color: SIAM.navy)),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab Audit (Blueprint: "jejak audit - keputusan dan perubahan dapat ditinjau")
// Menampilkan seluruh aksi tercatat (presensi, izin, banding, tugas, nilai)
// dengan pencarian + filter per kategori. Read-only.
// ---------------------------------------------------------------------------

class _AuditTab extends StatefulWidget {
  const _AuditTab();

  @override
  State<_AuditTab> createState() => _AuditTabState();
}

class _AuditTabState extends State<_AuditTab> {
  String _q = '';
  String _filter = 'semua';

  static const _kategori = <String, String>{
    'semua': 'Semua',
    'presensi': 'Presensi',
    'izin': 'Izin',
    'banding': 'Banding',
    'tugas': 'Tugas',
    'gradebook': 'Gradebook',
  };

  Color _warnaUntuk(BuildContext context, String aksi) {
    if (aksi.startsWith('presensi')) return const Color(0xFF2C6BB2);
    if (aksi.startsWith('izin')) return const Color(0xFF6D4FC2);
    if (aksi.startsWith('banding')) return const Color(0xFF946200);
    if (aksi.startsWith('tugas')) return const Color(0xFF17795A);
    if (aksi.startsWith('gradebook')) return const Color(0xFFBC3B2E);
    return Theme.of(context).colorScheme.outline;
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final scheme = Theme.of(context).colorScheme;
    final semua = store.auditTrail();

    final q = _q.trim().toLowerCase();
    final tampil = semua.where((e) {
      if (_filter != 'semua' && !e.aksi.startsWith(_filter)) return false;
      if (q.isEmpty) return true;
      final actor = store.userById(e.actorId)?.nama.toLowerCase() ?? e.actorId;
      return e.aksi.toLowerCase().contains(q) ||
          e.detail.toLowerCase().contains(q) ||
          actor.contains(q);
    }).toList();

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: TextField(
          onChanged: (v) => setState(() => _q = v),
          decoration: InputDecoration(
            hintText: 'Cari aksi, mahasiswa/dosen, atau detail...',
            prefixIcon: const Icon(Icons.search, size: 20),
            isDense: true,
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: scheme.outlineVariant)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: scheme.outlineVariant)),
          ),
        ),
      ),
      SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          children: _kategori.entries
              .map((e) => Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(e.value,
                  style: const TextStyle(fontSize: 11.5)),
              selected: _filter == e.key,
              onSelected: (_) => setState(() => _filter = e.key),
              visualDensity: VisualDensity.compact,
            ),
          ))
              .toList(),
        ),
      ),
      Expanded(
        child: tampil.isEmpty
            ? const EmptyState(
          icon: Icons.history_toggle_off,
          title: 'Tidak ada catatan',
          subtitle:
          'Setiap aksi (presensi, izin, banding, tugas, nilai) tercatat di sini.',
        )
            : ListView.builder(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: tampil.length < 300 ? tampil.length : 300,
          itemBuilder: (c, i) {
            final e = tampil[i];
            final actor = store.userById(e.actorId)?.nama ?? e.actorId;
            return ListTile(
              dense: true,
              leading: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: _warnaUntuk(c, e.aksi).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(Icons.fact_check_outlined,
                    size: 16, color: _warnaUntuk(c, e.aksi)),
              ),
              title: Text(e.aksi,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700)),
              subtitle: Text(
                  '$actor • ${e.detail}',
                  style: const TextStyle(fontSize: 11)),
              trailing: Text(
                  '${formatDatePendek(e.waktu)}\n${formatTime(e.waktu)}',
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 9.5, color: scheme.outline)),
            );
          },
        ),
      ),
    ]);
  }
}
