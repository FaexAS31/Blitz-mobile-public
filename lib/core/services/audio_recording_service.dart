import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// State of the audio recorder.
enum RecordingState {
  idle,
  recording,
  paused,
  stopped,
}

/// Result of a recording session.
class RecordingResult {
  final String filePath;
  final Duration duration;
  final int fileSizeBytes;

  const RecordingResult({
    required this.filePath,
    required this.duration,
    required this.fileSizeBytes,
  });
}

/// Service for recording audio messages.
///
/// Usage:
/// ```dart
/// final service = AudioRecordingService();
/// await service.initialize();
///
/// // Start recording
/// await service.startRecording();
///
/// // Listen to duration updates
/// service.durationStream.listen((duration) {
///   print('Recording: ${duration.inSeconds}s');
/// });
///
/// // Stop and get result
/// final result = await service.stopRecording();
/// print('Recorded ${result.duration.inSeconds}s to ${result.filePath}');
///
/// // Clean up
/// await service.dispose();
/// ```
class AudioRecordingService {
  AudioRecordingService();

  final _recorder = AudioRecorder();

  static const int maxDurationSeconds = 60;

  RecordingState _state = RecordingState.idle;
  DateTime? _recordingStartTime;
  Timer? _durationTimer;
  Timer? _autoStopTimer;
  String? _currentFilePath;

  final _durationController = StreamController<Duration>.broadcast();
  final _stateController = StreamController<RecordingState>.broadcast();
  final _amplitudeController = StreamController<double>.broadcast();

  /// Current recording state.
  RecordingState get state => _state;

  /// Whether currently recording.
  bool get isRecording => _state == RecordingState.recording;

  /// Stream of duration updates while recording (updates every 100ms).
  Stream<Duration> get durationStream => _durationController.stream;

  /// Stream of state changes.
  Stream<RecordingState> get stateStream => _stateController.stream;

  /// Stream of amplitude values for visualization (0.0 to 1.0).
  Stream<double> get amplitudeStream => _amplitudeController.stream;

  /// Check if microphone permission is granted.
  Future<bool> hasPermission() async {
    return await _recorder.hasPermission();
  }

  /// Start recording audio.
  ///
  /// Returns the file path where the recording will be saved.
  /// Throws if permission is not granted or recording fails.
  Future<String> startRecording() async {
    if (_state == RecordingState.recording) {
      throw StateError('Already recording');
    }

    // Check permission
    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      throw Exception('Microphone permission not granted');
    }

    // Generate file path
    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    _currentFilePath = '${dir.path}/voice_message_$timestamp.m4a';

    // Start recording
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
      ),
      path: _currentFilePath!,
    );

    _recordingStartTime = DateTime.now();
    _state = RecordingState.recording;
    _stateController.add(_state);

    // Start duration timer
    _durationTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (_recordingStartTime != null) {
        final duration = DateTime.now().difference(_recordingStartTime!);
        _durationController.add(duration);

        // Get amplitude for visualization
        _updateAmplitude();
      }
    });

    // Auto-stop after max duration
    _autoStopTimer = Timer(const Duration(seconds: maxDurationSeconds), () {
      if (_state == RecordingState.recording) {
        stopRecording();
      }
    });

    return _currentFilePath!;
  }

  /// Stop recording and return the result.
  ///
  /// Returns null if not recording.
  Future<RecordingResult?> stopRecording() async {
    if (_state != RecordingState.recording) {
      return null;
    }

    // Stop timers
    _durationTimer?.cancel();
    _autoStopTimer?.cancel();

    // Calculate duration
    final duration = _recordingStartTime != null
        ? DateTime.now().difference(_recordingStartTime!)
        : Duration.zero;

    // Stop recording
    final path = await _recorder.stop();

    _state = RecordingState.stopped;
    _stateController.add(_state);

    if (path == null || _currentFilePath == null) {
      return null;
    }

    // Get file size
    final file = File(_currentFilePath!);
    final fileSize = await file.exists() ? await file.length() : 0;

    final result = RecordingResult(
      filePath: _currentFilePath!,
      duration: duration,
      fileSizeBytes: fileSize,
    );

    // Reset state
    _recordingStartTime = null;
    _currentFilePath = null;
    _state = RecordingState.idle;
    _stateController.add(_state);

    return result;
  }

  /// Cancel recording and delete the file.
  Future<void> cancelRecording() async {
    if (_state != RecordingState.recording) {
      return;
    }

    // Stop timers
    _durationTimer?.cancel();
    _autoStopTimer?.cancel();

    // Stop recording
    await _recorder.stop();

    // Delete the file
    if (_currentFilePath != null) {
      final file = File(_currentFilePath!);
      if (await file.exists()) {
        await file.delete();
      }
    }

    // Reset state
    _recordingStartTime = null;
    _currentFilePath = null;
    _state = RecordingState.idle;
    _stateController.add(_state);
  }

  /// Update amplitude for visualization.
  Future<void> _updateAmplitude() async {
    try {
      final amplitude = await _recorder.getAmplitude();
      // Normalize to 0.0-1.0 range (amplitude is in dB, typically -160 to 0)
      final normalized = ((amplitude.current + 60) / 60).clamp(0.0, 1.0);
      _amplitudeController.add(normalized);
    } catch (e) {
      // Ignore amplitude errors
    }
  }

  /// Clean up resources.
  Future<void> dispose() async {
    _durationTimer?.cancel();
    _autoStopTimer?.cancel();

    await _recorder.dispose();

    await _durationController.close();
    await _stateController.close();
    await _amplitudeController.close();
  }
}
