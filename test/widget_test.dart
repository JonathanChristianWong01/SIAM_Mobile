
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:siam_mobile/data/models.dart';
import 'package:siam_mobile/data/store.dart';
import 'package:siam_mobile/main.dart';

/// Cari tugas yang belum ada pengajuan aktif untuk mahasiswa.
void main() {
  testWidgets('Layar login tampil dan login mahasiswa berhasil',
          (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final store = SiamStore();
        await store.init();
        await tester.pumpWidget(SiamApp(store: store));
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Sistem Informasi Akademik Mahasiswa'), findsOneWidget);
        expect(find.text('AKUN DEMO'), findsOneWidget);
        expect(find.text('Masuk'), findsWidgets);

        final fields = find.byType(TextField);
        await tester.enterText(fields.first, '2410511001');
        await tester.enterText(fields.last, 'mhs123');
        await tester.tap(find.text('Masuk').last);
        await tester.pump(const Duration(milliseconds: 600));

        expect(store.currentUser, isNotNull);
        expect(store.currentUser!.username, '2410511001');
      });

  test('Transaksi presensi dosen langsung terlihat di mahasiswa (slide 17)',
          () async {
        SharedPreferences.setMockInitialValues({});
        final store = SiamStore();
        await store.init();
        store.login('2410511001', 'mhs123');
        final mhsId = store.currentUser!.id;

        // Cari sesi yang belum punya catatan kehadiran untuk mahasiswa ini.
        String sesiId = '';
        String kelasId = '';
        for (final k in store.classesForStudent(mhsId)) {
          for (final s in store.sessionsOf(k.id)) {
            if (store.attendanceFor(s.id, mhsId) == null) {
              sesiId = s.id;
              kelasId = k.id;
              break;
            }
          }
          if (sesiId.isNotEmpty) break;
        }
        expect(sesiId, isNotEmpty, reason: 'seed harus punya sesi tanpa presensi');

        // Dosen membuka sesi presensi
        final dosenId = store.classroomById(kelasId)!.dosenId;
        store.setSessionOpen(sesiId, true, dosenId);

        // Mahasiswa check-in memakai kode dinamis sesi
        final kode = store.sessionCode(sesiId);
        final err = store.checkIn(sesiId, kode, mhsId);
        expect(err, isNull);

        // Absensi tercatat H (satu catatan per mahasiswa per sesi)
        final absen = store.attendanceFor(sesiId, mhsId);
        expect(absen, isNotNull);
        expect(absen!.status, AttendanceStatus.hadir);

        // Check-in kedua ditolak (unik)
        expect(store.checkIn(sesiId, kode, mhsId), isNotNull);

        // Data yang sama terbaca di sisi mahasiswa tanpa input ulang
        store.login('2410511001', 'mhs123');
        expect(store.attendanceFor(sesiId, mhsId)?.status, AttendanceStatus.hadir);
      });

  test('Grading dosen meng-update nilai & notifikasi mahasiswa', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SiamStore();
    await store.init();
    store.login('2410511001', 'mhs123');
    final mhsId = store.currentUser!.id;

    // Cari tugas yang belum punya pengajuan aktif untuk mahasiswa ini.
    String tugasId = '';
    for (final k in store.classesForStudent(mhsId)) {
      for (final t in store.assignmentsOf(k.id)) {
        if (store.mySubmission(t.id, mhsId) == null) {
          tugasId = t.id;
          break;
        }
      }
      if (tugasId.isNotEmpty) break;
    }
    expect(tugasId, isNotEmpty, reason: 'seed harus punya tugas tanpa pengajuan');

    // Mahasiswa serahkan berkas
    final err = store.submitIndividu(
      assignmentId: tugasId,
      studentId: mhsId,
      berkas: ['bukti.zip'],
      keterangan: 'Selesai',
    );
    expect(err, isNull);

    // Dosen menilai
    final sub = store.mySubmission(tugasId, mhsId);
    expect(sub, isNotNull);
    store.gradeSubmission(sub!.id, 88, mhsId);

    final dinilai = store.mySubmission(tugasId, mhsId);
    expect(dinilai!.nilai, 88);
    expect(
      store
          .notificationsOf(mhsId)
          .any((n) => n.judul == 'Nilai masuk' && !n.isRead),
      isTrue,
    );
  });

  testWidgets('Sesi tersimpan dipulihkan setelah cold start',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final store = SiamStore();
        await store.init();
        store.login('2410511001', 'mhs123');
        expect(store.currentUser, isNotNull);

        final store2 = SiamStore();
        await store2.init();
        expect(store2.currentUser?.username, '2410511001');
        expect(store2.activeRole, Role.mahasiswa);

        await tester.pumpWidget(SiamApp(store: store2));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Jadwal real-time'), findsOneWidget);
        expect(find.text('AKUN DEMO'), findsNothing);

        store2.logout();
        await tester.pump();
        expect(store2.currentUser, isNull);
        expect(find.text('AKUN DEMO'), findsOneWidget);
        expect(
          (await SharedPreferences.getInstance()).getString('siam_session_v1'),
          isNull,
        );
      });

  testWidgets('Kartu jadwal real-time tidak overflow di layar sempit 320px',
          (WidgetTester tester) async {
        // Layar sempit (seperti perangkat kecil): kartu jadwal harus tetap
        // muat tanpa RenderFlex overflow - regresi dari bug "RIGHT OVERFLOWED".
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(640, 1600);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final store = SiamStore();
        await store.init();
        await tester.pumpWidget(SiamApp(store: store));
        await tester.pump(const Duration(milliseconds: 300));

        final fields = find.byType(TextField);
        await tester.enterText(fields.first, '2410511001');
        await tester.enterText(fields.last, 'mhs123');
        await tester.tap(find.text('Masuk').last);
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.text('Jadwal real-time'), findsOneWidget);
        // RenderFlex overflow dilaporkan sebagai exception ke framework;
        // bila ada, expect di bawah yang menggagalkan tes.
        expect(tester.takeException(), isNull);
      });
}
