// Widget bersama yang dipakai lintas layar.
//
// Gaya visual: permukaan putih datar, border lembut [SIAM.line], chip tonal
// dengan titik status, angka dengan tabular figures - konsisten di semua
// layar supaya aplikasi terasa satu produk.

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../data/models.dart';

// ---------------------------------------------------------------------------

class Avatar extends StatelessWidget {
  final AppUser user;
  final double size;
  const Avatar({super.key, required this.user, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: avatarBg(user.avatarHue),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        user.inisial,
        style: TextStyle(
          color: avatarColor(user.avatarHue),
          fontWeight: FontWeight.w800,
          fontSize: size * 0.36,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Chip status kecil: latar tonal + titik/ikon berwarna + label.
class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  const StatusChip(this.label, {super.key, required this.color, this.icon});

  StatusChip.fromStatus(String s, {super.key})
      : color = chipColorFor(s),
        icon = null,
        label = s;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null)
          Icon(icon, size: 12, color: color)
        else
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        const SizedBox(width: 5),
        Text(label,
            style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2)),
      ]),
    );
  }
}

class AttendanceBadge extends StatelessWidget {
  final AttendanceStatus status;
  const AttendanceBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      AttendanceStatus.hadir => SIAM.success,
      AttendanceStatus.izin => SIAM.info,
      AttendanceStatus.sakit => SIAM.warning,
      AttendanceStatus.alpa => SIAM.danger,
    };
    return StatusChip(attendanceLabel(status), color: color);
  }
}

/// Judul seksi + aksi opsional ("Lihat semua >").
class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 8, 6),
      child: Row(children: [
        Expanded(
          child: Text(title,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.1,
                  color: SIAM.ink)),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(action!),
              const Icon(Icons.chevron_right, size: 17),
            ]),
          ),
      ]),
    );
  }
}

/// Keadaan kosong: ikon dalam tile lembut + judul + deskripsi singkat.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const EmptyState(
      {super.key, required this.icon, required this.title, this.subtitle = ''});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
                color: SIAM.tile, borderRadius: BorderRadius.circular(20)),
            child: Icon(icon, size: 28, color: SIAM.inkFaint),
          ),
          const SizedBox(height: 14),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 15, color: SIAM.ink)),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: SIAM.inkSub, fontSize: 12.5, height: 1.4)),
          ],
        ]),
      ),
    );
  }
}

/// Baris label: nilai - ikon kecil di kiri.
class InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? iconColor;
  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Icon(icon, size: 17, color: iconColor ?? SIAM.inkSub),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            text: TextSpan(style: DefaultTextStyle.of(context).style,
                children: [
                  TextSpan(
                      text: '$label  ',
                      style: const TextStyle(color: SIAM.inkSub, fontSize: 12.5)),
                  TextSpan(
                      text: value,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: SIAM.ink)),
                ]),
          ),
        ),
      ]),
    );
  }
}

/// Pill hitung mundur tenggat - warna menurut urgensi, angka rata tabular.
class CountDownPill extends StatelessWidget {
  final DateTime deadline;
  const CountDownPill(this.deadline, {super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final lewat = deadline.isBefore(now);
    final dekat = deadline.difference(now).inHours <= 24;
    final color =
    lewat ? SIAM.danger : dekat ? SIAM.warning : SIAM.success;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.schedule, size: 12, color: color),
        const SizedBox(width: 5),
        Text(countdown(deadline),
            style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                fontFeatures: const [FontFeature.tabularFigures()])),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu kelas (slide 8)
// ---------------------------------------------------------------------------

class ClassCard extends StatelessWidget {
  final Classroom classroom;
  final Course course;
  final AppUser dosen;
  final double progresTugas; // 0..1
  final double progresMateri; // 0..1
  final VoidCallback? onTap;
  final String? badge;

  const ClassCard({
    super.key,
    required this.classroom,
    required this.course,
    required this.dosen,
    this.progresTugas = 0,
    this.progresMateri = 0,
    this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: avatarBg(dosen.avatarHue),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.menu_book_rounded,
                    color: avatarColor(dosen.avatarHue), size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(course.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              letterSpacing: -0.1,
                              color: SIAM.ink)),
                      const SizedBox(height: 2),
                      Text(
                          '${course.kode} • ${course.sks} SKS • ${classroom.kodeKelas}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: SIAM.inkSub,
                              fontSize: 11.5,
                              fontFeatures: [FontFeature.tabularFigures()])),
                    ]),
              ),
              if (badge != null) StatusChip(badge!, color: SIAM.info),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.person_outline,
                  size: 14, color: SIAM.inkSub),
              const SizedBox(width: 4),
              Expanded(
                child: Text(dosen.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: SIAM.inkSub, fontSize: 12)),
              ),
              const Icon(Icons.schedule, size: 13, color: SIAM.inkSub),
              const SizedBox(width: 4),
              Text(
                  '${kNamaHariPendek[classroom.weekday]} ${jamDariMenit(classroom.startMinute)}',
                  style: const TextStyle(
                      color: SIAM.inkSub,
                      fontSize: 12,
                      fontFeatures: [FontFeature.tabularFigures()])),
            ]),
            const SizedBox(height: 12),
            _progressRow(context, 'Tugas', progresTugas,
                Icons.assignment_outlined, const Color(0xFF1D4E9E)),
            const SizedBox(height: 6),
            _progressRow(context, 'Materi', progresMateri,
                Icons.library_books_outlined, SIAM.info),
          ]),
        ),
      ),
    );
  }

  Widget _progressRow(
      BuildContext context, String label, double v, IconData icon, Color color) {
    return Row(children: [
      Icon(icon, size: 14, color: SIAM.inkFaint),
      const SizedBox(width: 5),
      SizedBox(
        width: 44,
        child: Text(label,
            style: const TextStyle(color: SIAM.inkSub, fontSize: 11.5)),
      ),
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: v.clamp(0, 1),
            minHeight: 5,
            backgroundColor: SIAM.track,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ),
      const SizedBox(width: 8),
      SizedBox(
        width: 32,
        child: Text('${(v * 100).round()}%',
            textAlign: TextAlign.end,
            style: const TextStyle(
                color: SIAM.ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()])),
      ),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Dialog & snackbar helpers
// ---------------------------------------------------------------------------

Future<bool> showConfirm(
    BuildContext context, {
      required String title,
      required String message,
      String confirmLabel = 'Ya',
      String cancelLabel = 'Batal',
      bool danger = false,
    }) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancelLabel)),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: danger ? SIAM.danger : null,
              minimumSize: const Size(88, 44)),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return res ?? false;
}

void toast(BuildContext context, String pesan, {bool error = false}) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Row(children: [
      Icon(
          error ? Icons.error_outline : Icons.check_circle_outline,
          size: 18,
          color: error ? const Color(0xFFF3B7AE) : const Color(0xFF9BE3C4)),
      const SizedBox(width: 10),
      Expanded(child: Text(pesan)),
    ]),
    backgroundColor: error ? const Color(0xFF7E2A20) : const Color(0xFF1D2A3D),
    behavior: SnackBarBehavior.floating,
    duration: const Duration(seconds: 3),
    margin: const EdgeInsets.all(16),
  ));
}
