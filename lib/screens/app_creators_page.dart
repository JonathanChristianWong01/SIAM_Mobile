import 'package:flutter/material.dart';
/// Daftar tim pembuat SIAM Mobile, dibuka dari menu Profil.
class AppCreatorsPage extends StatelessWidget {
  const AppCreatorsPage({super.key});

  static const _creators = <({String nim, String name})>[
    (nim: '2411015', name: 'JONATHAN CHRISTIAN WONG'),
    (nim: '2411035', name: 'MUHAMMAD FAHREL MOELOEK'),
    (nim: '2411029', name: 'ALKALIF DESTA DINOVA'),
    (nim: '2411097', name: 'SHOFWAN ALVINO PUTRA SETIAWAN'),
    (nim: '2411077', name: 'DARREN FERDINAND BATUBARA'),
    (nim: '2411095', name: 'EVI SURAIDAH'),
    (nim: '2411100', name: 'FAZA RIZAL ANNAFI'),
    (nim: '2411042', name: 'HAYDAR RAMADHAN ABDALA'),
    (nim: '2411052', name: 'HILKIA ADRIYOSA RAFAEL'),
    (nim: '2411093', name: 'LUIS LUMBANTORUAN'),
    (nim: '2411030', name: 'MUHAMMAD PUTRA ADITYA'),
    (nim: '2411043', name: 'MUHAMMAD WILDAN AL JUFRIE'),
    (nim: '2411094', name: 'HUMAIRA RIZKI RAMADHANI'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Pembuat APK')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Card(
            color: scheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(Icons.groups_rounded,
                      size: 36, color: scheme.onPrimaryContainer),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tim Pengembang',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: scheme.onPrimaryContainer,
                            )),
                        const SizedBox(height: 3),
                        Text('SIAM Mobile • ${_creators.length} anggota',
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onPrimaryContainer,
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final creator in _creators)
            Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: const Icon(Icons.person_outline),
                ),
                title: Text(creator.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                subtitle: Text('NIM ${creator.nim}'),
              ),
            ),
        ],
      ),
    );
  }
}

