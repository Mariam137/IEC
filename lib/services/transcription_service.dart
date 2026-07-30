import 'dart:convert';
import 'dart:io';
import 'dart:async'; // For TimeoutException
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../config/api_config.dart';

/// Service class for handling transcription requests to the backend
class TranscriptionService {
  /// Uploads a video file and gets the transcription
  /// 
  /// [filePath] - Path to the video file to transcribe
  /// [languageMode] - Language mode ('english' or 'arabic')
  /// Returns a [TranscriptionResponse] on success
  Future<TranscriptionResponse> transcribeFile(
    String filePath,
    String languageMode,
  ) async {
    try {
      // Validate inputs
      if (filePath.isEmpty) {
        throw TranscriptionException('File path cannot be empty');
      }
      
      if (!await File(filePath).exists()) {
        throw TranscriptionException('File does not exist: $filePath');
      }
      
      if (languageMode != 'english' && languageMode != 'arabic') {
        throw TranscriptionException('Invalid language mode. Use "english" or "arabic"');
      }

      // Get file stats for debugging
      final file = File(filePath);
      final fileStat = await file.stat();
      print('[DEBUG] Request URL: ${ApiConfig.baseUrl}${ApiConfig.transcriptionEndpoint}');
      print('[DEBUG] Recording path: $filePath');
      print('[DEBUG] File size: ${fileStat.size} bytes');

      // Create multipart request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.transcriptionEndpoint}'),
      );

      // Add the file
      request.files.add(await http.MultipartFile.fromPath(
        'file',
        filePath,
        contentType: MediaType.parse('video/mp4'), // Using video/mp4 as default
      ));

      // Add language mode
      request.fields['languageMode'] = languageMode;

      // Send the request with timeout
      var streamedResponse = await request.send().timeout(
        const Duration(seconds: 90),
        onTimeout: () {
          throw TranscriptionException('Request timed out after 90 seconds. The transcription might be taking too long.');
        },
      );

      // Wait for the response
      var response = await http.Response.fromStream(streamedResponse);

      print('[DEBUG] HTTP Status Code: ${response.statusCode}');
      print('[DEBUG] Backend Response Body: ${response.body}');

      // Check if the request was successful
      if (response.statusCode == 200) {
        // Parse the JSON response
        final jsonData = json.decode(response.body);
        
        // Validate response structure
        if (jsonData is! Map<String, dynamic>) {
          throw TranscriptionException('Invalid response format from server');
        }

        // Check if the response indicates success
        final success = jsonData['success'];
        if (success != true) {
          // Check if this is a "no speech" response
          final code = jsonData['code'];
          if (code == 'NO_SPEECH') {
            // Return a special response indicating no speech was detected
            return TranscriptionResponse.noSpeech();
          }
          
          final error = jsonData['error'] ?? 'Unknown error occurred';
          throw TranscriptionException(error.toString());
        }

        // Create and return the response object
        return TranscriptionResponse.fromJson(jsonData);
      } else if (response.statusCode == 422) {
        // Handle the specific "no speech" HTTP status
        final jsonData = json.decode(response.body);
        final code = jsonData['code'];
        if (code == 'NO_SPEECH') {
          return TranscriptionResponse.noSpeech();
        }
        final error = jsonData['error'] ?? 'HTTP ${response.statusCode}: ${response.reasonPhrase}';
        throw TranscriptionException(error.toString());
      } else {
        // Handle HTTP errors by parsing the error message from the response
        final jsonData = json.decode(response.body);
        final error = jsonData['error'] ?? 'HTTP ${response.statusCode}: ${response.reasonPhrase}';
        throw TranscriptionException(error.toString());
      }
    } on SocketException {
      throw TranscriptionException('Backend server is unreachable. Please check your network connection and server status.');
    } on HttpException {
      throw TranscriptionException('Network error occurred while connecting to the server.');
    } on FormatException {
      throw TranscriptionException('Invalid response format received from the server.');
    } on TranscriptionException {
      // Re-throw our custom exceptions
      rethrow;
    } on TimeoutException {
      throw TranscriptionException('Request timed out after 90 seconds. The transcription might be taking too long.');
    } catch (e) {
      // Handle any other unexpected errors
      throw TranscriptionException('Unexpected error occurred: ${e.toString()}');
    }
  }
}

/// Response model for transcription results
class TranscriptionResponse {
  final bool success;
  final String languageMode;
  final String fullText;
  final double durationSeconds;
  final List<TranscriptionSegment> segments;
  final List<TranscriptionWord> words;

  TranscriptionResponse({
    required this.success,
    required this.languageMode,
    required this.fullText,
    required this.durationSeconds,
    required this.segments,
    required this.words,
  });

  factory TranscriptionResponse.fromJson(Map<String, dynamic> json) {
    return TranscriptionResponse(
      success: json['success'] ?? false,
      languageMode: json['languageMode'] ?? 'english',
      fullText: json['fullText'] ?? '',
      durationSeconds: (json['durationSeconds'] ?? 0).toDouble(),
      segments: (json['segments'] as List<dynamic>?)
              ?.map((segment) => TranscriptionSegment.fromJson(segment))
              .toList() ??
          [],
      words: (json['words'] as List<dynamic>?)
              ?.map((word) => TranscriptionWord.fromJson(word))
              .toList() ??
          [],
    );
  }

  /// Factory constructor for no speech response
  factory TranscriptionResponse.noSpeech() {
    return TranscriptionResponse(
      success: false,
      languageMode: 'unknown',
      fullText: '',
      durationSeconds: 0.0,
      segments: [],
      words: [],
    );
  }
}

/// Model for transcription segments (paragraphs)
class TranscriptionSegment {
  final double startSeconds;
  final double endSeconds;
  final String text;
  final double? confidence;

  TranscriptionSegment({
    required this.startSeconds,
    required this.endSeconds,
    required this.text,
    this.confidence,
  });

  factory TranscriptionSegment.fromJson(Map<String, dynamic> json) {
    return TranscriptionSegment(
      startSeconds: (json['startSeconds'] ?? 0).toDouble(),
      endSeconds: (json['endSeconds'] ?? 0).toDouble(),
      text: json['text'] ?? '',
      confidence: json['confidence']?.toDouble(),
    );
  }
}

/// Model for individual words in transcription
class TranscriptionWord {
  final String word;
  final double startSeconds;
  final double endSeconds;
  final double? confidence;

  TranscriptionWord({
    required this.word,
    required this.startSeconds,
    required this.endSeconds,
    this.confidence,
  });

  factory TranscriptionWord.fromJson(Map<String, dynamic> json) {
    return TranscriptionWord(
      word: json['word'] ?? '',
      startSeconds: (json['startSeconds'] ?? 0).toDouble(),
      endSeconds: (json['endSeconds'] ?? 0).toDouble(),
      confidence: json['confidence']?.toDouble(),
    );
  }
}

/// Custom exception for transcription-related errors
class TranscriptionException implements Exception {
  final String message;

  TranscriptionException(this.message);

  @override
  String toString() => 'TranscriptionException: $message';
}