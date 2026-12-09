// Utilitas format tanggal/waktu/rupiah bergaya Indonesia (tanpa paket intl).

const List<String> kNamaHari = [
  '', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const List<String> kNamaHariPendek = [
  '', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const List<String> kNamaBulan = [
  '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli',
  'Agustus', 'September', 'Oktober', 'November', 'Desember'];
const List<String> kNamaBulanPendek = [
  '', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep',
  'Okt', 'Nov', 'Des'];

String dua(int n) => n.toString().padLeft(2, '0');

/// "08:00"
String jamDariMenit(int menitSejakTengahMalam) =>
    '${dua(menitSejakTengahMalam ~/ 60)}:${dua(menitSejakTengahMalam % 60)}';

String formatTime(DateTime d) => '${dua(d.hour)}:${dua(d.minute)}';

/// "Senin, 3 Des 2026"
String formatDate(DateTime d) =>
    '${kNamaHari[d.weekday]}, ${d.day} ${kNamaBulanPendek[d.month]} ${d.year}';

/// "3 Des 2026"
String formatDatePendek(DateTime d) => '${d.day} ${kNamaBulanPendek[d.month]} ${d.year}';

/// "Senin, 3 Desember 2026"
String formatDatePanjang(DateTime d) =>
    '${kNamaHari[d.weekday]}, ${d.day} ${kNamaBulan[d.month]} ${d.year}';

/// "Rp12.000.000"
String formatRupiah(double v) {
  final neg = v < 0;
  final s = v.abs().toStringAsFixed(0);
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    buf.write(s[i]);
    final sisa = s.length - i - 1;
    if (sisa > 0 && sisa % 3 == 0) buf.write('.');
  }
  return '${neg ? '-Rp' : 'Rp'}$buf';
}

/// Sisa waktu menuju tenggat: "2 hr 5 jam", "34 mnt", atau "Lewat 2 hr".
String countdown(DateTime target, {DateTime? now}) {
  now ??= DateTime.now();
  final diff = target.difference(now);
  final lewat = diff.isNegative;
  final abs = diff.abs();
  final hari = abs.inDays;
  final jam = abs.inHours % 24;
  final mnt = abs.inMinutes % 60;
  String bagian;
  if (hari > 0) {
    bagian = '$hari hr $jam jam';
  } else if (jam > 0) {
    bagian = '$jam jam $mnt mnt';
  } else {
    bagian = '$mnt mnt';
  }
  return lewat ? 'Lewat $bagian' : '$bagian lagi';
}

/// "baru saja", "5 mnt lalu", "3 jam lalu", "2 hr lalu", atau tanggal.
String timeAgo(DateTime t, {DateTime? now}) {
  now ??= DateTime.now();
  final diff = now.difference(t);
  if (diff.inSeconds < 60) return 'baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hr lalu';
  return formatDatePendek(t);
}

/// "08:00 - 10:30"
String rentangWaktu(DateTime mulai, int durasiMenit) {
  final selesai = mulai.add(Duration(minutes: durasiMenit));
  return '${formatTime(mulai)} - ${formatTime(selesai)}';
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String labelSapaan({DateTime? now}) {
  now ??= DateTime.now();
  if (now.hour < 11) return 'Selamat pagi';
  if (now.hour < 15) return 'Selamat siang';
  if (now.hour < 18) return 'Selamat sore';
  return 'Selamat malam';
}