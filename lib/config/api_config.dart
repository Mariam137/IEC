/// API configuration constants
class ApiConfig {
  /// Base URL for the transcription backend
  /// Make sure to update this to your actual IP address
  static const String baseUrl = 'http://192.168.1.35:3000';
  
  /// Transcription endpoint
  static const String transcriptionEndpoint = '/api/transcribe';
}