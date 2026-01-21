import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'speech_file_loader_io.dart'
    if (dart.library.html) 'speech_file_loader_web.dart' as file_loader;

/// Speech-to-text service using Google Cloud Speech-to-Text.
class SpeechService {
  const SpeechService();

  static const String _gcpApiKey = String.fromEnvironment(
    'GOOGLE_CLOUD_VISION_API_KEY',
    defaultValue: '',
  );

  /// Transcribe an audio file located at [path] (non-web).
  /// Returns `null` on failure or if nothing meaningful is recognized.
  static Future<String?> transcribeFile(String path) async {
    try {
      debugPrint('[SpeechService] transcribeFile path=$path');

      if (_gcpApiKey.isEmpty) {
        debugPrint('[SpeechService] GCP_API_KEY is not set');
        return null;
      }

      if (kIsWeb) {
        debugPrint(
          '[SpeechService] transcribeFile called on web; use transcribeBytes instead',
        );
        return null;
      }

      final bytes = await file_loader.loadAudioFile(path);
      if (bytes == null || bytes.isEmpty) {
        debugPrint('[SpeechService] could not read file or file is empty');
        return null;
      }

      return await transcribeBytes(bytes);
    } catch (e, stack) {
      debugPrint('[SpeechService] transcribeFile failed: $e');
      debugPrint('[SpeechService] stack: $stack');
      return null;
    }
  }

  /// Transcribe raw audio bytes (web or when a path is not available).
  static Future<String?> transcribeBytes(Uint8List data) async {
    try {
      debugPrint('[SpeechService] transcribeBytes length=${data.length}');

      if (_gcpApiKey.isEmpty) {
        debugPrint('[SpeechService] GCP_API_KEY is not set');
        return null;
      }
      if (data.isEmpty) {
        debugPrint('[SpeechService] empty data, aborting transcription');
        return null;
      }

      final url = Uri.parse(
        'https://speech.googleapis.com/v1/speech:recognize?key=$_gcpApiKey',
      );

      final payload = {
        'config': {
          'encoding': 'LINEAR16',
          'languageCode': 'zh-CN',
          'alternativeLanguageCodes': ['en-US'],
          'audioChannelCount': 1,
        },
        'audio': {
          'content': base64Encode(data),
        },
      };

      debugPrint(
        '[SpeechService] sending audio to Google STT '
        '(${data.length} bytes) url=$url',
      );

      final resp = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      debugPrint(
        '[SpeechService] Google STT response status=${resp.statusCode}',
      );

      if (resp.statusCode != 200) {
        debugPrint(
          '[SpeechService] Google STT error ${resp.statusCode}: ${resp.body}',
        );
        return null;
      }

      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      final results = body['results'] as List<dynamic>?;
      if (results == null || results.isEmpty) {
        debugPrint('[SpeechService] Google STT returned no results');
        return null;
      }

      final firstAlt = (results.first as Map<String, dynamic>)['alternatives']
          as List<dynamic>?;
      if (firstAlt == null || firstAlt.isEmpty) {
        debugPrint('[SpeechService] Google STT returned no alternatives');
        return null;
      }

      final transcript = (firstAlt.first as Map<String, dynamic>)['transcript']
          as String?;
      if (transcript == null || transcript.trim().isEmpty) {
        debugPrint('[SpeechService] Google STT returned empty transcript');
        return null;
      }

      debugPrint('[SpeechService] Google STT transcript: $transcript');
      return transcript.trim();
    } catch (e, stack) {
      debugPrint('[SpeechService] transcribeBytes failed: $e');
      debugPrint('[SpeechService] stack: $stack');
      return null;
    }
  }

  /// Fetch bytes from a URL (e.g., blob: URL on web).
  static Future<Uint8List?> fetchBytesFromUrl(String url) async {
    try {
      debugPrint('[SpeechService] fetchBytesFromUrl url=$url');
      final resp = await http.get(Uri.parse(url));
      if (resp.statusCode == 200) {
        debugPrint('[SpeechService] fetched ${resp.bodyBytes.length} bytes from $url');
        return resp.bodyBytes;
      }
      debugPrint('[SpeechService] fetchBytesFromUrl failed: ${resp.statusCode}');
      return null;
    } catch (e, stack) {
      debugPrint('[SpeechService] fetchBytesFromUrl error: $e');
      debugPrint('[SpeechService] stack: $stack');
      return null;
    }
  }
}
