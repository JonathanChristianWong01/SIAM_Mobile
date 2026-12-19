// ============================================================================
// Fitur Foto: scanner dokumen (slide 6 / UC14)
// - Kamera terbuka lebih dulu, atau pilih dari galeri.
// - Hasil masuk scanner: filter Asli / Dokumen / Abu-abu / Hitam putih,
//   putar, hapus halaman (maks 20), tambah halaman, ubah nama dokumen.
// - Semua halaman digabung jadi satu file PDF -> bagikan (WhatsApp dll).
// - "Kirim ke tugas": pilih matkul + tugas, PDF terlampir di draft pengajuan.
// - Tanpa auto-submit: PDF hanya menjadi draf lampiran (UC14).
// ============================================================================

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:printing/printing.dart';

import '../../core/store_scope.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../services/draft_transfer.dart';
import '../../services/scanner_pdf.dart';
import '../../widgets/common.dart';
import 'submit_page.dart';

class _ScanPage {
  String path;
  ScannerFilter filter = ScannerFilter.asli;
  int rotation = 0;
  _ScanPage(this.path);
}

class ScannerCenterPage extends StatefulWidget {
  const ScannerCenterPage({super.key});

  @override
  State<ScannerCenterPage> createState() => _ScannerCenterPageState();
}

class _ScannerCenterPageState extends State<ScannerCenterPage> {
  final _picker = ImagePicker();
  final List<_ScanPage> _pages = [];
  String _namaDokumen = 'Dokumen Scan';
  String? _docId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _namaDokumen =
    'Dokumen Scan ${DateTime.now().day}/${DateTime.now().month} ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}';
  }

  // ------------------------------------------------------------ tambah halaman
  Future<void> _addPages(ImageSource source) async {
    if (_pages.length >= maxScannerPages) {
      toast(context, 'Maksimum $maxScannerPages halaman (Business Rules).', error: true);
      return;
    }
    try {
      setState(() => _busy = true);
      final List<XFile> picked;
      if (source == ImageSource.camera) {
        final f = await _picker.pickImage(source: source, imageQuality: 92);
        picked = f == null ? const <XFile>[] : <XFile>[f];
      } else {
        picked = await _picker.pickMultiImage(imageQuality: 92);
      }
      if (!mounted || picked.isEmpty) return;
      final dir = await ensureDir('scans');
      if (!mounted) return;
      for (final f in picked) {
        if (_pages.length >= maxScannerPages) break;
        // Business Rules (slide 7): batas ukuran lampiran per halaman.
        final len = await f.length();
        if (!mounted) return;
        if (len > maxScanPageBytes) {
          toast(context,
              'Halaman ${f.name} melebihi batas ukuran '
                  '${(maxScanPageBytes / (1024 * 1024)).toStringAsFixed(0)} MB - dilewati.',
              error: true);
          continue;
        }
        final name =
            'hal_${DateTime.now().millisecondsSinceEpoch}_${f.name.split('.').first}.jpg';
        final saved = await File(f.path).copy('${dir.path}/$name');
        if (!mounted) return;
        setState(() => _pages.add(_ScanPage(saved.path)));
      }
    } catch (e) {
      if (!mounted) return;
      toast(context, 'Gagal menambah halaman: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _addSourceSheet() {
    showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera),
            title: const Text('Kamera'),
            subtitle: const Text('Ambil dokumen langsung (kamera terbuka lebih dulu)'),
            onTap: () {
              Navigator.pop(c);
              _addPages(ImageSource.camera);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Galeri'),
            subtitle: const Text('Pilih beberapa foto sekaligus'),
            onTap: () {
              Navigator.pop(c);
              _addPages(ImageSource.gallery);
            },
          ),
        ]),
      ),
    );
  }

  // ------------------------------------------------------------- edit halaman
  void _editPage(int index) {
    final p = _pages[index];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c2, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Halaman ${index + 1} dari ${_pages.length}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ColorFiltered(
                  colorFilter: colorFilterFor(p.filter) ?? const ColorFilter.matrix(<double>[
                    1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0,
                  ]),
                  child: Transform.rotate(
                    angle: p.rotation * 1.5707963267948966,
                    child: Image.file(File(p.path),
                        height: 220, width: double.infinity, fit: BoxFit.contain),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: ScannerFilter.values
                  .map((f) => ChoiceChip(
                label: Text(f.label),
                selected: p.filter == f,
                onSelected: (_) => setSheetState(() => p.filter = f),
              ))
                  .toList()),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setSheetState(() => p.rotation = (p.rotation + 1) % 4),
                    icon: const Icon(Icons.rotate_90_degrees_cw, size: 18),
                    label: Text('Putar (${p.rotation * 90}°)',
                        style: const TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(c);
                      setState(() => _pages.removeAt(index));
                    },
                    style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFBC3B2E)),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus halaman', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
            ]),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------- actions
  Future<Uint8List> _buildPdf() async {
    final specs = _pages
        .map((p) => (path: p.path, filter: p.filter, rotation: p.rotation))
        .toList();
    return buildScannedPdf(specs, title: _namaDokumen);
  }

  Future<void> _sharePdf() async {
    if (_pages.isEmpty) {
      toast(context, 'Tambahkan halaman dulu.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final bytes = await _buildPdf();
      if (!mounted) return;
      // simpan salinan permanen (storage privat demo) - sekaligus menjadi
      // fallback "diunduh" bila share sheet tidak tersedia (slide 7)
      final dir = await ensureDir('scans');
      if (!mounted) return;
      final name = '${_namaDokumen.replaceAll(' ', '_')}.pdf';
      await File('${dir.path}/$name').writeAsBytes(bytes);
      if (!mounted) return;
      try {
        await Printing.sharePdf(bytes: bytes, filename: name);
      } catch (_) {
        if (!mounted) return;
        toast(context,
            'Share sheet tidak tersedia - PDF tersimpan sebagai salinan di folder pemindaian.');
      }
    } catch (e) {
      if (!mounted) return;
      toast(context, 'Gagal membuat PDF: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveDoc() async {
    if (_pages.isEmpty) return;
    final store = context.store;
    final u = store.currentUser;
    if (u == null) return;
    setState(() => _busy = true);
    try {
      final dir = await ensureDir('scans');
      final name = '${_namaDokumen.replaceAll(' ', '_')}.pdf';
      final bytes = await _buildPdf();
      await File('${dir.path}/$name').writeAsBytes(bytes);
      final doc = ScannedDoc(
        id: _docId ?? newId('scan'),
        studentId: u.id,
        nama: _namaDokumen,
        halaman: _pages.map((p) => p.path).toList(),
      );
      _docId = doc.id;
      store.upsertDoc(doc);
      if (mounted) toast(context, 'Dokumen tersimpan (${_pages.length} halaman).');
    } catch (e) {
      if (!mounted) return;
      toast(context, 'Gagal menyimpan: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendToAssignment() async {
    if (_pages.isEmpty) {
      toast(context, 'Tambahkan halaman dulu.', error: true);
      return;
    }
    final store = context.store;
    final u = store.currentUser;
    if (u == null) return;

    // 1) bangun PDF + simpan
    setState(() => _busy = true);
    String pdfPath;
    try {
      final dir = await ensureDir('scans');
      final name = '${_namaDokumen.replaceAll(' ', '_')}.pdf';
      final bytes = await _buildPdf();
      await File('${dir.path}/$name').writeAsBytes(bytes);
      pdfPath = '${dir.path}/$name';
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        toast(context, 'Gagal membuat PDF: $e', error: true);
      }
      return;
    }
    if (mounted) setState(() => _busy = false);

    // 2) pilih matkul (kelas)
    if (!mounted) return;
    final kelas = store.classesForStudent(u.id);
    final kTerpilih = await showModalBottomSheet<Classroom>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Kirim ke tugas - pilih mata kuliah',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          ...kelas.map((k) {
            final course = store.courseById(k.courseId);
            return ListTile(
              leading: const Icon(Icons.menu_book, color: Color(0xFF1D4E9E)),
              title: Text(course?.nama ?? k.id),
              subtitle: Text('${course?.kode} • Kelas ${k.kodeKelas}'),
              onTap: () => Navigator.pop(c, k),
            );
          }),
        ]),
      ),
    );
    if (kTerpilih == null) return;

    // 3) pilih tugas (yang masih menerima pengumpulan)
    if (!mounted) return;
    final tugas = store.assignmentsOf(kTerpilih.id);
    final aTerpilih = await showModalBottomSheet<Assignment>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Pilih tugas tujuan',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          if (tugas.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Belum ada tugas di kelas ini.'),
            )
          else
            ...tugas.map((a) {
              final sub = store.mySubmission(a.id, u.id);
              return ListTile(
                leading: Icon(
                    sub != null && sub.status != SubmissionStatus.dinilai
                        ? Icons.edit_note
                        : Icons.assignment,
                    color: const Color(0xFF1D4E9E)),
                title: Text(a.judul, style: const TextStyle(fontSize: 13.5)),
                subtitle: Text(
                    '${assignmentTypeLabel(a.jenis)} • tenggat ${formatDatePendek(a.tenggat)}'
                        '${sub != null ? (sub.status == SubmissionStatus.dinilai ? ' • sudah dinilai' : ' • sudah ada pengajuan') : ''}',
                    style: const TextStyle(fontSize: 11.5)),
                onTap: () => Navigator.pop(c, a),
              );
            }),
        ]),
      ),
    );
    if (aTerpilih == null) return;

    // 4) hand-off draf ke halaman pengumpulan (tanpa auto-submit - UC14)
    DraftTransfer.hold(path: pdfPath, asgId: aTerpilih.id);
    if (!mounted) return;
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => SubmitPage(assignmentId: aTerpilih.id)));
  }

  void _renameDoc() {
    final ctrl = TextEditingController(text: _namaDokumen);
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Nama dokumen'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              setState(() => _namaDokumen =
              ctrl.text.trim().isEmpty ? _namaDokumen : ctrl.text.trim());
              Navigator.pop(c);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------- UI
  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final u = store.currentUser;
    final docs = u == null ? <ScannedDoc>[] : store.docsOf(u.id);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Foto - Scanner dokumen'),
        actions: [
          IconButton(
            tooltip: 'Ubah nama dokumen',
            onPressed: _renameDoc,
            icon: const Icon(Icons.drive_file_rename_outline),
          ),
        ],
      ),
      body: _busy
          ? Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text('Memproses...', style: TextStyle(color: scheme.outline)),
        ]),
      )
          : ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(children: [
              Expanded(
                child: Text(_namaDokumen,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              StatusChip('${_pages.length}/$maxScannerPages',
                  color: _pages.length >= maxScannerPages
                      ? const Color(0xFFBC3B2E)
                      : const Color(0xFF1D4E9E),
                  icon: Icons.pages),
            ]),
          ),
          if (_pages.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(children: [
                    const Icon(Icons.document_scanner,
                        size: 54, color: Color(0xFF111827)),
                    const SizedBox(height: 10),
                    const Text('Tugas tulisan tangan jadi PDF tanpa aplikasi lain.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13)),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _addPages(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera, size: 18),
                          label: const Text('Buka kamera'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _addPages(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library, size: 18),
                          label: const Text('Galeri'),
                        ),
                      ),
                    ]),
                  ]),
                ),
              ),
            )
          else ...[
            // grid halaman
            SizedBox(
              height: 170,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: _pages.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (c, i) {
                  if (i == _pages.length) {
                    return InkWell(
                      onTap: _addSourceSheet,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 110,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: scheme.outlineVariant, width: 1.5),
                          color: Colors.white,
                        ),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo,
                                  color: scheme.primary, size: 30),
                              const SizedBox(height: 6),
                              Text('Tambah halaman',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 11, color: scheme.outline)),
                            ]),
                      ),
                    );
                  }
                  final p = _pages[i];
                  return InkWell(
                    onTap: () => _editPage(i),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 110,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Stack(children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: ColorFiltered(
                            colorFilter: colorFilterFor(p.filter) ??
                                const ColorFilter.matrix(<double>[
                                  1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0,
                                  0, 0, 0, 0, 0, 1, 0,
                                ]),
                            child: Transform.rotate(
                              angle: p.rotation * 1.5707963267948966,
                              child: Image.file(File(p.path),
                                  width: 110, height: 140, fit: BoxFit.cover),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          left: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text('${i + 1}',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 10)),
                          ),
                        ),
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white70,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(p.filter.label,
                                style: const TextStyle(
                                    fontSize: 9, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ]),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Ketuk halaman untuk mengatur filter '
                  '(Asli / Dokumen / Abu-abu / Hitam putih), putar, atau hapus.',
                  style: TextStyle(fontSize: 11.5, color: scheme.outline)),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(children: [
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _addSourceSheet,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Tambah halaman'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _saveDoc,
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: const Text('Simpan'),
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _sharePdf,
                      icon: const Icon(Icons.ios_share, size: 18),
                      label: const Text('Jadikan PDF & bagikan'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _sendToAssignment,
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF17795A)),
                      icon: const Icon(Icons.assignment, size: 18),
                      label: const Text('Kirim ke tugas'),
                    ),
                  ),
                ]),
                const SizedBox(height: 6),
                Text('PDF dibagikan lewat menu sistem (WhatsApp dll). '
                    'Kirim ke tugas = lampiran draf, tanpa auto-submit.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10.5, color: scheme.outline)),
              ]),
            ),
          ],

          // dokumen tersimpan
          if (docs.isNotEmpty) ...[
            const SectionHeader('Dokumen tersimpan'),
            ...docs.map((d) => Card(
              margin:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.picture_as_pdf,
                    color: Color(0xFFBC3B2E)),
                title: Text(d.nama,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: Text(
                    '${d.halaman.length} halaman • ${timeAgo(d.updatedAt)}',
                    style: const TextStyle(fontSize: 11.5)),
                trailing: TextButton.icon(
                  onPressed: () async {
                    // bangun ulang dari halaman tersimpan
                    final specs = d.halaman
                        .map((p) =>
                    (path: p, filter: ScannerFilter.asli, rotation: 0))
                        .where((s) => File(s.path).existsSync())
                        .toList();
                    if (specs.isEmpty) {
                      toast(context, 'Berkas halaman sudah tidak ada.',
                          error: true);
                      return;
                    }
                    setState(() => _busy = true);
                    try {
                      final bytes = await buildScannedPdf(specs,
                          title: d.nama);
                      await Printing.sharePdf(
                          bytes: bytes, filename: '${d.nama}.pdf');
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
                  icon: const Icon(Icons.share, size: 16),
                  label: const Text('PDF'),
                ),
              ),
            )),
          ],
        ],
      ),
    );
  }
}