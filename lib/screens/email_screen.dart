import 'package:flutter/material.dart';
import '../services/email_service.dart';

class EmailScreen extends StatefulWidget {
  const EmailScreen({super.key});

  @override
  State<EmailScreen> createState() => _EmailScreenState();
}

class _EmailScreenState extends State<EmailScreen>
    with TickerProviderStateMixin {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _senderEmailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _emailEnabled = false;
  bool _isConfigured = false;
  bool _obscurePassword = true;

  late AnimationController _floatingController;
  late AnimationController _pulseController;
  late Animation<double> _floatingAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadEmailState();
  }

  void _initializeAnimations() {
    _floatingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _floatingAnimation = Tween<double>(begin: -2, end: 2).animate(
        CurvedAnimation(parent: _floatingController, curve: Curves.easeInOut));

    _pulseAnimation = Tween<double>(begin: 0.98, end: 1.02).animate(
        CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));
  }

  Future<void> _loadEmailState() async {
    setState(() {
      _emailEnabled = EmailService.isEmailEnabled;
      _isConfigured = EmailService.isConfigured;
    });
  }

  Future<void> _addEmail() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      _showError('Please enter an email address');
      return;
    }

    if (!EmailService.isValidGmail(email)) {
      _showError('Please enter a valid Gmail address\n(e.g., user@gmail.com)');
      return;
    }

    final success = await EmailService.addEmail(email);

    if (success) {
      _emailController.clear();
      setState(() {});
      _showSuccess('Email added successfully');
    } else {
      if (EmailService.emailAddresses.length >= 5) {
        _showError('Maximum 5 email addresses allowed');
      } else {
        _showError('Email already exists');
      }
    }
  }

  Future<void> _removeEmail(String email) async {
    await EmailService.removeEmail(email);
    setState(() {});
    _showSuccess('Email removed');
  }

  Future<void> _toggleEmail(bool value) async {
    if (value && !_isConfigured) {
      _showConfigDialog();
      return;
    }

    await EmailService.setEmailEnabled(value);
    setState(() {
      _emailEnabled = value;
    });
    _showSuccess('Email ${value ? 'enabled' : 'disabled'}');
  }

  void _showConfigDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e).withOpacity(0.95),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withOpacity(0.1), width: 1),
        ),
        title: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'Configure Email Sender',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF8C00).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFFF8C00).withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: const Color(0xFFFF8C00), size: 18),
                        const SizedBox(width: 8),
                        const Text(
                          'Important',
                          style: TextStyle(
                            color: Color(0xFFFF8C00),
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'You need to use a Gmail App Password, not your regular password.\n\n'
                      'To create an App Password:\n'
                      '1. Go to myaccount.google.com\n'
                      '2. Security → 2-Step Verification\n'
                      '3. App passwords → Select app\n'
                      '4. Copy the 16-digit password',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _senderEmailController,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'Your Gmail',
                  labelStyle: TextStyle(
                      color: Colors.white.withOpacity(0.7), fontSize: 13),
                  hintText: 'yourname@gmail.com',
                  hintStyle: TextStyle(
                      color: Colors.white.withOpacity(0.4), fontSize: 13),
                  prefixIcon:
                      Icon(Icons.email, color: Colors.white.withOpacity(0.6)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        BorderSide(color: Colors.white.withOpacity(0.2)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        BorderSide(color: Colors.white.withOpacity(0.2)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        BorderSide(color: Colors.white.withOpacity(0.4)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'App Password',
                  labelStyle: TextStyle(
                      color: Colors.white.withOpacity(0.7), fontSize: 13),
                  hintText: '16-digit app password',
                  hintStyle: TextStyle(
                      color: Colors.white.withOpacity(0.4), fontSize: 13),
                  prefixIcon:
                      Icon(Icons.lock, color: Colors.white.withOpacity(0.6)),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                      color: Colors.white.withOpacity(0.6),
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        BorderSide(color: Colors.white.withOpacity(0.2)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        BorderSide(color: Colors.white.withOpacity(0.2)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        BorderSide(color: Colors.white.withOpacity(0.4)),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style:
                  TextStyle(color: Colors.white70, fontWeight: FontWeight.w500),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = _senderEmailController.text.trim();
              final password = _passwordController.text.trim();

              if (email.isEmpty || password.isEmpty) {
                _showError('Please fill all fields');
                return;
              }

              // Show loading
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              );

              try {
                await EmailService.configureSender(email, password);
                Navigator.pop(context); // Close loading
                Navigator.pop(context); // Close config dialog

                setState(() {
                  _isConfigured = true;
                });

                _showSuccess('Email configured successfully!');
                await _toggleEmail(true);
              } catch (e) {
                Navigator.pop(context); // Close loading
                _showError('Configuration failed:\n${e.toString()}');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.1),
            ),
            child: const Text(
              'Configure',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendTestEmail() async {
    if (!_isConfigured) {
      _showError('Please configure email sender first');
      return;
    }

    if (EmailService.emailAddresses.isEmpty) {
      _showError('Please add at least one recipient email');
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );

    final success = await EmailService.sendTestEmail();

    Navigator.pop(context);

    if (success) {
      _showSuccess('Test email sent successfully!');
    } else {
      _showError('Failed to send test email');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFDC143C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF228B22),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_floatingController, _pulseController]),
      builder: (context, child) {
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            title: Transform.translate(
              offset: Offset(0, _floatingAnimation.value * 0.2),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.1),
                    width: 1,
                  ),
                ),
                child: const Text(
                  'Email Alerts',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 20,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            foregroundColor: Colors.white,
          ),
          body: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topRight,
                radius: 2,
                colors: [
                  Color(0xFF1a1a2e),
                  Color(0xFF16213e),
                  Color(0xFF0f0f23),
                  Color(0xFF000000),
                ],
                stops: [0.0, 0.3, 0.7, 1.0],
              ),
            ),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Email Toggle
                  Transform.scale(
                    scale: _pulseAnimation.value,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.03),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.1),
                          width: 1,
                        ),
                      ),
                      child: SwitchListTile(
                        title: Row(
                          children: [
                            Icon(
                              _emailEnabled
                                  ? Icons.email
                                  : Icons.email_outlined,
                              color:
                                  _emailEnabled ? Colors.white : Colors.white54,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Email Alerts',
                              style: TextStyle(
                                color: _emailEnabled
                                    ? Colors.white
                                    : Colors.white70,
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(left: 32, top: 4),
                          child: Text(
                            _isConfigured
                                ? 'Send photos via email during SOS'
                                : 'Configure sender to enable',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 12,
                            ),
                          ),
                        ),
                        value: _emailEnabled,
                        onChanged: _toggleEmail,
                        activeColor: const Color(0xFF228B22),
                        inactiveThumbColor: Colors.white38,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Configuration Status
                  if (!_isConfigured)
                    Transform.translate(
                      offset: Offset(_floatingAnimation.value * 0.3, 0),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF8C00).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFFF8C00).withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(Icons.warning_amber,
                                    color: const Color(0xFFFF8C00), size: 20),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Text(
                                    'Email sender not configured',
                                    style: TextStyle(
                                      color: Color(0xFFFF8C00),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.settings, size: 18),
                              label: const Text('Configure Now'),
                              onPressed: _showConfigDialog,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFF8C00),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 40),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  if (!_isConfigured) const SizedBox(height: 20),

                  // Email Recipients Section
                  Transform.translate(
                    offset: Offset(0, _floatingAnimation.value * 0.2),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.02),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.1),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Recipient Emails',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${EmailService.emailAddresses.length}/5',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.7),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _emailController,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 14),
                                  decoration: InputDecoration(
                                    hintText: 'Enter Gmail address',
                                    hintStyle: TextStyle(
                                      color: Colors.white.withOpacity(0.5),
                                      fontSize: 14,
                                    ),
                                    prefixIcon: Icon(Icons.email,
                                        color: Colors.white.withOpacity(0.5),
                                        size: 20),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: Colors.white.withOpacity(0.2),
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: Colors.white.withOpacity(0.2),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: Colors.white.withOpacity(0.4),
                                      ),
                                    ),
                                    contentPadding: const EdgeInsets.all(12),
                                  ),
                                  enabled:
                                      EmailService.emailAddresses.length < 5,
                                  onSubmitted: (_) => _addEmail(),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: EmailService.emailAddresses.length < 5
                                      ? const Color(0xFF228B22).withOpacity(0.2)
                                      : Colors.white.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.add, size: 24),
                                  color: EmailService.emailAddresses.length < 5
                                      ? Colors.white
                                      : Colors.white38,
                                  onPressed:
                                      EmailService.emailAddresses.length < 5
                                          ? _addEmail
                                          : null,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Email List
                  if (EmailService.emailAddresses.isNotEmpty)
                    ...EmailService.emailAddresses.map((email) {
                      return Transform.translate(
                        offset: Offset(_floatingAnimation.value * 0.1, 0),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.03),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.1),
                              width: 1,
                            ),
                          ),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF228B22).withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.email,
                                  color: Colors.white70, size: 18),
                            ),
                            title: Text(
                              email,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete,
                                  color: Colors.white70, size: 20),
                              onPressed: () => _removeEmail(email),
                            ),
                          ),
                        ),
                      );
                    }).toList(),

                  if (EmailService.emailAddresses.isEmpty)
                    Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Container(
                        padding: const EdgeInsets.all(30),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.02),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.email_outlined,
                                size: 48, color: Colors.white.withOpacity(0.3)),
                            const SizedBox(height: 12),
                            Text(
                              'No recipient emails added',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.6),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 20),

                  // Test Email Button
                  if (_isConfigured && EmailService.emailAddresses.isNotEmpty)
                    Transform.scale(
                      scale: _pulseAnimation.value,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.send, size: 18),
                        label: const Text('Send Test Email'),
                        onPressed: _sendTestEmail,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.05),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: Colors.white.withOpacity(0.2),
                              width: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _senderEmailController.dispose();
    _passwordController.dispose();
    _floatingController.dispose();
    _pulseController.dispose();
    super.dispose();
  }
}
