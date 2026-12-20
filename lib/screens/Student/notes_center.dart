// ============================================================================
// Fitur Note (slide 5 / UC13)
// - Catatan per materi, teks, rekam suara, ruang coret.
// - Tersimpan otomatis (debounce) - demo: shared_preferences + berkas lokal.
// - Ruang coret: pilih Foto / Kosong / Materi lalu coret-coret; ada Urungkan,
//   Foto asli, dan Buang foto; "Tetapkan ke catatan" menyimpan.
// - Kirim catatan: PDF dibagikan ke aplikasi lain (Termasuk Drive/teman).
// Catatan bersifat privat (milik mahasiswa); salinan dibagikan eksplisit.
// ============================================================================

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/store_scope.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../services/audio_note.dart';
import '../../services/scanner_pdf.dart';
import '../../widgets/common.dart';

// ---------------------------------------------------------------------------
// Daftar catatan
// ---------------------------------------------------------------------------

class NotesCenterPage extends StatelessWidget {
  const NotesCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final u = store.currentUser;
      if (u == null) return const SizedBox.shrink();
      final notes = store.notesOf(u.id);

      return Scaffold(
        appBar: AppBar(title: const Text('Note')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Navigator.push(
              ctx,
              MaterialPageRoute(
                  builder: (_) => NoteEditorPage(
                      note: Note(
                        id: newId('note'),
                        studentId: u.id,
                        classroomId: store.classesForStudent(u.id).firstOrNull?.id ?? '',
                      )))),
          icon: const Icon(Icons.add),
          label: const Text('Catatan baru'),
        ),
        body: notes.isEmpty
            ? const EmptyState(
          icon: Icons.edit_note,
          title: 'Belum ada catatan',
          subtitle: 'Buat catatan per materi - teks, suara, dan coretan '
              'tersimpan otomatis di satu tempat.',
        )
            : ListView.builder(
          padding: const EdgeInsets.only(bottom: 90),
          itemCount: notes.length,
          itemBuilder: (c, i) {
            final n = notes[i];
            final k = store.classroomById(n.classroomId);
            final course = k == null ? null : store.courseById(k.courseId);
            return Dismissible(
              key: ValueKey(n.id),
              direction: DismissDirection.endToStart,
              background: Container(
                color: const Color(0xFFBC3B2E),
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                child: const Icon(Icons.delete, color: Colors.white),
              ),
              onDismissed: (_) => store.deleteNote(n.id),
              child: Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF946200).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.edit_note, color: Color(0xFF946200)),
                  ),
                  title: Text(n.judul,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13.5)),
                  subtitle: Text(
                      '${course?.nama ?? 'Umum'} • ${timeAgo(n.updatedAt)}'
                          '${n.audioPath != null ? ' • ada rekaman' : ''}'
                          '${n.gambarPath != null ? ' • ada gambar' : ''}',
                      style: const TextStyle(fontSize: 11.5)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                      c, MaterialPageRoute(builder: (_) => NoteEditorPage(note: n))),
                ),
              ),
            );
          },
        ),
      );
    });
  }
}

// ---------------------------------------------------------------------------
// Editor catatan
// ---------------------------------------------------------------------------

class NoteEditorPage extends StatefulWidget {
  final Note note;

  const NoteEditorPage({super.key, required this.note});

  factory NoteEditorPage.newNote(
      {required String classroomId, String? materiId}) =>
      NoteEditorPage(
        note: Note(
          id: newId('note'),
          studentId: '',
          classroomId: classroomId,
          materiId: materiId,
        ),
      );

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  late Note _note;
  late final TextEditingController _judul;
  late final TextEditingController _teks;
  Timer? _debounce;
  final AudioNoteService _audio = AudioNoteService();
  bool _recording = false;
  Duration _recDur = Duration.zero;
  Timer? _recTimer;
  bool _playing = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final store = context.store;
    _note = widget.note.studentId.isEmpty
        ? Note(
      id: widget.note.id,
      studentId: store.currentUser?.id ?? '',
      classroomId: widget.note.classroomId,
      materiId: widget.note.materiId,
      judul: 'Catatan baru',
    )
        : widget.note;
    _judul = TextEditingController(text: _note.judul);
    _teks = TextEditingController(text: _note.teks);
  }

  void _scheduleSave() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      _note
        ..judul = _judul.text
        ..teks = _teks.text;
      context.store.upsertNote(_note); // auto-save
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _recTimer?.cancel();
    _audio.dispose();
    _judul.dispose();
    _teks.dispose();
    super.dispose();
  }

  // ---- audio ----
  Future<void> _toggleRecord() async {
    if (_recording) {
      final path = await _audio.stopRecording();
      if (!mounted) return;
      _recTimer?.cancel();
      setState(() {
        _recording = false;
        if (path != null) _note.audioPath = path;
      });
      _scheduleSave();
      if (path == null) {
        toast(context, 'Rekaman gagal (izin mikrofon ditolak?).', error: true);
      } else {
        toast(context, 'Rekaman tersimpan otomatis.');
      }
    } else {
      final path = await _audio.startRecording(
          'note_${_note.id}_${DateTime.now().millisecondsSinceEpoch}');
      if (!mounted) return;
      if (path == null) {
        toast(context, 'Tidak bisa merekam - periksa izin mikrofon.', error: true);
        return;
      }
      setState(() {
        _recording = true;
        _recDur = Duration.zero;
      });
      _recTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        setState(() => _recDur += const Duration(seconds: 1));
      });
    }
  }

  Future<void> _togglePlay() async {
    final path = _note.audioPath;
    if (path == null) return;
    if (_playing) {
      await _audio.stopPlayback();
      if (!mounted) return;
      setState(() => _playing = false);
    } else {
      final ok = await _audio.play(path);
      if (!mounted) return;
      setState(() => _playing = ok);
      if (!ok) toast(context, 'Berkas audio tidak dapat diputar.', error: true);
    }
  }

  // ---- gambar / ruang coret ----
  Future<void> _openDrawing(BuildContext context, String mode) async {
    String? bgPath;
    if (mode == 'foto') {
      try {
        final f = await ImagePicker().pickImage(source: ImageSource.gallery);
        bgPath = f?.path;
      } catch (_) {}
    }
    if (!context.mounted) return;
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => DrawingPage(
          backgroundImage: bgPath,
          title: mode == 'materi' ? 'Coret dari materi' : 'Ruang coret',
        ),
      ),
    );
    if (!context.mounted) return;
    if (result != null) {
      setState(() => _note.gambarPath = result);
      _scheduleSave();
      toast(context, 'Tetapan ke catatan tersimpan.');
    }
  }

  // ---- kirim ----
  Future<void> _sharePdf() async {
    final store = context.store;
    final k = store.classroomById(_note.classroomId);
    final course = k == null ? null : store.courseById(k.courseId);
    final doc = pw.Document(title: _note.judul);
    final children = <pw.Widget>[
      pw.Text('SIAM Mobile - Catatan Kuliah',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
      pw.SizedBox(height: 4),
      pw.Text(_note.judul, style: const pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 2),
      pw.Text('${course?.nama ?? ''} • ${formatDatePanjang(DateTime.now())}',
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
      pw.SizedBox(height: 10),
      if (_note.teks.isNotEmpty)
        pw.Text(_note.teks, style: const pw.TextStyle(fontSize: 11, lineSpacing: 4)),
      if (_note.audioPath != null) ...[
        pw.SizedBox(height: 8),
        pw.Text('[Rekaman suara dilampirkan - dengarkan di aplikasi SIAM]',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
      ],
    ];
    if (_note.gambarPath != null && await File(_note.gambarPath!).exists()) {
      try {
        final bytes = await File(_note.gambarPath!).readAsBytes();
        children.add(pw.SizedBox(height: 10));
        children.add(pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.contain));
      } catch (_) {}
    }
    doc.addPage(pw.Page(build: (c) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start, children: children)));
    final bytes = await doc.save();
    await Printing.sharePdf(
        bytes: bytes, filename: '${_note.judul.replaceAll(' ', '_')}.pdf');
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final scheme = Theme.of(context).colorScheme;
    final kelas = store.classesForStudent(store.currentUser?.id ?? '');
    final materi = _note.classroomId.isEmpty
        ? <CourseMaterial>[]
        : store.materialsOf(_note.classroomId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan'),
        actions: [
          IconButton(
            tooltip: 'Salin teks',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _teks.text));
              if (context.mounted) toast(context, 'Teks disalin.');
            },
            icon: const Icon(Icons.copy_all),
          ),
          IconButton(
            tooltip: 'Kirim catatan (PDF)',
            onPressed: _sharePdf,
            icon: const Icon(Icons.send),
          ),
          IconButton(
            tooltip: 'Hapus catatan',
            onPressed: () async {
              final ok = await showConfirm(context,
                  title: 'Hapus catatan?',
                  message: 'Catatan dihapus permanen dari perangkat ini.',
                  confirmLabel: 'Hapus',
                  danger: true);
              if (ok) {
                store.deleteNote(_note.id);
                if (context.mounted) Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _judul,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            decoration: const InputDecoration(
                hintText: 'Judul catatan', border: InputBorder.none, filled: false),
            onChanged: (_) => _scheduleSave(),
          ),
          const Divider(),
          // kelas + materi
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _note.classroomId.isEmpty ? null : _note.classroomId,
                isExpanded: true,
                isDense: true,
                decoration: const InputDecoration(labelText: 'Mata kuliah'),
                items: kelas
                    .map((k) => DropdownMenuItem(
                    value: k.id,
                    child: Text(
                        store.courseById(k.courseId)?.nama ?? k.id,
                        style: const TextStyle(fontSize: 12.5),
                        overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _note.classroomId = v;
                    _note.materiId = null;
                  });
                  _scheduleSave();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: materi.any((m) => m.id == _note.materiId)
                    ? _note.materiId
                    : null,
                isExpanded: true,
                isDense: true,
                decoration: const InputDecoration(labelText: 'Materi'),
                items: materi
                    .map((m) => DropdownMenuItem(
                    value: m.id,
                    child: Text(m.judul,
                        style: const TextStyle(fontSize: 12.5),
                        overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (v) {
                  setState(() => _note.materiId = v);
                  _scheduleSave();
                },
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: scheme.outlineVariant),
            ),
            padding: const EdgeInsets.all(10),
            child: TextField(
              controller: _teks,
              maxLines: 8,
              decoration: const InputDecoration(
                hintText: 'Tulis catatan kuliah di sini... (tersimpan otomatis)',
                border: InputBorder.none,
                filled: false,
              ),
              onChanged: (_) => _scheduleSave(),
            ),
          ),
          const SizedBox(height: 8),
          Text('Tersimpan otomatis • terakhir ${timeAgo(_note.updatedAt)}',
              style: TextStyle(fontSize: 10.5, color: scheme.outline)),

          // ---- Rekaman suara ----
          const SectionHeader('Rekaman suara'),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                if (_recording)
                  Expanded(
                    child: Row(children: [
                      const Icon(Icons.fiber_manual_record,
                          color: Color(0xFFBC3B2E), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Merekam... ${_recDur.inMinutes.toString().padLeft(2, '0')}:${( _recDur.inSeconds % 60).toString().padLeft(2, '0')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ]),
                  )
                else
                  Expanded(
                    child: Text(
                      _note.audioPath != null
                          ? 'Rekaman tersimpan (${_note.audioPath!.split('/').last})'
                          : 'Belum ada rekaman',
                      style: TextStyle(fontSize: 12.5, color: scheme.outline),
                    ),
                  ),
                if (_note.audioPath != null && !_recording)
                  IconButton(
                    onPressed: _togglePlay,
                    icon: Icon(_playing ? Icons.stop_circle : Icons.play_circle_outline),
                    tooltip: _playing ? 'Hentikan' : 'Putar rekaman',
                  ),
                FilledButton.icon(
                  onPressed: _toggleRecord,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    backgroundColor:
                    _recording ? const Color(0xFFBC3B2E) : scheme.primary,
                  ),
                  icon: Icon(_recording ? Icons.stop : Icons.mic, size: 18),
                  label: Text(_recording ? 'Selesai' : 'Rekam'),
                ),
              ]),
            ),
          ),

          // ---- Ruang coret ----
          const SectionHeader('Ruang coret'),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (_note.gambarPath != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(File(_note.gambarPath!),
                        height: 180, width: double.infinity, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openDrawing(context, 'materi'),
                        icon: const Icon(Icons.brush, size: 16),
                        label: const Text('Coret lagi', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          setState(() => _note.gambarPath = null);
                          _scheduleSave();
                        },
                        icon: const Icon(Icons.delete_outline, size: 16),
                        label:
                        const Text('Buang foto', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ]),
                ] else ...[
                  const Text('Pilih Foto, Kosong, atau Materi lalu coret-coret. '
                      'Hasil ditetapkan ke catatan.',
                      style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, children: [
                    OutlinedButton.icon(
                      onPressed: () => _openDrawing(context, 'foto'),
                      icon: const Icon(Icons.photo_camera, size: 16),
                      label: const Text('Dari foto', style: TextStyle(fontSize: 12)),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openDrawing(context, 'kosong'),
                      icon: const Icon(Icons.draw, size: 16),
                      label: const Text('Kanvas kosong', style: TextStyle(fontSize: 12)),
                    ),
                    OutlinedButton.icon(
                      onPressed: materi.isEmpty
                          ? null
                          : () => _openDrawing(context, 'materi'),
                      icon: const Icon(Icons.menu_book, size: 16),
                      label: const Text('Dari materi', style: TextStyle(fontSize: 12)),
                    ),
                  ]),
                ],
              ]),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _sharePdf,
            icon: const Icon(Icons.ios_share, size: 18),
            label: const Text('Kirim catatan (Teman / Drive / Gemini)'),
          ),
          const SizedBox(height: 6),
          Text(
            'Dikirim dari halaman catatan yang sedang dibuka. Catatan privat - '
                'hanya Anda yang melihat kecuali dibagikan.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10.5, color: scheme.outline),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ruang coret (drawing canvas)
// ---------------------------------------------------------------------------

class _Stroke {
  final Color color;
  final double width;
  final List<Offset> points = [];
  _Stroke(this.color, this.width);
}

class DrawingPage extends StatefulWidget {
  final String? backgroundImage;
  final String title;
  const DrawingPage({super.key, this.backgroundImage, this.title = 'Ruang coret'});

  @override
  State<DrawingPage> createState() => _DrawingPageState();
}

class _DrawingPageState extends State<DrawingPage> {
  final List<_Stroke> _strokes = [];
  final _canvasKey = GlobalKey();
  ui.Image? _bg;
  Color _color = const Color(0xFFBC3B2E);
  double _width = 4;
  bool _showOriginal = true;

  static const _colors = [
    Color(0xFFBC3B2E),
    Color(0xFF1D4E9E),
    Color(0xFF17795A),
    Color(0xFF111827),
    Color(0xFF946200),
    Color(0xFF6D4FC2),
  ];

  @override
  void initState() {
    super.initState();
    _loadBg();
  }

  Future<void> _loadBg() async {
    if (widget.backgroundImage == null) return;
    try {
      final img = await decodeImageFile(widget.backgroundImage!);
      if (mounted) setState(() => _bg = img);
    } catch (_) {}
  }

  void _undo() {
    if (_strokes.isNotEmpty) setState(() => _strokes.removeLast());
  }

  void _clear() => setState(_strokes.clear);

  /// Render kanvas menjadi PNG lalu "Tetapkan ke catatan".
  Future<void> _apply() async {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    final size = box?.size ?? const Size(360, 640);
    const scale = 2.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(scale);
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..color = Colors.white);
    if (_bg != null && _showOriginal) {
      final srcW = _bg!.width.toDouble();
      final srcH = _bg!.height.toDouble();
      final r = srcW / srcH;
      double dw = size.width, dh = size.width / r;
      if (dh < size.height) {
        dh = size.height;
        dw = size.height * r;
      }
      canvas.drawImageRect(
        _bg!,
        Rect.fromLTWH(0, 0, srcW, srcH),
        Rect.fromLTWH((size.width - dw) / 2, (size.height - dh) / 2, dw, dh),
        Paint()..isAntiAlias = true,
      );
    }
    for (final s in _strokes) {
      final paint = Paint()
        ..color = s.color
        ..strokeWidth = s.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final path = Path();
      for (int i = 0; i < s.points.length; i++) {
        if (i == 0) {
          path.moveTo(s.points[i].dx, s.points[i].dy);
        } else {
          path.lineTo(s.points[i].dx, s.points[i].dy);
        }
      }
      canvas.drawPath(path, paint);
    }
    final img = await recorder.endRecording().toImage(
        (size.width * scale).round(), (size.height * scale).round());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    if (data == null) return;
    try {
      final dir = await ensureDir('catatan');
      final name = 'coretan_${DateTime.now().millisecondsSinceEpoch}.png';
      await File('${dir.path}/$name').writeAsBytes(data.buffer.asUint8List());
      if (mounted) Navigator.pop(context, '${dir.path}/$name');
    } catch (_) {
      if (mounted) {
        toast(context, 'Gagal menyimpan gambar.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (_bg != null)
            TextButton(
              onPressed: () => setState(() => _showOriginal = !_showOriginal),
              child: Text(_showOriginal ? 'Foto asli' : 'Sembunyikan'),
            ),
        ],
      ),
      body: Column(children: [
        // toolbar
        Container(
          color: const Color(0xFFF3F4F6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                ..._colors.map((c) => GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: _color == c ? Colors.black : Colors.transparent,
                          width: 2.5),
                    ),
                  ),
                )),
              ]),
              Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    onPressed: () => setState(
                            () => _width = _width == 4 ? 10 : (_width == 10 ? 2 : 4)),
                    icon: const Icon(Icons.line_weight),
                    tooltip: 'Ketebalan garis'),
                IconButton(onPressed: _undo, icon: const Icon(Icons.undo), tooltip: 'Urungkan'),
                IconButton(
                    onPressed: _clear,
                    icon: const Icon(Icons.layers_clear),
                    tooltip: 'Bersihkan'),
              ]),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            onPanStart: (d) => setState(() {
              final s = _Stroke(_color, _width);
              s.points.add(d.localPosition);
              _strokes.add(s);
            }),
            onPanUpdate: (d) {
              if (_strokes.isEmpty) return;
              setState(() => _strokes.last.points.add(d.localPosition));
            },
            child: Container(
              key: _canvasKey,
              color: Colors.white,
              child: CustomPaint(
                painter: _CanvasPainter(
                    strokes: _strokes, bg: _showOriginal ? _bg : null),
                size: Size.infinite,
              ),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      final f = await ImagePicker().pickImage(source: ImageSource.gallery);
                      if (f != null) {
                        final img = await decodeImageFile(f.path);
                        setState(() => _bg = img);
                      }
                    } catch (_) {}
                  },
                  icon: const Icon(Icons.photo, size: 18),
                  label: const Text('Foto'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _apply,
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Tetapkan ke catatan'),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _CanvasPainter extends CustomPainter {
  final List<_Stroke> strokes;
  final ui.Image? bg;
  _CanvasPainter({required this.strokes, this.bg});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height), Paint()..color = Colors.white);
    if (bg != null) {
      final srcW = bg!.width.toDouble();
      final srcH = bg!.height.toDouble();
      final r = srcW / srcH;
      double dw = size.width, dh = size.width / r;
      if (dh < size.height) {
        dh = size.height;
        dw = size.height * r;
      }
      canvas.drawImageRect(
        bg!,
        Rect.fromLTWH(0, 0, srcW, srcH),
        Rect.fromLTWH((size.width - dw) / 2, (size.height - dh) / 2, dw, dh),
        Paint()..isAntiAlias = true,
      );
    }
    for (final s in strokes) {
      if (s.points.length < 2) {
        if (s.points.length == 1) {
          canvas.drawCircle(s.points.first, s.width / 2, Paint()..color = s.color);
        }
        continue;
      }
      final paint = Paint()
        ..color = s.color
        ..strokeWidth = s.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
      for (final p in s.points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CanvasPainter old) => true;
}
