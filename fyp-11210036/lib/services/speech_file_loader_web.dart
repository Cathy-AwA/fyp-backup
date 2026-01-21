import 'dart:typed_data';

Future<Uint8List?> loadAudioFile(String path) async {
  // Web cannot load a local file by path; return null so caller can fetch via URL if needed.
  return null;
}
