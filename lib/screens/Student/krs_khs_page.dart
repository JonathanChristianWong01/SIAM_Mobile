// ============================================================================
// Cetak KRS & KHS (slide 4) - lembar pilihan lalu dokumen dibuka.
// Posisi: integrasi akademik (WP10) - data resmi dari SIAKAD, tidak dibangun
// ulang. Di demo, KRS = kelas yang diambil, KHS = nilai akhir semester (mock).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/store_scope.dart';
import '../../core/utils.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';

class KrsKhsPage extends StatelessWidget {
  const KrsKhsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final u = store.currentUser;
    if (u == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Cetak KRS / KHS')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.print, size: 54, color: Color(0xFF1D4E9E)),
            const SizedBox(height: 12),
            const Text('Pilih dokumen akademik',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text('Data resmi bersumber dari SIAKAD (integrasi). '
                'Versi demo menampilkan data kelas & nilai lokal.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: scheme.outline)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: _pilihanCard(
                  context,
                  icon: Icons.fact_check_outlined,
                  title: 'KRS',
                  subtitle: 'Kartu Rencana Studi\n${store.krsOf(u.id).length} kelas diambil',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const KrsDocPage())),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _pilihanCard(
                  context,
                  icon: Icons.policy_outlined,
                  title: 'KHS',
                  subtitle: 'Kartu Hasil Studi\nIPS demo: ${store.ips()}',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const KhsDocPage())),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _pilihanCard(BuildContext context,
      {required IconData icon,
        required String title,
        required String subtitle,
        required VoidCallback onTap}) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Icon(icon, size: 34, color: scheme.primary),
            const SizedBox(height: 8),
            Text(title,
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            const SizedBox(height: 2),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: scheme.outline, height: 1.4)),
          ]),
        ),
      ),
    );
  }
}

/// Kop dokumen bersama
List<pw.Widget> _kop(SiamStore store, String judul) {
  final u = store.currentUser!;
  return [
    pw.Text('SIAM MOBILE - DOKUMEN AKADEMIK (DEMO)',
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
    pw.SizedBox(height: 2),
    pw.Text('UNIVERSITAS CONTOH INDONESIA',
        style: const pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
    pw.Text('Fakultas Teknik - Program Studi Informatika',
        style: const pw.TextStyle(fontSize: 10)),
    pw.Divider(thickness: 1),
    pw.SizedBox(height: 2),
    pw.Text(judul, style: const pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
    pw.SizedBox(height: 6),
    pw.Text('Nama  : ${u.nama}'),
    pw.Text('NIM   : ${u.username}'),
    pw.Text('Prodi : ${u.prodi}   Semester: ${u.semester}   Kelas: ${u.kelas ?? '-'}'),
    pw.SizedBox(height: 10),
  ];
}

class KrsDocPage extends StatelessWidget {
  const KrsDocPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final u = store.currentUser;
      if (u == null) return const SizedBox.shrink();
      final krs = store.krsOf(u.id);
      final totalSks = krs.fold<int>(0, (s, k) {
        final c = store.courseById(k.courseId);
        return s + (c?.sks ?? 0);
      });

      return Scaffold(
        appBar: AppBar(title: const Text('KRS - Kartu Rencana Studi')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            final doc = pw.Document(title: 'KRS ${u.username}');
            doc.addPage(pw.Page(build: (c) => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  ..._kop(store, 'KARTU RENCANA STUDI (KRS) - ${store.currentSemester ?? '-'}'),
                  pw.TableHelper.fromTextArray(
                    headerStyle: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
                    cellStyle: const pw.TextStyle(fontSize: 9),
                    headers: ['Kode', 'Mata Kuliah', 'SKS', 'Kelas', 'Ruang', 'Dosen', 'Jadwal'],
                    data: krs.map((k) {
                      final course = store.courseById(k.courseId);
                      final dosen = store.userById(k.dosenId);
                      return [
                        course?.kode ?? '-',
                        course?.nama ?? '-',
                        '${course?.sks ?? 0}',
                        k.kodeKelas,
                        k.ruangan,
                        dosen?.nama ?? '-',
                        '${kNamaHari[k.weekday]} ${jamDariMenit(k.startMinute)}',
                      ];
                    }).toList(),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text('Total SKS: $totalSks',
                      style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                  pw.SizedBox(height: 24),
                  pw.Align(
                      alignment: pw.Alignment.centerRight,
                      child: pw.Column(children: [
                        pw.Text(formatDatePendek(DateTime.now())),
                        pw.Text('Mahasiswa'),
                        pw.SizedBox(height: 24),
                        pw.Text(u.nama,
                            style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                        pw.Text('NIM ${u.username}'),
                      ])),
                ])));
            final bytes = await doc.save();
            await Printing.layoutPdf(
                onLayout: (format) => bytes, name: 'KRS_${u.username}.pdf');
          },
          icon: const Icon(Icons.print, size: 18),
          label: const Text('Cetak / Simpan PDF'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Total: ${krs.length} kelas • $totalSks SKS',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...krs.map((k) {
              final course = store.courseById(k.courseId);
              final dosen = store.userById(k.dosenId);
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  dense: true,
                  title: Text(course?.nama ?? k.id,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      '${course?.kode} • ${course?.sks} SKS • ${k.kodeKelas} • ${k.ruangan}\n'
                          '${dosen?.nama ?? ''} • ${kNamaHari[k.weekday]} ${jamDariMenit(k.startMinute)}',
                      style: const TextStyle(fontSize: 11.5)),
                ),
              );
            }),
            const SizedBox(height: 8),
            Text('KRS resmi diterbitkan SIAKAD setelah persetujuan dosen '
                'PA (integrasi WP10).',
                style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.outline)),
          ],
        ),
      );
    });
  }
}

class KhsDocPage extends StatelessWidget {
  const KhsDocPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final u = store.currentUser;
      if (u == null) return const SizedBox.shrink();
      final khs = store.khsOf(u.id);

      return Scaffold(
        appBar: AppBar(title: const Text('KHS - Kartu Hasil Studi')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            final doc = pw.Document(title: 'KHS ${u.username}');
            doc.addPage(pw.Page(build: (c) => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  ..._kop(store, 'KARTU HASIL STUDI (KHS) - ${store.currentSemester ?? '-'}'),
                  pw.TableHelper.fromTextArray(
                    headerStyle: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
                    cellStyle: const pw.TextStyle(fontSize: 9),
                    headers: ['Mata Kuliah', 'SKS', 'Nilai'],
                    data: khs
                        .map((e) => [
                      e.key,
                      '-',
                      e.value.toStringAsFixed(2),
                    ])
                        .toList(),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text('IPS (demo): ${store.ips()}',
                      style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                  pw.SizedBox(height: 24),
                  pw.Align(
                      alignment: pw.Alignment.centerRight,
                      child: pw.Column(children: [
                        pw.Text(formatDatePendek(DateTime.now())),
                        pw.Text('Mahasiswa'),
                        pw.SizedBox(height: 24),
                        pw.Text(u.nama,
                            style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                        pw.Text('NIM ${u.username}'),
                      ])),
                ])));
            final bytes = await doc.save();
            await Printing.layoutPdf(
                onLayout: (format) => bytes, name: 'KHS_${u.username}.pdf');
          },
          icon: const Icon(Icons.print, size: 18),
          label: const Text('Cetak / Simpan PDF'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (khs.isEmpty)
              const EmptyState(
                icon: Icons.policy_outlined,
                title: 'Nilai belum tersedia',
                subtitle: 'KHS terisi setelah dosen memfinalisasi nilai (DEC05).',
              )
            else ...[
              Text('IPS demo: ${store.ips()}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 8),
              ...khs.map((e) => Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  dense: true,
                  title: Text(e.key,
                      style: const TextStyle(fontSize: 13)),
                  trailing: Text(e.value.toStringAsFixed(2),
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 15)),
                ),
              )),
              const SizedBox(height: 8),
              Text('Nilai demo dihitung dari gradebook lokal; nilai resmi '
                  'bersumber dari SIAKAD.',
                  style: TextStyle(fontSize: 11,
                      color: Theme.of(context).colorScheme.outline)),
            ],
          ],
        ),
      );
    });
  }
}