import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'location_service.dart';
import 'sms_service.dart';
import 'camera_service.dart';
import 'email_service.dart';
import 'package:vibration/vibration.dart';

class EmergencyService {
  static List<String> emergencyContacts = [];
  static String emergencyMessage =
      "I'm in danger! Please help me! My location: ";

  // Properties for periodic SOS
  static Timer? _periodicTimer;
  static bool _isSosActive = false;
  static int _sosIntervalSeconds = 30;
  static StreamController<bool>? _sosStatusController;

  // Camera feature
  static bool _cameraEnabled = true;
  static bool _cameraInitialized = false;

  // Storage keys
  static const String _contactsKey = 'emergency_contacts';
  static const String _messageKey = 'emergency_message';
  static const String _sosIntervalKey = 'sos_interval_seconds';
  static const String _cameraEnabledKey = 'camera_enabled';

  // Vibration methods
  static Future<bool> _hasVibrator() async {
    try {
      return await Vibration.hasVibrator() ?? false;
    } catch (e) {
      print('❌ Error checking vibrator: $e');
      return false;
    }
  }

  static Future<void> _vibrateForSOS() async {
    try {
      if (await _hasVibrator()) {
        await Vibration.vibrate(duration: 200);
        await Future.delayed(const Duration(milliseconds: 100));
        await Vibration.vibrate(duration: 200);
        print('📳 SOS vibration triggered');
      }
    } catch (e) {
      print('❌ Error triggering vibration: $e');
    }
  }

  static Future<void> _vibrateWithPattern() async {
    try {
      if (await _hasVibrator()) {
        await Vibration.vibrate(pattern: [0, 200, 100, 200]);
        print('📳 SOS vibration pattern triggered');
      }
    } catch (e) {
      await _vibrateForSOS();
    }
  }

  // Initialize service
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      emergencyContacts = prefs.getStringList(_contactsKey) ?? [];
      emergencyMessage = prefs.getString(_messageKey) ?? emergencyMessage;
      _sosIntervalSeconds = prefs.getInt(_sosIntervalKey) ?? 30;
      _cameraEnabled = prefs.getBool(_cameraEnabledKey) ?? true;

      print(
          '✅ Loaded ${emergencyContacts.length} contacts: $emergencyContacts');
      print('✅ Loaded emergency message: $emergencyMessage');
      print('✅ Loaded SOS interval: $_sosIntervalSeconds seconds');
      print('✅ Camera feature enabled: $_cameraEnabled');

      _sosStatusController = StreamController<bool>.broadcast();

      // Initialize email service
      await EmailService.init();

      // Initialize camera if enabled
      if (_cameraEnabled) {
        _cameraInitialized = await CameraService.init();
        if (_cameraInitialized) {
          print('✅ Camera service ready');
        } else {
          print('⚠️ Camera init failed - SOS will work without camera');
        }
      }
    } catch (e) {
      print('❌ Error loading data: $e');
      emergencyContacts = [];
    }
  }

  // Getters
  static Stream<bool> get sosStatusStream =>
      _sosStatusController?.stream ?? const Stream.empty();
  static bool get isSosActive => _isSosActive;
  static int get sosIntervalSeconds => _sosIntervalSeconds;
  static bool get isCameraEnabled => _cameraEnabled;

  // Camera settings
  static Future<void> setCameraEnabled(bool enabled) async {
    _cameraEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_cameraEnabledKey, enabled);
      print('✅ Camera ${enabled ? 'enabled' : 'disabled'}');

      if (enabled && !_cameraInitialized) {
        _cameraInitialized = await CameraService.init();
      } else if (!enabled && _cameraInitialized) {
        await CameraService.dispose();
        _cameraInitialized = false;
      }
    } catch (e) {
      print('❌ Error saving camera setting: $e');
    }
  }

  // SOS interval
  static Future<void> setSosInterval(int seconds) async {
    if (seconds < 10) {
      print('❌ SOS interval cannot be less than 10 seconds');
      return;
    }

    _sosIntervalSeconds = seconds;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_sosIntervalKey, _sosIntervalSeconds);
      print('✅ SOS interval saved: $_sosIntervalSeconds seconds');
    } catch (e) {
      print('❌ Error saving SOS interval: $e');
    }

    if (_isSosActive) {
      await _restartPeriodicSos();
    }
  }

  // Save methods
  static Future<void> _saveContacts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_contactsKey, emergencyContacts);
      print('✅ Saved ${emergencyContacts.length} contacts');
    } catch (e) {
      print('❌ Error saving contacts: $e');
    }
  }

  static Future<void> _saveMessage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_messageKey, emergencyMessage);
      print('✅ Emergency message saved');
    } catch (e) {
      print('❌ Error saving message: $e');
    }
  }

  static Future<void> setEmergencyMessage(String message) async {
    emergencyMessage = message.trim().isEmpty
        ? "I'm in danger! Please help me! My location: "
        : message;
    print('✅ Emergency message updated: $emergencyMessage');
    await _saveMessage();
  }

  // One-time SOS trigger
  static Future<void> triggerSOS() async {
    print('🚨 EMERGENCY ALERT TRIGGERED!');

    await _vibrateWithPattern();

    // Capture photo if camera is enabled
    String? capturedImagePath;
    if (_cameraEnabled && _cameraInitialized) {
      capturedImagePath = await CameraService.captureAndGetPath();
      if (capturedImagePath != null) {
        print('✅ Photo captured: $capturedImagePath');
      }
    }

    // Get location
    Position? location = await LocationService.getCurrentLocation();

    String message = emergencyMessage;
    if (location != null) {
      message +=
          'https://maps.google.com/?q=${location.latitude},${location.longitude}';
    } else {
      message += 'Unable to get location';
    }

    print('📱 Contacts to notify: $emergencyContacts');
    print('📍 Message: $message');

    if (emergencyContacts.isEmpty && EmailService.emailAddresses.isEmpty) {
      print('⚠️ No emergency contacts or emails set!');
      return;
    }

    // Send SMS if contacts exist
    if (emergencyContacts.isNotEmpty) {
      await SmsService.sendEmergencySMS(emergencyContacts, message);
      print('✅ SMS sent to ${emergencyContacts.length} contacts');
    }

    // Send email if enabled and configured
    if (EmailService.isEmailEnabled && EmailService.emailAddresses.isNotEmpty) {
      final timestamp = DateTime.now().toString().substring(0, 19);
      await EmailService.sendEmergencyEmail(
        subject: '🚨 EMERGENCY ALERT - $timestamp',
        body: message,
        imagePath: capturedImagePath,
      );
      print(
          '✅ Email sent with ${capturedImagePath != null ? 'photo attachment' : 'no photo'}');
    }
  }

  // Start periodic SOS
  static Future<bool> startPeriodicSos() async {
    if (_isSosActive) {
      print('⚠️ SOS is already active');
      return false;
    }

    if (emergencyContacts.isEmpty && EmailService.emailAddresses.isEmpty) {
      print('❌ Cannot start SOS: No emergency contacts or emails set!');
      return false;
    }

    print('🚨 STARTING PERIODIC SOS - Interval: $_sosIntervalSeconds seconds');

    // Initialize camera if needed and enabled
    if (_cameraEnabled && !_cameraInitialized) {
      _cameraInitialized = await CameraService.init();
      if (!_cameraInitialized) {
        print('⚠️ Camera init failed - SOS will work without camera');
      }
    }

    await _vibrateWithPattern();

    // Send first SOS immediately
    await _sendPeriodicSosMessage();

    // Start periodic timer
    _periodicTimer = Timer.periodic(
      Duration(seconds: _sosIntervalSeconds),
      (timer) async {
        await _sendPeriodicSosMessage();
      },
    );

    _isSosActive = true;
    _sosStatusController?.add(true);

    print('✅ Periodic SOS started successfully');
    return true;
  }

  // Stop periodic SOS
  static Future<void> stopPeriodicSos() async {
    if (!_isSosActive) {
      print('⚠️ SOS is not currently active');
      return;
    }

    print('🛑 STOPPING PERIODIC SOS');

    await _vibrateForSOS();

    _periodicTimer?.cancel();
    _periodicTimer = null;
    _isSosActive = false;
    _sosStatusController?.add(false);

    print('✅ Periodic SOS stopped successfully');
  }

  // Send periodic SOS message
  static Future<void> _sendPeriodicSosMessage() async {
    try {
      await _vibrateForSOS();

      // Capture photo if camera is enabled
      String? imagePath;
      if (_cameraEnabled && _cameraInitialized) {
        imagePath = await CameraService.captureAndGetPath();
        if (imagePath != null) {
          print('✅ SOS photo captured: $imagePath');
        }
      }

      // Get location
      Position? location = await LocationService.getCurrentLocation();

      String message = emergencyMessage;
      if (location != null) {
        message +=
            'https://maps.google.com/?q=${location.latitude},${location.longitude}';
      } else {
        message += 'Unable to get location';
      }

      final timestamp = DateTime.now().toString().substring(11, 19);
      message += ' (Time: $timestamp)';

      print('📍 Sending periodic SOS: $message');

      // Send SMS if contacts exist
      if (emergencyContacts.isNotEmpty) {
        await SmsService.sendEmergencySMS(emergencyContacts, message);
        print('✅ Periodic SMS sent to ${emergencyContacts.length} contacts');
      }

      // Send email if enabled
      if (EmailService.isEmailEnabled &&
          EmailService.emailAddresses.isNotEmpty) {
        final fullTimestamp = DateTime.now().toString().substring(0, 19);
        await EmailService.sendEmergencyEmail(
          subject: '🚨 EMERGENCY UPDATE - $fullTimestamp',
          body: message,
          imagePath: imagePath,
        );
        print(
            '✅ Periodic email sent with ${imagePath != null ? 'photo' : 'no photo'}');
      }
    } catch (e) {
      print('❌ Error sending periodic SOS: $e');
    }
  }

  // Restart with new interval
  static Future<void> _restartPeriodicSos() async {
    if (!_isSosActive) return;

    print(
        '🔄 Restarting periodic SOS with new interval: $_sosIntervalSeconds seconds');

    _periodicTimer?.cancel();

    _periodicTimer = Timer.periodic(
      Duration(seconds: _sosIntervalSeconds),
      (timer) async {
        await _sendPeriodicSosMessage();
      },
    );

    print('✅ Periodic SOS restarted');
  }

  // Format interval for display
  static String getFormattedInterval() {
    if (_sosIntervalSeconds < 60) {
      return '$_sosIntervalSeconds seconds';
    } else if (_sosIntervalSeconds < 3600) {
      final minutes = (_sosIntervalSeconds / 60).floor();
      final seconds = _sosIntervalSeconds % 60;
      if (seconds == 0) {
        return '$minutes minute${minutes > 1 ? 's' : ''}';
      } else {
        return '$minutes minute${minutes > 1 ? 's' : ''} ${seconds} second${seconds > 1 ? 's' : ''}';
      }
    } else {
      final hours = (_sosIntervalSeconds / 3600).floor();
      final remainingMinutes = ((_sosIntervalSeconds % 3600) / 60).floor();
      if (remainingMinutes == 0) {
        return '$hours hour${hours > 1 ? 's' : ''}';
      } else {
        return '$hours hour${hours > 1 ? 's' : ''} ${remainingMinutes} minute${remainingMinutes > 1 ? 's' : ''}';
      }
    }
  }

  // Contact management
  static void addContact(String contact) {
    if (!emergencyContacts.contains(contact)) {
      emergencyContacts.add(contact);
      _saveContacts();
      print('✅ Contact added: $contact');
    }
  }

  static void removeContact(String contact) {
    if (emergencyContacts.contains(contact)) {
      emergencyContacts.remove(contact);
      _saveContacts();
      print('❌ Contact removed: $contact');
    }
  }

  // Cleanup
  static void dispose() {
    _periodicTimer?.cancel();
    _sosStatusController?.close();
    CameraService.dispose();
  }
}
