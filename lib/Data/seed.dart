// ============================================================================
// SIAM Mobile - Data contoh (seed)
//
// Menghasilkan data demo yangRelativeTo hari ini: sebagian sesi sudah lewat
// (dengan riwayat presensi), sebagian hari ini / akan datang, sehingga kartu
// real-time beranda, status chip, dan alur dosen-mahasiswa selalu bisa dicoba.
//
// Pada produksi, data ini datang dari SIAKAD/LMS (WP10) - bukan dibuat ulang.
// ============================================================================

import 'dart:math';

import 'models.dart';

const String semesterAktif = 'Ganjil 2025/2026';

SiamData buildSeedData() {
  final rnd = Random(42);
  final d = SiamData();
  final now = DateTime.now();

  // ------------------------------------------------------------------ users
  const mhs1 = AppUser(
      id: 'mhs1', nama: 'Aditya Saputra', username: '2410511001', password: 'mhs123',
      role: Role.mahasiswa, prodi: 'Informatika', semester: '5', kelas: 'A', avatarHue: 210);
  const mhs2 = AppUser(
      id: 'mhs2', nama: 'Bobby Angkasa', username: '2410511002', password: 'mhs123',
      role: Role.mahasiswa, avatarHue: 150);
  const mhs3 = AppUser(
      id: 'mhs3', nama: 'Yazid Fadilla', username: '2410511003', password: 'mhs123',
      role: Role.mahasiswa, avatarHue: 30);
  const mhs4 = AppUser(
      id: 'mhs4', nama: 'Raihan Jeje', username: '2410511004', password: 'mhs123',
      role: Role.mahasiswa, avatarHue: 280);
  const mhs5 = AppUser(
      id: 'mhs5', nama: 'Abdifa Rahman', username: '2410511005', password: 'mhs123',
      role: Role.mahasiswa, avatarHue: 340);
  const mhs6 = AppUser(
      id: 'mhs6', nama: 'Nadia Pertiwi', username: '2410511006', password: 'mhs123',
      role: Role.mahasiswa, avatarHue: 190);

  const dos1 = AppUser(
      id: 'dos1', nama: 'Dr. Budi Santoso', gelar: 'M.Kom', username: '0001017101',
      password: 'dosen123', role: Role.dosen, nidn: '0001017101', avatarHue: 25);
  const dos2 = AppUser(
      id: 'dos2', nama: 'Siti Aminah', gelar: 'M.T', username: '0002048902',
      password: 'dosen123', role: Role.dosen, nidn: '0002048902', avatarHue: 320);
  const dos3 = AppUser(
      id: 'dos3', nama: 'Andi Wijaya', gelar: 'M.Kom', username: '0003129003',
      password: 'dosen123', role: Role.dosen, nidn: '0003129003', avatarHue: 100);

  d.users.addAll([mhs1, mhs2, mhs3, mhs4, mhs5, mhs6, dos1, dos2, dos3]);
  final semuaMhs = [mhs1, mhs2, mhs3, mhs4, mhs5, mhs6];

  // ---------------------------------------------------------------- courses
  const c1 = Course(id: 'c1', kode: 'IF3101', nama: 'Pemrograman Mobile', sks: 3);
  const c2 = Course(id: 'c2', kode: 'IF3202', nama: 'Basis Data', sks: 3);
  const c3 = Course(id: 'c3', kode: 'IF3103', nama: 'Pemrograman Web', sks: 3);
  const c4 = Course(id: 'c4', kode: 'IF3204', nama: 'Kecerdasan Artifisial', sks: 2);
  const c5 = Course(id: 'c5', kode: 'IF3305', nama: 'Metodologi Penelitian', sks: 2);
  const c6 = Course(id: 'c6', kode: 'IF3106', nama: 'Kewirausahaan Digital', sks: 2);
  d.courses.addAll([c1, c2, c3, c4, c5, c6]);

  // ------------------------------------------------------------- classrooms
  // Dua kelas "hari ini" agar kartu real-time punya titik geser (slide 3).
  final hariIni = now.weekday == 7 ? 1 : now.weekday; // jika Minggu, pakai Senin
  int nextDay(int w) => w >= 5 ? 1 : w + 1; // hindari Sabtu/Minggu
  final hariLain1 = nextDay(hariIni);
  final hariLain2 = nextDay(hariLain1);
  final hariLain3 = nextDay(hariLain2);

  Classroom mk(String id, String courseId, String dosenId, String kodeKelas,
      String ruangan, int weekday, int jam, int menit) {
    final course = [c1, c2, c3, c4, c5, c6].firstWhere((c) => c.id == courseId);
    return Classroom(
      id: id,
      courseId: courseId,
      dosenId: dosenId,
      kodeKelas: kodeKelas,
      ruangan: ruangan,
      weekday: weekday,
      startMinute: jam * 60 + menit,
      durasiMenit: course.sks * 50, // 50 menit per SKS (Business Rules)
      semester: semesterAktif,
    );
  }

  final k1 = mk('k1', 'c1', 'dos1', 'A', 'Lab. Multimedia 302', hariIni, 8, 0);
  final k2 = mk('k2', 'c2', 'dos1', 'B', 'Ruang 201', hariIni, 13, 0);
  final k3 = mk('k3', 'c3', 'dos2', 'A', 'Lab. Jaringan 105', hariLain1, 10, 0);
  final k4 = mk('k4', 'c4', 'dos3', 'A', 'Ruang 204', hariLain2, 8, 0);
  final k5 = mk('k5', 'c5', 'dos2', 'B', 'Ruang 210', hariLain3, 13, 0);
  final k6 = mk('k6', 'c6', 'dos3', 'C', 'Ruang 108', hariLain1, 15, 0);
  d.classrooms.addAll([k1, k2, k3, k4, k5, k6]);

  // Enrollment: semua mahasiswa ikut semua kelas (demo)
  for (final k in d.classrooms) {
    for (final m in semuaMhs) {
      d.enrollments.add(Enrollment(classroomId: k.id, studentId: m.id));
    }
  }

  // ---------------------------------------------------------------- sessions
  // Semester dimulai 5 minggu lalu (hari Senin), 16 pertemuan mingguan.
  final mondayOfThisWeek =
  now.subtract(Duration(days: now.weekday - 1)); // Senin minggu ini
  final semesterStart = mondayOfThisWeek.subtract(const Duration(days: 35));

  DateTime firstOccurrence(int weekday) {
    var t = semesterStart;
    while (t.weekday != weekday) {
      t = t.add(const Duration(days: 1));
    }
    return t;
  }

  final pokokBahasan = <String, List<String>>{
    'k1': ['StatefulWidget & State', 'Widget & Layout', 'Navigasi & Route',
      'State Management Provider', 'Arsitektur Clean', 'List & Grid',
      'Form & Validasi', 'UTS', 'Arsitektur MVVM', 'Isolate & Async',
      'Storage Lokal', 'Notifikasi Push', 'Integrasi REST API',
      'Testing Flutter', 'Animasi', 'UAS'],
    'k2': ['Pengantar Basis Data', 'Model ERD', 'Relasi & Integritas',
      'SQL DDL', 'SQL DML', 'Normalisasi 1NF-3NF', 'BCNF', 'UTS',
      'Index & Query Plan', 'Transaksi & ACID', 'Stored Procedure', 'Trigger',
      'Join Lanjut', 'Repikasi', 'Backup & Recovery', 'UAS'],
    'k3': ['HTML & CSS Dasar', 'Layout Flexbox/Grid', 'JavaScript DOM',
      'Event & Form', 'Fetch API', 'State Sisi Klien', 'REST & JSON',
      'UTS', 'Framework CSS', 'Modul & Build Tool', 'State Management',
      'Routing', 'Autentikasi', 'Penyimpanan Browser', 'Deployment', 'UAS'],
    'k4': ['Pengantar AI', 'Pencarian Stateless', 'Pencarian Informed',
      'CSP & Logika', 'Machine Learning Dasar', 'Jaringan Saraf',
      'Training & Evaluasi', 'UTS', 'NLP Pengantar', 'Computer Vision',
      'Reinforcement Learning', 'Generative AI', 'Etika AI', 'Proyek AI 1',
      'Proyek AI 2', 'UAS'],
    'k5': ['Menemukan Topik', 'Kajian Pustaka', 'Rumusan Masalah',
      'Metode Penelitian', 'Desain Sampling', 'Instrumentasi', 'Proposal 1',
      'UTS', 'Proposal 2', 'Pengumpulan Data', 'Analisis Data',
      'Penulisan Ilmiah', 'Hasil & Pembahasan', 'Kesimpulan', 'Seminar Hasil', 'UAS'],
    'k6': ['Peluang Digital', 'Model Bisnis Canvas', 'Riset Pasar',
      'Branding Digital', 'Marketplace', 'Pemasaran Konten', 'Analitik Penjualan',
      'UTS', 'Pendanaan Usaha', 'Legalitas Usaha', 'Operasional',
      'Customer Service', 'Evaluasi Usaha', 'Pitching 1', 'Pitching 2', 'UAS'],
  };

  for (final k in d.classrooms) {
    final base = firstOccurrence(k.weekday);
    for (int i = 0; i < k.jumlahPertemuan; i++) {
      final t = base.add(Duration(days: 7 * i));
      final mulai = DateTime(t.year, t.month, t.day, k.startMinute ~/ 60, k.startMinute % 60);
      d.sessions.add(ClassSession(
        id: '${k.id}_s${i + 1}',
        classroomId: k.id,
        ke: i + 1,
        mulai: mulai,
        pokokBahasan: pokokBahasan[k.id]?[i] ?? 'Pertemuan ${i + 1}',
      ));
    }
  }

  // -------------------------------------------------------------- presensi
  // Riwayat untuk semua sesi yang sudah lewat.
  for (final s in d.sessions) {
    if (s.mulai.isAfter(now)) continue;
    final k = d.classrooms.firstWhere((x) => x.id == s.classroomId);
    for (final m in semuaMhs) {
      AttendanceStatus st;
      if (m.id == 'mhs1') {
        // pola mahasiswa demo: alpa di pertemuan 3 & 5, izin di 2
        st = switch (s.ke) {
          3 => AttendanceStatus.alpa,
          5 => AttendanceStatus.alpa,
          2 => AttendanceStatus.izin,
          _ => AttendanceStatus.hadir,
        };
      } else if (m.id == 'mhs4' && s.ke == 2 && k.id == 'k1') {
        st = AttendanceStatus.alpa; // punya banding menunggu
      } else {
        final r = rnd.nextDouble();
        st = r < 0.85
            ? AttendanceStatus.hadir
            : r < 0.92
            ? AttendanceStatus.izin
            : r < 0.97
            ? AttendanceStatus.sakit
            : AttendanceStatus.alpa;
      }
      d.attendance.add(Attendance(
        id: 'att_${s.id}_${m.id}',
        sessionId: s.id,
        studentId: m.id,
        status: st,
        metode: st == AttendanceStatus.hadir ? 'qr' : 'manual',
        waktu: s.mulai.add(Duration(minutes: 5 + rnd.nextInt(20))),
      ));
    }
  }

  // ------------------------------------------------------------------ materi
  int matNo = 0;
  for (final k in d.classrooms) {
    final course = d.courses.firstWhere((c) => c.id == k.courseId);
    final sesiLewat = d.sessions
        .where((s) => s.classroomId == k.id && s.mulai.isBefore(now))
        .toList();
    final ambil = sesiLewat.length >= 2
        ? sesiLewat.sublist(sesiLewat.length - 2)
        : sesiLewat;
    for (final s in ambil) {
      matNo++;
      d.materials.add(CourseMaterial(
        id: 'mat$matNo',
        classroomId: k.id,
        sessionId: s.id,
        judul: 'P-${s.ke}: ${s.pokokBahasan}',
        tipe: matNo.isEven ? 'pdf' : 'teks',
        isi: matNo.isEven
            ? 'Materi Pertemuan ${s.ke} - ${s.pokokBahasan}. Berkas: P${s.ke}_${course.kode}.pdf'
            : 'Ringkasan materi ${course.nama} pertemuan ${s.ke}: ${s.pokokBahasan}. '
            'Pelajari contoh kode pada repository kelas dan siapkan pertanyaan untuk diskusi.',
        tanggal: s.mulai.subtract(const Duration(days: 1)),
      ));
    }
  }

  // ------------------------------------------------------------------ tugas
  DateTime at(int dayOffset, int hour, [int minute = 0]) =>
      DateTime(now.year, now.month, now.day + dayOffset, hour, minute, 0);

  final t1 = Assignment(
    id: 'asg1', classroomId: 'k1', judul: 'Tugas 1 - State Management',
    jenis: AssignmentType.tugas, tenggat: at(-2, 23, 59),
    deskripsi: 'Buat aplikasi catatan sederhana dengan Provider. Kirim laporan singkat + tangkapan layar arsitektur.',
  );
  final t2 = Assignment(
    id: 'asg2', classroomId: 'k1', judul: 'Tugas 2 - UI List & Grid',
    jenis: AssignmentType.tugas, tenggat: at(2, 23, 59),
    deskripsi: 'Rancang UI daftar kontak dengan ListView.builder + Grid. Sertakan screenshot dan source code.',
    lampiranDosen: ['contoh-layout-UI.png'],
  );
  final t3 = Assignment(
    id: 'asg3', classroomId: 'k1', judul: 'Praktikum 1 - Clean Architecture',
    jenis: AssignmentType.praktikum, tenggat: at(5, 23, 59), isGroup: true,
    deskripsi: 'Kelompok 3-4 orang. Terapkan layer data/domain/presentation pada proyek tugas 2.',
  );
  final t4 = Assignment(
    id: 'asg4', classroomId: 'k1', judul: 'Kuis 1 - Widget Dasar',
    jenis: AssignmentType.kuis, tenggat: at(-1, 8, 0), isGroup: true,
    deskripsi: 'Kuis berkelompok: 10 soal pilihan ganda widget & state.',
  );
  final t5 = Assignment(
    id: 'asg5', classroomId: 'k2', judul: 'Tugas ERD - Sistem Perpustakaan',
    jenis: AssignmentType.tugas, tenggat: at(3, 23, 59),
    deskripsi: 'Gambarkan ERD minimal 8 entitas lengkap dengan relasi dan kardinalitas.',
  );
  final t6 = Assignment(
    id: 'asg6', classroomId: 'k2', judul: 'UTS - Normalisasi',
    jenis: AssignmentType.uts, tenggat: at(10, 8, 0),
    deskripsi: 'Ujian tengah semester: studi kasus normalisasi 1NF sampai BCNF.',
  );
  final t7 = Assignment(
    id: 'asg7', classroomId: 'k3', judul: 'Laporan Normalisasi Web',
    jenis: AssignmentType.laporan, tenggat: at(4, 23, 59), isGroup: true,
    deskripsi: 'Laporan kelompok 3 orang: audit struktur frontend aplikasi kampus.',
  );
  final t8 = Assignment(
    id: 'asg8', classroomId: 'k5', judul: 'Makalah Proposal Penelitian',
    jenis: AssignmentType.laporan, tenggat: at(7, 23, 59),
    deskripsi: 'Proposal awal 5-7 halaman sesuai template prodi.',
  );
  final t9 = Assignment(
    id: 'asg9', classroomId: 'k4', judul: 'Kuis 1 - Pencarian Stateless',
    jenis: AssignmentType.kuis, tenggat: at(1, 23, 59),
    deskripsi: 'Kuis individual BFS/DFS dan biaya pencarian.',
  );
  final t10 = Assignment(
    id: 'asg10', classroomId: 'k6', judul: 'Tugas Business Model Canvas',
    jenis: AssignmentType.tugas, tenggat: at(6, 23, 59),
    deskripsi: 'Susun BMC untuk ide usaha digital pilihan kelompok.',
  );
  d.assignments.addAll([t1, t2, t3, t4, t5, t6, t7, t8, t9, t10]);

  // ------------------------------------------------------------ pengumpulan
  // mhs1: T1 sudah dinilai (88), Kuis1 kelompok sudah dinilai (kontribusi).
  final sub1 = Submission(
    id: 'sub1', assignmentId: 'asg1', classroomId: 'k1',
    kind: GroupSubmitKind.individu, studentId: 'mhs1',
    berkas: ['Laporan_T1_Aditya.pdf', 'arsitektur.png'],
    keterangan: 'Provider + repo pattern, screenshot termasuk.',
    waktuSubmit: at(-3, 20),
    status: SubmissionStatus.dinilai, nilai: 88, waktuNilai: at(-1, 10),
  );
  d.submissions.add(sub1);
  d.grades.add(GradeItem(
      id: 'gr1', classroomId: 'k1', studentId: 'mhs1', komponen: GradeComponent.tugas,
      refId: 'asg1', label: 'Tugas 1', skor: 88));
  d.notifications.add(AppNotification(
      id: 'ntf1', userId: 'mhs1', kind: NotifKind.nilaiMasuk, judul: 'Nilai masuk',
      pesan: '"Tugas 1 - State Management" dinilai: 88.', waktu: at(-1, 10), isRead: true,
      classroomId: 'k1', refId: 'asg1'));

  // Kuis 1 (kelompok): mhs1 40%, mhs2 35%, mhs3 25% -> dasar 90
  const grp1 = Group(
      id: 'grp1', assignmentId: 'asg4', classroomId: 'k1', nama: 'Kelompok 2',
      leaderId: 'mhs1', memberIds: ['mhs1', 'mhs2', 'mhs3']);
  d.groups.add(grp1);
  final sub2 = Submission(
      id: 'sub2', assignmentId: 'asg4', classroomId: 'k1',
      kind: GroupSubmitKind.kelompok, groupId: 'grp1', groupLeaderId: 'mhs1',
      berkas: ['Jawaban_Kuis1.pdf'], keterangan: 'Jawaban kuis kelompok 2.',
      waktuSubmit: at(-2, 7, 30), status: SubmissionStatus.dinilai, nilai: 90,
      waktuNilai: at(-1, 11),
      kontribusi: [
        Contribution(studentId: 'mhs1', persen: 40, keterangan: 'Soal 1-4 + proofread'),
        Contribution(studentId: 'mhs2', persen: 35, keterangan: 'Soal 5-8'),
        Contribution(studentId: 'mhs3', persen: 25, keterangan: 'Soal 9-10 + layout'),
      ]);
  d.submissions.add(sub2);
  // mhs1: 40 >= 33.33 -> 90 ; mhs2: 35 >= 33.33 -> 90 ; mhs3: 25 -> 90-(33.33-25)=81.67
  d.grades.add(GradeItem(
      id: 'gr2', classroomId: 'k1', studentId: 'mhs1', komponen: GradeComponent.tugas,
      refId: 'asg4', label: 'Kuis 1', skor: 90));
  d.grades.add(GradeItem(
      id: 'gr3', classroomId: 'k1', studentId: 'mhs2', komponen: GradeComponent.tugas,
      refId: 'asg4', label: 'Kuis 1', skor: 90));
  d.grades.add(GradeItem(
      id: 'gr4', classroomId: 'k1', studentId: 'mhs3', komponen: GradeComponent.tugas,
      refId: 'asg4', label: 'Kuis 1', skor: 81.67));
  d.notifications.add(AppNotification(
      id: 'ntf2', userId: 'mhs1', kind: NotifKind.nilaiMasuk, judul: 'Nilai kelompok masuk',
      pesan: '"Kuis 1 - Widget Dasar" dinilai: 90 (kontribusi 40%).',
      waktu: at(-1, 11), classroomId: 'k1', refId: 'asg4'));

  // mhs2 & mhs5 mengumpulkan T2 (untuk demo monitoring dosen)
  d.submissions.add(Submission(
      id: 'sub3', assignmentId: 'asg2', classroomId: 'k1',
      kind: GroupSubmitKind.individu, studentId: 'mhs2',
      berkas: ['Tugas2_Bobby.zip'], keterangan: 'Selesai.', waktuSubmit: at(-1, 19)));
  d.submissions.add(Submission(
      id: 'sub4', assignmentId: 'asg2', classroomId: 'k1',
      kind: GroupSubmitKind.individu, studentId: 'mhs5',
      berkas: ['Tugas2_Abdifa.pdf'], keterangan: 'Layout grid + list.', waktuSubmit: at(0, 7, 15)));
  d.notifications.add(AppNotification(
      id: 'ntf3', userId: 'dos1', kind: NotifKind.sistem, judul: 'Pengumpulan masuk',
      pesan: 'Abdifa Rahman mengumpulkan "Tugas 2 - UI List & Grid".',
      waktu: at(0, 7, 15), classroomId: 'k1', refId: 'asg2'));
  d.notifications.add(AppNotification(
      id: 'ntf4', userId: 'mhs1', kind: NotifKind.tugasBaru, judul: 'Tugas baru',
      pesan: '"Tugas 2 - UI List & Grid" (Tugas) tenggat ${at(2, 23, 59).day}/${at(2, 23, 59).month}.',
      waktu: at(-4, 9), classroomId: 'k1', refId: 'asg2'));
  d.notifications.add(AppNotification(
      id: 'ntf5', userId: 'mhs1', kind: NotifKind.pengumuman, judul: 'Ruang pindah',
      pesan: 'Pertemuan Praktikum 1 pindah ke Lab. Multimedia 302.',
      waktu: at(0, 6, 30), classroomId: 'k1'));

  // Komentar pribadi pada T2 (UC11)
  d.comments.addAll([
    AssignmentComment(
        id: 'ktr1', assignmentId: 'asg2', fromUserId: 'mhs1',
        pesan: 'Pak, untuk bagian grid apakah memakai SliverGrid juga boleh?',
        waktu: at(-1, 16)),
    AssignmentComment(
        id: 'ktr2', assignmentId: 'asg2', fromUserId: 'dos1',
        pesan: 'Boleh, malah nilai tambah. Yang penting responsive.',
        waktu: at(-1, 17)),
  ]);

  // Gradebook demo: kuis-1 kelas k1 (manual, belum semua)
  d.grades.add(GradeItem(
      id: 'gr5', classroomId: 'k1', studentId: 'mhs1', komponen: GradeComponent.kuis,
      refId: 'kuis-1', label: 'Kuis 1 (Soal)', skor: 82));
  d.grades.add(GradeItem(
      id: 'gr6', classroomId: 'k1', studentId: 'mhs2', komponen: GradeComponent.kuis,
      refId: 'kuis-1', label: 'Kuis 1 (Soal)', skor: 90));

  // -------------------------------------------------------------------- izin
  d.permissions.add(PermissionRequest(
      id: 'izin1', classroomId: 'k2', sessionId: 'k2_s1', studentId: 'mhs2',
      tipe: PermissionType.sakit, alasan: 'Demam sejak semalam, lampiran surat dokter dari klinik.',
      lampiran: ['surat-dokter.jpg'], status: RequestStatus.diterima,
      balasanDosen: 'Semoga cepat sembuh. Catatan akan diberikan.',
      waktuAjukan: DateTime(now.year, now.month, now.day - 2, 7, 30),
      waktuPutus: DateTime(now.year, now.month, now.day - 2, 9, 10)));
  // samakan presensi mhs2 pada sesi izin1 dengan keputusan (konsisten)
  final attIzin1 = d.attendance.where((a) =>
  a.sessionId == 'k2_s1' && a.studentId == 'mhs2').toList();
  if (attIzin1.isNotEmpty) {
    attIzin1.first
      ..status = AttendanceStatus.sakit
      ..metode = 'izin'
      ..catatan = 'Dari izin1 (sakit)';
  }
  // izin menunggu dari mhs4 pada sesi mendatang k1
  final sesiMendatang = d.sessions
      .where((s) => s.classroomId == 'k1' && s.mulai.isAfter(now))
      .toList();
  if (sesiMendatang.isNotEmpty) {
    d.permissions.add(PermissionRequest(
        id: 'izin2', classroomId: 'k1', sessionId: sesiMendatang.first.id, studentId: 'mhs4',
        tipe: PermissionType.izin,
        alasan: 'Ada acara keluarga di luar kota, akan menyusul materi dan catatan.',
        status: RequestStatus.menunggu,
        waktuAjukan: now.subtract(const Duration(hours: 3))));
    d.notifications.add(AppNotification(
        id: 'ntf6', userId: 'dos1', kind: NotifKind.izin, judul: 'Izin masuk',
        pesan: 'Raihan Jeje mengajukan izin untuk pertemuan ke-${sesiMendatang.first.ke}.',
        waktu: now.subtract(const Duration(hours: 3)), classroomId: 'k1'));
  }

  // ----------------------------------------------------------------- banding
  // mhs1 punya banding menunggu pada alpa pertemuan 7 k1
  final alpaMhs1 = d.attendance.firstWhere((a) =>
  a.studentId == 'mhs1' && a.status == AttendanceStatus.alpa);
  d.appeals.add(Appeal(
      id: 'bnd1', sessionId: alpaMhs1.sessionId, studentId: 'mhs1',
      alasan: 'Sudah check-in namun sinyal hilang, bukti screenshot chat kelas terlampir.',
      waktuAjukan: now.subtract(const Duration(days: 1, hours: 2))));
  // banding mhs4 menunggu (alpa pertemuan 2 k1)
  final alpaMhs4 = d.attendance.where((a) =>
  a.studentId == 'mhs4' && a.status == AttendanceStatus.alpa).toList();
  if (alpaMhs4.isNotEmpty) {
    d.appeals.add(Appeal(
        id: 'bnd2', sessionId: alpaMhs4.first.sessionId, studentId: 'mhs4',
        alasan: 'Lupa melakukan presensi karena sedang menjelaskan di depan kelas.',
        waktuAjukan: now.subtract(const Duration(hours: 5))));
    d.notifications.add(AppNotification(
        id: 'ntf7', userId: 'dos1', kind: NotifKind.banding, judul: 'Banding absen masuk',
        pesan: 'Raihan Jeje mengajukan banding presensi.',
        waktu: now.subtract(const Duration(hours: 5)), classroomId: 'k1'));
  }

  // ------------------------------------------------------------------- note
  d.notes.add(Note(
      id: 'note1', studentId: 'mhs1', classroomId: 'k1', materiId: 'mat2',
      judul: 'P-2: Widget & Layout',
      teks: 'Row/Column = flex. Expanded untuk mengisi sisa ruang.\n'
          'Padding vs Margin: padding ada di dalam border.\n'
          'Selalu cek layout inspector saat overflow.',
      updatedAt: now.subtract(const Duration(days: 2))));
  d.notes.add(Note(
      id: 'note2', studentId: 'mhs1', classroomId: 'k2',
      judul: 'P-1: Pengantar Basis Data',
      teks: 'DB = kumpulan data terorganisir. Keys: PK, FK, kandidat.\n'
          'CRUD -> DDL/DML. Normalisasi mengurangi redundansi.',
      updatedAt: now.subtract(const Duration(days: 3))));

  // --------------------------------------------------------------- keuangan
  final b1 = Bill(id: 'bill1', studentId: 'mhs1', periode: 'Ganjil 2024/2025',
      jenis: 'UKT', tagihan: 12000000, semesterKe: 1,
      jatuhTempo: DateTime(now.year - 1, 8, 31));
  final b2 = Bill(id: 'bill2', studentId: 'mhs1', periode: 'Genap 2024/2025',
      jenis: 'UKT', tagihan: 12000000, semesterKe: 2,
      jatuhTempo: DateTime(now.year, 2, 28));
  final b3 = Bill(id: 'bill3', studentId: 'mhs1', periode: 'Ganjil 2025/2026',
      jenis: 'UKT', tagihan: 12500000, semesterKe: 3,
      jatuhTempo: now.add(const Duration(days: 20)));
  d.bills.addAll([b1, b2, b3]);
  d.payments.addAll([
    Payment(id: 'pay1', billId: 'bill1', studentId: 'mhs1', nominal: 12000000,
        metode: PaymentMethod.vaBca, kodeBayar: '880012345678',
        waktu: DateTime(now.year - 1, 8, 20), noNota: 'NT-20240820-001'),
    Payment(id: 'pay2', billId: 'bill2', studentId: 'mhs1', nominal: 12000000,
        metode: PaymentMethod.qris, kodeBayar: 'QRIS-778812',
        waktu: DateTime(now.year, 2, 15), noNota: 'NT-20250215-014'),
    Payment(id: 'pay3', billId: 'bill3', studentId: 'mhs1', nominal: 5000000,
        metode: PaymentMethod.vaBri, kodeBayar: '880955512345',
        waktu: now.subtract(const Duration(days: 6)), noNota: 'NT-0001-331'),
  ]);

  // ------------------------------------------------------------- pengumuman
  d.announcements.addAll([
    Announcement(id: 'pgm1', classroomId: 'k1', dosenId: 'dos1',
        judul: 'Ruang pindah', isi: 'Pertemuan Praktikum 1 pindah ke Lab. Multimedia 302.',
        waktu: now.subtract(const Duration(days: 1))),
    Announcement(id: 'pgm2', classroomId: 'k2', dosenId: 'dos1',
        judul: 'Tugas ERD diperpanjang', isi: 'Tenggat tugas ERD dimundurkan menjadi Jumat 23.59.',
        waktu: now.subtract(const Duration(hours: 5))),
  ]);

  // sebahian notifikasi ditandai sudah dibaca
  for (final n in d.notifications) {
    n.isRead = n.id == 'ntf1';
  }
  d.notifications.add(AppNotification(
      id: 'ntf8', userId: 'mhs1', kind: NotifKind.izin, judul: 'Izin diterima',
      pesan: 'Izin pertemuan ke-5 disetujui. Balasan dosen: Catatan akan diberikan.',
      waktu: now.subtract(const Duration(days: 2)), isRead: true, classroomId: 'k2'));

  return d;
}
