// ============================================================================
// SIAM Mobile - Model data
// Baseline: SIAM_Mobile_Dokumen_Induk_OOAD.docx (Blueprint 0.1) dan
// Presentasi_SIAM_Mobile.pptx (18 slide).
//
// Catatan arsitektur: model dibuat serializable (toJson/fromJson) agar dapat
// dipertahankan ke shared_preferences pada demo client-side, dan future-proof
// untuk backend REST /api/v1 pada tahap integrasi (WP02+).
// ============================================================================

import 'dart:convert';

// ---------------------------------------------------------------------------
// Enum
// ---------------------------------------------------------------------------

enum Role { mahasiswa, dosen }

Role roleFromName(String s) => Role.values.firstWhere((e) => e.name == s);

enum AttendanceStatus {
  hadir, // H
  izin, // I
  sakit, // S
  alpa, // A
}

String attendanceLabel(AttendanceStatus s) => switch (s) {
  AttendanceStatus.hadir => 'Hadir',
  AttendanceStatus.izin => 'Izin',
  AttendanceStatus.sakit => 'Sakit',
  AttendanceStatus.alpa => 'Alpa',
};

String attendanceCode(AttendanceStatus s) => switch (s) {
  AttendanceStatus.hadir => 'H',
  AttendanceStatus.izin => 'I',
  AttendanceStatus.sakit => 'S',
  AttendanceStatus.alpa => 'A',
};

AttendanceStatus? attendanceStatusFromCode(String c) => switch (c.toUpperCase()) {
  'H' => AttendanceStatus.hadir,
  'I' => AttendanceStatus.izin,
  'S' => AttendanceStatus.sakit,
  'A' => AttendanceStatus.alpa,
  _ => null,
};

enum PermissionType { sakit, izin, lain }

String permissionTypeLabel(PermissionType t) => switch (t) {
  PermissionType.sakit => 'Sakit',
  PermissionType.izin => 'Izin',
  PermissionType.lain => 'Lain-lain',
};

enum RequestStatus { menunggu, diterima, ditolak }

String requestStatusLabel(RequestStatus s) => switch (s) {
  RequestStatus.menunggu => 'Menunggu',
  RequestStatus.diterima => 'Diterima',
  RequestStatus.ditolak => 'Ditolak',
};

enum AssignmentType { tugas, praktikum, laporan, presentasi, kuis, uts, uas }

String assignmentTypeLabel(AssignmentType t) => switch (t) {
  AssignmentType.tugas => 'Tugas',
  AssignmentType.praktikum => 'Praktikum',
  AssignmentType.laporan => 'Laporan',
  AssignmentType.presentasi => 'Presentasi',
  AssignmentType.kuis => 'Kuis',
  AssignmentType.uts => 'UTS',
  AssignmentType.uas => 'UAS',
};

AssignmentType? assignmentTypeFromLabel(String s) {
  for (final t in AssignmentType.values) {
    if (assignmentTypeLabel(t).toLowerCase() == s.toLowerCase()) return t;
  }
  return null;
}

/// Komponen penilaian (skema bobot RPS).
enum GradeComponent { tugas, kuis, uts, uas, absen }

String gradeComponentLabel(GradeComponent c) => switch (c) {
  GradeComponent.tugas => 'Tugas',
  GradeComponent.kuis => 'Kuis',
  GradeComponent.uts => 'UTS',
  GradeComponent.uas => 'UAS',
  GradeComponent.absen => 'Absen',
};

enum SubmissionStatus { diserahkan, dibatalkan, dinilai }

enum GroupSubmitKind { individu, kelompok }

enum PaymentMethod { vaBca, vaBri, vaMandiri, qris, alfamidi }

String paymentMethodLabel(PaymentMethod m) => switch (m) {
  PaymentMethod.vaBca => 'Virtual Account BCA',
  PaymentMethod.vaBri => 'Virtual Account BRI',
  PaymentMethod.vaMandiri => 'Virtual Account Mandiri',
  PaymentMethod.qris => 'QRIS',
  PaymentMethod.alfamidi => 'Alfamidi / Indomaret',
};

enum NotifKind { tugasBaru, nilaiMasuk, izin, banding, pengumuman, sistem }

String notifKindLabel(NotifKind k) => switch (k) {
  NotifKind.tugasBaru => 'Tugas baru',
  NotifKind.nilaiMasuk => 'Nilai',
  NotifKind.izin => 'Izin',
  NotifKind.banding => 'Banding',
  NotifKind.pengumuman => 'Pengumuman',
  NotifKind.sistem => 'Sistem',
};

// ---------------------------------------------------------------------------
// Util kecil
// ---------------------------------------------------------------------------

int _nextSeq = 0;

/// Generator id lokal (demo). Pada produksi id berasal dari server.
String newId(String prefix) {
  _nextSeq++;
  return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_nextSeq';
}

String? _s(dynamic v) => v?.toString();
double? _d(dynamic v) => v is num ? v.toDouble() : null;
bool _b(dynamic v, {bool def = false}) => v is bool ? v : def;
DateTime _dt(dynamic v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() ?? DateTime.now() : DateTime.now();
double _n(dynamic v, {double def = 0}) => v is num ? v.toDouble() : def;

Map<String, dynamic> _enc<T>(List<T> items, Map<String, dynamic> Function(T) f) =>
    {'items': items.map(f).toList()};

// ---------------------------------------------------------------------------
// Pengguna & akademik
// ---------------------------------------------------------------------------

class AppUser {
  final String id;
  final String nama;
  final String username; // NIM (mahasiswa) / NIDN+username (dosen)
  final String password; // demo saja; produksi memakai SSO/IdP (DEC02)
  final Role role;
  final String prodi;
  final String? semester;
  final String? kelas;
  final String? nidn;
  final String? gelar;
  final int avatarHue;

  const AppUser({
    required this.id,
    required this.nama,
    required this.username,
    required this.password,
    required this.role,
    this.prodi = 'Informatika',
    this.semester,
    this.kelas,
    this.nidn,
    this.gelar,
    this.avatarHue = 210,
  });

  String get inisial {
    final parts = nama.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[parts.length - 1].substring(0, 1)).toUpperCase();
  }

  String get roleLabel => role == Role.mahasiswa ? 'Mahasiswa' : 'Dosen';

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    id: j['id'] as String,
    nama: j['nama'] as String,
    username: j['username'] as String,
    password: j['password'] as String? ?? '',
    role: roleFromName(j['role'] as String? ?? 'mahasiswa'),
    prodi: j['prodi'] as String? ?? 'Informatika',
    semester: _s(j['semester']),
    kelas: _s(j['kelas']),
    nidn: _s(j['nidn']),
    gelar: _s(j['gelar']),
    avatarHue: _n(j['avatarHue'], def: 210).toInt(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'username': username,
    'password': password,
    'role': role.name,
    'prodi': prodi,
    'semester': semester,
    'kelas': kelas,
    'nidn': nidn,
    'gelar': gelar,
    'avatarHue': avatarHue,
  };
}

/// Course = definisi mata kuliah (master data).
class Course {
  final String id;
  final String kode;
  final String nama;
  final int sks;

  const Course({required this.id, required this.kode, required this.nama, required this.sks});

  factory Course.fromJson(Map<String, dynamic> j) => Course(
    id: j['id'] as String,
    kode: j['kode'] as String,
    nama: j['nama'] as String,
    sks: _n(j['sks']).toInt(),
  );

  Map<String, dynamic> toJson() => {'id': id, 'kode': kode, 'nama': nama, 'sks': sks};
}

/// Bobot penilaian per kelas mengikuti RPS (bukan bobot permanen).
/// Nilai contoh 10/15/20/25/10 (total 80) dinormalisasi menjadi
/// 12,5/18,75/25/31,25/12,5 persen.
class GradeScheme {
  final double tugas;
  final double kuis;
  final double uts;
  final double uas;
  final double absen;

  const GradeScheme({
    this.tugas = 10,
    this.kuis = 15,
    this.uts = 20,
    this.uas = 25,
    this.absen = 10,
  });

  double get total => tugas + kuis + uts + uas + absen;

  double weightOf(GradeComponent c) {
    final t = total <= 0 ? 1.0 : total;
    final raw = switch (c) {
      GradeComponent.tugas => tugas,
      GradeComponent.kuis => kuis,
      GradeComponent.uts => uts,
      GradeComponent.uas => uas,
      GradeComponent.absen => absen,
    };
    return raw / t * 100;
  }

  factory GradeScheme.fromJson(Map<String, dynamic> j) => GradeScheme(
    tugas: _n(j['tugas'], def: 10),
    kuis: _n(j['kuis'], def: 15),
    uts: _n(j['uts'], def: 20),
    uas: _n(j['uas'], def: 25),
    absen: _n(j['absen'], def: 10),
  );

  Map<String, dynamic> toJson() =>
      {'tugas': tugas, 'kuis': kuis, 'uts': uts, 'uas': uas, 'absen': absen};
}

/// Classroom = penyelenggaraan satu mata kuliah per semester.
class Classroom {
  final String id;
  final String courseId;
  final String dosenId;
  final String kodeKelas;
  final String ruangan;
  final int weekday; // 1=Senin ... 7=Minggu
  final int startMinute; // menit sejak tengah malam, mis. 08:00 -> 480
  final int durasiMenit; // 50 menit per SKS
  final int jumlahPertemuan; // 16
  final String semester;
  final GradeScheme skema;
  final bool arsip;

  const Classroom({
    required this.id,
    required this.courseId,
    required this.dosenId,
    required this.kodeKelas,
    required this.ruangan,
    required this.weekday,
    required this.startMinute,
    this.durasiMenit = 50,
    this.jumlahPertemuan = 16,
    this.semester = 'Ganjil 2025/2026',
    this.skema = const GradeScheme(),
    this.arsip = false,
  });

  factory Classroom.fromJson(Map<String, dynamic> j) => Classroom(
    id: j['id'] as String,
    courseId: j['courseId'] as String,
    dosenId: j['dosenId'] as String,
    kodeKelas: j['kodeKelas'] as String? ?? 'A',
    ruangan: j['ruangan'] as String? ?? '-',
    weekday: _n(j['weekday'], def: 1).toInt(),
    startMinute: _n(j['startMinute'], def: 480).toInt(),
    durasiMenit: _n(j['durasiMenit'], def: 50).toInt(),
    jumlahPertemuan: _n(j['jumlahPertemuan'], def: 16).toInt(),
    semester: j['semester'] as String? ?? 'Ganjil 2025/2026',
    skema: j['skema'] is Map<String, dynamic>
        ? GradeScheme.fromJson(j['skema'] as Map<String, dynamic>)
        : const GradeScheme(),
    arsip: _b(j['arsip']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'courseId': courseId,
    'dosenId': dosenId,
    'kodeKelas': kodeKelas,
    'ruangan': ruangan,
    'weekday': weekday,
    'startMinute': startMinute,
    'durasiMenit': durasiMenit,
    'jumlahPertemuan': jumlahPertemuan,
    'semester': semester,
    'skema': skema.toJson(),
    'arsip': arsip,
  };
}

/// Enrollment = keanggotaan mahasiswa pada sebuah kelas.
class Enrollment {
  final String classroomId;
  final String studentId;
  const Enrollment({required this.classroomId, required this.studentId});

  factory Enrollment.fromJson(Map<String, dynamic> j) =>
      Enrollment(classroomId: j['classroomId'] as String, studentId: j['studentId'] as String);
  Map<String, dynamic> toJson() => {'classroomId': classroomId, 'studentId': studentId};
}

/// TeachingAssignment diturunkan dari Classroom.dosenId (satu dosen per kelas
/// pada demo; produksi dapat banyak dosen per kelas).

/// ClassSession = satu pertemuan aktual.
class ClassSession {
  final String id;
  final String classroomId;
  final int ke; // pertemuan ke-x dari 16
  final DateTime mulai;
  final String pokokBahasan;
  bool sesiDibuka; // dosen membuka sesi presensi

  ClassSession({
    required this.id,
    required this.classroomId,
    required this.ke,
    required this.mulai,
    this.pokokBahasan = '',
    this.sesiDibuka = false,
  });

  factory ClassSession.fromJson(Map<String, dynamic> j) => ClassSession(
    id: j['id'] as String,
    classroomId: j['classroomId'] as String,
    ke: _n(j['ke']).toInt(),
    mulai: _dt(j['mulai']),
    pokokBahasan: j['pokokBahasan'] as String? ?? '',
    sesiDibuka: _b(j['sesiDibuka']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'classroomId': classroomId,
    'ke': ke,
    'mulai': mulai.toIso8601String(),
    'pokokBahasan': pokokBahasan,
    'sesiDibuka': sesiDibuka,
  };
}

// ---------------------------------------------------------------------------
// Presensi, izin, banding
// ---------------------------------------------------------------------------

/// Attendance = catatan kehadiran. Kunci unik (sessionId, studentId).
class Attendance {
  final String id;
  final String sessionId;
  final String studentId;
  AttendanceStatus status;
  String metode; // 'qr' | 'manual' | 'izin' | 'sakit' | 'banding'
  DateTime waktu;
  String? catatan; // jejak audit

  Attendance({
    required this.id,
    required this.sessionId,
    required this.studentId,
    required this.status,
    this.metode = 'qr',
    DateTime? waktu,
    this.catatan,
  }) : waktu = waktu ?? DateTime.now();

  factory Attendance.fromJson(Map<String, dynamic> j) => Attendance(
    id: j['id'] as String,
    sessionId: j['sessionId'] as String,
    studentId: j['studentId'] as String,
    status: AttendanceStatus.values.firstWhere((e) => e.name == j['status'],
        orElse: () => AttendanceStatus.alpa),
    metode: j['metode'] as String? ?? 'qr',
    waktu: j['waktu'] is String ? DateTime.tryParse(j['waktu'] as String) : null,
    catatan: _s(j['catatan']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'sessionId': sessionId,
    'studentId': studentId,
    'status': status.name,
    'metode': metode,
    'waktu': waktu.toIso8601String(),
    'catatan': catatan,
  };
}

/// Permohonan izin tidak hadir (UC04).
class PermissionRequest {
  final String id;
  final String classroomId;
  final String sessionId;
  final String studentId;
  final PermissionType tipe;
  final String alasan;
  final List<String> lampiran; // nama berkas bukti (mis. surat dokter)
  RequestStatus status;
  final DateTime waktuAjukan;
  DateTime? waktuPutus;
  String? balasanDosen;

  PermissionRequest({
    required this.id,
    required this.classroomId,
    required this.sessionId,
    required this.studentId,
    required this.tipe,
    required this.alasan,
    this.lampiran = const [],
    this.status = RequestStatus.menunggu,
    DateTime? waktuAjukan,
    this.waktuPutus,
    this.balasanDosen,
  }) : waktuAjukan = waktuAjukan ?? DateTime.now();

  factory PermissionRequest.fromJson(Map<String, dynamic> j) => PermissionRequest(
    id: j['id'] as String,
    classroomId: j['classroomId'] as String,
    sessionId: j['sessionId'] as String,
    studentId: j['studentId'] as String,
    tipe: PermissionType.values.firstWhere((e) => e.name == j['tipe'],
        orElse: () => PermissionType.izin),
    alasan: j['alasan'] as String? ?? '',
    lampiran: ((j['lampiran'] as List?) ?? const []).map((e) => e.toString()).toList(),
    status: RequestStatus.values.firstWhere((e) => e.name == j['status'],
        orElse: () => RequestStatus.menunggu),
    waktuAjukan: j['waktuAjukan'] is String ? DateTime.tryParse(j['waktuAjukan'] as String) : null,
    waktuPutus: j['waktuPutus'] is String ? DateTime.tryParse(j['waktuPutus'] as String) : null,
    balasanDosen: _s(j['balasanDosen']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'classroomId': classroomId,
    'sessionId': sessionId,
    'studentId': studentId,
    'tipe': tipe.name,
    'alasan': alasan,
    'lampiran': lampiran,
    'status': status.name,
    'waktuAjukan': waktuAjukan.toIso8601String(),
    'waktuPutus': waktuPutus?.toIso8601String(),
    'balasanDosen': balasanDosen,
  };
}

/// Banding/pengaduan presensi (UC05).
class Appeal {
  final String id;
  final String sessionId;
  final String studentId;
  final String alasan;
  RequestStatus status;
  final DateTime waktuAjukan;
  DateTime? waktuPutus;
  AttendanceStatus? putusanStatus; // hadir / izin / sakit bila diterima
  String? balasanDosen;

  Appeal({
    required this.id,
    required this.sessionId,
    required this.studentId,
    required this.alasan,
    this.status = RequestStatus.menunggu,
    DateTime? waktuAjukan,
    this.waktuPutus,
    this.putusanStatus,
    this.balasanDosen,
  }) : waktuAjukan = waktuAjukan ?? DateTime.now();

  factory Appeal.fromJson(Map<String, dynamic> j) => Appeal(
    id: j['id'] as String,
    sessionId: j['sessionId'] as String,
    studentId: j['studentId'] as String,
    alasan: j['alasan'] as String? ?? '',
    status: RequestStatus.values.firstWhere((e) => e.name == j['status'],
        orElse: () => RequestStatus.menunggu),
    waktuAjukan: j['waktuAjukan'] is String ? DateTime.tryParse(j['waktuAjukan'] as String) : null,
    waktuPutus: j['waktuPutus'] is String ? DateTime.tryParse(j['waktuPutus'] as String) : null,
    putusanStatus: j['putusanStatus'] is String
        ? AttendanceStatus.values.firstWhere((e) => e.name == j['putusanStatus'],
        orElse: () => AttendanceStatus.hadir)
        : null,
    balasanDosen: _s(j['balasanDosen']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'sessionId': sessionId,
    'studentId': studentId,
    'alasan': alasan,
    'status': status.name,
    'waktuAjukan': waktuAjukan.toIso8601String(),
    'waktuPutus': waktuPutus?.toIso8601String(),
    'putusanStatus': putusanStatus?.name,
    'balasanDosen': balasanDosen,
  };
}

// ---------------------------------------------------------------------------
// Materi, tugas, pengumpulan
// ---------------------------------------------------------------------------

class CourseMaterial {
  final String id;
  final String classroomId;
  final String? sessionId;
  final String judul;
  final String tipe; // 'pdf' | 'link' | 'teks'
  final String isi; // teks isi, URL tautan, atau nama berkas
  final DateTime tanggal;

  CourseMaterial({
    required this.id,
    required this.classroomId,
    this.sessionId,
    required this.judul,
    this.tipe = 'teks',
    this.isi = '',
    DateTime? tanggal,
  }) : tanggal = tanggal ?? DateTime.now();

  factory CourseMaterial.fromJson(Map<String, dynamic> j) => CourseMaterial(
    id: j['id'] as String,
    classroomId: j['classroomId'] as String,
    sessionId: _s(j['sessionId']),
    judul: j['judul'] as String,
    tipe: j['tipe'] as String? ?? 'teks',
    isi: j['isi'] as String? ?? '',
    tanggal: j['tanggal'] is String ? DateTime.tryParse(j['tanggal'] as String) : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'classroomId': classroomId,
    'sessionId': sessionId,
    'judul': judul,
    'tipe': tipe,
    'isi': isi,
    'tanggal': tanggal.toIso8601String(),
  };
}

class Assignment {
  final String id;
  final String classroomId;
  final String judul;
  final AssignmentType jenis;
  final String deskripsi;
  final DateTime tenggat;
  final bool isGroup;
  final List<String> lampiranDosen; // berkas lampiran yang bisa diunduh mahasiswa
  final bool published;

  Assignment({
    required this.id,
    required this.classroomId,
    required this.judul,
    required this.jenis,
    this.deskripsi = '',
    required this.tenggat,
    this.isGroup = false,
    this.lampiranDosen = const [],
    this.published = true,
  });

  factory Assignment.fromJson(Map<String, dynamic> j) => Assignment(
    id: j['id'] as String,
    classroomId: j['classroomId'] as String,
    judul: j['judul'] as String,
    jenis: AssignmentType.values.firstWhere((e) => e.name == j['jenis'],
        orElse: () => AssignmentType.tugas),
    deskripsi: j['deskripsi'] as String? ?? '',
    tenggat: _dt(j['tenggat']),
    isGroup: _b(j['isGroup']),
    lampiranDosen: ((j['lampiranDosen'] as List?) ?? const []).map((e) => e.toString()).toList(),
    published: _b(j['published'], def: true),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'classroomId': classroomId,
    'judul': judul,
    'jenis': jenis.name,
    'deskripsi': deskripsi,
    'tenggat': tenggat.toIso8601String(),
    'isGroup': isGroup,
    'lampiranDosen': lampiranDosen,
    'published': published,
  };
}

/// Kontribusi anggota pada pengumpulan kelompok.
class Contribution {
  final String studentId;
  double persen; // >= 1, total semua anggota harus 100
  final String keterangan;
  final String? lampiran;

  Contribution({
    required this.studentId,
    required this.persen,
    this.keterangan = '',
    this.lampiran,
  });

  factory Contribution.fromJson(Map<String, dynamic> j) => Contribution(
    studentId: j['studentId'] as String,
    persen: _n(j['persen']),
    keterangan: j['keterangan'] as String? ?? '',
    lampiran: _s(j['lampiran']),
  );

  Map<String, dynamic> toJson() => {
    'studentId': studentId,
    'persen': persen,
    'keterangan': keterangan,
    'lampiran': lampiran,
  };
}

/// Submission = pengumpulan tugas. Dimiliki mahasiswa ATAU kelompok,
/// bukan keduanya (UC08/UC09).
class Submission {
  final String id;
  final String assignmentId;
  final String classroomId;
  final GroupSubmitKind kind;
  final String? studentId; // individu
  final String? groupId; // kelompok
  final String? groupLeaderId;
  final List<String> berkas; // nama berkas yang dilampirkan
  final String keterangan;
  final DateTime waktuSubmit;
  SubmissionStatus status;
  double? nilai; // nilai dasar (dosen)
  DateTime? waktuNilai;
  final List<Contribution> kontribusi; // khusus kelompok
  bool dibatalkan;

  Submission({
    required this.id,
    required this.assignmentId,
    required this.classroomId,
    required this.kind,
    this.studentId,
    this.groupId,
    this.groupLeaderId,
    this.berkas = const [],
    this.keterangan = '',
    DateTime? waktuSubmit,
    this.status = SubmissionStatus.diserahkan,
    this.nilai,
    this.waktuNilai,
    this.kontribusi = const [],
    this.dibatalkan = false,
  }) : waktuSubmit = waktuSubmit ?? DateTime.now();

  factory Submission.fromJson(Map<String, dynamic> j) => Submission(
    id: j['id'] as String,
    assignmentId: j['assignmentId'] as String,
    classroomId: j['classroomId'] as String,
    kind: GroupSubmitKind.values.firstWhere((e) => e.name == j['kind'],
        orElse: () => GroupSubmitKind.individu),
    studentId: _s(j['studentId']),
    groupId: _s(j['groupId']),
    groupLeaderId: _s(j['groupLeaderId']),
    berkas: ((j['berkas'] as List?) ?? const []).map((e) => e.toString()).toList(),
    keterangan: j['keterangan'] as String? ?? '',
    waktuSubmit: j['waktuSubmit'] is String ? DateTime.tryParse(j['waktuSubmit'] as String) : null,
    status: SubmissionStatus.values.firstWhere((e) => e.name == j['status'],
        orElse: () => SubmissionStatus.diserahkan),
    nilai: _d(j['nilai']),
    waktuNilai: j['waktuNilai'] is String ? DateTime.tryParse(j['waktuNilai'] as String) : null,
    kontribusi: ((j['kontribusi'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Contribution.fromJson)
        .toList(),
    dibatalkan: _b(j['dibatalkan']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'assignmentId': assignmentId,
    'classroomId': classroomId,
    'kind': kind.name,
    'studentId': studentId,
    'groupId': groupId,
    'groupLeaderId': groupLeaderId,
    'berkas': berkas,
    'keterangan': keterangan,
    'waktuSubmit': waktuSubmit.toIso8601String(),
    'status': status.name,
    'nilai': nilai,
    'waktuNilai': waktuNilai?.toIso8601String(),
    'kontribusi': _enc(kontribusi, (c) => c.toJson()),
    'dibatalkan': dibatalkan,
  };
}

/// Kelompok tugas (UC09): keunikan keanggotaan per tugas.
class Group {
  final String id;
  final String assignmentId;
  final String classroomId;
  final String nama;
  final String leaderId;
  final List<String> memberIds;

  const Group({
    required this.id,
    required this.assignmentId,
    required this.classroomId,
    required this.nama,
    required this.leaderId,
    required this.memberIds,
  });

  factory Group.fromJson(Map<String, dynamic> j) => Group(
    id: j['id'] as String,
    assignmentId: j['assignmentId'] as String,
    classroomId: j['classroomId'] as String,
    nama: j['nama'] as String? ?? 'Kelompok',
    leaderId: j['leaderId'] as String,
    memberIds:
    ((j['memberIds'] as List?) ?? const []).map((e) => e.toString()).toList(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'assignmentId': assignmentId,
    'classroomId': classroomId,
    'nama': nama,
    'leaderId': leaderId,
    'memberIds': memberIds,
  };
}

/// Komentar pribadi mahasiswa <-> dosen pada sebuah tugas (UC11).
class AssignmentComment {
  final String id;
  final String assignmentId;
  final String fromUserId;
  final String pesan;
  final DateTime waktu;

  AssignmentComment({
    required this.id,
    required this.assignmentId,
    required this.fromUserId,
    required this.pesan,
    DateTime? waktu,
  }) : waktu = waktu ?? DateTime.now();

  factory AssignmentComment.fromJson(Map<String, dynamic> j) => AssignmentComment(
    id: j['id'] as String,
    assignmentId: j['assignmentId'] as String,
    fromUserId: j['fromUserId'] as String,
    pesan: j['pesan'] as String? ?? '',
    waktu: j['waktu'] is String ? DateTime.tryParse(j['waktu'] as String) : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'assignmentId': assignmentId,
    'fromUserId': fromUserId,
    'pesan': pesan,
    'waktu': waktu.toIso8601String(),
  };
}

// ---------------------------------------------------------------------------
// Nilai
// ---------------------------------------------------------------------------

/// Butir nilai pada gradebook. `refId` = assignmentId untuk komponen tugas,
/// atau kode kolom ('kuis-1', 'uts', 'uas') untuk komponen lain.
class GradeItem {
  final String id;
  final String classroomId;
  final String studentId;
  final GradeComponent komponen;
  final String refId; // label kolom juga disimpan utk tampilan
  final String label;
  double skor; // 0..100
  final bool locked; // nilai akhir dikunci/difinalisasi (usulan)

  GradeItem({
    required this.id,
    required this.classroomId,
    required this.studentId,
    required this.komponen,
    required this.refId,
    required this.label,
    required this.skor,
    this.locked = false,
  });

  factory GradeItem.fromJson(Map<String, dynamic> j) => GradeItem(
    id: j['id'] as String,
    classroomId: j['classroomId'] as String,
    studentId: j['studentId'] as String,
    komponen: GradeComponent.values.firstWhere((e) => e.name == j['komponen'],
        orElse: () => GradeComponent.tugas),
    refId: j['refId'] as String? ?? '',
    label: j['label'] as String? ?? '',
    skor: _n(j['skor']),
    locked: _b(j['locked']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'classroomId': classroomId,
    'studentId': studentId,
    'komponen': komponen.name,
    'refId': refId,
    'label': label,
    'skor': skor,
    'locked': locked,
  };
}

// ---------------------------------------------------------------------------
// Note, scanner, keuangan, notifikasi
// ---------------------------------------------------------------------------

class Note {
  final String id;
  final String studentId;
  String classroomId;
  String? materiId;
  String judul;
  String teks;
  String? gambarPath; // hasil ruang coret / foto
  String? audioPath; // rekaman suara
  final DateTime updatedAt;

  Note({
    required this.id,
    required this.studentId,
    required this.classroomId,
    this.materiId,
    this.judul = 'Catatan baru',
    this.teks = '',
    this.gambarPath,
    this.audioPath,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  factory Note.fromJson(Map<String, dynamic> j) => Note(
    id: j['id'] as String,
    studentId: j['studentId'] as String,
    classroomId: j['classroomId'] as String,
    materiId: _s(j['materiId']),
    judul: j['judul'] as String? ?? 'Catatan baru',
    teks: j['teks'] as String? ?? '',
    gambarPath: _s(j['gambarPath']),
    audioPath: _s(j['audioPath']),
    updatedAt: j['updatedAt'] is String ? DateTime.tryParse(j['updatedAt'] as String) : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'studentId': studentId,
    'classroomId': classroomId,
    'materiId': materiId,
    'judul': judul,
    'teks': teks,
    'gambarPath': gambarPath,
    'audioPath': audioPath,
    'updatedAt': DateTime.now().toIso8601String(),
  };
}

class ScannedDoc {
  final String id;
  final String studentId;
  String nama;
  final List<String> halaman; // path berkas gambar
  final DateTime updatedAt;

  ScannedDoc({
    required this.id,
    required this.studentId,
    required this.nama,
    required this.halaman,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  factory ScannedDoc.fromJson(Map<String, dynamic> j) => ScannedDoc(
    id: j['id'] as String,
    studentId: j['studentId'] as String,
    nama: j['nama'] as String? ?? 'Dokumen',
    halaman:
    ((j['halaman'] as List?) ?? const []).map((e) => e.toString()).toList(),
    updatedAt: j['updatedAt'] is String ? DateTime.tryParse(j['updatedAt'] as String) : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'studentId': studentId,
    'nama': nama,
    'halaman': halaman,
    'updatedAt': DateTime.now().toIso8601String(),
  };
}

class Bill {
  final String id;
  final String studentId;
  final String periode; // mis. 'Ganjil 2025/2026'
  final String jenis; // 'UKT'
  final double tagihan;
  final DateTime jatuhTempo;
  final int semesterKe;

  Bill({
    required this.id,
    required this.studentId,
    required this.periode,
    required this.jenis,
    required this.tagihan,
    required this.jatuhTempo,
    this.semesterKe = 1,
  });

  factory Bill.fromJson(Map<String, dynamic> j) => Bill(
    id: j['id'] as String,
    studentId: j['studentId'] as String,
    periode: j['periode'] as String? ?? '',
    jenis: j['jenis'] as String? ?? 'UKT',
    tagihan: _n(j['tagihan']),
    jatuhTempo: _dt(j['jatuhTempo']),
    semesterKe: _n(j['semesterKe'], def: 1).toInt(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'studentId': studentId,
    'periode': periode,
    'jenis': jenis,
    'tagihan': tagihan,
    'jatuhTempo': jatuhTempo.toIso8601String(),
    'semesterKe': semesterKe,
  };
}

class Payment {
  final String id;
  final String billId;
  final String studentId;
  final double nominal;
  final PaymentMethod metode;
  final String kodeBayar;
  final DateTime waktu;
  final String noNota;

  Payment({
    required this.id,
    required this.billId,
    required this.studentId,
    required this.nominal,
    required this.metode,
    required this.kodeBayar,
    DateTime? waktu,
    String? noNota,
  })  : waktu = waktu ?? DateTime.now(),
        noNota = noNota ?? 'NT-${DateTime.now().millisecondsSinceEpoch % 1000000}';

  factory Payment.fromJson(Map<String, dynamic> j) => Payment(
    id: j['id'] as String,
    billId: j['billId'] as String,
    studentId: j['studentId'] as String,
    nominal: _n(j['nominal']),
    metode: PaymentMethod.values.firstWhere((e) => e.name == j['metode'],
        orElse: () => PaymentMethod.vaBca),
    kodeBayar: j['kodeBayar'] as String? ?? '',
    waktu: j['waktu'] is String ? DateTime.tryParse(j['waktu'] as String) : null,
    noNota: _s(j['noNota']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'billId': billId,
    'studentId': studentId,
    'nominal': nominal,
    'metode': metode.name,
    'kodeBayar': kodeBayar,
    'waktu': waktu.toIso8601String(),
    'noNota': noNota,
  };
}

class Announcement {
  final String id;
  final String classroomId;
  final String dosenId;
  final String judul;
  final String isi;
  final DateTime waktu;

  Announcement({
    required this.id,
    required this.classroomId,
    required this.dosenId,
    required this.judul,
    required this.isi,
    DateTime? waktu,
  }) : waktu = waktu ?? DateTime.now();

  factory Announcement.fromJson(Map<String, dynamic> j) => Announcement(
    id: j['id'] as String,
    classroomId: j['classroomId'] as String,
    dosenId: j['dosenId'] as String,
    judul: j['judul'] as String? ?? '',
    isi: j['isi'] as String? ?? '',
    waktu: j['waktu'] is String ? DateTime.tryParse(j['waktu'] as String) : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'classroomId': classroomId,
    'dosenId': dosenId,
    'judul': judul,
    'isi': isi,
    'waktu': waktu.toIso8601String(),
  };
}

class AppNotification {
  final String id;
  final String userId; // penerima
  NotifKind kind;
  final String judul;
  final String pesan;
  final DateTime waktu;
  bool isRead;
  final String? classroomId;
  final String? refId;

  AppNotification({
    required this.id,
    required this.userId,
    required this.kind,
    required this.judul,
    required this.pesan,
    DateTime? waktu,
    this.isRead = false,
    this.classroomId,
    this.refId,
  }) : waktu = waktu ?? DateTime.now();

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: j['id'] as String,
    userId: j['userId'] as String,
    kind: NotifKind.values.firstWhere((e) => e.name == j['kind'],
        orElse: () => NotifKind.sistem),
    judul: j['judul'] as String? ?? '',
    pesan: j['pesan'] as String? ?? '',
    waktu: j['waktu'] is String ? DateTime.tryParse(j['waktu'] as String) : null,
    isRead: _b(j['isRead']),
    classroomId: _s(j['classroomId']),
    refId: _s(j['refId']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'kind': kind.name,
    'judul': judul,
    'pesan': pesan,
    'waktu': waktu.toIso8601String(),
    'isRead': isRead,
    'classroomId': classroomId,
    'refId': refId,
  };
}

/// Jejak audit sederhana (keputusan, override, perubahan status).
class AuditLog {
  final String id;
  final String actorId;
  final String aksi;
  final String detail;
  final DateTime waktu;

  AuditLog({
    required this.id,
    required this.actorId,
    required this.aksi,
    required this.detail,
    DateTime? waktu,
  }) : waktu = waktu ?? DateTime.now();

  factory AuditLog.fromJson(Map<String, dynamic> j) => AuditLog(
    id: j['id'] as String,
    actorId: j['actorId'] as String? ?? '',
    aksi: j['aksi'] as String? ?? '',
    detail: j['detail'] as String? ?? '',
    waktu: j['waktu'] is String ? DateTime.tryParse(j['waktu'] as String) : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'actorId': actorId,
    'aksi': aksi,
    'detail': detail,
    'waktu': waktu.toIso8601String(),
  };
}

// ---------------------------------------------------------------------------
// Envelope persistensi
// ---------------------------------------------------------------------------

class SiamData {
  List<AppUser> users = [];
  List<Course> courses = [];
  List<Classroom> classrooms = [];
  List<Enrollment> enrollments = [];
  List<ClassSession> sessions = [];
  List<Attendance> attendance = [];
  List<PermissionRequest> permissions = [];
  List<Appeal> appeals = [];
  List<CourseMaterial> materials = [];
  List<Assignment> assignments = [];
  List<Submission> submissions = [];
  List<Group> groups = [];
  List<AssignmentComment> comments = [];
  List<GradeItem> grades = [];
  List<Note> notes = [];
  List<ScannedDoc> docs = [];
  List<Bill> bills = [];
  List<Payment> payments = [];
  List<Announcement> announcements = [];
  List<AppNotification> notifications = [];
  List<AuditLog> audit = [];

  String encode() => jsonEncode({
    'users': users.map((e) => e.toJson()).toList(),
    'courses': courses.map((e) => e.toJson()).toList(),
    'classrooms': classrooms.map((e) => e.toJson()).toList(),
    'enrollments': enrollments.map((e) => e.toJson()).toList(),
    'sessions': sessions.map((e) => e.toJson()).toList(),
    'attendance': attendance.map((e) => e.toJson()).toList(),
    'permissions': permissions.map((e) => e.toJson()).toList(),
    'appeals': appeals.map((e) => e.toJson()).toList(),
    'materials': materials.map((e) => e.toJson()).toList(),
    'assignments': assignments.map((e) => e.toJson()).toList(),
    'submissions': submissions.map((e) => e.toJson()).toList(),
    'groups': groups.map((e) => e.toJson()).toList(),
    'comments': comments.map((e) => e.toJson()).toList(),
    'grades': grades.map((e) => e.toJson()).toList(),
    'notes': notes.map((e) => e.toJson()).toList(),
    'docs': docs.map((e) => e.toJson()).toList(),
    'bills': bills.map((e) => e.toJson()).toList(),
    'payments': payments.map((e) => e.toJson()).toList(),
    'announcements': announcements.map((e) => e.toJson()).toList(),
    'notifications': notifications.map((e) => e.toJson()).toList(),
    'audit': audit.map((e) => e.toJson()).toList(),
  });

  static SiamData decode(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final d = SiamData();
    List<T> mapList<T>(String key, T Function(Map<String, dynamic>) f) =>
        ((j[key] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(f)
            .toList();
    d.users = mapList('users', AppUser.fromJson);
    d.courses = mapList('courses', Course.fromJson);
    d.classrooms = mapList('classrooms', Classroom.fromJson);
    d.enrollments = mapList('enrollments', Enrollment.fromJson);
    d.sessions = mapList('sessions', ClassSession.fromJson);
    d.attendance = mapList('attendance', Attendance.fromJson);
    d.permissions = mapList('permissions', PermissionRequest.fromJson);
    d.appeals = mapList('appeals', Appeal.fromJson);
    d.materials = mapList('materials', CourseMaterial.fromJson);
    d.assignments = mapList('assignments', Assignment.fromJson);
    d.submissions = mapList('submissions', Submission.fromJson);
    d.groups = mapList('groups', Group.fromJson);
    d.comments = mapList('comments', AssignmentComment.fromJson);
    d.grades = mapList('grades', GradeItem.fromJson);
    d.notes = mapList('notes', Note.fromJson);
    d.docs = mapList('docs', ScannedDoc.fromJson);
    d.bills = mapList('bills', Bill.fromJson);
    d.payments = mapList('payments', Payment.fromJson);
    d.announcements = mapList('announcements', Announcement.fromJson);
    d.notifications = mapList('notifications', AppNotification.fromJson);
    d.audit = mapList('audit', AuditLog.fromJson);
    return d;
  }
}