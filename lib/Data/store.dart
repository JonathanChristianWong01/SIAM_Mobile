// ============================================================================
// SIAM Mobile - SiamStore
//
// Satu sumber kebenaran (single source of truth) yang dipakai bersama oleh
// dashboard Mahasiswa (User 1) dan Dosen (User 2). Setiap mutasi memanggil
// notifyListeners() sehingga perubahan langsung terlihat di dashboard lain
// tanpa input ulang ("terhubung real-time" pada tingkat aplikasi - slide 17).
//
// Pada prototipe, data dipertahankan lewat shared_preferences (pengganti
// localStorage). Layer ini sengaja dipisah agar kelak dapat diganti panggilan
// REST /api/v1 tanpa mengubah UI (Blueprint IV, WP02+).
// ============================================================================

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'seed.dart';

const String _kDataKey = 'siam_data_v1';
const String _kSessionKey = 'siam_session_v1';

const int maxAlpa = 4; // batas ketidakhadiran (Business Rules)
const int maxScannerPages = 20;
const int minAlasanLength = 10;
const int minKontribusiPersen = 1;
const int maxScanPageBytes = 3 * 1024 * 1024; // batas ukuran per halaman scan (slide 7)

/// Hasil operasi yang mengembalikan pesan galat bila gagal (pola 422/409).
class OpResult {
  final bool ok;
  final String? error;
  final String? info;
  const OpResult.ok([this.info]) : ok = true, error = null;
  const OpResult.fail(this.error)
      : ok = false,
        info = null;
}

/// Item jadwal untuk kartu real-time beranda.
class ScheduledItem {
  final ClassSession session;
  final Classroom classroom;
  final Course course;
  final AppUser dosen;
  final String statusChip; // Berlangsung | Hari ini | Berikutnya
  ScheduledItem(this.session, this.classroom, this.course, this.dosen, this.statusChip);

  DateTime get mulai => session.mulai;
  DateTime get selesai => session.mulai.add(Duration(minutes: classroom.durasiMenit));
}

class SiamStore extends ChangeNotifier {
  final SiamData data = SiamData();

  String? currentUserId;
  Role activeRole = Role.mahasiswa; // dashboard yang sedang dibuka
  String? impersonatedDosenId; // "Masuk siam dosen" dari profil mahasiswa (slide 12)

  SharedPreferences? _prefs;
  Timer? _persistDebounce;

  // Kunci neraca (slide 7) - salah 3x tunggu 15 detik.
  int _neracaFailCount = 0;
  DateTime? _neracaLockUntil;

  bool get neracaLocked => _neracaLockUntil != null && DateTime.now().isBefore(_neracaLockUntil!);
  int get neracaSecondsLeft =>
      neracaLocked ? _neracaLockUntil!.difference(DateTime.now()).inSeconds + 1 : 0;

  // --------------------------------------------------------------------------
  // Init & persistensi
  // --------------------------------------------------------------------------

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_kDataKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final d = SiamData.decode(raw);
        data
          ..users = d.users
          ..courses = d.courses
          ..classrooms = d.classrooms
          ..enrollments = d.enrollments
          ..sessions = d.sessions
          ..attendance = d.attendance
          ..permissions = d.permissions
          ..appeals = d.appeals
          ..materials = d.materials
          ..assignments = d.assignments
          ..submissions = d.submissions
          ..groups = d.groups
          ..comments = d.comments
          ..grades = d.grades
          ..notes = d.notes
          ..docs = d.docs
          ..bills = d.bills
          ..payments = d.payments
          ..announcements = d.announcements
          ..notifications = d.notifications
          ..audit = d.audit;
      } catch (e) {
        debugPrint('Gagal memuat data tersimpan, pakai seed: $e');
        _loadSeed();
      }
    } else {
      _loadSeed();
    }
    currentUserId = null;
    activeRole = Role.mahasiswa;
    impersonatedDosenId = null;
    // BR-AUT-04: sesi lokal dipulihkan sampai pengguna memilih Keluar.
    final savedSession = _prefs?.getString(_kSessionKey);
    if (savedSession != null && savedSession.isNotEmpty) {
      final parts = savedSession.split('|');
      try {
        if (parts.length == 3) {
          final user = userById(parts[0]);
          final role = roleFromName(parts[1]);
          final impersonatedId = parts[2].isEmpty ? null : parts[2];
          final impersonatedUser = impersonatedId == null
              ? null
              : userById(impersonatedId);
          final validRole = user != null &&
              (user.role == role ||
                  (user.role == Role.mahasiswa &&
                      role == Role.dosen &&
                      impersonatedUser?.role == Role.dosen));
          if (validRole) {
            currentUserId = user.id;
            activeRole = role;
            impersonatedDosenId = impersonatedUser?.id;
          } else {
            await _prefs?.remove(_kSessionKey);
          }
        } else {
          await _prefs?.remove(_kSessionKey);
        }
      } catch (_) {
        await _prefs?.remove(_kSessionKey);
      }
    }
    notifyListeners();
  }

  void _loadSeed() {
    final seed = buildSeedData();
    data
      ..users.addAll(seed.users)
      ..courses.addAll(seed.courses)
      ..classrooms.addAll(seed.classrooms)
      ..enrollments.addAll(seed.enrollments)
      ..sessions.addAll(seed.sessions)
      ..attendance.addAll(seed.attendance)
      ..permissions.addAll(seed.permissions)
      ..appeals.addAll(seed.appeals)
      ..materials.addAll(seed.materials)
      ..assignments.addAll(seed.assignments)
      ..submissions.addAll(seed.submissions)
      ..groups.addAll(seed.groups)
      ..comments.addAll(seed.comments)
      ..grades.addAll(seed.grades)
      ..notes.addAll(seed.notes)
      ..bills.addAll(seed.bills)
      ..payments.addAll(seed.payments)
      ..announcements.addAll(seed.announcements)
      ..notifications.addAll(seed.notifications);
  }

  void _persist() {
    _persistDebounce?.cancel();
    _persistDebounce = Timer(const Duration(milliseconds: 400), () async {
      await _prefs?.setString(_kDataKey, data.encode());
    });
  }

  void _saveSession() {
    final v = currentUserId == null
        ? ''
        : '$currentUserId|${activeRole.name}|${impersonatedDosenId ?? ''}';
    _prefs?.setString(_kSessionKey, v);
  }

  void _changed() {
    _persist();
    notifyListeners();
  }

  /// Reset seluruh data demo ke kondisi awal.
  Future<void> resetDemo() async {
    data
      ..users.clear()..courses.clear()..classrooms.clear()..enrollments.clear()
      ..sessions.clear()..attendance.clear()..permissions.clear()..appeals.clear()
      ..materials.clear()..assignments.clear()..submissions.clear()..groups.clear()
      ..comments.clear()..grades.clear()..notes.clear()..docs.clear()
      ..bills.clear()..payments.clear()..announcements.clear()..notifications.clear()
      ..audit.clear();
    _loadSeed();
    currentUserId = null;
    activeRole = Role.mahasiswa;
    impersonatedDosenId = null;
    await _prefs?.remove(_kSessionKey);
    await _prefs?.setString(_kDataKey, data.encode());
    notifyListeners();
  }

  // --------------------------------------------------------------------------
  // Autentikasi (demo; produksi: SSO/IdP - DEC02)
  // --------------------------------------------------------------------------

  AppUser? get currentUser => currentUserId == null ? null : userById(currentUserId!);

  AppUser? userById(String id) {
    for (final u in data.users) {
      if (u.id == id) return u;
    }
    return null;
  }

  /// Login dengan username+password. Mengembalikan pesan galat atau null.
  String? login(String username, String password) {
    AppUser? found;
    for (final u in data.users) {
      if (u.username.toLowerCase() == username.trim().toLowerCase()) {
        found = u;
        break;
      }
    }
    if (found == null) return 'Akun tidak ditemukan.';
    if (found.password != password) return 'Password salah.';
    currentUserId = found.id;
    activeRole = found.role;
    impersonatedDosenId = null;
    _saveSession();
    notifyListeners();
    return null;
  }

  void logout() {
    currentUserId = null;
    activeRole = Role.mahasiswa;
    impersonatedDosenId = null;
    _prefs?.remove(_kSessionKey);
    notifyListeners();
  }

  /// Slide 12: dari profil mahasiswa, masuk ke "siam dosen" dengan memilih
  /// dosen. Hanya untuk demo - produksi memakai login dosen sungguhan.
  void enterDosenMode(String dosenId) {
    final d = userById(dosenId);
    if (d == null || d.role != Role.dosen) return;
    impersonatedDosenId = dosenId;
    activeRole = Role.dosen;
    _saveSession();
    notifyListeners();
  }

  void exitDosenMode() {
    impersonatedDosenId = null;
    activeRole = Role.mahasiswa;
    _saveSession();
    notifyListeners();
  }

  /// Dosen yang sedang "dilihat" pada mode impersonation, atau null.
  AppUser? get activeDosen {
    final u = currentUser;
    if (u == null) return null;
    if (u.role == Role.dosen) return u;
    if (impersonatedDosenId != null) return userById(impersonatedDosenId!);
    return null;
  }

  // --------------------------------------------------------------------------
  // Master data helpers
  // --------------------------------------------------------------------------

  Course? courseById(String id) {
    for (final c in data.courses) {
      if (c.id == id) return c;
    }
    return null;
  }

  Classroom? classroomById(String id) {
    for (final c in data.classrooms) {
      if (c.id == id) return c;
    }
    return null;
  }

  Classroom? classSessionBelongsTo(ClassSession s) => classroomById(s.classroomId);

  List<Classroom> classesForStudent(String studentId, {bool? arsip}) {
    final ids = data.enrollments
        .where((e) => e.studentId == studentId)
        .map((e) => e.classroomId)
        .toSet();
    return data.classrooms
        .where((c) => ids.contains(c.id) && (arsip == null || c.arsip == arsip))
        .toList();
  }

  List<Classroom> classesForDosen(String dosenId) =>
      data.classrooms.where((c) => c.dosenId == dosenId && !c.arsip).toList();

  List<AppUser> studentsOf(String classroomId) {
    final ids = data.enrollments
        .where((e) => e.classroomId == classroomId)
        .map((e) => e.studentId)
        .toSet();
    return data.users.where((u) => u.role == Role.mahasiswa && ids.contains(u.id)).toList();
  }

  List<AppUser> listDosen() => data.users.where((u) => u.role == Role.dosen).toList();

  String? get currentSemester =>
      data.classrooms.isEmpty ? null : data.classrooms.first.semester;

  List<ClassSession> sessionsOf(String classroomId) {
    final list = data.sessions.where((s) => s.classroomId == classroomId).toList();
    list.sort((a, b) => a.ke.compareTo(b.ke));
    return list;
  }

  ClassSession? sessionById(String id) {
    for (final s in data.sessions) {
      if (s.id == id) return s;
    }
    return null;
  }

  List<CourseMaterial> materialsOf(String classroomId) {
    final list = data.materials.where((m) => m.classroomId == classroomId).toList();
    list.sort((a, b) => b.tanggal.compareTo(a.tanggal));
    return list;
  }

  List<Assignment> assignmentsOf(String classroomId) {
    final list =
    data.assignments.where((a) => a.classroomId == classroomId && a.published).toList();
    list.sort((a, b) => a.tenggat.compareTo(b.tenggat));
    return list;
  }

  Assignment? assignmentById(String id) {
    for (final a in data.assignments) {
      if (a.id == id) return a;
    }
    return null;
  }

  // --------------------------------------------------------------------------
  // Jadwal real-time (slide 3)
  // --------------------------------------------------------------------------

  DateTime _dayStart(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Semua sesi milik mahasiswa pada hari [day], diurutkan berdasarkan waktu.
  List<ClassSession> sessionsOnDay(String studentId, DateTime day) {
    final start = _dayStart(day);
    final end = start.add(const Duration(days: 1));
    final classIds =
    data.enrollments.where((e) => e.studentId == studentId).map((e) => e.classroomId).toSet();
    final list = data.sessions.where((s) {
      if (!classIds.contains(s.classroomId)) return false;
      return s.mulai.isAfter(start.subtract(const Duration(seconds: 1))) &&
          s.mulai.isBefore(end);
    }).toList();
    list.sort((a, b) => a.mulai.compareTo(b.mulai));
    return list;
  }

  ScheduledItem? _itemFor(ClassSession s, String statusChip) {
    final c = classroomById(s.classroomId);
    if (c == null) return null;
    final course = courseById(c.courseId);
    final dosen = userById(c.dosenId);
    if (course == null || dosen == null) return null;
    return ScheduledItem(s, c, course, dosen, statusChip);
  }

  /// Kartu real-time beranda: kuliah yang sedang berlangsung, lalu berikutnya
  /// hari ini, lalu jadwal pertemuan berikutnya (urut prioritas).
  List<ScheduledItem> realtimeCards(String studentId, {int max = 2, DateTime? now}) {
    final t = now ?? DateTime.now();
    final todaySessions = sessionsOnDay(studentId, t);
    final result = <ScheduledItem>[];

    for (final s in todaySessions) {
      final c = classroomById(s.classroomId)!;
      final end = s.mulai.add(Duration(minutes: c.durasiMenit));
      if (!s.mulai.isAfter(t) && end.isAfter(t)) {
        final it = _itemFor(s, 'Berlangsung');
        if (it != null) result.add(it);
      }
    }
    if (result.length < max) {
      for (final s in todaySessions) {
        if (result.length >= max) break;
        if (s.mulai.isAfter(t)) {
          final it = _itemFor(s, 'Hari ini');
          if (it != null && !result.any((r) => r.session.id == s.id)) result.add(it);
        }
      }
    }
    if (result.length < max) {
      // pertemuan berikutnya di hari lain
      final classIds = data.enrollments
          .where((e) => e.studentId == studentId)
          .map((e) => e.classroomId)
          .toSet();
      final upcoming = data.sessions
          .where((s) => classIds.contains(s.classroomId) && s.mulai.isAfter(t))
          .toList()
        ..sort((a, b) => a.mulai.compareTo(b.mulai));
      for (final s in upcoming) {
        if (result.length >= max) break;
        final it = _itemFor(s, 'Berikutnya');
        if (it != null) result.add(it);
      }
    }
    return result;
  }

  /// Ikon kartu: envelope (Izin) berganti Note 30 menit sebelum kelas,
  /// 15 menit bila kelas menyambung dengan kelas sebelumnya (slide 3).
  bool showNoteIcon(ScheduledItem item, String studentId, {DateTime? now}) {
    final t = now ?? DateTime.now();
    int lead = 30;
    // cek kelas menyambung: ada sesi lain yang berakhir <= mulai sesi ini
    final sameDay = sessionsOnDay(studentId, item.mulai);
    for (final s in sameDay) {
      if (s.id == item.session.id) continue;
      final c = classroomById(s.classroomId);
      if (c == null) continue;
      final end = s.mulai.add(Duration(minutes: c.durasiMenit));
      final gap = item.mulai.difference(end).inMinutes;
      if (gap >= 0 && gap <= 15) {
        lead = 15;
        break;
      }
    }
    final diff = item.mulai.difference(t).inMinutes;
    return diff <= lead && diff >= -durasiSesi(item);
  }

  int durasiSesi(ScheduledItem item) => item.classroom.durasiMenit;

  /// Masih boleh mengajukan izin? (sampai 1 jam sebelum kelas - slide 3)
  bool canSubmitIzin(ClassSession s, {DateTime? now}) {
    now ??= DateTime.now();
    if (!s.mulai.isAfter(now)) return false; // sesi sudah mulai/lewat
    return !now.isAfter(s.mulai.subtract(const Duration(hours: 1)));
  }

  bool izinDeadlineLewat(ClassSession s, {DateTime? now}) {
    now ??= DateTime.now();
    return now.isAfter(s.mulai.subtract(const Duration(hours: 1))) && now.isBefore(s.mulai);
  }

  // --------------------------------------------------------------------------
  // Presensi (UC03)
  // --------------------------------------------------------------------------

  Attendance? attendanceFor(String sessionId, String studentId) {
    for (final a in data.attendance) {
      if (a.sessionId == sessionId && a.studentId == studentId) return a;
    }
    return null;
  }

  List<Attendance> attendanceOfSession(String sessionId) =>
      data.attendance.where((a) => a.sessionId == sessionId).toList();

  /// Dosen membuka/menutup sesi presensi (menghasilkan kode dinamis).
  void setSessionOpen(String sessionId, bool open, String actorId) {
    final s = sessionById(sessionId);
    if (s == null || s.sesiDibuka == open) return;
    s.sesiDibuka = open;
    _audit(actorId, open ? 'sesi.buka' : 'sesi.tutup', sessionId);
    _changed();
  }

  /// Kode presensi dinamis (simulasi QR): berubah tiap 30 detik, masa berlaku
  /// pendek (Blueprint III - anti QR prediktif).
  String sessionCode(String sessionId, {DateTime? now, int window = 0}) {
    now ??= DateTime.now();
    final w = now.millisecondsSinceEpoch ~/ 30000 + window;
    final h = sessionId.hashCode ^ w;
    return (h.abs() % 900000 + 100000).toString();
  }

  int codeSecondsLeft({DateTime? now}) {
    now ??= DateTime.now();
    return 30 - (now.millisecondsSinceEpoch ~/ 1000) % 30;
  }

  bool isEnrolled(String classroomId, String studentId) => data.enrollments
      .any((e) => e.classroomId == classroomId && e.studentId == studentId);

  /// Check-in mahasiswa dengan kode sesi aktif.
  String? checkIn(String sessionId, String code, String studentId) {
    final s = sessionById(sessionId);
    if (s == null) return 'Sesi tidak ditemukan.';
    if (!s.sesiDibuka) {
      _audit(studentId, 'presensi.ditolak', 'sesi $sessionId: sesi belum dibuka');
      return 'Dosen belum membuka sesi presensi.';
    }
    if (!isEnrolled(s.classroomId, studentId)) return 'Anda bukan peserta kelas ini.';
    if (attendanceFor(sessionId, studentId) != null) {
      return 'Anda sudah tercatat hadir pada sesi ini (satu catatan per mahasiswa per sesi).';
    }
    final now = DateTime.now();
    final valid =
        code.trim() == sessionCode(sessionId, now: now) ||
            code.trim() == sessionCode(sessionId, now: now, window: -1);
    if (!valid) {
      _audit(studentId, 'presensi.ditolak', 'sesi $sessionId: kode salah/kedaluwarsa');
      return 'Kode tidak valid / kedaluwarsa. Minta kode baru ke dosen.';
    }
    data.attendance.add(Attendance(
      id: newId('att'),
      sessionId: sessionId,
      studentId: studentId,
      status: AttendanceStatus.hadir,
      metode: 'qr',
      waktu: now,
      catatan: 'Check-in kode ${code.trim()}',
    ));
    _audit(studentId, 'presensi.checkin', 'Sesi $sessionId');
    _changed();
    return null;
  }

  /// Dosen mengubah status (tabel absensi - slide 13).
  void dosenSetAttendance(String sessionId, String studentId, AttendanceStatus status,
      String actorId) {
    final existing = attendanceFor(sessionId, studentId);
    if (existing != null) {
      existing.status = status;
      existing.catatan = 'Diubah manual oleh dosen';
      existing.waktu = DateTime.now();
    } else {
      data.attendance.add(Attendance(
        id: newId('att'),
        sessionId: sessionId,
        studentId: studentId,
        status: status,
        metode: 'manual',
        waktu: DateTime.now(),
        catatan: 'Diinput manual oleh dosen',
      ));
    }
    _audit(actorId, 'presensi.set', '$studentId -> ${attendanceLabel(status)} sesi $sessionId');
    _changed();
  }

  int alpaCount(String studentId) {
    final sesIds = sessionsOfAllEnrolled(studentId).map((s) => s.id).toSet();
    return data.attendance
        .where((a) => sesIds.contains(a.sessionId) && a.studentId == studentId)
        .where((a) => a.status == AttendanceStatus.alpa)
        .length;
  }

  List<ClassSession> sessionsOfAllEnrolled(String studentId) {
    final classIds = data.enrollments
        .where((e) => e.studentId == studentId)
        .map((e) => e.classroomId)
        .toSet();
    return data.sessions.where((s) => classIds.contains(s.classroomId)).toList();
  }

  /// Persentase kehadiran untuk komponen nilai Absen.
  double attendancePercent(String classroomId, String studentId) {
    final now = DateTime.now();
    final ses = sessionsOf(classroomId)
        .where((s) => s.mulai.isBefore(now))
        .toList();
    if (ses.isEmpty) return 0;
    int hitung = 0;
    for (final s in ses) {
      final a = attendanceFor(s.id, studentId);
      if (a != null && a.status != AttendanceStatus.alpa) hitung++;
    }
    return hitung / ses.length * 100;
  }

  // --------------------------------------------------------------------------
  // Izin (UC04) dan Banding (UC05)
  // --------------------------------------------------------------------------

  List<PermissionRequest> izinOfStudent(String studentId) {
    final list = data.permissions.where((p) => p.studentId == studentId).toList();
    list.sort((a, b) => b.waktuAjukan.compareTo(a.waktuAjukan));
    return list;
  }

  List<PermissionRequest> izinForDosen(String dosenId) {
    final classIds = classesForDosen(dosenId).map((c) => c.id).toSet();
    final list =
    data.permissions.where((p) => classIds.contains(p.classroomId)).toList();
    list.sort((a, b) => b.waktuAjukan.compareTo(a.waktuAjukan));
    return list;
  }

  PermissionRequest? izinById(String id) {
    for (final p in data.permissions) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Ajukan izin. Aturan: maksimal H-1 jam sebelum kelas, alasan min 10 karakter.
  String? submitIzin({
    required String classroomId,
    required String sessionId,
    required String studentId,
    required PermissionType tipe,
    required String alasan,
    List<String> lampiran = const [],
  }) {
    final s = sessionById(sessionId);
    if (s == null) return 'Sesi tidak ditemukan.';
    if (s.mulai.isBefore(DateTime.now())) return 'Sesi sudah dimulai; izinkan dosen melalui jalur lain.';
    if (DateTime.now().isAfter(s.mulai.subtract(const Duration(hours: 1)))) {
      return 'Izin hanya bisa diajukan sampai 1 jam sebelum kelas dimulai.';
    }
    if (alasan.trim().length < minAlasanLength) {
      return 'Alasan minimal $minAlasanLength karakter.';
    }
    if (data.permissions.any((p) =>
    p.sessionId == sessionId && p.studentId == studentId && p.status == RequestStatus.menunggu)) {
      return 'Masih ada izin menunggu pada sesi ini.';
    }
    data.permissions.add(PermissionRequest(
      id: newId('izin'),
      classroomId: classroomId,
      sessionId: sessionId,
      studentId: studentId,
      tipe: tipe,
      alasan: alasan.trim(),
      lampiran: lampiran,
    ));
    notifyIzinBaru(s);
    _audit(studentId, 'izin.ajukan', 'sesi $sessionId');
    _changed();
    return null;
  }

  void notifyIzinBaru(ClassSession s) {
    final c = classroomById(s.classroomId);
    if (c == null) return;
    notify(
      c.dosenId,
      NotifKind.izin,
      'Izin masuk',
      'Ada pengajuan izin untuk pertemuan ke-${s.ke}.',
      classroomId: c.id,
    );
  }

  /// Keputusan izin diproses atomik: status izin + perubahan presensi + audit
  /// + notifikasi (Blueprint III).
  void decideIzin(String izinId, bool diterima, String balasan, String actorId) {
    final p = izinById(izinId);
    if (p == null || p.status != RequestStatus.menunggu) return;
    p.status = diterima ? RequestStatus.diterima : RequestStatus.ditolak;
    p.waktuPutus = DateTime.now();
    p.balasanDosen = balasan.trim();
    if (diterima) {
      final status = p.tipe == PermissionType.sakit
          ? AttendanceStatus.sakit
          : AttendanceStatus.izin;
      final existing = attendanceFor(p.sessionId, p.studentId);
      if (existing != null) {
        existing.status = status;
        existing.metode = 'izin';
        existing.catatan = 'Dari izin ${p.id}';
      } else {
        data.attendance.add(Attendance(
          id: newId('att'),
          sessionId: p.sessionId,
          studentId: p.studentId,
          status: status,
          metode: 'izin',
          catatan: 'Dari izin ${p.id}',
        ));
      }
    }
    notify(
      p.studentId,
      NotifKind.izin,
      diterima ? 'Izin diterima' : 'Izin ditolak',
      'Izin pertemuan ke-${_sessionKe(p.sessionId)} ${diterima ? 'disetujui' : 'ditolak'}. '
          '${balasan.trim().isEmpty ? '' : 'Balasan: ${balasan.trim()}'}',
      classroomId: p.classroomId,
    );
    _audit(actorId, 'izin.${diterima ? 'terima' : 'tolak'}', 'izin $izinId');
    _changed();
  }

  int? _sessionKe(String sessionId) {
    final s = sessionById(sessionId);
    return s?.ke;
  }

  List<Appeal> bandingOfStudent(String studentId) {
    final list = data.appeals.where((a) => a.studentId == studentId).toList();
    list.sort((a, b) => b.waktuAjukan.compareTo(a.waktuAjukan));
    return list;
  }

  List<Appeal> bandingForDosen(String dosenId) {
    final classIds = classesForDosen(dosenId).map((c) => c.id).toSet();
    final list = <Appeal>[];
    for (final ap in data.appeals) {
      final s = sessionById(ap.sessionId);
      if (s == null) continue;
      if (classIds.contains(s.classroomId)) list.add(ap);
    }
    list.sort((a, b) => b.waktuAjukan.compareTo(a.waktuAjukan));
    return list;
  }

  Appeal? appealById(String id) {
    for (final a in data.appeals) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// Banding hanya untuk sesi yang tercatat alpa / tanpa catatan.
  String? submitBanding({
    required String sessionId,
    required String studentId,
    required String alasan,
  }) {
    final s = sessionById(sessionId);
    if (s == null) return 'Sesi tidak ditemukan.';
    if (alasan.trim().length < minAlasanLength) {
      return 'Alasan minimal $minAlasanLength karakter.';
    }
    final a = attendanceFor(sessionId, studentId);
    if (a != null && a.status == AttendanceStatus.hadir) return 'Anda sudah hadir pada sesi ini.';
    if (a != null && a.status == AttendanceStatus.alpa &&
        data.appeals.any((x) => x.sessionId == sessionId && x.studentId == studentId && x.status == RequestStatus.menunggu)) {
      return 'Banding untuk sesi ini masih menunggu.';
    }
    data.appeals.add(Appeal(
      id: newId('banding'),
      sessionId: sessionId,
      studentId: studentId,
      alasan: alasan.trim(),
    ));
    final c = classroomById(s.classroomId);
    if (c != null) {
      notify(c.dosenId, NotifKind.banding, 'Banding absen masuk',
          'Mahasiswa mengajukan banding pertemuan ke-${s.ke}.', classroomId: c.id);
    }
    _audit(studentId, 'banding.ajukan', 'sesi $sessionId');
    _changed();
    return null;
  }

  /// Dosen menerima banding: alpa berubah jadi hadir/izin/sakit (slide 13).
  void decideBanding(String appealId, bool diterima, AttendanceStatus? putusan,
      String balasan, String actorId) {
    final ap = appealById(appealId);
    if (ap == null || ap.status != RequestStatus.menunggu) return;
    ap.status = diterima ? RequestStatus.diterima : RequestStatus.ditolak;
    ap.waktuPutus = DateTime.now();
    ap.balasanDosen = balasan.trim();
    if (diterima && putusan != null) {
      ap.putusanStatus = putusan;
      final existing = attendanceFor(ap.sessionId, ap.studentId);
      if (existing != null) {
        existing.status = putusan;
        existing.metode = 'banding';
        existing.catatan = 'Banding $appealId diterima';
      } else {
        data.attendance.add(Attendance(
          id: newId('att'),
          sessionId: ap.sessionId,
          studentId: ap.studentId,
          status: putusan,
          metode: 'banding',
          catatan: 'Banding $appealId diterima',
        ));
      }
    }
    final s = sessionById(ap.sessionId);
    notify(
      ap.studentId,
      NotifKind.banding,
      diterima ? 'Banding diterima' : 'Banding ditolak',
      'Pengaduan presensi pertemuan ke-${s?.ke ?? '-'} ${diterima ? 'diterima' : 'ditolak'}. '
          '${balasan.trim().isEmpty ? '' : 'Balasan: ${balasan.trim()}'}',
    );
    _audit(actorId, 'banding.${diterima ? 'terima' : 'tolak'}', 'banding $appealId');
    _changed();
  }

  // --------------------------------------------------------------------------
  // Materi, tugas, pengumpulan (UC06-UC09)
  // --------------------------------------------------------------------------

  void addMaterial({
    required String classroomId,
    required String judul,
    String tipe = 'teks',
    String isi = '',
    String? sessionId,
    String actorId = '',
  }) {
    data.materials.add(CourseMaterial(
      id: newId('mat'),
      classroomId: classroomId,
      sessionId: sessionId,
      judul: judul,
      tipe: tipe,
      isi: isi,
      tanggal: DateTime.now(),
    ));
    _notifyEnrollments(classroomId, NotifKind.sistem, 'Materi baru', '"$judul" telah dipublikasikan.',
        skipUserId: actorId);
    _changed();
  }

  void createAssignment({
    required String classroomId,
    required String judul,
    required AssignmentType jenis,
    required DateTime tenggat,
    String deskripsi = '',
    bool isGroup = false,
    List<String> lampiranDosen = const [],
    String actorId = '',
  }) {
    final a = Assignment(
      id: newId('tugas'),
      classroomId: classroomId,
      judul: judul,
      jenis: jenis,
      deskripsi: deskripsi,
      tenggat: tenggat,
      isGroup: isGroup,
      lampiranDosen: lampiranDosen,
    );
    data.assignments.add(a);
    _notifyEnrollments(classroomId, NotifKind.tugasBaru, 'Tugas baru',
        '"${a.judul}" (${assignmentTypeLabel(a.jenis)}) tenggat ${_fmtDate(a.tenggat)}.',
        refId: a.id, skipUserId: actorId);
    _audit(actorId, 'tugas.buat', a.id);
    _changed();
  }

  /// Pengumpulan individu (UC08): minimal satu berkas.
  String? submitIndividu({
    required String assignmentId,
    required String studentId,
    required List<String> berkas,
    String keterangan = '',
  }) {
    final a = assignmentById(assignmentId);
    if (a == null) return 'Tugas tidak ditemukan.';
    if (berkas.isEmpty) return 'Minimal satu berkas wajib dilampirkan sebelum diserahkan.';
    final existing = data.submissions.where((s) =>
    s.assignmentId == assignmentId &&
        s.studentId == studentId &&
        !s.dibatalkan).toList();
    if (existing.isNotEmpty && existing.last.status != SubmissionStatus.dibatalkan) {
      return 'Anda sudah memiliki pengajuan. Batalkan terlebih dahulu untuk mengganti.';
    }
    final sub = Submission(
      id: newId('sub'),
      assignmentId: assignmentId,
      classroomId: a.classroomId,
      kind: GroupSubmitKind.individu,
      studentId: studentId,
      berkas: berkas,
      keterangan: keterangan,
      waktuSubmit: DateTime.now(),
    );
    data.submissions.add(sub);
    _upsertGradeFromSubmission(sub);
    _notifyDosenOfSubmission(a, studentId);
    _audit(studentId, 'tugas.submit', '${a.id} individu');
    _changed();
    return null;
  }

  /// Pengumpulan kelompok (UC09): validasi anggota terdaftar, keunikan
  /// keanggotaan per tugas, kontribusi >=1% dan total 100%.
  String? submitKelompok({
    required String assignmentId,
    required String leaderId,
    required List<String> memberIds,
    required Map<String, double> kontribusi,
    String keterangan = '',
    List<String> berkas = const [],
    String? reuseGroupId,
  }) {
    final a = assignmentById(assignmentId);
    if (a == null) return 'Tugas tidak ditemukan.';
    if (!a.isGroup) return 'Tugas ini bukan tugas kelompok.';
    if (memberIds.length < 2) return 'Kelompok minimal 2 anggota.';
    if (!memberIds.contains(leaderId)) return 'Ketua harus termasuk anggota.';
    for (final m in memberIds) {
      if (!isEnrolled(a.classroomId, m)) return 'Ada anggota yang bukan peserta kelas ini.';
    }
    // keunikan keanggotaan per tugas
    for (final m in memberIds) {
      final other = data.submissions.where((s) =>
      s.assignmentId == assignmentId &&
          s.kind == GroupSubmitKind.kelompok &&
          !s.dibatalkan &&
          (s.studentId == m || (s.groupLeaderId == m) ||
              s.kontribusi.any((k) => k.studentId == m)));
      if (other.isNotEmpty) return 'Mahasiswa $m sudah berada dalam kelompok lain untuk tugas ini.';
    }
    for (final m in memberIds) {
      final p = kontribusi[m] ?? 0;
      if (p < minKontribusiPersen) {
        final nama = userById(m)?.nama ?? m;
        return 'Kontribusi $nama minimal $minKontribusiPersen%.';
      }
    }
    final total = kontribusi.values.fold(0.0, (s, v) => s + v);
    if ((total - 100).abs() > 0.01) {
      return 'Total kontribusi harus 100% (saat ini ${total.toStringAsFixed(1)}%).';
    }
    Group group;
    if (reuseGroupId != null) {
      group = data.groups.firstWhere((g) => g.id == reuseGroupId);
    } else {
      group = Group(
        id: newId('grp'),
        assignmentId: assignmentId,
        classroomId: a.classroomId,
        nama: 'Kelompok ${data.groups.where((g) => g.assignmentId == assignmentId).length + 1}',
        leaderId: leaderId,
        memberIds: List.of(memberIds),
      );
      data.groups.add(group);
    }
    final sub = Submission(
      id: newId('sub'),
      assignmentId: assignmentId,
      classroomId: a.classroomId,
      kind: GroupSubmitKind.kelompok,
      groupId: group.id,
      groupLeaderId: leaderId,
      berkas: berkas,
      keterangan: keterangan,
      waktuSubmit: DateTime.now(),
      kontribusi: memberIds
          .map((m) => Contribution(
        studentId: m,
        persen: kontribusi[m] ?? 0,
      ))
          .toList(),
    );
    data.submissions.add(sub);
    _notifyEnrollments(a.classroomId, NotifKind.sistem, 'Pengumpulan kelompok',
        '"${a.judul}" telah diserahkan oleh Kelompok ${group.nama}.',
        refId: a.id, skipUserId: leaderId);
    _audit(leaderId, 'tugas.submit.kelompok', '${a.id} ${group.id}');
    _changed();
    return null;
  }

  /// Pembatalan setelah dinilai ditolak (Blueprint III).
  String? withdrawSubmission(String submissionId, String actorId) {
    final s = submissionById(submissionId);
    if (s == null) return 'Pengajuan tidak ditemukan.';
    if (s.status == SubmissionStatus.dinilai) return 'Pengajuan yang sudah dinilai tidak dapat dibatalkan.';
    if (s.dibatalkan) return 'Pengajuan sudah dibatalkan.';
    s.dibatalkan = true;
    s.status = SubmissionStatus.dibatalkan;
    // hapus nilai yang mungkin sudah dibuat
    data.grades.removeWhere((g) => g.refId == s.assignmentId &&
        (g.studentId == s.studentId ||
            (s.kind == GroupSubmitKind.kelompok &&
                s.kontribusi.any((k) => k.studentId == g.studentId))));
    _audit(actorId, 'tugas.batal', s.id);
    _changed();
    return null;
  }

  Submission? submissionById(String id) {
    for (final s in data.submissions) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Pengajuan aktif milik mahasiswa pada sebuah tugas (individu atau kelompok).
  Submission? mySubmission(String assignmentId, String studentId) {
    for (final s in data.submissions.reversed) {
      if (s.assignmentId != assignmentId || s.dibatalkan) continue;
      if (s.studentId == studentId) return s;
      if (s.kind == GroupSubmitKind.kelompok &&
          (s.groupLeaderId == studentId || s.kontribusi.any((k) => k.studentId == studentId))) {
        return s;
      }
    }
    return null;
  }

  List<Submission> submissionsOfAssignment(String assignmentId) =>
      data.submissions.where((s) => s.assignmentId == assignmentId && !s.dibatalkan).toList();

  List<Group> groupsOfAssignment(String assignmentId) =>
      data.groups.where((g) => g.assignmentId == assignmentId).toList();

  /// Daftar kelompok yang bisa dipakai ulang (slide 10: "bisa memakai
  /// kelompok sebelumnya").
  List<Group> previousGroupsOf(String assignmentId, String studentId) {
    return data.groups
        .where((g) => g.assignmentId == assignmentId && g.memberIds.contains(studentId))
        .toList();
  }

  void addAssignmentComment(String assignmentId, String fromUserId, String pesan) {
    if (pesan.trim().isEmpty) return;
    data.comments.add(AssignmentComment(
      id: newId('ktr'),
      assignmentId: assignmentId,
      fromUserId: fromUserId,
      pesan: pesan.trim(),
    ));
    final a = assignmentById(assignmentId);
    if (a != null) {
      final c = classroomById(a.classroomId);
      if (fromUserId != c?.dosenId) {
        // mahasiswa bertanya -> beri tahu dosen
        notify(c?.dosenId ?? '', NotifKind.sistem, 'Komentar tugas',
            '${userById(fromUserId)?.nama ?? 'Mahasiswa'} mengirim pesan pada "${a.judul}".',
            classroomId: a.classroomId, refId: a.id);
      } else {
        // dosen membalas -> beri tahu seluruh mahasiswa yang mengumpulkan
        final touched = <String>{};
        for (final s in submissionsOfAssignment(assignmentId)) {
          if (s.studentId != null) touched.add(s.studentId!);
          if (s.groupLeaderId != null) touched.add(s.groupLeaderId!);
          for (final k in s.kontribusi) {
            touched.add(k.studentId);
          }
        }
        for (final sid in touched) {
          notify(sid, NotifKind.sistem, 'Balasan dosen',
              'Balasan dosen pada "${a.judul}".', classroomId: a.classroomId, refId: a.id);
        }
      }
    }
    _changed();
  }

  List<AssignmentComment> commentsOf(String assignmentId) {
    final list = data.comments.where((c) => c.assignmentId == assignmentId).toList();
    list.sort((a, b) => a.waktu.compareTo(b.waktu));
    return list;
  }

  /// Penilaian (UC10 / slide 14). Tugas kelompok: dosen menilai ketua/nilai
  /// dasar; anggota dengan kontribusi >= rata-rata mendapat nilai sama,
  /// kontribusi kurang dikurangi selisihnya (dScore):
  ///   skor = max(0, dasar - max(0, ideal(100/n) - aktual)), dibulatkan 2 desimal.
  void gradeSubmission(String submissionId, double nilaiDasar, String actorId) {
    final s = submissionById(submissionId);
    if (s == null) return;
    final dasar = nilaiDasar.clamp(0, 100).toDouble();
    s.nilai = dasar;
    s.waktuNilai = DateTime.now();
    s.status = SubmissionStatus.dinilai;

    if (s.kind == GroupSubmitKind.individu && s.studentId != null) {
      _setGrade(s.classroomId, s.studentId!, GradeComponent.tugas, s.assignmentId,
          assignmentById(s.assignmentId)?.judul ?? 'Tugas', dasar);
      notify(s.studentId!, NotifKind.nilaiMasuk, 'Nilai masuk',
          '"${assignmentById(s.assignmentId)?.judul ?? ''}" dinilai: ${_fmtScore(dasar)}.',
          classroomId: s.classroomId, refId: s.assignmentId);
    } else if (s.kind == GroupSubmitKind.kelompok) {
      final n = s.kontribusi.length;
      final ideal = n == 0 ? 100.0 : 100.0 / n;
      for (final k in s.kontribusi) {
        final selisih = ideal - k.persen;
        final skor = selisih <= 0 ? dasar : max(0.0, dasar - selisih);
        final rounded = double.parse(skor.toStringAsFixed(2));
        _setGrade(s.classroomId, k.studentId, GradeComponent.tugas, s.assignmentId,
            assignmentById(s.assignmentId)?.judul ?? 'Tugas', rounded);
        notify(k.studentId, NotifKind.nilaiMasuk, 'Nilai kelompok masuk',
            '"${assignmentById(s.assignmentId)?.judul ?? ''}" dinilai: $rounded '
                '(kontribusi ${k.persen.toStringAsFixed(0)}%).',
            classroomId: s.classroomId, refId: s.assignmentId);
      }
    }
    _audit(actorId, 'tugas.nilai', '${s.assignmentId} = $dasar');
    _changed();
  }

  void _setGrade(String classroomId, String studentId, GradeComponent k, String refId,
      String label, double skor) {
    final existing = data.grades.where((g) =>
    g.classroomId == classroomId &&
        g.studentId == studentId &&
        g.komponen == k &&
        g.refId == refId);
    if (existing.isNotEmpty) {
      existing.first.skor = skor;
    } else {
      data.grades.add(GradeItem(
        id: newId('nil'),
        classroomId: classroomId,
        studentId: studentId,
        komponen: k,
        refId: refId,
        label: label,
        skor: skor,
      ));
    }
  }

  void _upsertGradeFromSubmission(Submission s) {
    // pengajuan baru belum dinilai; tidak mengubah nilai
  }

  /// Nilai akhir mahasiswa pada sebuah kelas (terbobot skema RPS).
  double finalGrade(String classroomId, String studentId) {
    final c = classroomById(classroomId);
    if (c == null) return 0;
    double? avgOf(GradeComponent k, {List<String>? onlyRefs}) {
      final items = data.grades.where((g) =>
      g.classroomId == classroomId &&
          g.studentId == studentId &&
          g.komponen == k &&
          (onlyRefs == null || onlyRefs.contains(g.refId)));
      if (items.isEmpty) return null;
      return items.map((e) => e.skor).reduce((a, b) => a + b) / items.length;
    }

    double totalBobot = 0;
    double totalSkor = 0;
    for (final k in GradeComponent.values) {
      double? v;
      if (k == GradeComponent.absen) {
        v = attendancePercent(classroomId, studentId);
      } else {
        v = avgOf(k);
      }
      // Aturan RPS (slide 15): nilai yang hilang = 0. Bobot tidak dikecualikan,
      // melainkan dihitung nol (belum dinilai / tidak pernah hadir).
      v ??= 0;
      final w = c.skema.weightOf(k);
      totalBobot += w;
      totalSkor += v * w;
    }
    if (totalBobot <= 0) return 0;
    return double.parse((totalSkor / totalBobot).toStringAsFixed(2));
  }

  /// Rata-rata nilai komponen (untuk tabel gradebook).
  double? componentAverage(String classroomId, String studentId, GradeComponent k) {
    if (k == GradeComponent.absen) {
      final p = attendancePercent(classroomId, studentId);
      return p > 0 ? p : null;
    }
    final items = data.grades
        .where((g) => g.classroomId == classroomId && g.studentId == studentId && g.komponen == k);
    if (items.isEmpty) return null;
    return items.map((e) => e.skor).reduce((a, b) => a + b) / items.length;
  }

  /// Dosen mengedit sel gradebook (slide 15: "bisa diedit").
  void setGradeOverride(
      String classroomId, String studentId, GradeComponent k, String refId, String label, double skor) {
    _setGrade(classroomId, studentId, k, refId, label, skor.clamp(0, 100).toDouble());
    _audit('dosen', 'gradebook.override', '$studentId $label=$skor');
    _changed();
  }

  List<GradeItem> gradesOf(String classroomId, String studentId) => data.grades
      .where((g) => g.classroomId == classroomId && g.studentId == studentId)
      .toList();

  /// Kolom nilai unik untuk gradebook sebuah kelas.
  List<GradeItem> gradeColumns(String classroomId) =>
      data.grades.where((g) => g.classroomId == classroomId).toList();

  // --------------------------------------------------------------------------
  // Pengumuman (UC12)
  // --------------------------------------------------------------------------

  void addAnnouncement(String classroomId, String judul, String isi, String actorId) {
    if (judul.trim().isEmpty) return;
    data.announcements.add(Announcement(
      id: newId('pgum'),
      classroomId: classroomId,
      dosenId: actorId,
      judul: judul.trim(),
      isi: isi.trim(),
    ));
    _notifyEnrollments(classroomId, NotifKind.pengumuman, judul.trim(), isi.trim());
    _changed();
  }

  List<Announcement> announcementsOf(String classroomId) {
    final list = data.announcements.where((a) => a.classroomId == classroomId).toList();
    list.sort((a, b) => b.waktu.compareTo(a.waktu));
    return list;
  }

  // --------------------------------------------------------------------------
  // Note & scanner (UC13, UC14)
  // --------------------------------------------------------------------------

  List<Note> notesOf(String studentId) {
    final list = data.notes.where((n) => n.studentId == studentId).toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  List<Note> notesOfClassroom(String studentId, String classroomId) =>
      notesOf(studentId).where((n) => n.classroomId == classroomId).toList();

  void upsertNote(Note note) {
    final idx = data.notes.indexWhere((n) => n.id == note.id);
    if (idx >= 0) {
      data.notes[idx] = note;
    } else {
      data.notes.add(note);
    }
    _changed(); // auto-save (slide 5: tersimpan otomatis)
  }

  void deleteNote(String id) {
    data.notes.removeWhere((n) => n.id == id);
    _changed();
  }

  List<ScannedDoc> docsOf(String studentId) {
    final list = data.docs.where((d) => d.studentId == studentId).toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  void upsertDoc(ScannedDoc doc) {
    final idx = data.docs.indexWhere((d) => d.id == doc.id);
    if (idx >= 0) {
      data.docs[idx] = doc;
    } else {
      data.docs.add(doc);
    }
    _changed();
  }

  // --------------------------------------------------------------------------
  // Notifikasi (UC12): unik + status baca
  // --------------------------------------------------------------------------

  void notify(String userId, NotifKind kind, String judul, String pesan,
      {String? classroomId, String? refId}) {
    if (userId.isEmpty) return;
    // deduplikasi sederhana: notifikasi sama untuk user+ref dalam 1 menit
    final cutoff = DateTime.now().subtract(const Duration(minutes: 1));
    final dup = data.notifications.any((n) =>
    n.userId == userId &&
        n.judul == judul &&
        n.pesan == pesan &&
        n.refId == refId &&
        n.waktu.isAfter(cutoff));
    if (dup) return;
    data.notifications.add(AppNotification(
      id: newId('ntf'),
      userId: userId,
      kind: kind,
      judul: judul,
      pesan: pesan,
      classroomId: classroomId,
      refId: refId,
    ));
  }

  List<AppNotification> notificationsOf(String userId) {
    final list = data.notifications.where((n) => n.userId == userId).toList();
    list.sort((a, b) => b.waktu.compareTo(a.waktu));
    return list;
  }

  int unreadCount(String userId) =>
      data.notifications.where((n) => n.userId == userId && !n.isRead).length;

  void markNotificationRead(String id) {
    final n = data.notifications.where((x) => x.id == id).toList();
    if (n.isNotEmpty && !n.first.isRead) {
      n.first.isRead = true;
      _changed();
    }
  }

  void markAllRead(String userId) {
    var changed = false;
    for (final n in data.notifications.where((x) => x.userId == userId)) {
      if (!n.isRead) {
        n.isRead = true;
        changed = true;
      }
    }
    if (changed) _changed();
  }

  void _notifyEnrollments(String classroomId, NotifKind kind, String judul, String pesan,
      {String? refId, String skipUserId = ''}) {
    for (final e in data.enrollments.where((e) => e.classroomId == classroomId)) {
      if (e.studentId == skipUserId) continue;
      notify(e.studentId, kind, judul, pesan, classroomId: classroomId, refId: refId);
    }
  }

  void _notifyDosenOfSubmission(Assignment a, String studentId) {
    final c = classroomById(a.classroomId);
    if (c == null) return;
    notify(c.dosenId, NotifKind.sistem, 'Pengumpulan masuk',
        '${userById(studentId)?.nama ?? 'Mahasiswa'} mengumpulkan "${a.judul}".',
        classroomId: a.classroomId, refId: a.id);
  }

  // --------------------------------------------------------------------------
  // Keuangan (slide 7) - posisi integrasi; data demo lokal
  // --------------------------------------------------------------------------

  List<Bill> billsOf(String studentId) {
    final list = data.bills.where((b) => b.studentId == studentId).toList();
    list.sort((a, b) => a.semesterKe.compareTo(b.semesterKe));
    return list;
  }

  Bill? currentBill(String studentId) {
    final bills = billsOf(studentId);
    for (final b in bills) {
      if (remainingOf(b.id) > 0) return b;
    }
    return bills.isEmpty ? null : bills.last;
  }

  double paidOf(String billId) =>
      data.payments.where((p) => p.billId == billId).fold(0.0, (s, p) => s + p.nominal);

  double remainingOf(String billId) {
    final b = data.bills.where((x) => x.id == billId).toList();
    if (b.isEmpty) return 0;
    final sisa = b.first.tagihan - paidOf(billId);
    return sisa < 0 ? 0 : sisa;
  }

  bool isLunas(String billId) => remainingOf(billId) <= 0;

  List<Payment> paymentsOfBill(String billId) =>
      data.payments.where((p) => p.billId == billId).toList();

  List<Payment> paymentsOf(String studentId) {
    final list = data.payments.where((p) => p.studentId == studentId).toList();
    list.sort((a, b) => b.waktu.compareTo(a.waktu));
    return list;
  }

  /// Estimasi pembayaran: buat kode pembayaran (simulasi). Nominal minimal
  /// Rp500.000 atau sebesar sisa tagihan.
  Payment createPaymentCode(String billId, double nominal, PaymentMethod metode) {
    final rnd = Random();
    final p = Payment(
      id: newId('bay'),
      billId: billId,
      studentId: data.bills.firstWhere((b) => b.id == billId).studentId,
      nominal: nominal,
      metode: metode,
      kodeBayar: '${8800 + rnd.nextInt(99)}${10000000 + rnd.nextInt(89999999)}',
      waktu: DateTime.now(),
    );
    data.payments.add(p);
    _changed();
    return p;
  }

  /// Konfirmasi pembayaran (demo: langsung lunas/sebagian).
  void confirmPayment(String paymentId) {
    final p = data.payments.where((x) => x.id == paymentId).toList();
    if (p.isEmpty) return;
    notify(p.first.studentId, NotifKind.sistem, 'Pembayaran dicatat',
        'Nominal Rp${p.first.nominal.toStringAsFixed(0)} via ${paymentMethodLabel(p.first.metode)}. Nota ${p.first.noNota}.');
    _changed();
  }

  // Kunci neraca: password akun, salah 3x tunggu 15 detik (slide 7).
  bool verifyNeracaPassword(String password) {
    if (neracaLocked) return false;
    final u = currentUser;
    if (u != null && u.password == password) {
      _neracaFailCount = 0;
      return true;
    }
    _neracaFailCount++;
    if (_neracaFailCount >= 3) {
      _neracaLockUntil = DateTime.now().add(const Duration(seconds: 15));
      _neracaFailCount = 0;
    }
    return false;
  }

  // --------------------------------------------------------------------------
  // KRS / KHS (integrasi - slide 4, WP10)
  // --------------------------------------------------------------------------

  /// KRS demo: kelas yang diambil semester ini.
  List<Classroom> krsOf(String studentId) => classesForStudent(studentId);

  /// KHS demo: nilai akhir per kelas semester lalu (mock).
  List<MapEntry<String, double>> khsOf(String studentId) {
    final result = <MapEntry<String, double>>[];
    for (final c in classesForStudent(studentId)) {
      final course = courseById(c.courseId);
      if (course == null) continue;
      final f = finalGrade(c.id, studentId);
      if (f > 0) result.add(MapEntry('${course.nama} (${course.sks} SKS)', f));
    }
    return result;
  }

  String ips() {
    final u = currentUser;
    if (u == null) return '0';
    final items = khsOf(u.id);
    if (items.isEmpty) return '0';
    final total = items.fold(0.0, (s, e) => s + e.value) / items.length;
    return total.toStringAsFixed(2);
  }

  // --------------------------------------------------------------------------
  // Audit & util
  // --------------------------------------------------------------------------

  void _audit(String actorId, String aksi, String detail) {
    data.audit.add(AuditLog(
      id: newId('aud'),
      actorId: actorId,
      aksi: aksi,
      detail: detail,
    ));
    if (data.audit.length > 500) {
      data.audit.removeRange(0, data.audit.length - 500);
    }
  }

  List<AuditLog> auditTrail() {
    final list = List.of(data.audit.reversed);
    return list;
  }

  static String _fmtDate(DateTime d) =>
      '${d.day}/${d.month}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static String _fmtScore(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

  String fmtDate(DateTime d) => _fmtDate(d);
  String fmtScore(double v) => _fmtScore(v);
}
