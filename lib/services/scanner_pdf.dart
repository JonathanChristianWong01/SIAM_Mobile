// ============================================================================
// Scanner dokumen (slide 6 - UC14)
// Filter gambar + penggabungan halaman menjadi satu file PDF.
// Maks 20 halaman (Business Rules). Berkas disimpan privat di dokumen aplikasi;
// pada produksi gunakan storage privat bertanda tangan (Blueprint IV).
// ============================================================================

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';

enum ScannerFilter {
  asli('Asli'),
  dokumen('Dokumen'),
  abuAbu('Abu-abu'),
  hitamPutih('Hitam putih');

  final String label;
  const ScannerFilter(this.label);
}

/// ColorFilter untuk pratinjau UI (ColorFiltered widget) maupun pembakaran
/// piksel saat membuat PDF - konsisten keduanya.
ColorFilter? colorFilterFor(ScannerFilter f) {
  switch (f) {
    case ScannerFilter.asli:
      return null;
    case ScannerFilter.dokumen:
      return const ColorFilter.matrix(<double>[
        1.12, 0, 0, 0, -18,
        0, 1.12, 0, 0, -18,
        0, 0, 1.12, 0, -18,
        0, 0, 0, 1, 0,
      ]);
    case ScannerFilter.abuAbu:
      const lum = <double>[
        0.2126, 0.7152, 0.0722, 0, 0,
      ];
      return const ColorFilter.matrix(<double>[
        ...lum, 0,
        ...lum, 0,
        ...lum, 0,
        0, 0, 0, 1, 0,
      ]);
    case ScannerFilter.hitamPutih:
    // grayscale + kontras tinggi (approximasi threshold di sekitar 128)
      return const ColorFilter.matrix(<double>[
        3, 0, 0, 0, -384,
        0, 3, 0, 0, -384,
        0, 0, 3, 0, -384,
        0, 0, 0, 1, 0,
      ]);
  }
}

Future<ui.Image> decodeImageFile(String path) async {
  final bytes = await File(path).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  return frame.image;
}

/// Render gambar dengan filter + rotasi menjadi PNG (untuk dibakar ke PDF).
Future<Uint8List> renderFilteredPng(
    String path, {
      ScannerFilter filter = ScannerFilter.asli,
      int rotateTurns = 0,
      int maxDim = 1600,
    }) async {
  final src = await decodeImageFile(path);
  // Turunkan resolusi agar PDF tidak membengkak.
  final scale =
  (maxDim / (src.width < src.height ? src.height : src.width)) < 1
      ? maxDim / (src.width < src.height ? src.height : src.width)
      : 1.0;
  final w = (src.width * scale).round().clamp(1, 100000);
  final h = (src.height * scale).round().clamp(1, 100000);

  final turns = ((rotateTurns % 4) + 4) % 4;
  final outW = turns.isOdd ? h : w;
  final outH = turns.isOdd ? w : h;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = Paint()
    ..isAntiAlias = true
    ..filterQuality = FilterQuality.high;
  final cf = colorFilterFor(filter);
  if (cf != null) paint.colorFilter = cf;

  canvas.save();
  canvas.translate(outW / 2, outH / 2);
  canvas.rotate(turns * 1.5707963267948966);
  canvas.translate(-w / 2, -h / 2);
  canvas.drawImageRect(
    src,
    Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
    Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    paint,
  );
  canvas.restore();

  final img = await recorder.endRecording().toImage(outW, outH);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  src.dispose();
  img.dispose();
  return data!.buffer.asUint8List();
}

/// Gabungkan halaman-halaman (path gambar + filter per halaman) menjadi satu PDF.
Future<Uint8List> buildScannedPdf(List<({String path, ScannerFilter filter, int rotation})> pages,
    {String title = 'Dokumen'}) async {
  final doc = pw.Document(title: title);
  for (final p in pages) {
    final png = await renderFilteredPng(p.path, filter: p.filter, rotateTurns: p.rotation);
    final uiImg = await decodeImageBytes(png);
    final pwImg = pw.MemoryImage(png);
    // Skala ke lebar A4 dengan rasio terjaga.
    const pageW = 595.28; // A4 dalam point
    const margin = 28.0;
    const maxW = pageW - margin * 2;
    final ratio = uiImg.height == 0 ? 1.0 : uiImg.width / uiImg.height;
    const drawW = maxW;
    final drawH = maxW / ratio;
    uiImg.dispose();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => pw.Center(
          child: pw.Image(pwImg, width: drawW, height: drawH, fit: pw.BoxFit.contain),
        ),
      ),
    );
  }
  return doc.save();
}

Future<ui.Image> decodeImageBytes(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  return frame.image;
}

/// Folder privat untuk hasil scan & audio note.
Future<Directory> ensureDir(String name) async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}/$name');
  if (!await dir.exists()) await dir.create(recursive: true);
  return dir;
}
