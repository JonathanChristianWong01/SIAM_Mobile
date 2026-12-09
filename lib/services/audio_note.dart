// ============================================================================
// Rekam suara untuk Note (slide 5) - pembungkus record + just_audio.
// Bila perangkat/izin tidak tersedia, panggilan gagal dengan pesan aman
// (aplikasi tidak crash; fitur lain tetap jalan).
// ============================================================================

import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';

import 'scanner_pdf.dart';

class AudioNoteService {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  String? _currentPath;

  bool get isRecording => _currentPath != null;

  Future<bool> hasPermission() async {
    try {
      return await _recorder.hasPermission();
    } catch (_) {
      return false;
    }
  }

  /// Mulai merekam ke folder dokumen aplikasi. Mengembalikan path atau null.
  Future<String?> startRecording(String fileBaseName) async {
    try {
      if (!await hasPermission()) return null;
      final dir = await ensureDir('audio');
      final path = '${dir.path}/$fileBaseName.m4a';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 96000,
          sampleRate: 44100,
          numChannels: 1,
        ),
        path: path,
      );
      _currentPath = path;
      return path;
    } catch (_) {
      _currentPath = null;
      return null;
    }
  }

  /// Hentikan rekaman; mengembalikan path berkas.
  Future<String?> stopRecording() async {
    try {
      final p = await _recorder.stop();
      _currentPath = null;
      return p;
    } catch (_) {
      _currentPath = null;
      return null;
    }
  }

  Future<void> cancelRecording() async {
    try {
      await _recorder.cancel();
    } catch (_) {}
    _currentPath = null;
  }

  Future<void> disposeRecorder() async {
    try {
      await _recorder.dispose();
    } catch (_) {}
  }

  // --- Pemutaran ---

  Future<bool> play(String path) async {
    try {
      await _player.stop();
      await _player.setFilePath(path);
      await _player.play();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopPlayback() async {
    try {
      await _player.stop();
    } catch (_) {}
  }

  Stream<PlayerState> get playerState => _player.playerStateStream;
  Stream<Duration> get position => _player.positionStream;
  Stream<Duration?> get duration => _player.durationStream;

  Future<void> dispose() async {
    await disposeRecorder();
    try {
      await _player.dispose();
    } catch (_) {}
  }
}