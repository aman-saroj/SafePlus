import 'package:flutter/services.dart';

class SmsService {
  static const MethodChannel _channel = MethodChannel('com.safeplus/sms');

  static Future<void> sendEmergencySMS(
      List<String> recipients, String message) async {
    try {
      await _channel.invokeMethod('sendSMS', {
        'recipients': recipients,
        'message': message,
      });
      print('✅ SMS sent successfully');
    } catch (e) {
      print('❌ SMS sending failed: $e');
    }
  }

  static Future<void> sendEmergencyMMS(
      List<String> recipients, String message, String imagePath) async {
    try {
      await _channel.invokeMethod('sendMMS', {
        'recipients': recipients,
        'message': message,
        'imagePath': imagePath,
      });
      print('✅ MMS sent successfully');
    } catch (e) {
      print('❌ MMS sending failed: $e');
    }
  }
}
