// ============================================================================
// Dosen membagikan tugas (slide 16 / UC07)
// Judul, jenis (Tugas, Praktikum, Laporan, Presentasi, Kuis, UTS, UAS),
// tenggat, centang kelompok - mirip Google Classroom. Langsung muncul di
// daftar tugas mahasiswa (real-time) + notifikasi.
// ============================================================================

import 'package:flutter/material.dart';

import '../../core/store_scope.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

class CreateAssignmentPage extends StatefulWidget {
  final String classroomId;
  const CreateAssignmentPage({super.key, required this.classroomId});

  @override
  State<CreateAssignmentPage> createState() => _CreateAssignmentPageState();
}

class _CreateAssignmentPageState extends State<CreateAssignmentPage> {
  final _judul = TextEditingController();
  final _deskripsi = TextEditingController();
  AssignmentType _jenis = AssignmentType.tugas;
  DateTime _tenggat = DateTime.now().add(const Duration(days: 7, hours: 23));
  TimeOfDay _waktu = const TimeOfDay(hour: 23, minute: 59);
  bool _isGroup = false;
  final List<String> _lampiran = [];

  @override
  void dispose() {
    _judul.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _tenggat,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: _waktu);
    if (!mounted) return;
    setState(() {
      _waktu = t ?? _waktu;
      _tenggat = DateTime(d.year, d.month, d.day, _waktu.hour, _waktu.minute);
    });
  }

  void _submit() {
    if (_judul.text.trim().isEmpty) {
      toast(context, 'Judul wajib diisi.', error: true);
      return;
    }
    if (_tenggat.isBefore(DateTime.now())) {
      toast(context, 'Tenggat harus di masa depan.', error: true);
      return;
    }
    final store = context.store;
    store.createAssignment(
      classroomId: widget.classroomId,
      judul: _judul.text.trim(),
      jenis: _jenis,
      tenggat: _tenggat,
      deskripsi: _deskripsi.text.trim(),
      isGroup: _isGroup,
      lampiranDosen: List.of(_lampiran),
      actorId: store.activeDosen?.id ?? '',
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Buat tugas')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _judul,
            decoration: const InputDecoration(
                labelText: 'Judul tugas *', hintText: 'mis. Tugas 3 - RecyclerView'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<AssignmentType>(
            initialValue: _jenis,
            decoration: const InputDecoration(labelText: 'Jenis'),
            items: AssignmentType.values
                .map((t) => DropdownMenuItem(
                value: t, child: Text(assignmentTypeLabel(t))))
                .toList(),
            onChanged: (v) => setState(() => _jenis = v ?? _jenis),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: const InputDecoration(
                  labelText: 'Tenggat *', prefixIcon: Icon(Icons.event)),
              child: Text(
                  '${formatDatePanjang(_tenggat)} • ${_waktu.format(context)}',
                  style: const TextStyle(fontSize: 14)),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _deskripsi,
            maxLines: 4,
            decoration: const InputDecoration(
                labelText: 'Deskripsi / instruksi', alignLabelWithHint: true),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _isGroup,
            onChanged: (v) => setState(() => _isGroup = v ?? false),
            title: const Text('Tugas kelompok',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
            subtitle: const Text(
                'Mahasiswa memilih anggota & mengatur kontribusi (total 100%).',
                style: TextStyle(fontSize: 11.5)),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 8),
          const SectionHeader('Lampiran untuk mahasiswa (opsional)'),
          Wrap(spacing: 8, children: [
            ActionChip(
              avatar: const Icon(Icons.add, size: 16),
              label: const Text('Tambah lampiran (demo: nama berkas)',
                  style: TextStyle(fontSize: 12)),
              onPressed: () {
                final ctrl = TextEditingController();
                showDialog(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Nama berkas lampiran'),
                    content: TextField(
                        controller: ctrl,
                        decoration: const InputDecoration(hintText: 'soal-praktikum.pdf')),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c), child: const Text('Batal')),
                      FilledButton(
                        onPressed: () {
                          if (ctrl.text.trim().isNotEmpty) {
                            setState(() => _lampiran.add(ctrl.text.trim()));
                          }
                          Navigator.pop(c);
                        },
                        child: const Text('Tambah'),
                      ),
                    ],
                  ),
                );
              },
            ),
            ..._lampiran.map((f) => Chip(
              label: Text(f, style: const TextStyle(fontSize: 12)),
              onDeleted: () => setState(() => _lampiran.remove(f)),
            )),
          ]),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Text(
              'Tugas yang dibagikan langsung muncul di daftar tugas mahasiswa '
                  '(real-time) beserta notifikasi. Monitoring jumlah pengumpulan '
                  'dan penilaian tampil di tab Tugas.',
              style: TextStyle(fontSize: 11.5, color: scheme.onSurface, height: 1.4),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.send, size: 18),
            label: const Text('Bagikan ke kelas'),
          ),
        ],
      ),
    );
  }
}