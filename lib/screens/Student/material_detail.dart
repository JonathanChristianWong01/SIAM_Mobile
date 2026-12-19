// Detail materi (UC06) + pintasan "buat catatan dari materi" (slide 4/5).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/store_scope.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import 'notes_center.dart';

class MaterialDetailPage extends StatelessWidget {
  final String materialId;
  const MaterialDetailPage({super.key, required this.materialId});

  pw.Document _buildDoc(CourseMaterial m) {
    final doc = pw.Document(title: m.judul);
    doc.addPage(pw.Page(build: (ctx) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('SIAM Mobile - Materi Kelas',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
        pw.SizedBox(height: 6),
        pw.Text(m.judul,
            style: const pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 10),
        if (m.isi.isNotEmpty) pw.Text(m.isi, style: const pw.TextStyle(fontSize: 12)),
      ],
    )));
    return doc;
  }

  Future<void> _sharePdf(BuildContext context, CourseMaterial m) async {
    final bytes = await _buildDoc(m).save();
    await Printing.sharePdf(bytes: bytes, filename: '${m.judul}.pdf');
  }

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      CourseMaterial? m;
      for (final x in store.data.materials) {
        if (x.id == materialId) {
          m = x;
          break;
        }
      }
      if (m == null) {
        return const Scaffold(body: Center(child: Text('Materi tidak ditemukan')));
      }
      final mat = m;
      final k = store.classroomById(mat.classroomId);
      final course = k == null ? null : store.courseById(k.courseId);
      final sesi = mat.sessionId == null ? null : store.sessionById(mat.sessionId!);
      final scheme = Theme.of(ctx).colorScheme;

      return Scaffold(
        appBar: AppBar(title: Text(course?.nama ?? 'Materi')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(mat.judul,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              StatusChip(mat.tipe.toUpperCase(), color: scheme.primary),
              if (sesi != null)
                StatusChip('Pertemuan ke-${sesi.ke}', color: const Color(0xFF6B7280)),
              StatusChip(formatDatePendek(mat.tanggal), color: const Color(0xFF6B7280)),
            ]),
            const SizedBox(height: 14),
            if (sesi != null && sesi.pokokBahasan.isNotEmpty) ...[
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.menu_book, color: Color(0xFF1D4E9E)),
                  title: const Text('Pokok bahasan',
                      style: TextStyle(fontSize: 12, color: Colors.black54)),
                  subtitle: Text(sesi.pokokBahasan,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (mat.tipe == 'link') ...[
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.link, color: Color(0xFF2C6BB2)),
                  title: const Text('Tautan materi'),
                  subtitle: SelectableText(mat.isi, style: const TextStyle(fontSize: 12)),
                  trailing: IconButton(
                    icon: const Icon(Icons.open_in_new),
                    onPressed: () async {
                      final ok = await launchUrl(Uri.parse(mat.isi),
                          mode: LaunchMode.externalApplication);
                      if (!ok && ctx.mounted) {
                        toast(ctx, 'Tidak bisa membuka tautan.', error: true);
                      }
                    },
                  ),
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Text(mat.isi.isEmpty ? '(kosong)' : mat.isi,
                    style: const TextStyle(height: 1.55, fontSize: 13.5)),
              ),
            ],
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                        ClipboardData(text: '${mat.judul}\n\n${mat.isi}'));
                    if (ctx.mounted) toast(ctx, 'Teks materi disalin ke clipboard.');
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Salin'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _sharePdf(context, mat),
                  icon: const Icon(Icons.share, size: 18),
                  label: const Text('Bagikan PDF'),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () {
                Navigator.push(
                    ctx,
                    MaterialPageRoute(
                        builder: (_) => NoteEditorPage.newNote(
                            classroomId: mat.classroomId, materiId: mat.id)));
              },
              icon: const Icon(Icons.edit_note, size: 20),
              label: const Text('Buat catatan dari materi ini'),
            ),
            const SizedBox(height: 8),
            Text(
              'Akses materi dibatasi pada audiens kelas yang sah (Blueprint UC06).',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10.5, color: scheme.outline),
            ),
          ],
        ),
      );
    });
  }
}