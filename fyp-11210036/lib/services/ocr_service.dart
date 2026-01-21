import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class OcrService {
  const OcrService();

  // Google Cloud Vision API key (web); can be overridden via --dart-define.
  static const String _visionApiKey = String.fromEnvironment(
    'GOOGLE_CLOUD_VISION_API_KEY',
    defaultValue: '',
  );

  Future<String?> recognizeText(
    XFile image, {
    Uint8List? preloadedBytes,
  }) async {
    if (kIsWeb) {
      return _recognizeTextWeb(image, preloadedBytes: preloadedBytes);
    }

    if (!(defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS)) {
      return null;
    }

    return _recognizeTextMobile(image);
  }

  Future<String?> _recognizeTextMobile(XFile image) async {
    final textRecognizer = TextRecognizer();
    try {
      final inputImage = InputImage.fromFilePath(image.path);
      final recognizedText = await textRecognizer.processImage(inputImage);
      return _normalizeText(recognizedText.text);
    } catch (e) {
      debugPrint('Text recognition (mobile) failed: $e');
      return null;
    } finally {
      await textRecognizer.close();
    }
  }

  Future<String?> _recognizeTextWeb(
    XFile image, {
    Uint8List? preloadedBytes,
  }) async {
    if (_visionApiKey.isEmpty) {
      debugPrint(
        'Google Cloud Vision API key is not set. Provide it via '
        '--dart-define=GOOGLE_CLOUD_VISION_API_KEY=YOUR_KEY.',
      );
      return null;
    }

    try {
      final bytes = preloadedBytes ?? await image.readAsBytes();
      final base64Image = base64Encode(bytes);

      final requestBody = {
        'requests': [
          {
            'image': {'content': base64Image},
            'features': [
              {'type': 'TEXT_DETECTION'},
            ],
          },
        ],
      };

      final response = await http.post(
        Uri.parse(
          'https://vision.googleapis.com/v1/images:annotate?key=$_visionApiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      if (response.statusCode != 200) {
        debugPrint('Vision API error: ${response.statusCode} ${response.body}');
        return null;
      }

      final Map<String, dynamic> responseData =
          jsonDecode(response.body) as Map<String, dynamic>;
      final responses = responseData['responses'] as List<dynamic>?;
      if (responses == null || responses.isEmpty) {
        return null;
      }

      final result = responses.first as Map<String, dynamic>? ?? {};
      final fullText =
          (result['fullTextAnnotation'] as Map<String, dynamic>?)?['text']
              as String?;
      return _normalizeText(fullText);
    } catch (e) {
      debugPrint('Text recognition (web) failed: $e');
      return null;
    }
  }

  String? _normalizeText(String? text) {
    if (text == null) {
      return null;
    }
    final cleaned = text.trim();
    return cleaned.isEmpty ? null : cleaned;
  }
}
