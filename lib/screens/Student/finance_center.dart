// ============================================================================
// Fitur Keuangan (slide 7)
// - Tagihan UKT: total, sudah dibayar, sisa, status lunas, batas bayar.
// - Estimasi pembayaran: nominal min Rp500.000 atau sebesar sisa; tombol
//   Lunasi & Setengah; pilih metode -> buat kode pembayaran.
// - Neraca semester 1-3 dengan nota pembayaran, bisa dicetak; terkunci
//   password akun, terkunci lagi saat keluar; salah 3x tunggu 15 detik.
// Posisi: integrasi sistem keuangan (DEC09) - jangan dibuat ulang di produksi.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/store_scope.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';

const double minPembayaran = 500000;

class FinanceCenterPage extends StatelessWidget {
  const FinanceCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreView(builder: (ctx, store) {
      final u = store.currentUser;
      if (u == null) return const SizedBox.shrink();
      final bills = store.billsOf(u.id);
      final scheme = Theme.of(ctx).colorScheme;
      final aktif = store.currentBill(u.id);

      return DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Keuangan'),
            bottom: const TabBar(tabs: [
              Tab(text: 'Pembayaran'),
              Tab(text: 'Neraca'),
            ]),
          ),
          body: TabBarView(children: [
            // ---- Tab Pembayaran (UKT) ----
            ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                if (aktif == null)
                  const EmptyState(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Tidak ada tagihan aktif')
                else ...[
                  _KartuTagihan(bill: aktif, store: store),
                  _EstimasiPembayaran(bill: aktif, store: store),
                ],
                const SectionHeader('Riwayat tagihan'),
                ...bills.map((b) {
                  final lunas = store.isLunas(b.id);
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        lunas ? Icons.verified : Icons.receipt_long,
                        color: lunas
                            ? const Color(0xFF17795A)
                            : const Color(0xFF946200),
                      ),
                      title: Text(
                          '${b.periode} - ${b.jenis} Semester ${b.semesterKe}',
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                      subtitle: Text(
                          'Tagihan ${formatRupiah(b.tagihan)} • '
                              'dibayar ${formatRupiah(store.paidOf(b.id))} • '
                              'jatuh tempo ${formatDatePendek(b.jatuhTempo)}',
                          style: const TextStyle(fontSize: 11.5)),
                      trailing: StatusChip(lunas ? 'LUNAS' : 'BELUM LUNAS',
                          color: lunas
                              ? const Color(0xFF17795A)
                              : const Color(0xFF946200)),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Data keuangan pribadi diposisikan sebagai integrasi sistem '
                        'akademik/keuangan induk (DEC09) - tidak dibangun ulang.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10.5, color: scheme.outline, height: 1.4),
                  ),
                ),
              ],
            ),

            // ---- Tab Neraca ----
            const _NeracaTab(),
          ]),
        ),
      );
    });
  }
}

// ---------------------------------------------------------------------------

class _KartuTagihan extends StatelessWidget {
  final Bill bill;
  final SiamStore store;
  const _KartuTagihan({required this.bill, required this.store});

  @override
  Widget build(BuildContext context) {
    final paid = store.paidOf(bill.id);
    final sisa = store.remainingOf(bill.id);
    final lunas = sisa <= 0;
    final progres = bill.tagihan <= 0 ? 1.0 : (paid / bill.tagihan).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: lunas ? SIAM.success : SIAM.navy,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Tagihan UKT - ${bill.periode}',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12.5)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(lunas ? 'LUNAS' : 'BELUM LUNAS',
                style: const TextStyle(
                    color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          _kolom('Total tagihan', formatRupiah(bill.tagihan)),
          _kolom('Sudah dibayar', formatRupiah(paid)),
          _kolom('Sisa', formatRupiah(sisa)),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progres,
            minHeight: 7,
            backgroundColor: Colors.white24,
            valueColor: const AlwaysStoppedAnimation(Colors.white),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          const Icon(Icons.event, size: 14, color: Colors.white70),
          const SizedBox(width: 4),
          Text('Batas bayar: ${formatDatePanjang(bill.jatuhTempo)}',
              style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
        ]),
        if (!lunas && DateTime.now().isAfter(bill.jatuhTempo))
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('!! Melewati batas bayar - hubungi BAAK',
                style: TextStyle(
                    color: Color(0xFFFECACA),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700)),
          ),
      ]),
    );
  }

  Widget _kolom(String label, String value) => Expanded(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 10.5)),
      const SizedBox(height: 2),
      Text(value,
          style: const TextStyle(
              color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w800)),
    ]),
  );
}

class _EstimasiPembayaran extends StatefulWidget {
  final Bill bill;
  final SiamStore store;
  const _EstimasiPembayaran({required this.bill, required this.store});

  @override
  State<_EstimasiPembayaran> createState() => _EstimasiPembayaranState();
}

class _EstimasiPembayaranState extends State<_EstimasiPembayaran> {
  final _nominalCtrl = TextEditingController();
  late double _nominal;
  PaymentMethod _metode = PaymentMethod.vaBca;

  @override
  void initState() {
    super.initState();
    final sisa = widget.store.remainingOf(widget.bill.id);
    _nominal = sisa < minPembayaran ? sisa : minPembayaran;
    _nominalCtrl.text = _nominal.toStringAsFixed(0);
  }

  @override
  void dispose() {
    _nominalCtrl.dispose();
    super.dispose();
  }

  void _setNominal(double v) {
    setState(() {
      _nominal = v;
      _nominalCtrl.text = v.toStringAsFixed(0);
      _nominalCtrl.selection =
          TextSelection.collapsed(offset: _nominalCtrl.text.length);
    });
  }

  @override
  Widget build(BuildContext context) {
    final sisa = widget.store.remainingOf(widget.bill.id);
    final scheme = Theme.of(context).colorScheme;
    if (sisa <= 0) {
      return const Card(
        margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Padding(
          padding: EdgeInsets.all(14),
          child: Row(children: [
            Icon(Icons.verified, color: Color(0xFF17795A)),
            SizedBox(width: 10),
            Expanded(
                child: Text('Tagihan periode ini lunas. Terima kasih!',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
          ]),
        ),
      );
    }
    return Column(children: [
      const SectionHeader('Estimasi pembayaran'),
      Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(
              controller: _nominalCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Nominal pembayaran',
                helperText: 'Minimal Rp500.000 atau sebesar sisa tagihan',
                prefixText: 'Rp  ',
              ),
              onChanged: (v) => _nominal = double.tryParse(v) ?? 0,
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _setNominal(sisa), // Lunasi = sebesar sisa
                  child: const Text('Lunasi', style: TextStyle(fontSize: 13)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _setNominal((sisa / 2).ceilToDouble()), // Setengah
                  child: const Text('Setengah', style: TextStyle(fontSize: 13)),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            DropdownButtonFormField<PaymentMethod>(
              initialValue: _metode,
              decoration: const InputDecoration(labelText: 'Metode pembayaran'),
              items: PaymentMethod.values
                  .map((m) =>
                  DropdownMenuItem(value: m, child: Text(paymentMethodLabel(m))))
                  .toList(),
              onChanged: (v) => setState(() => _metode = v ?? _metode),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () async {
                final nominal = _nominal;
                if (nominal < minPembayaran && nominal < sisa) {
                  toast(context,
                      'Nominal minimal Rp500.000 atau sebesar sisa tagihan.',
                      error: true);
                  return;
                }
                if (nominal > sisa) {
                  toast(context, 'Nominal melebihi sisa tagihan.', error: true);
                  return;
                }
                final p = widget.store.createPaymentCode(
                    widget.bill.id, nominal, _metode);
                if (!context.mounted) return;
                await showDialog(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Kode pembayaran dibuat'),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                          'Metode: ${paymentMethodLabel(p.metode)}\nNominal: ${formatRupiah(p.nominal)}'),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Column(children: [
                          Text('KODE PEMBAYARAN',
                              style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 1,
                                  color: scheme.outline)),
                          const SizedBox(height: 4),
                          SelectableText(p.kodeBayar,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2)),
                        ]),
                      ),
                      const SizedBox(height: 10),
                      Text(
                          'Bayar melalui channel metode tersebut. Setelah dana '
                              'masuk, status diperbarui otomatis (demo: tekan '
                              '"Saya sudah bayar").',
                          style: TextStyle(fontSize: 11.5, color: scheme.outline, height: 1.4)),
                    ]),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: const Text('Tutup')),
                      FilledButton(
                        onPressed: () {
                          widget.store.confirmPayment(p.id);
                          Navigator.pop(c);
                          toast(context,
                              'Pembayaran ${formatRupiah(p.nominal)} dicatat. Sisa ${formatRupiah(widget.store.remainingOf(widget.bill.id))}.');
                        },
                        child: const Text('Saya sudah bayar'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.qr_code, size: 18),
              label: const Text('Buat kode pembayaran'),
            ),
          ]),
        ),
      ),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Neraca (terkunci password akun; salah 3x -> 15 detik)
// ---------------------------------------------------------------------------

class _NeracaTab extends StatefulWidget {
  const _NeracaTab();

  @override
  State<_NeracaTab> createState() => _NeracaTabState();
}

class _NeracaTabState extends State<_NeracaTab> {
  bool _unlocked = false;

  @override
  void dispose() {
    // terkunci lagi saat keluar (slide 7)
    super.dispose();
  }

  Future<void> _askPassword() async {
    final store = context.store;
    if (store.neracaLocked) {
      toast(context, 'Terlalu banyak percobaan. Tunggu ${store.neracaSecondsLeft} detik.',
          error: true);
      return;
    }
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Neraca terkunci'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Masukkan password akun untuk melihat neraca & nota. '
              'Salah 3x, tunggu 15 detik.',
              style: TextStyle(fontSize: 12.5)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            obscureText: true,
            autofocus: true,
            decoration: const InputDecoration(
                labelText: 'Password akun', prefixIcon: Icon(Icons.lock_outline)),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(c, store.verifyNeracaPassword(ctrl.text)),
            child: const Text('Buka'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (ok == true) {
      setState(() => _unlocked = true);
    } else if (ok == false) {
      if (context.store.neracaLocked) {
        toast(context, 'Password salah 3x. Terkunci 15 detik.', error: true);
      } else {
        toast(context, 'Password salah.', error: true);
      }
    }
  }

  Future<void> _cetakNeraca() async {
    final store = context.store;
    final u = store.currentUser!;
    final doc = pw.Document(title: 'Neraca Pembayaran');
    final bills = store.billsOf(u.id);
    doc.addPage(pw.Page(build: (c) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('NERACA PEMBAYARAN UKT',
              style: const pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.Text('${u.nama} - NIM ${u.username} - ${u.prodi}',
              style: const pw.TextStyle(fontSize: 10)),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headerStyle: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headers: ['Semester', 'Periode', 'Tagihan', 'Dibayar', 'Sisa', 'Status'],
            data: bills
                .map((b) => [
              '${b.semesterKe}',
              b.periode,
              formatRupiah(b.tagihan),
              formatRupiah(store.paidOf(b.id)),
              formatRupiah(store.remainingOf(b.id)),
              store.isLunas(b.id) ? 'LUNAS' : 'BELUM',
            ])
                .toList(),
          ),
          pw.SizedBox(height: 16),
          pw.Text('NOTA PEMBAYARAN', style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          ...store.paymentsOf(u.id).map((p) => pw.Bullet(
              text: '${formatDatePendek(p.waktu)} - ${p.noNota} - '
                  '${formatRupiah(p.nominal)} via ${paymentMethodLabel(p.metode)} '
                  '(kode ${p.kodeBayar})')),
          pw.SizedBox(height: 20),
          pw.Text('Dicetak dari SIAM Mobile - ${formatDatePanjang(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
        ])));
    final bytes = await doc.save();
    await Printing.layoutPdf(onLayout: (format) => bytes, name: 'Neraca_${u.username}.pdf');
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final u = store.currentUser;
    if (u == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;

    if (!_unlocked) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.lock, size: 54, color: Color(0xFF6B7280)),
            const SizedBox(height: 12),
            const Text('Neraca terkunci',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 4),
            Text('Neraca semester & nota pembayaran dilindungi password akun. '
                'Salah 3 kali, tunggu 15 detik.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: scheme.outline)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _askPassword,
              icon: const Icon(Icons.key, size: 18),
              label: const Text('Buka dengan password'),
              style: FilledButton.styleFrom(minimumSize: const Size(220, 46)),
            ),
          ]),
        ),
      );
    }

    final bills = store.billsOf(u.id);
    final payments = store.paymentsOf(u.id);

    return RefreshIndicator(
      onRefresh: () async => setState(() {}),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SectionHeader('Neraca semester 1-3'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 18,
                  headingTextStyle:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
                  dataTextStyle: const TextStyle(fontSize: 11.5),
                  columns: const [
                    DataColumn(label: Text('Smtr')),
                    DataColumn(label: Text('Periode')),
                    DataColumn(label: Text('Tagihan')),
                    DataColumn(label: Text('Dibayar')),
                    DataColumn(label: Text('Sisa')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: bills
                      .map((b) => DataRow(cells: [
                    DataCell(Text('${b.semesterKe}')),
                    DataCell(Text(b.periode.split('/').first)),
                    DataCell(Text(formatRupiah(b.tagihan))),
                    DataCell(Text(formatRupiah(store.paidOf(b.id)))),
                    DataCell(Text(formatRupiah(store.remainingOf(b.id)))),
                    DataCell(StatusChip(store.isLunas(b.id) ? 'LUNAS' : 'BELUM',
                        color: store.isLunas(b.id)
                            ? const Color(0xFF17795A)
                            : const Color(0xFF946200))),
                  ]))
                      .toList(),
                ),
              ),
            ),
          ),
          const SectionHeader('Nota pembayaran'),
          if (payments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text('Belum ada pembayaran tercatat.'),
            )
          else
            ...payments.map((p) => Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.receipt, color: Color(0xFF17795A)),
                title: Text(formatRupiah(p.nominal),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                subtitle: Text(
                    '${p.noNota} • ${paymentMethodLabel(p.metode)}\n'
                        '${formatDatePanjang(p.waktu)} • kode ${p.kodeBayar}',
                    style: const TextStyle(fontSize: 11)),
                trailing: IconButton(
                  icon: const Icon(Icons.print, size: 20),
                  tooltip: 'Cetak nota',
                  onPressed: () => _cetakNota(p),
                ),
              ),
            )),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FilledButton.icon(
              onPressed: _cetakNeraca,
              icon: const Icon(Icons.print, size: 18),
              label: const Text('Cetak neraca (semester 1-3 + nota)'),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton.icon(
              onPressed: () => setState(() => _unlocked = false),
              icon: const Icon(Icons.lock_outline, size: 16),
              label: const Text('Kunci neraca', style: TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cetakNota(Payment p) async {
    final doc = pw.Document(title: 'Nota ${p.noNota}');
    doc.addPage(pw.Page(build: (c) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('NOTA PEMBAYARAN - SIAM MOBILE',
              style: const pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.Text('No. Nota : ${p.noNota}'),
          pw.Text('Tanggal  : ${formatDatePanjang(p.waktu)}'),
          pw.Text('Metode   : ${paymentMethodLabel(p.metode)}'),
          pw.Text('Kode     : ${p.kodeBayar}'),
          pw.Text('Nominal  : ${formatRupiah(p.nominal)}',
              style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ])));
    final bytes = await doc.save();
    await Printing.layoutPdf(onLayout: (format) => bytes, name: 'Nota_${p.noNota}.pdf');
  }
}