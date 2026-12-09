// ============================================================================
// Cara mengumpulkan tugas (slide 10)
// - Individu: minimal satu berkas, konfirmasi, bisa dibatalkan sebelum dinilai.
// - Kelompok: ketua pilih anggota dari peserta kelas, atur persen kontribusi
//   (>=1%, total 100%), bisa memakai kelompok sebelumnya.
// - Berkas dari fitur Foto (scanner) otomatis terisi via DraftTransfer.
// ============================================================================

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/store_scope.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../services/draft_transfer.dart';
import '../../widgets/common.dart';
import 'scanner_center.dart';

class SubmitPage extends StatefulWidget {
  final String assignmentId;
  final bool canReuseGroups;
  const SubmitPage({super.key, required this.assignmentId, this.canReuseGroups = true});

  @override
  State<SubmitPage> createState() => _SubmitPageState();
}

class _SubmitPageState extends State<SubmitPage> {
  final _picker = ImagePicker();
  final _berkas = <String>[];
  final _keterangan = TextEditingController();

  // mode kelompok
  late final Set<String> _anggota;
  String? _leaderId;
  final Map<String, double> _kontribusi = {};
  String? _reuseGroupId;
  bool _init = false;

  SiamStore get _store => context.store;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final store = context.store;
    final a = store.assignmentById(widget.assignmentId)!;
    if (a.isGroup) {
      final u = store.currentUser!;
      _anggota = {u.id};
      _leaderId = u.id;
      for (final m in store.studentsOf(a.classroomId)) {
        _kontribusi[m.id] = 100.0; // diperbarui saat jumlah anggota berubah
      }
      _recalcEqual();
      // kelompok sebelumnya yang pernah diikuti (slide 10)
      final prev = store.previousGroupsOf(a.id, u.id);
      if (prev.isNotEmpty) {
        _reuseGroupId = prev.first.id;
        _applyGroup(prev.first);
      }
    }
    // draf dari scanner (slide 6 -> "Kirim ke tugas")
    final draft = DraftTransfer.take(widget.assignmentId);
    if (draft != null) {
      _berkas.add(draft.path.split('/').last);
    }
  }

  @override
  void dispose() {
    _keterangan.dispose();
    super.dispose();
  }

  void _applyGroup(Group g) {
    _anggota
      ..clear()
      ..addAll(g.memberIds);
    _leaderId = g.leaderId;
    final store = context.store;
    for (final m in store.studentsOf(g.classroomId)) {
      _kontribusi.putIfAbsent(m.id, () => 100.0);
    }
    _recalcEqual();
  }

  void _recalcEqual() {
    if (_anggota.isEmpty) return;
    final each = 100.0 / _anggota.length;
    for (final id in _kontribusi.keys) {
      _kontribusi[id] = _anggota.contains(id) ? double.parse(each.toStringAsFixed(1)) : 0;
    }
    // sesuaikan pembulatan agar total tepat 100
    final total = _kontribusi.values.where((v) => v > 0).fold(0.0, (s, v) => s + v);
    final diff = 100.0 - total;
    if (diff.abs() > 0.001 && _anggota.isNotEmpty) {
      final first = _anggota.first;
      _kontribusi[first] = (_kontribusi[first] ?? 0) + diff;
    }
  }

  // ------------------------------------------------------------------ berkas
  Future<void> _pickImages(ImageSource source) async {
    try {
      final List<XFile> picked;
      if (source == ImageSource.camera) {
        final f = await _picker.pickImage(source: source, imageQuality: 90);
        picked = f == null ? const <XFile>[] : <XFile>[f];
      } else {
        picked = await _picker.pickMultiImage(imageQuality: 90);
      }
      if (picked.isEmpty) return;
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/berkas');
      if (!await dir.exists()) await dir.create(recursive: true);
      for (final f in picked) {
        final ext = f.name.split('.').last;
        final name =
            'lampiran_${DateTime.now().millisecondsSinceEpoch}_${f.name.split('.').first}.$ext';
        await File(f.path).copy('${dir.path}/$name');
        setState(() => _berkas.add(name));
      }
    } catch (e) {
      if (mounted) toast(context, 'Gagal memilih berkas: $e', error: true);
    }
  }

  void _addManualFile() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah nama berkas'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
              hintText: 'mis. laporan.pdf', labelText: 'Nama berkas'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                setState(() => _berkas.add(ctrl.text.trim()));
              }
              Navigator.pop(ctx);
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------- submit
  Future<void> _submitIndividu() async {
    if (_berkas.isEmpty) {
      toast(context, 'Minimal satu berkas wajib dilampirkan sebelum diserahkan.',
          error: true);
      return;
    }
    final ok = await showConfirm(
      context,
      title: 'Serahkan pengajuan?',
      message: '${_berkas.length} berkas akan diserahkan ke dosen dengan waktu '
          'server ${formatTime(DateTime.now())}. Pengajuan bisa dibatalkan '
          'selama belum dinilai.',
      confirmLabel: 'Serahkan',
    );
    if (!ok) return;
    final err = _store.submitIndividu(
      assignmentId: widget.assignmentId,
      studentId: _store.currentUser!.id,
      berkas: List.of(_berkas),
      keterangan: _keterangan.text,
    );
    if (!mounted) return;
    if (err != null) {
      toast(context, err, error: true);
    } else {
      Navigator.pop(context, true);
    }
  }

  Future<void> _submitKelompok() async {
    if (_berkas.isEmpty) {
      toast(context, 'Lampirkan minimal satu berkas kelompok.', error: true);
      return;
    }
    if (_anggota.length < 2) {
      toast(context, 'Kelompok minimal 2 anggota.', error: true);
      return;
    }
    final total = _anggota.fold(0.0, (s, id) => s + (_kontribusi[id] ?? 0));
    if ((total - 100).abs() > 0.51) {
      toast(context, 'Total kontribusi harus 100% (saat ini ${total.toStringAsFixed(1)}%).',
          error: true);
      return;
    }
    final ok = await showConfirm(
      context,
      title: 'Serahkan untuk semua anggota?',
      message: 'Kelompok ${_anggota.length} orang dengan ${_berkas.length} berkas '
          'akan diserahkan atas nama semua anggota. Kontribusi terkunci versi.',
      confirmLabel: 'Serahkan',
    );
    if (!ok) return;
    final Map<String, double> kontrib = {};
    for (final id in _anggota) {
      kontrib[id] = _kontribusi[id] ?? 0;
    }
    final err = _store.submitKelompok(
      assignmentId: widget.assignmentId,
      leaderId: _leaderId!,
      memberIds: _anggota.toList(),
      kontribusi: kontrib,
      keterangan: _keterangan.text,
      berkas: List.of(_berkas),
      reuseGroupId: _reuseGroupId,
    );
    if (!mounted) return;
    if (err != null) {
      toast(context, err, error: true);
    } else {
      Navigator.pop(context, true);
    }
  }

  // -------------------------------------------------------------------- UI
  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final a = store.assignmentById(widget.assignmentId);
    if (a == null) {
      return const Scaffold(body: Center(child: Text('Tugas tidak ditemukan')));
    }
    final u = store.currentUser!;
    final scheme = Theme.of(context).colorScheme;
    final isGroup = a.isGroup;
    final peserta = store.studentsOf(a.classroomId);

    return Scaffold(
      appBar: AppBar(title: Text(isGroup ? 'Pengumpulan kelompok' : 'Pengumpulan tugas')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 100),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a.judul,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                  const SizedBox(height: 4),
                  Text('Tenggat ${formatDatePanjang(a.tenggat)} • ${countdown(a.tenggat)}',
                      style: TextStyle(fontSize: 12, color: scheme.outline)),
                ]),
              ),
            ),
          ),

          const SectionHeader('1. Lampiran berkas'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(
                onPressed: () => _pickImages(ImageSource.camera),
                icon: const Icon(Icons.photo_camera, size: 18),
                label: const Text('Kamera', style: TextStyle(fontSize: 12.5)),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              ),
              OutlinedButton.icon(
                onPressed: () => _pickImages(ImageSource.gallery),
                icon: const Icon(Icons.photo_library, size: 18),
                label: const Text('Galeri', style: TextStyle(fontSize: 12.5)),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  await Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const ScannerCenterPage()));
                },
                icon: const Icon(Icons.document_scanner, size: 18),
                label: const Text('Dari scanner', style: TextStyle(fontSize: 12.5)),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              ),
              OutlinedButton.icon(
                onPressed: _addManualFile,
                icon: const Icon(Icons.note_add, size: 18),
                label: const Text('Nama berkas', style: TextStyle(fontSize: 12.5)),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              ),
            ]),
          ),
          if (_berkas.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(children: _berkas
                  .map((f) => Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.insert_drive_file,
                      color: Color(0xFF1D4E9E)),
                  title: Text(f, style: const TextStyle(fontSize: 12.5)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () => setState(() => _berkas.remove(f)),
                  ),
                ),
              ))
                  .toList()),
            )
          else
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text('Berkas wajib ada sebelum diserahkan (min. 1).',
                  style: TextStyle(fontSize: 12, color: Color(0xFFBC3B2E))),
            ),

          TextField(
            controller: _keterangan,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Keterangan (opsional)',
              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 8),

          if (isGroup) ...[
            const SectionHeader('2. Anggota kelompok'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                margin: EdgeInsets.zero,
                child: Column(children: [
                  for (final m in peserta)
                    CheckboxListTile(
                      dense: true,
                      value: _anggota.contains(m.id),
                      title: Text(m.nama,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: m.id == u.id
                                  ? FontWeight.w800
                                  : FontWeight.w500)),
                      subtitle: _anggota.contains(m.id)
                          ? Row(children: [
                        Expanded(
                          child: Slider(
                            value: (_kontribusi[m.id] ?? 1).clamp(1, 100),
                            min: 1,
                            max: 100,
                            divisions: 99,
                            label: '${(_kontribusi[m.id] ?? 0).toStringAsFixed(0)}%',
                            onChanged: (v) => setState(() {
                              _kontribusi[m.id] = v;
                              // jaga total 100: sesuaikan anggota pertama
                              final others = _anggota
                                  .where((x) => x != m.id)
                                  .fold(0.0, (s, x) => s + (_kontribusi[x] ?? 0));
                              final sisa = 100.0 - v - others;
                              if (_anggota.length > 1 && sisa >= 1) {
                                final adjust = _anggota.firstWhere((x) => x != m.id,
                                    orElse: () => '');
                                if (adjust.isNotEmpty) {
                                  _kontribusi[adjust] =
                                      double.parse(sisa.toStringAsFixed(1));
                                }
                              }
                            }),
                          ),
                        ),
                        SizedBox(
                          width: 46,
                          child: Text(
                              '${(_kontribusi[m.id] ?? 0).toStringAsFixed(0)}%',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700),
                              textAlign: TextAlign.end),
                        ),
                      ])
                          : null,
                      secondary: _anggota.contains(m.id)
                          ? IconButton(
                        icon: Icon(
                          m.id == _leaderId
                              ? Icons.star
                              : Icons.star_border,
                          color: m.id == _leaderId
                              ? const Color(0xFF946200)
                              : scheme.outline,
                          size: 20,
                        ),
                        tooltip: 'Jadikan ketua',
                        onPressed: () => setState(() => _leaderId = m.id),
                      )
                          : null,
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          _anggota.add(m.id);
                          _kontribusi.putIfAbsent(m.id, () => 1);
                        } else {
                          if (m.id == u.id && _anggota.length == 1) return; // minimal Anda sendiri
                          _anggota.remove(m.id);
                          if (m.id == _leaderId) _leaderId = u.id;
                        }
                        _recalcEqual();
                      }),
                    ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(children: [
                Expanded(
                  child: Text(
                    'Total kontribusi: '
                        '${_anggota.fold(0.0, (s, id) => s + (_kontribusi[id] ?? 0)).toStringAsFixed(1)}% '
                        '(harus 100%, min. 1% per anggota)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: (_anggota.fold(0.0, (s, id) => s + (_kontribusi[id] ?? 0)) - 100)
                          .abs() <
                          0.51
                          ? const Color(0xFF17795A)
                          : const Color(0xFFBC3B2E),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(_recalcEqual),
                  child: const Text('Bagi rata'),
                ),
              ]),
            ),
            if (widget.canReuseGroups &&
                store.previousGroupsOf(a.id, u.id).isNotEmpty) ...[
              const SectionHeader('Pakai kelompok sebelumnya'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(spacing: 8, children: store.previousGroupsOf(a.id, u.id)
                    .map((g) => ChoiceChip(
                  label: Text(g.nama, style: const TextStyle(fontSize: 12)),
                  selected: _reuseGroupId == g.id,
                  onSelected: (_) => setState(() {
                    _reuseGroupId = g.id;
                    _applyGroup(g);
                  }),
                ))
                    .toList()),
              ),
            ],
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Nilai kelompok dihitung dari kontribusi: anggota dengan kontribusi '
                    '>= rata-rata (100/n) mendapat nilai sama; kurang dari itu dikurangi '
                    'selisihnya (slide 14).',
                style: TextStyle(fontSize: 11, color: scheme.outline, height: 1.4),
              ),
            ),
          ],
        ],
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: isGroup ? _submitKelompok : _submitIndividu,
            icon: const Icon(Icons.send, size: 18),
            label: Text(isGroup
                ? 'Pilih kelompok dan serahkan'
                : 'Tambah pengajuan & serahkan'),
          ),
        ),
      ),
    );
  }
}