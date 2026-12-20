import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// On-device OCR (ML Kit Text Recognition v2, Latin script).
class OcrService {
  final TextRecognizer _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<String> read(File image) async {
    final result = await _recognizer.processImage(InputImage.fromFilePath(image.path));
    return result.text.trim();
  }

  void dispose() => _recognizer.close();
}
