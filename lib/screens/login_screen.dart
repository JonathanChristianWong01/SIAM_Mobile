import 'package:flutter/material.dart';

import '../core/store_scope.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../widgets/common.dart';

/// Login (UC01). Demo: akun contoh ditampilkan untuk memudahkan uji dua peran.
/// Produksi: SSO/IdP kampus (DEC02) - form ini tinggal diganti alur OAuth.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _busy = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  void _fill(String u, String p) {
    _username.text = u;
    _password.text = p;
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final store = context.store;
    final err = store.login(_username.text, _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      toast(context, err, error: true);
    }
    // sukses -> RootGate otomatis berganti shell
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SIAM.navy,
      body: Column(
        children: [
          _BrandPanel(),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius:
                BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Masuk',
                          style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: SIAM.ink)),
                      const SizedBox(height: 3),
                      const Text('Gunakan akun kampus Anda',
                          style:
                          TextStyle(fontSize: 13, color: SIAM.inkSub)),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _username,
                        keyboardType: TextInputType.text,
                        decoration: const InputDecoration(
                          labelText: 'NIM / NIDN',
                          prefixIcon: Icon(Icons.badge_outlined, size: 20),
                        ),
                        validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon:
                          const Icon(Icons.lock_outline, size: 20),
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(_obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                                size: 20),
                          ),
                        ),
                        validator: (v) =>
                        (v == null || v.isEmpty) ? 'Wajib diisi' : null,
                        onFieldSubmitted: (_) => _login(),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _busy ? null : _login,
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(50)),
                        child: _busy
                            ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.4, color: Colors.white))
                            : const Text('Masuk'),
                      ),
                      const SizedBox(height: 22),
                      _DemoBox(onFill: _fill),
                      const SizedBox(height: 18),
                      const Center(
                        child: Text('Blueprint v0.1 — prototipe untuk validasi',
                            style: TextStyle(
                                fontSize: 11, color: SIAM.inkFaint)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Panel brand di atas: navy polos + pola titik sangat halus (bukan gradien
/// norak) + logo monogram.
class _BrandPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: 218,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(color: SIAM.navy),
            ),
            const Positioned.fill(
              child: CustomPaint(painter: _DotGridPainter()),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 26, 28, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(Icons.school_rounded,
                        size: 27, color: SIAM.navy),
                  ),
                  const SizedBox(height: 16),
                  // maxLines + elipsis: panel navy tinggi-feksi tidak boleh
                  // overflow pada metrik font/skala teks apa pun.
                  const Text.rich(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      TextSpan(children: [
                        TextSpan(
                            text: 'SIAM',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6)),
                        TextSpan(
                            text: '  Mobile',
                            style: TextStyle(
                                color: Color(0xB3FFFFFF),
                                fontSize: 25,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 0.2)),
                      ])),
                  const SizedBox(height: 4),
                  const Text('Sistem Informasi Akademik Mahasiswa',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: Color(0xA6FFFFFF),
                          fontSize: 12.5,
                          letterSpacing: 0.1)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pola titik halus - tekstur tipis supaya panel navy tidak polos.
class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.07);
    const gap = 22.0;
    for (var x = gap / 2; x < size.width; x += gap) {
      for (var y = gap / 2; y < size.height; y += gap) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Kotak akun demo: judul kecil + dua tombol tonal + kredensial ringkas.
class _DemoBox extends StatelessWidget {
  final void Function(String u, String p) onFill;
  const _DemoBox({required this.onFill});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: SIAM.tile,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('AKUN DEMO',
            style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: SIAM.inkSub)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => onFill('2410511001', 'mhs123'),
              icon: const Icon(Icons.person_outline, size: 17),
              label: const Text('Mahasiswa'),
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                  backgroundColor: Colors.white),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => onFill('0001017101', 'dosen123'),
              icon: const Icon(Icons.co_present, size: 17),
              label: const Text('Dosen'),
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                  backgroundColor: Colors.white),
            ),
          ),
        ]),
        const SizedBox(height: 11),
        const Text(
            'Mahasiswa   2410511001 – 2410511006  ·  mhs123\n'
                'Dosen   0001017101 / 0002048902 / 0003129003  ·  dosen123',
            style: TextStyle(
                fontSize: 11,
                color: SIAM.inkSub,
                height: 1.6,
                fontFeatures: [FontFeature.tabularFigures()])),
      ]),
    );
  }
}

/// Bottom sheet "Masuk siam dosen" (slide 12): pilih dosen, hanya kelasnya
/// yang tampil. Mekanisme demo - produksi memakai login dosen + otorisasi.
Future<void> showEnterDosenSheet(BuildContext context) {
  final store = context.store;
  final dosenList = store.listDosen();
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Masuk siam dosen',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: SIAM.ink)),
              const SizedBox(height: 3),
              const Text(
                  'Pilih dosen — yang tampil hanya kelas yang diampu '
                      '(mode demo slide 12).',
                  style: TextStyle(fontSize: 12.5, color: SIAM.inkSub)),
              const SizedBox(height: 14),
              ...dosenList.map(
                    (d) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: SIAM.tile,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.pop(ctx);
                        context.store.enterDosenMode(d.id);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(children: [
                          Avatar(user: d, size: 40),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(d.nama,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                          color: SIAM.ink)),
                                  const SizedBox(height: 1),
                                  Text(
                                      'NIDN ${d.nidn} • ${store.classesForDosen(d.id).length} kelas diampu',
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          color: SIAM.inkSub,
                                          fontFeatures: [
                                            FontFeature.tabularFigures()
                                          ])),
                                ]),
                          ),
                          const Icon(Icons.chevron_right,
                              size: 20, color: SIAM.inkFaint),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
      ),
    ),
  );
}

/// Panel role pada halaman profil - menunjukkan peran aktif.
class RoleBanner extends StatelessWidget {
  const RoleBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final u = store.currentUser;
    if (u == null) return const SizedBox.shrink();
    final dosenMode = store.activeRole == Role.dosen;
    final accent = dosenMode ? SIAM.violet : const Color(0xFF1D4E9E);
    final accentBg = dosenMode ? SIAM.violetSoft : SIAM.infoSoft;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accentBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(9)),
          child: Icon(
              dosenMode ? Icons.co_present : Icons.person,
              size: 17,
              color: accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            dosenMode
                ? 'Dashboard Dosen aktif — ${store.activeDosen?.nama ?? '-'}'
                : 'Dashboard Mahasiswa aktif',
            style: TextStyle(
                fontSize: 12.5, fontWeight: FontWeight.w600, color: SIAM.ink),
          ),
        ),
      ]),
    );
  }
}
