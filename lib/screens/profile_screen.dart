import 'package:flutter/material.dart';

import '../core/store_scope.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../widgets/common.dart';
import 'login_screen.dart';

/// Profil pengguna: identitas, peran, masuk siam dosen (slide 12),
/// reset data demo, dan keluar.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final u = store.currentUser;
      if (u == null) return const SizedBox.shrink();
      final scheme = Theme.of(ctx).colorScheme;
      final mahasiswa = u.role == Role.mahasiswa;
      final dosenMode = store.activeRole == Role.dosen;

      return Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          const SizedBox(height: 8),
          Center(
            child: Column(children: [
              CircleAvatar(
                radius: 44,
                backgroundColor: avatarBg(u.avatarHue),
                child: Text(u.inisial,
                    style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: avatarColor(u.avatarHue))),
              ),
              const SizedBox(height: 10),
              Text(u.nama,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              Text(
                  mahasiswa
                      ? 'NIM ${u.username} • ${u.prodi}'
                      : 'NIDN ${u.nidn ?? u.username}${u.gelar != null ? ' • ${u.gelar}' : ''}',
                  style: TextStyle(color: scheme.outline, fontSize: 13)),
              if (mahasiswa && u.semester != null)
                Text('Semester ${u.semester} • Kelas ${u.kelas ?? '-'}',
                    style: TextStyle(color: scheme.outline, fontSize: 13)),
            ]),
          ),
          const SizedBox(height: 10),
          const RoleBanner(),
          const SizedBox(height: 8),

          // Ringkasan akademik (mahasiswa)
          if (mahasiswa) ...[
            _StatsRow(userId: u.id),
            const SizedBox(height: 8),
          ],

          Card(
            child: Column(children: [
              if (mahasiswa && !dosenMode)
                ListTile(
                  leading: const Icon(Icons.co_present, color: Color(0xFF6D4FC2)),
                  title: const Text('Masuk siam dosen',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text(
                      'Mode demo slide 12 - pilih dosen, hanya kelasnya yang tampil'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showEnterDosenSheet(ctx),
                ),
              if (mahasiswa && !dosenMode) const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.restart_alt),
                title: const Text('Reset data demo'),
                subtitle: const Text(
                    'Kembalikan seluruh data contoh ke kondisi awal'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final ok = await showConfirm(ctx,
                      title: 'Reset data demo?',
                      message:
                      'Semua perubahan (presensi, tugas, nilai, catatan) akan '
                          'kembali ke data contoh awal.',
                      confirmLabel: 'Reset',
                      danger: true);
                  if (!ok) return;
                  await store.resetDemo();
                  if (ctx.mounted) toast(ctx, 'Data demo di-reset.');
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout, color: Color(0xFFBC3B2E)),
                title:
                const Text('Keluar', style: TextStyle(color: Color(0xFFBC3B2E))),
                onTap: () async {
                  final ok = await showConfirm(ctx,
                      title: 'Keluar akun?',
                      message: 'Sesi diakhiri. Data tetap tersimpan di perangkat.',
                      confirmLabel: 'Keluar',
                      danger: true);
                  if (ok) store.logout();
                },
              ),
            ]),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'SIAM Mobile v0.1.0 (demo blueprint)\n'
                  'Data disimpan lokal di perangkat (shared_preferences). '
                  'Integrasi SIAKAD/LMS menunggu keputusan DEC01/DEC02.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: scheme.outline, height: 1.5),
            ),
          ),
        ]),
      );
    });
  }
}


class _StatsRow extends StatelessWidget {
  final String userId;
  const _StatsRow({required this.userId});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final alpa = store.alpaCount(userId);
    final kelas = store.classesForStudent(userId);
    int tugasSelesai = 0;
    int totalTugas = 0;
    for (final k in kelas) {
      for (final a in store.assignmentsOf(k.id)) {
        totalTugas++;
        if (store.mySubmission(a.id, userId) != null) tugasSelesai++;
      }
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(children: [
        Expanded(child: _miniStat(context, Icons.school_outlined, '${kelas.length}', 'Kelas')),
        Expanded(
            child: _miniStat(
                context, Icons.assignment_turned_in_outlined, '$tugasSelesai/$totalTugas', 'Tugas masuk')),
        Expanded(
            child: _miniStat(
                context, Icons.warning_amber_rounded, '$alpa/$maxAlpa', 'Alpa')),
      ]),
    );
  }

  Widget _miniStat(BuildContext ctx, IconData icon, String value, String label) {
    final scheme = Theme.of(ctx).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(children: [
          Icon(icon, color: scheme.primary, size: 22),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          Text(label, style: TextStyle(fontSize: 11, color: scheme.outline)),
        ]),
      ),
    );
  }
}