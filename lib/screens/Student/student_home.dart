// ============================================================================
// Beranda Mahasiswa (User 1) - slide 3 & 4
// - Kartu kuliah real-time (auto pilih: berlangsung -> hari ini -> berikutnya),
//   titik geser saat dua jadwal berbeda, chip status, ikon buku/amplop/Note.
// - Peringatan kehadiran (sisa jatah alpa menipis).
// - Akses cepat: Zoom, Note, Materi & Tugas, Jadwal lengkap, Kehadiran,
//   Foto (scanner), Keuangan, Google Drive, Cetak KRS/KHS.
// - Tugas terdekat + pengumuman terbaru.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/store_scope.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';
import 'assignment_detail.dart';
import 'attendance_center.dart';
import 'class_detail.dart';
import 'class_list.dart';
import 'finance_center.dart';
import 'krs_khs_page.dart';
import 'notes_center.dart';
import 'schedule_full.dart';
import 'scanner_center.dart';
import 'material_detail.dart';
import '../notifications_page.dart';

class StudentHomePage extends StatelessWidget {
  const StudentHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final u = store.currentUser;
      if (u == null) return const SizedBox.shrink();
      return const _HomeBody();
    });
  }
}

class _HomeBody extends StatefulWidget {
  const _HomeBody();

  @override
  State<_HomeBody> createState() => _HomeBodyState();
}

class _HomeBodyState extends State<_HomeBody> {
  int _pageIndex = 0;
  int _cardCount = 0;

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _openCheckIn(BuildContext context, ScheduledItem item) async {
    final store = context.store;
    final ctrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Absen kehadiran'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
            '${item.course.nama} - pertemuan ke-${item.session.ke}\n'
                'Masukkan kode presensi yang ditampilkan dosen '
                '(kode dinamis, berlaku 30 detik).',
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 8),
            decoration: const InputDecoration(
              counterText: '',
              hintText: '------',
              prefixIcon: Icon(Icons.qr_code_2),
            ),
            autofocus: true,
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Hadirkan'),
          ),
        ],
      ),
    );
    if (code == null || code.isEmpty || !context.mounted) return;
    final err = store.checkIn(item.session.id, code, store.currentUser!.id);
    if (err != null) {
      toast(context, err, error: true);
    } else {
      toast(context, 'Presensi tercatat: Hadir pada pertemuan ke-${item.session.ke}.');
    }
  }

  Future<void> _openIzin(BuildContext context, ScheduledItem item) async {
    // Ajukan izin untuk sesi ini (sampai 1 jam sebelum kelas)
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _IzinSheet(session: item.session, item: item),
    );
  }

  void _goNote(BuildContext context, ScheduledItem item) {
    final store = context.store;
    final notes = store.notesOfClassroom(store.currentUser!.id, item.classroom.id);
    final materiList = store.materialsOf(item.classroom.id);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => notes.isEmpty
            ? NoteEditorPage.newNote(
          classroomId: item.classroom.id,
          materiId: materiList.isEmpty ? null : materiList.first.id,
        )
            : NoteEditorPage(note: notes.first),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final u = store.currentUser!;
    final scheme = Theme.of(context).colorScheme;

    final cards = store.realtimeCards(u.id);
    if (_cardCount != cards.length) {
      _cardCount = cards.length;
    }
    final alpa = store.alpaCount(u.id);
    final sisaAlpa = maxAlpa - alpa;

    // Tugas terdekat (belum dikumpulkan, tenggat terdekat)
    final upcomingTasks = <({Assignment a, Classroom k})>[];
    for (final k in store.classesForStudent(u.id)) {
      for (final a in store.assignmentsOf(k.id)) {
        if (a.tenggat.isAfter(DateTime.now()) &&
            store.mySubmission(a.id, u.id) == null) {
          upcomingTasks.add((a: a, k: k));
        }
      }
    }
    upcomingTasks.sort((x, y) => x.a.tenggat.compareTo(y.a.tenggat));

    final pengumuman = <Announcement>[];
    for (final k in store.classesForStudent(u.id)) {
      pengumuman.addAll(store.announcementsOf(k.id));
    }
    pengumuman.sort((a, b) => b.waktu.compareTo(a.waktu));

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          // demo: data lokal selalu baru; beri jeda singkat agar terasa
          await Future.delayed(const Duration(milliseconds: 400));
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            // ---- AppBar personalizado ----
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              decoration: const BoxDecoration(
                color: SIAM.navy,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(labelSapaan(),
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5)),
                      Text(u.nama,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800)),
                      Text('${u.prodi} • Semester ${u.semester} • NIM ${u.username}',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75), fontSize: 11.5)),
                    ]),
                  ),
                  IconButton(
                    onPressed: () => _openNotifications(context),
                    icon: Badge.count(
                      count: store.unreadCount(u.id),
                      child: const Icon(Icons.notifications_none, color: Colors.white),
                    ),
                  ),
                ]),
              ),
            ),

            // ---- Peringatan kehadiran (sisa jatah alpa menipis) ----
            if (sisaAlpa <= 2)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: sisaAlpa <= 0 ? SIAM.dangerSoft : SIAM.warningSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(children: [
                  Icon(Icons.warning_amber_rounded,
                      color: sisaAlpa <= 0 ? SIAM.danger : SIAM.warning,
                      size: 21),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      sisaAlpa <= 0
                          ? 'Jatah ketidakhadiran habis ($alpa/$maxAlpa). '
                          'Pertahankan kehadiran mulai sekarang.'
                          : 'Sisa jatah tidak hadir tinggal $sisaAlpa dari $maxAlpa. '
                          'Jaga kehadiranmu.',
                      style: TextStyle(
                          fontSize: 12.5,
                          color: sisaAlpa <= 0
                              ? const Color(0xFF77281E)
                              : const Color(0xFF57400A),
                          height: 1.35,
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const AttendanceCenterPage())),
                    style: TextButton.styleFrom(
                        foregroundColor:
                        sisaAlpa <= 0 ? SIAM.danger : SIAM.warning),
                    child: const Text('Lihat'),
                  ),
                ]),
              ),

            // ---- Kartu real-time (slide 3) ----
            const SectionHeader('Jadwal real-time'),
            if (cards.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(children: [
                      Icon(Icons.event_busy, size: 26),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text('Tidak ada jadwal kuliah terdekat. '
                            'Nikmati waktumu - catatan tetap bisa dibuka.',
                            style: TextStyle(fontSize: 13)),
                      ),
                    ]),
                  ),
                ),
              )
            else ...[
              // Tinggi kartu mengikuti isi (tidak pernah terpotong di layar
              // pendek), namun tetap bisa digeser kiri/kanan seperti PageView:
              // swipe horizontal atau tap titik indikator di bawah (slide 3).
              GestureDetector(
                onHorizontalDragEnd: (d) {
                  final v = d.primaryVelocity ?? 0;
                  if (v < -160 && _pageIndex < cards.length - 1) {
                    setState(() => _pageIndex++);
                  } else if (v > 160 && _pageIndex > 0) {
                    setState(() => _pageIndex--);
                  }
                },
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) {
                    final slide = Tween<Offset>(
                      begin: const Offset(0.05, 0),
                      end: Offset.zero,
                    ).animate(
                        CurvedAnimation(parent: anim, curve: Curves.easeOut));
                    return FadeTransition(
                        opacity: anim, child: SlideTransition(position: slide, child: child));
                  },
                  child: _RealtimeCard(
                    key: ValueKey<int>(_pageIndex.clamp(0, cards.length - 1)),
                    item: cards[_pageIndex.clamp(0, cards.length - 1)],
                    showNoteIcon:
                    store.showNoteIcon(cards[_pageIndex.clamp(0, cards.length - 1)], u.id),
                    onBook: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ClassDetailPage(
                                classroomId:
                                cards[_pageIndex.clamp(0, cards.length - 1)]
                                    .classroom
                                    .id))),
                    onEnvelope: () =>
                        _openIzin(context, cards[_pageIndex.clamp(0, cards.length - 1)]),
                    onNote: () =>
                        _goNote(context, cards[_pageIndex.clamp(0, cards.length - 1)]),
                    onCheckIn: () => _openCheckIn(
                        context, cards[_pageIndex.clamp(0, cards.length - 1)]),
                  ),
                ),
              ),
              // Titik geser: hanya saat sehari ada dua jadwal berbeda (slide 3)
              if (cards.length > 1) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(cards.length, (i) {
                    final active = i == _pageIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: active ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        // merah untuk kartu aktif (slide 3)
                        color: active
                            ? const Color(0xFFBC3B2E)
                            : scheme.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
              ],
            ],

            // ---- Akses cepat (slide 4) ----
            const SectionHeader('Akses cepat'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 3,
                      childAspectRatio: 1.05,
                      children: [
                        _QuickAction(
                          icon: Icons.videocam_rounded,
                          label: 'Zoom',
                          color: const Color(0xFF2C6BB2),
                          onTap: () => _zoomDialog(context),
                        ),
                        _QuickAction(
                          icon: Icons.edit_note_rounded,
                          label: 'Note',
                          color: const Color(0xFF946200),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const NotesCenterPage())),
                        ),
                        _QuickAction(
                          icon: Icons.folder_copy_rounded,
                          label: 'Materi & tugas',
                          color: const Color(0xFF17795A),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const ClassListPage())),
                        ),
                        _QuickAction(
                          icon: Icons.calendar_month_rounded,
                          label: 'Jadwal matkul',
                          color: const Color(0xFF6D4FC2),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const ScheduleFullPage())),
                        ),
                        _QuickAction(
                          icon: Icons.event_available_rounded,
                          label: 'Kehadiran',
                          color: const Color(0xFF1D4E9E),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const AttendanceCenterPage())),
                        ),
                        _QuickAction(
                          icon: Icons.document_scanner_rounded,
                          label: 'Foto',
                          color: const Color(0xFF475569),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const ScannerCenterPage())),
                        ),
                        _QuickAction(
                          icon: Icons.account_balance_wallet_rounded,
                          label: 'Keuangan',
                          color: const Color(0xFF0F766E),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const FinanceCenterPage())),
                        ),
                        _QuickAction(
                          icon: Icons.drive_folder_upload_outlined,
                          label: 'Google Drive',
                          color: const Color(0xFF3B7DD8),
                          onTap: () => _driveDialog(context),
                        ),
                        _QuickAction(
                          icon: Icons.print_rounded,
                          label: 'Cetak KRS/KHS',
                          color: const Color(0xFF64748B),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const KrsKhsPage())),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ---- Tugas terdekat ----
            SectionHeader('Tugas terdekat',
                action: 'Semua', onAction: () {
                  // buka shell tab Kelas -> tab Tugas
                  Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const ClassListPage(initialTab: 1)));
                }),
            if (upcomingTasks.isEmpty)
              const _MiniEmpty(
                  icon: Icons.task_alt, text: 'Tidak ada tugas aktif. Kerja bagus!')
            else
              ...upcomingTasks.take(3).map((t) => _TaskTile(
                assignment: t.a,
                classroom: t.k,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            AssignmentDetailPage(assignmentId: t.a.id))),
              )),

            // ---- Pengumuman ----
            const SectionHeader('Pengumuman'),
            if (pengumuman.isEmpty)
              const _MiniEmpty(icon: Icons.campaign_outlined, text: 'Belum ada pengumuman.')
            else
              ...pengumuman.take(3).map((p) {
                final k = store.classroomById(p.classroomId);
                return Card(
                  child: ListTile(
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                          color: SIAM.infoSoft,
                          borderRadius: BorderRadius.circular(11)),
                      child: const Icon(Icons.campaign,
                          color: SIAM.info, size: 19),
                    ),
                    title: Text(p.judul,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    subtitle: Text(
                        '${p.isi}\n${k == null ? '' : (store.courseById(k.courseId)?.nama ?? '')} • ${timeAgo(p.waktu)}',
                        style: const TextStyle(fontSize: 12)),
                    isThreeLine: true,
                    onTap: () => showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: Text(p.judul),
                        content: Text('${p.isi}\n\n${formatDatePanjang(p.waktu)}'),
                        actions: [
                          FilledButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Tutup')),
                        ],
                      ),
                    ),
                  ),
                );
              }),

            // ---- Materi terbaru (pintasan slide 4) ----
            const SectionHeader('Materi terbaru'),
            _MateriTerbaruList(studentId: u.id),
          ],
        ),
      ),
    );
  }

  void _openNotifications(BuildContext context) {
    // Shell memakai IndexedStack; dari beranda kita push halaman notifikasi.
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const _NotificationsStandalone()));
  }
}

/// Notifikasi standalone (dari ikon lonceng beranda).
class _NotificationsStandalone extends StatelessWidget {
  const _NotificationsStandalone();

  @override
  Widget build(BuildContext context) {
    // reuse halaman notifikasi
    return const NotificationsPlaceholder();
  }
}

// ---------------------------------------------------------------------------
// Kartu real-time
// ---------------------------------------------------------------------------

class _RealtimeCard extends StatelessWidget {
  final ScheduledItem item;
  final bool showNoteIcon;
  final VoidCallback onBook;
  final VoidCallback onEnvelope;
  final VoidCallback onNote;
  final VoidCallback onCheckIn;

  const _RealtimeCard({
    super.key,
    required this.item,
    required this.showNoteIcon,
    required this.onBook,
    required this.onEnvelope,
    required this.onNote,
    required this.onCheckIn,
  });

  @override
  Widget build(BuildContext context) {
    final berlangsung = item.statusChip == 'Berlangsung';
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white,
        border: Border.all(
          color: berlangsung ? SIAM.success.withValues(alpha: 0.55) : SIAM.line,
          width: berlangsung ? 1.4 : 1,
        ),
      ),
      child: _RealtimeCardInner(
        item: item,
        onBook: onBook,
        onEnvelope: onEnvelope,
        onNote: onNote,
        onCheckIn: onCheckIn,
        showNoteIcon: showNoteIcon,
        berlangsung: berlangsung,
      ),
    );
  }
}

class _RealtimeCardInner extends StatelessWidget {
  final ScheduledItem item;
  final bool showNoteIcon;
  final bool berlangsung;
  final VoidCallback onBook;
  final VoidCallback onEnvelope;
  final VoidCallback onNote;
  final VoidCallback onCheckIn;
  const _RealtimeCardInner({
    required this.item,
    required this.showNoteIcon,
    required this.berlangsung,
    required this.onBook,
    required this.onEnvelope,
    required this.onNote,
    required this.onCheckIn,
  });

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        StatusChip(item.statusChip,
            color: chipColorFor(item.statusChip),
            icon: berlangsung ? Icons.bolt : Icons.schedule),
        const Spacer(),
        Flexible(
          child: Text(
              'Pertemuan ke-${item.session.ke} dari ${item.classroom.jumlahPertemuan}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: const TextStyle(
                  color: SIAM.inkSub,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()])),
        ),
      ]),
      const SizedBox(height: 10),
      Text(item.course.nama,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              color: SIAM.ink,
              fontSize: 18.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3)),
      const SizedBox(height: 1),
      Text(
          '${item.course.kode} • ${item.course.sks} SKS • Kelas ${item.classroom.kodeKelas}',
          style: const TextStyle(
              color: SIAM.inkSub,
              fontSize: 12,
              fontFeatures: [FontFeature.tabularFigures()])),
      const SizedBox(height: 8),
      Row(children: [
        const Icon(Icons.person_outline, size: 15, color: SIAM.inkSub),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
              '${item.dosen.nama}${item.dosen.gelar != null ? ', ${item.dosen.gelar}' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: SIAM.ink, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ),
      ]),
      const SizedBox(height: 2),
      Wrap(
        spacing: 12,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _metaSeg(Icons.meeting_room_outlined, item.classroom.ruangan),
          _metaSeg(Icons.schedule_outlined,
              '${formatDatePendek(item.mulai)} • ${rentangWaktu(item.mulai, item.classroom.durasiMenit)}'),
        ],
      ),
      if (item.session.pokokBahasan.isNotEmpty) ...[
        const SizedBox(height: 2),
        Row(children: [
          const Icon(Icons.menu_book_outlined,
              size: 15, color: SIAM.inkSub),
          const SizedBox(width: 4),
          Expanded(
            child: Text('Pokok bahasan: ${item.session.pokokBahasan}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: SIAM.inkSub, fontSize: 12.5)),
          ),
        ]),
      ],
      const SizedBox(height: 10),
      Row(children: [
        if (berlangsung)
          Expanded(
            child: FilledButton.icon(
              onPressed: onCheckIn,
              style: FilledButton.styleFrom(
                backgroundColor: SIAM.success,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(42),
              ),
              icon: const Icon(Icons.how_to_reg, size: 20),
              label: const Text('Absen sekarang',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          )
        else
          const SizedBox.shrink(),
        if (berlangsung) const SizedBox(width: 8),
        _CardIconButton(
          icon: Icons.menu_book_rounded,
          tooltip: 'Buka kelas (materi & tugas)',
          onTap: onBook,
        ),
        const SizedBox(width: 8),
        if (showNoteIcon)
          _CardIconButton(
            icon: Icons.edit_note_rounded,
            tooltip: 'Buka Note kelas ini',
            onTap: onNote,
            highlight: true,
          )
        else
          _CardIconButton(
            icon: Icons.mail_outline_rounded,
            tooltip: 'Ajukan izin tidak hadir (sampai 1 jam sebelum kelas)',
            onTap: onEnvelope,
          ),
      ]),
      if (!berlangsung && !showNoteIcon)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            storeIzinHint(item),
            style: const TextStyle(
                color: SIAM.inkFaint, fontSize: 10.5, height: 1.3),
          ),
        ),
    ]);
  }

  /// Segmen meta (ikon + teks) yang elastis: memendek dengan elipsis bila
  /// layar sempit, pindah baris bila perlu - tidak pernah overflow.
  Widget _metaSeg(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: SIAM.inkSub),
      const SizedBox(width: 4),
      Flexible(
        child: Text(text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: SIAM.inkSub,
                fontSize: 12.5,
                fontFeatures: [FontFeature.tabularFigures()])),
      ),
    ],
  );
}

String storeIzinHint(ScheduledItem item) {
  final now = DateTime.now();
  if (!item.mulai.isAfter(now)) return '';
  final h = item.mulai.difference(now).inHours;
  if (h >= 1) return 'Izin dapat diajukan sampai 1 jam sebelum kelas.';
  return 'Batas pengajuan izin: 1 jam sebelum kelas.';
}

class _CardIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool highlight;
  const _CardIconButton(
      {required this.icon, required this.tooltip, required this.onTap, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: highlight ? SIAM.infoSoft : SIAM.tile,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(icon,
                size: 21,
                color: highlight ? SIAM.info : SIAM.inkSub),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Quick action grid
// ---------------------------------------------------------------------------

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction(
      {required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: SIAM.line),
            ),
            padding: const EdgeInsets.all(8),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(height: 7),
              Text(label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: SIAM.ink,
                      height: 1.2)),
            ]),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tile tugas & materi
// ---------------------------------------------------------------------------

class _TaskTile extends StatelessWidget {
  final Assignment assignment;
  final Classroom classroom;
  final VoidCallback onTap;
  const _TaskTile({required this.assignment, required this.classroom, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final scheme = Theme.of(context).colorScheme;
    final course = store.courseById(classroom.courseId);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.assignment, color: scheme.primary, size: 20),
        ),
        title: Text(assignment.judul,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
        subtitle: Text(
            '${course?.nama ?? ''} • ${assignmentTypeLabel(assignment.jenis)}'
                '${assignment.isGroup ? ' • Kelompok' : ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12)),
        trailing: CountDownPill(assignment.tenggat),
      ),
    );
  }
}

class _MateriTerbaruList extends StatelessWidget {
  final String studentId;
  const _MateriTerbaruList({required this.studentId});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final items = <({CourseMaterial m, Classroom k})>[];
    for (final k in store.classesForStudent(studentId)) {
      for (final m in store.materialsOf(k.id).take(1)) {
        items.add((m: m, k: k));
      }
    }
    items.sort((a, b) => b.m.tanggal.compareTo(a.m.tanggal));
    if (items.isEmpty) {
      return const _MiniEmpty(icon: Icons.library_books_outlined, text: 'Belum ada materi.');
    }
    return Column(
      children: items.take(4).map((t) {
        final course = store.courseById(t.k.courseId);
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: ListTile(
            dense: true,
            leading: Icon(
              t.m.tipe == 'pdf' ? Icons.picture_as_pdf : Icons.description,
              color: t.m.tipe == 'pdf' ? SIAM.danger : SIAM.info,
            ),
            title: Text(t.m.judul,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: Text(course?.nama ?? '',
                style: const TextStyle(fontSize: 11.5)),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => MaterialDetailPage(materialId: t.m.id))),
          ),
        );
      }).toList(),
    );
  }
}

class _MiniEmpty extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MiniEmpty({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Row(children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.outline),
        const SizedBox(width: 8),
        Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.outline))),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Dialog Zoom & Drive (integrasi - posisi WP10)
// ---------------------------------------------------------------------------

Future<void> _zoomDialog(BuildContext context) async {
  final store = context.store;
  final u = store.currentUser!;
  // link rapat demo berdasarkan jadwal terdekat
  final cards = store.realtimeCards(u.id, max: 1);
  final link = cards.isEmpty
      ? 'https://zoom.us/j/91234567890'
      : 'https://zoom.us/j/9${cards.first.session.id.hashCode.abs() % 9000000000 + 1000000000}';
  if (!context.mounted) return;
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Zoom meeting'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(cards.isEmpty
                ? 'Tidak ada kelas berlangsung. Gunakan tautan umum kelas:'
                : 'Rapat ${cards.first.course.nama} (pertemuan ke-${cards.first.session.ke}):'),
            const SizedBox(height: 10),
            SelectableText(link,
                style: const TextStyle(fontSize: 12, color: Color(0xFF1D4E9E))),
            const SizedBox(height: 12),
            Text('Tautan rapat disalin dari sistem; pada produksi terintegrasi '
                'dengan SSO kampus (DEC08).',
                style: TextStyle(fontSize: 11.5, color: Theme.of(ctx).colorScheme.outline)),
          ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        FilledButton.icon(
          onPressed: () async {
            Navigator.pop(ctx);
            final uri = Uri.parse(link);
            final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
            if (!ok && ctx.mounted) toast(ctx, 'Tidak bisa membuka Zoom.', error: true);
          },
          icon: const Icon(Icons.open_in_new, size: 18),
          label: const Text('Buka Zoom'),
          style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
        ),
      ],
    ),
  );
}

Future<void> _driveDialog(BuildContext context) async {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Google Drive'),
      content: const Text(
        'Drive adalah layanan eksternal (integrasi WP10 - tidak dibangun ulang '
            'di aplikasi).\n\nPada demo ini, hasil Note dan scanner dapat dibagikan '
            'langsung ke aplikasi lain (termasuk Drive) lewat menu bagikan sistem.',
        style: TextStyle(fontSize: 13, height: 1.4),
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Mengerti')),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Sheet pengajuan izin (dari kartu jadwal - slide 3 & 11)
// ---------------------------------------------------------------------------

class _IzinSheet extends StatefulWidget {
  final ClassSession session;
  final ScheduledItem item;
  const _IzinSheet({required this.session, required this.item});

  @override
  State<_IzinSheet> createState() => _IzinSheetState();
}

class _IzinSheetState extends State<_IzinSheet> {
  PermissionType _tipe = PermissionType.izin;
  final _alasan = TextEditingController();
  final _lampiran = <String>[];
  bool _busy = false;

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final store = context.store;
    setState(() => _busy = true);
    final err = store.submitIzin(
      classroomId: widget.item.classroom.id,
      sessionId: widget.session.id,
      studentId: store.currentUser!.id,
      tipe: _tipe,
      alasan: _alasan.text,
      lampiran: _lampiran,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      toast(context, err, error: true);
    } else {
      Navigator.pop(context);
      toast(context, 'Izin terkirim ke dosen. Balasan akan tampil di sini.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final can = store.canSubmitIzin(widget.session);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 14),
          Text('Ajukan izin - ${widget.item.course.nama}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          Text(
              'Pertemuan ke-${widget.session.ke} • ${formatDatePendek(widget.session.mulai)} '
                  '• ${rentangWaktu(widget.session.mulai, widget.item.classroom.durasiMenit)}',
              style: TextStyle(fontSize: 12.5, color: scheme.outline)),
          const SizedBox(height: 14),
          if (!can)
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Jendela pengajuan izin sudah ditutup (maksimal 1 jam sebelum '
                    'kelas). Hubungi dosen melalui jalur lain.',
                style: TextStyle(fontSize: 12, color: Color(0xFF991B1B)),
              ),
            ),
          DropdownButtonFormField<PermissionType>(
            initialValue: _tipe,
            decoration: const InputDecoration(labelText: 'Jenis izin'),
            items: PermissionType.values
                .map((t) => DropdownMenuItem(value: t, child: Text(permissionTypeLabel(t))))
                .toList(),
            onChanged: (v) => setState(() => _tipe = v ?? PermissionType.izin),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _alasan,
            maxLines: 3,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Alasan (minimal 10 karakter)',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            onPressed: can
                ? () async {
              // lampiran bukti (surat dokter dll) - pilih gambar
              final picked = await showModalBottomSheet<String>(
                context: context,
                builder: (c) => SafeArea(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    ListTile(
                      leading: const Icon(Icons.photo_camera),
                      title: const Text('Ambil foto bukti'),
                      onTap: () => Navigator.pop(c, 'camera'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.photo_library),
                      title: const Text('Pilih dari galeri'),
                      onTap: () => Navigator.pop(c, 'gallery'),
                    ),
                  ]),
                ),
              );
              if (picked == null) return;
              // Simulasi pemilihan berkas (demo client-side)
              setState(() => _lampiran.add(
                  picked == 'camera' ? 'bukti-foto-${DateTime.now().millisecondsSinceEpoch}.jpg' : 'bukti-galeri-${DateTime.now().millisecondsSinceEpoch}.jpg'));
            }
                : null,
            icon: const Icon(Icons.attach_file, size: 18),
            label: Text(_lampiran.isEmpty
                ? 'Lampirkan bukti (opsional)'
                : '${_lampiran.length} berkas terlampir'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
          ),
          if (_lampiran.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 6,
                children: _lampiran
                    .map((f) => Chip(
                    label: Text(f.split('/').last, style: const TextStyle(fontSize: 11)),
                    onDeleted: () => setState(() => _lampiran.remove(f))))
                    .toList(),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: (can && !_busy) ? _submit : null,
            child: _busy
                ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                : const Text('Kirim izin ke dosen'),
          ),
        ],
      ),
    );
  }
}

// Helper kecil: lonceng beranda membuka halaman notifikasi yang sama.
class NotificationsPlaceholder extends StatelessWidget {
  const NotificationsPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const NotificationsPage();
  }
}