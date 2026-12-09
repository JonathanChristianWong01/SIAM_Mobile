// Pengantar draf dari Scanner ke halaman pengumpulan tugas
// (slide 6 & 10: "scan jadi PDF -> Kirim ke tugas").

class DraftTransfer {
  static String? pdfPath;
  static String? assignmentId;

  static void hold({required String path, required String asgId}) {
    pdfPath = path;
    assignmentId = asgId;
  }

  /// Ambil dan bersihkan (sekali pakai).
  static ({String path, String assignmentId})? take(String? expectedAssignmentId) {
    if (pdfPath == null || assignmentId == null) return null;
    if (expectedAssignmentId != null && assignmentId != expectedAssignmentId) return null;
    final r = (path: pdfPath!, assignmentId: assignmentId!);
    pdfPath = null;
    assignmentId = null;
    return r;
  }
}