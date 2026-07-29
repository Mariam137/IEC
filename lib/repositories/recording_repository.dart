import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import '../models/recorded_session.dart';

class RecordingRepository {
  static const String _sessionsDir = 'stageloop/sessions';

  /// Get the application documents directory
  Future<Directory> _getApplicationDocumentsDirectory() async {
    return await getApplicationDocumentsDirectory();
  }

  /// Get the sessions directory path
  Future<String> _getSessionsDirectoryPath() async {
    final dir = await _getApplicationDocumentsDirectory();
    return '${dir.path}/$_sessionsDir';
  }

  /// Create a session directory
  Future<String> createSessionDirectory(String sessionId) async {
    final sessionsDir = await _getSessionsDirectoryPath();
    final sessionDir = '$sessionsDir/$sessionId';
    await Directory(sessionDir).create(recursive: true);
    return sessionDir;
  }

  /// Save recorded session metadata
  Future<void> saveSessionMetadata(RecordedSession session) async {
    final sessionDir = await createSessionDirectory(session.id);
    final metadataFile = File('$sessionDir/session.json');
    await metadataFile.writeAsString(session.toJson());
  }

  /// Load recorded session metadata
  Future<RecordedSession?> loadSessionMetadata(String sessionId) async {
    try {
      final sessionsDir = await _getSessionsDirectoryPath();
      final metadataFile = File('$sessionsDir/$sessionId/session.json');

      if (await metadataFile.exists()) {
        final jsonString = await metadataFile.readAsString();
        return RecordedSession.fromJson(jsonString);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Get all recorded sessions
  Future<List<RecordedSession>> getAllSessions() async {
    try {
      final sessionsDir = await _getSessionsDirectoryPath();
      final dir = Directory(sessionsDir);

      if (!await dir.exists()) {
        return [];
      }

      final List<FileSystemEntity> sessionDirs = dir.listSync();
      final List<RecordedSession> sessions = [];

      for (final entity in sessionDirs) {
        if (entity is Directory) {
          final sessionDirName = path.basename(entity.path);
          final metadataFile = File('${entity.path}/session.json');

          if (await metadataFile.exists()) {
            final jsonString = await metadataFile.readAsString();
            final session = RecordedSession.fromJson(jsonString);
            sessions.add(session);
          }
        }
      }

      // Sort by creation date (newest first)
      sessions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return sessions;
    } catch (e) {
      return [];
    }
  }

  /// Move temporary recording to permanent location
  Future<String> moveRecordingToSession(
    String tempPath,
    String sessionId,
  ) async {
    final sessionDir = await createSessionDirectory(sessionId);
    final fileName = path.basename(tempPath);
    final newPath = '$sessionDir/$fileName';

    final file = File(tempPath);
    if (await file.exists()) {
      await file.copy(newPath);
      // Optionally delete the original file if it was temporary
      // await file.delete();
    }

    return newPath;
  }

  /// Delete a recorded session (both video and metadata)
  Future<bool> deleteSession(String sessionId) async {
    try {
      final sessionsDir = await _getSessionsDirectoryPath();
      final sessionDir = Directory('$sessionsDir/$sessionId');

      if (await sessionDir.exists()) {
        await sessionDir.delete(recursive: true);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Get file size in bytes
  Future<int> getFileSize(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        return await file.length();
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  /// Check if video file exists
  Future<bool> videoExists(String videoPath) async {
    try {
      final file = File(videoPath);
      return await file.exists();
    } catch (e) {
      return false;
    }
  }
}
