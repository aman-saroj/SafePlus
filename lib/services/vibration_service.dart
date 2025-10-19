import 'package:vibration/vibration.dart';

class VibrationService {
  // Check if device supports vibration
  static Future<bool> hasVibrator() async {
    try {
      return await Vibration.hasVibrator() ?? false;
    } catch (e) {
      print('❌ Error checking vibrator: $e');
      return false;
    }
  }

  // Simple vibration for SOS confirmation
  static Future<void> vibrateForSOS() async {
    try {
      if (await hasVibrator()) {
        // Double vibration pattern: 200ms on, 100ms off, 200ms on
        await Vibration.vibrate(duration: 200);
        await Future.delayed(const Duration(milliseconds: 100));
        await Vibration.vibrate(duration: 200);
        print('📳 SOS vibration triggered');
      } else {
        print('⚠️ Device does not support vibration');
      }
    } catch (e) {
      print('❌ Error triggering vibration: $e');
    }
  }

  // Alternative method with pattern (if device supports it)
  static Future<void> vibrateWithPattern() async {
    try {
      if (await hasVibrator()) {
        // Pattern: wait 0ms, vibrate 200ms, wait 100ms, vibrate 200ms
        await Vibration.vibrate(pattern: [0, 200, 100, 200]);
        print('📳 SOS vibration pattern triggered');
      }
    } catch (e) {
      // Fallback to simple vibration
      await vibrateForSOS();
    }
  }
}
