import 'dart:io';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:validators/validators.dart';

class EmailService {
  static List<String> _emailAddresses = [];
  static bool _emailEnabled = false;

  // Storage keys
  static const String _emailsKey = 'emergency_emails';
  static const String _emailEnabledKey = 'email_enabled';
  static const String _senderEmailKey = 'sender_email';
  static const String _senderPasswordKey = 'sender_password';

  // Gmail SMTP configuration
  static const String _smtpHost = 'smtp.gmail.com';
  static const int _smtpPort = 587;

  // Note: Users need to use App Password, not regular Gmail password
  // Instructions: https://support.google.com/accounts/answer/185833
  static String? _senderEmail;
  static String? _senderPassword;

  /// Initialize email service
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _emailAddresses = prefs.getStringList(_emailsKey) ?? [];
      _emailEnabled = prefs.getBool(_emailEnabledKey) ?? false;

      // Load sender credentials from storage
      _senderEmail = prefs.getString(_senderEmailKey);
      _senderPassword = prefs.getString(_senderPasswordKey);

      print('✅ Loaded ${_emailAddresses.length} email addresses');
      print('✅ Email service ${_emailEnabled ? 'enabled' : 'disabled'}');
      print(
          '✅ Sender credentials ${isConfigured ? 'loaded' : 'not configured'}');
    } catch (e) {
      print('❌ Error loading email data: $e');
      _emailAddresses = [];
    }
  }

  /// Getters
  static List<String> get emailAddresses => List.unmodifiable(_emailAddresses);
  static bool get isEmailEnabled => _emailEnabled;
  static bool get isConfigured =>
      _senderEmail != null && _senderPassword != null;

  /// Configure sender credentials
  static Future<void> configureSender(String email, String password) async {
    if (!isValidGmail(email)) {
      throw Exception('Invalid Gmail address');
    }

    _senderEmail = email;
    _senderPassword = password;

    // Test connection
    try {
      await _testConnection();

      // Save credentials to storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_senderEmailKey, email);
      await prefs.setString(_senderPasswordKey, password);

      print('✅ Email credentials configured and saved successfully');
    } catch (e) {
      _senderEmail = null;
      _senderPassword = null;
      throw Exception('Failed to authenticate: $e');
    }
  }

  /// Test SMTP connection
  static Future<void> _testConnection() async {
    if (_senderEmail == null || _senderPassword == null) {
      throw Exception('Email credentials not configured');
    }

    final smtpServer = gmail(_senderEmail!, _senderPassword!);
    final connection = PersistentConnection(smtpServer);

    try {
      await connection.send(Message()
        ..from = Address(_senderEmail!)
        ..recipients.add(_senderEmail!)
        ..subject = 'SafePlus Test'
        ..text = 'Connection test successful');
      print('✅ SMTP connection test passed');
    } finally {
      await connection.close();
    }
  }

  /// Validate Gmail address
  static bool isValidGmail(String email) {
    if (!isEmail(email)) return false;
    return email.toLowerCase().endsWith('@gmail.com');
  }

  /// Add email address
  static Future<bool> addEmail(String email) async {
    if (!isValidGmail(email)) {
      print('❌ Invalid Gmail address: $email');
      return false;
    }

    if (_emailAddresses.length >= 5) {
      print('❌ Maximum 5 email addresses allowed');
      return false;
    }

    if (_emailAddresses.contains(email.toLowerCase())) {
      print('⚠️ Email already exists: $email');
      return false;
    }

    _emailAddresses.add(email.toLowerCase());
    await _saveEmails();
    print('✅ Email added: $email');
    return true;
  }

  /// Remove email address
  static Future<void> removeEmail(String email) async {
    if (_emailAddresses.contains(email)) {
      _emailAddresses.remove(email);
      await _saveEmails();
      print('✅ Email removed: $email');
    }
  }

  /// Toggle email feature
  static Future<void> setEmailEnabled(bool enabled) async {
    _emailEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_emailEnabledKey, enabled);
      print('✅ Email feature ${enabled ? 'enabled' : 'disabled'}');
    } catch (e) {
      print('❌ Error saving email toggle: $e');
    }
  }

  /// Save emails to storage
  static Future<void> _saveEmails() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_emailsKey, _emailAddresses);
      print('✅ Saved ${_emailAddresses.length} email addresses');
    } catch (e) {
      print('❌ Error saving emails: $e');
    }
  }

  /// Send emergency email with photo
  static Future<bool> sendEmergencyEmail({
    required String subject,
    required String body,
    String? imagePath,
  }) async {
    if (!_emailEnabled) {
      print('⚠️ Email feature is disabled');
      return false;
    }

    if (_emailAddresses.isEmpty) {
      print('⚠️ No email addresses configured');
      return false;
    }

    if (!isConfigured) {
      print('❌ Sender credentials not configured');
      return false;
    }

    try {
      final smtpServer = gmail(_senderEmail!, _senderPassword!);

      final message = Message()
        ..from = Address(_senderEmail!, 'SafePlus Emergency')
        ..recipients.addAll(_emailAddresses.map((e) => Address(e)))
        ..subject = subject
        ..text = body
        ..html = '''
          <h2 style="color: #DC143C;">🚨 Emergency Alert</h2>
          <p style="font-size: 16px;">${body.replaceAll('\n', '<br>')}</p>
          <hr>
          <p style="color: #666; font-size: 12px;">Sent by SafePlus Emergency App</p>
        ''';

      // Attach image if provided
      if (imagePath != null && File(imagePath).existsSync()) {
        final imageFile = File(imagePath);
        message.attachments.add(FileAttachment(imageFile));
        print('📎 Attached photo: $imagePath');
      }

      // Send email
      await send(message, smtpServer);
      print('✅ Emergency email sent to ${_emailAddresses.length} recipients');
      return true;
    } catch (e) {
      print('❌ Error sending email: $e');
      return false;
    }
  }

  /// Send test email
  static Future<bool> sendTestEmail() async {
    return await sendEmergencyEmail(
      subject: 'SafePlus Test Email',
      body:
          'This is a test email from SafePlus Emergency App.\n\nIf you receive this, email notifications are working correctly.',
    );
  }

  /// Clear all data
  static Future<void> clearAll() async {
    _emailAddresses.clear();
    _emailEnabled = false;
    _senderEmail = null;
    _senderPassword = null;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_emailsKey);
      await prefs.remove(_emailEnabledKey);
      await prefs.remove(_senderEmailKey);
      await prefs.remove(_senderPasswordKey);
      print('✅ Email data cleared');
    } catch (e) {
      print('❌ Error clearing email data: $e');
    }
  }
}
