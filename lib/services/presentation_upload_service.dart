import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';
import '../models/presentation_context.dart';

/// Service for uploading presentation files to the backend and
/// receiving structured AI-generated context.
class PresentationUploadService {
  static const _endpoint = '/api/presentation/upload';

  /// Upload a presentation file and return the structured context.
  ///
  /// [filePath] is the absolute path to the selected file.
  /// [fileName] is the original file name.
  /// [onProgress] is an optional callback for upload progress (0.0–1.0).
  static Future<PresentationContext> upload({
    required String filePath,
    required String fileName,
    void Function(double progress)? onProgress,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$_endpoint');

    final request = http.MultipartRequest('POST', uri);

    // Determine MIME type from extension
    final ext = fileName.split('.').last.toLowerCase();
    final mimeType = _mimeTypeForExtension(ext);

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        filePath,
        filename: fileName,
        contentType: MediaType.parse(mimeType),
      ),
    );

    final streamedResponse = await request.send();

    if (streamedResponse.statusCode != 200) {
      final responseBody = await streamedResponse.stream.bytesToString();
      String errorMsg = 'Upload failed';
      try {
        final errorJson = jsonDecode(responseBody) as Map<String, dynamic>;
        errorMsg = errorJson['error'] as String? ?? errorMsg;
      } catch (_) {}
      throw Exception(errorMsg);
    }

    final responseBody = await streamedResponse.stream.bytesToString();
    final json = jsonDecode(responseBody) as Map<String, dynamic>;

    if (json['success'] != true) {
      throw Exception(json['error'] as String? ?? 'Upload failed');
    }

    final contextJson = json['context'] as Map<String, dynamic>?;
    if (contextJson == null) {
      throw Exception('No context returned from server');
    }

    return PresentationContext.fromJson(contextJson);
  }

  static String _mimeTypeForExtension(String ext) {
    switch (ext) {
      case 'pdf':
        return 'application/pdf';
      case 'pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      default:
        return 'application/octet-stream';
    }
  }
}