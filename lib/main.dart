// ============================================================================
// SIAM Mobile - entry point
//
// Dua dashboard utama (Blueprint I):
//   User 1 - Mahasiswa: beranda real-time, kelas, tugas, presensi, note,
//            scanner, keuangan, layanan akademik.
//   User 2 - Dosen: kelas diampu, absensi, penilaian, gradebook, tugas.
//
// "Terhubung real-time": kedua dashboard memakai SiamStore yang sama, sehingga
// transaksi di satu dashboard langsung terlihat di dashboard lain (slide 17).
// ============================================================================

import 'package:flutter/material.dart';

import 'core/store_scope.dart';
import 'core/theme.dart';
import 'data/models.dart';
import 'data/store.dart';
import 'screens/login_screen.dart';
import 'screens/notifications_page.dart';
import 'screens/profile_screen.dart';
import 'screens/student/student_home.dart';
import 'screens/student/class_list.dart';
import 'screens/lecturer/lecturer_home.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SiamStore();
  await store.init();
  runApp(SiamApp(store: store));
}

class SiamApp extends StatelessWidget {
  final SiamStore store;
  const SiamApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return SiamScope(
      store: store,
      child: MaterialApp(
        title: 'SIAM Mobile',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const RootGate(),
      ),
    );
  }
}

/// Gerbang sesi: login -> shell mahasiswa atau shell dosen.
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final user = store.currentUser;
      if (user == null) return const LoginScreen();
      if (store.activeRole == Role.dosen) return const LecturerShell();
      return const StudentShell();
    });
  }
}

// ---------------------------------------------------------------------------
// Shell Mahasiswa (User 1)
// ---------------------------------------------------------------------------

class StudentShell extends StatefulWidget {
  const StudentShell({super.key});

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final unread = store.currentUser == null
        ? 0
        : store.unreadCount(store.currentUser!.id);
    final pages = [
      const StudentHomePage(),
      const ClassListPage(),
      const NotificationsPage(),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Beranda'),
          const NavigationDestination(
              icon: Icon(Icons.school_outlined),
              selectedIcon: Icon(Icons.school),
              label: 'Kelas'),
          NavigationDestination(
            icon: Badge.count(
                count: unread,
                child: const Icon(Icons.notifications_outlined)),
            selectedIcon: Badge.count(
                count: unread, child: const Icon(Icons.notifications)),
            label: 'Notifikasi',
          ),
          const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shell Dosen (User 2)
// ---------------------------------------------------------------------------

class LecturerShell extends StatefulWidget {
  const LecturerShell({super.key});

  @override
  State<LecturerShell> createState() => _LecturerShellState();
}

class _LecturerShellState extends State<LecturerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final unread = store.activeDosen == null
        ? 0
        : store.unreadCount(store.activeDosen!.id);
    final pages = [
      const LecturerHomePage(),
      const NotificationsPage(),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.co_present_outlined),
              selectedIcon: Icon(Icons.co_present),
              label: 'Kelas Saya'),
          NavigationDestination(
            icon: Badge.count(
                count: unread,
                child: const Icon(Icons.notifications_outlined)),
            selectedIcon: Badge.count(
                count: unread, child: const Icon(Icons.notifications)),
            label: 'Notifikasi',
          ),
          const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil'),
        ],
      ),
    );
  }
}