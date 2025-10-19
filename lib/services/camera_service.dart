import 'dart:io';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gal/gal.dart';

class CameraService {
  static CameraController? _controller;
  static List<CameraDescription>? _cameras;
  static bool _isInitialized = false;
  static bool _hasPermission = false;

  /// Initialize camera service
  static Future<bool> init() async {
    try {
      // Check camera permission
      _hasPermission = await _checkCameraPermission();

      if (!_hasPermission) {
        print('Camera permission not granted');
        return false;
      }

      // Get available cameras
      _cameras = await availableCameras();

      if (_cameras == null || _cameras!.isEmpty) {
        print('No cameras available on device');
        return false;
      }

      // Initialize with back camera (index 0 is typically back camera)
      final backCamera = _cameras!.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras!.first,
      );

      _controller = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _controller!.initialize();
      _isInitialized = true;

      print('Camera service initialized successfully');
      return true;
    } catch (e) {
      print('Error initializing camera: $e');
      _isInitialized = false;
      return false;
    }
  }

  /// Check and request camera permission
  static Future<bool> _checkCameraPermission() async {
    try {
      final status = await Permission.camera.status;

      if (status.isGranted) {
        return true;
      }

      if (status.isDenied) {
        final result = await Permission.camera.request();
        return result.isGranted;
      }

      if (status.isPermanentlyDenied) {
        print('Camera permission permanently denied');
        return false;
      }

      return false;
    } catch (e) {
      print('Error checking camera permission: $e');
      return false;
    }
  }

  /// Check if camera is ready to capture
  static bool get isReady =>
      _isInitialized && _hasPermission && _controller != null;

  /// Capture photo and save to gallery (existing method for backward compatibility)
  static Future<bool> captureAndSavePhoto() async {
    final path = await captureAndGetPath();
    return path != null;
  }

  /// Capture photo and return the file path (NEW METHOD for email attachment)
  static Future<String?> captureAndGetPath() async {
    if (!isReady) {
      print('Camera not ready for capture');

      // Try to initialize if not already done
      if (!_isInitialized) {
        final initialized = await init();
        if (!initialized) {
          return null;
        }
      } else {
        return null;
      }
    }

    try {
      // Ensure controller is still initialized
      if (_controller == null || !_controller!.value.isInitialized) {
        print('Camera controller not initialized');
        return null;
      }

      print('Capturing SOS photo...');

      // Capture the image
      final XFile image = await _controller!.takePicture();

      // Create permanent storage path
      final appDir = await getApplicationDocumentsDirectory();
      final sosDir = Directory('${appDir.path}/SafePlus_SOS');

      if (!await sosDir.exists()) {
        await sosDir.create(recursive: true);
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final permanentPath = '${sosDir.path}/SOS_$timestamp.jpg';

      // Copy to permanent storage
      final permanentFile = await File(image.path).copy(permanentPath);
      print('✅ Photo saved to: $permanentPath');

      // Also save to gallery
      try {
        await Gal.putImage(permanentPath, album: 'SafePlus SOS');
        print('✅ Photo saved to gallery');
      } catch (galError) {
        print('⚠️ Could not save to gallery: $galError');
        // Continue anyway - we have the file in app storage
      }

      // Delete original temporary file
      try {
        await File(image.path).delete();
      } catch (e) {
        print('Could not delete temp file: $e');
      }

      return permanentPath;
    } catch (e) {
      print('Error capturing photo: $e');

      // Try to reinitialize camera on error
      try {
        await dispose();
        await init();
      } catch (reinitError) {
        print('Failed to reinitialize camera: $reinitError');
      }

      return null;
    }
  }

  /// Get all saved SOS photos
  static Future<List<String>> getSavedPhotos() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final sosDir = Directory('${appDir.path}/SafePlus_SOS');

      if (!await sosDir.exists()) {
        return [];
      }

      final files = sosDir
          .listSync()
          .where((item) => item is File && item.path.endsWith('.jpg'))
          .map((item) => item.path)
          .toList();

      // Sort by timestamp (newest first)
      files.sort((a, b) => b.compareTo(a));

      return files;
    } catch (e) {
      print('Error getting saved photos: $e');
      return [];
    }
  }

  /// Delete a specific photo
  static Future<bool> deletePhoto(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
        print('✅ Photo deleted: $path');
        return true;
      }
      return false;
    } catch (e) {
      print('Error deleting photo: $e');
      return false;
    }
  }

  /// Clear all saved photos
  static Future<void> clearAllPhotos() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final sosDir = Directory('${appDir.path}/SafePlus_SOS');

      if (await sosDir.exists()) {
        await sosDir.delete(recursive: true);
        print('✅ All photos cleared');
      }
    } catch (e) {
      print('Error clearing photos: $e');
    }
  }

  /// Dispose camera resources
  static Future<void> dispose() async {
    try {
      await _controller?.dispose();
      _controller = null;
      _isInitialized = false;
      print('Camera service disposed');
    } catch (e) {
      print('Error disposing camera: $e');
    }
  }

  /// Get camera permission status
  static Future<bool> checkPermission() async {
    return await _checkCameraPermission();
  }

  /// Open app settings (for when permission is permanently denied)
  static Future<void> openSettings() async {
    await openAppSettings();
  }
}
