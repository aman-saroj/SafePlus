import 'package:flutter/material.dart';
import 'contacts_screen.dart';
import 'email_screen.dart';
import '../services/emergency_service.dart';
import '../services/email_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with TickerProviderStateMixin {
  String _currentMessage = EmergencyService.emergencyMessage;
  late AnimationController _controller;
  late AnimationController _floatingController;
  late AnimationController _particleController;
  late Animation<double> _floatingAnimation;
  late Animation<double> _particleAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _loadMessage();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _floatingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat(reverse: true);

    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    _floatingAnimation = Tween<double>(begin: -2, end: 2).animate(
      CurvedAnimation(parent: _floatingController, curve: Curves.easeInOut),
    );

    _particleAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _particleController, curve: Curves.linear),
    );

    _scaleAnimation = Tween<double>(begin: 0.98, end: 1.02).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  Future<void> _loadMessage() async {
    setState(() {
      _currentMessage = EmergencyService.emergencyMessage;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _floatingController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        if (details.delta.dx > 10) {
          Navigator.pop(context);
        }
      },
      child: AnimatedBuilder(
        animation: Listenable.merge(
            [_controller, _floatingController, _particleController]),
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
                    'Settings',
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
              child: Stack(
                children: [
                  // Moving stars
                  ...List.generate(40, (index) {
                    final offset = _particleAnimation.value * (index % 4 + 1);
                    return Positioned(
                      left: (index * 73.0) % MediaQuery.of(context).size.width,
                      top: (index * 97.0) % MediaQuery.of(context).size.height,
                      child: Transform.translate(
                        offset: Offset(
                          offset * (index % 3 - 1) * 3,
                          offset * (index % 2 - 0.5) * 2,
                        ),
                        child: Container(
                          width: index % 3 + 1.0,
                          height: index % 3 + 1.0,
                          decoration: BoxDecoration(
                            color: Colors.white
                                .withOpacity(0.2 + (index % 4) * 0.1),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withOpacity(0.1),
                                blurRadius: 3,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),

                  // Main content
                  SafeArea(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                          vertical: 20, horizontal: 20),
                      children: [
                        Transform.translate(
                          offset: Offset(0, _floatingAnimation.value),
                          child: Transform.scale(
                            scale: _scaleAnimation.value,
                            child: _buildCardTile(
                              icon: Icons.contacts,
                              title: 'Emergency Contacts',
                              subtitle: 'Manage your emergency contacts',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) =>
                                          const ContactsScreen()),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Transform.translate(
                          offset: Offset(_floatingAnimation.value * 0.5, 0),
                          child: Transform.scale(
                            scale: _scaleAnimation.value,
                            child: _buildCardTile(
                              icon: Icons.email,
                              title: 'Email Alerts',
                              subtitle: EmailService.isEmailEnabled
                                  ? '${EmailService.emailAddresses.length} recipients configured'
                                  : 'Send photos via email during SOS',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) =>
                                          EmailScreen()), // Remove const
                                ).then((_) => setState(() {}));
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Transform.translate(
                          offset: Offset(-_floatingAnimation.value * 0.3, 0),
                          child: Transform.scale(
                            scale: _scaleAnimation.value,
                            child: _buildCardTile(
                              icon: Icons.message,
                              title: 'Emergency Message',
                              subtitle: _currentMessage,
                              onTap: () {
                                _showEditMessageDialog(context);
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Transform.translate(
                          offset: Offset(_floatingAnimation.value * 0.4, 0),
                          child: Transform.scale(
                            scale: _scaleAnimation.value,
                            child: _buildCardTile(
                              icon: Icons.info,
                              title: 'App Information',
                              subtitle: 'SafePlus v1.0.0',
                              onTap: () {
                                _showAppInfoDialog(context);
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),
                        Transform.translate(
                          offset: Offset(_floatingAnimation.value * 0.3, 0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildStatusDot(Colors.white.withOpacity(0.3)),
                              const SizedBox(width: 8),
                              _buildStatusDot(Colors.white.withOpacity(0.2)),
                              const SizedBox(width: 8),
                              _buildStatusDot(Colors.white.withOpacity(0.4)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCardTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          splashColor: Colors.white.withOpacity(0.05),
          highlightColor: Colors.white.withOpacity(0.02),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: Colors.white70,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 14,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white.withOpacity(0.5),
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusDot(Color color) {
    return Transform.scale(
      scale: _scaleAnimation.value * 0.8 + 0.2,
      child: Container(
        width: 4,
        height: 4,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.5),
              blurRadius: 6,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
    );
  }

  void _showEditMessageDialog(BuildContext context) {
    TextEditingController controller =
        TextEditingController(text: _currentMessage);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e).withOpacity(0.95),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
        title: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'Edit Emergency Message',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
        ),
        content: TextFormField(
          controller: controller,
          maxLines: 4,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
          decoration: InputDecoration(
            hintText: 'Enter your emergency message',
            hintStyle: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Colors.white.withOpacity(0.2),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Colors.white.withOpacity(0.2),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Colors.white.withOpacity(0.4),
                width: 1,
              ),
            ),
            contentPadding: const EdgeInsets.all(12),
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
              await EmergencyService.setEmergencyMessage(controller.text);
              setState(() {
                _currentMessage = EmergencyService.emergencyMessage;
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: const Color(0xFF1a1a2e).withOpacity(0.9),
                  content: const Text(
                    'Message saved successfully',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w500),
                  ),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.1),
            ),
            child: const Text(
              'Save',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _showAppInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e).withOpacity(0.95),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
        title: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'SafePlus v1.0.0',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildInfoTile(
              icon: Icons.warning_amber,
              title: 'Emergency Alert',
              subtitle:
                  'Instantly notify your emergency contacts in critical situations.',
            ),
            const SizedBox(height: 12),
            _buildInfoTile(
              icon: Icons.location_on,
              title: 'Location Sharing',
              subtitle:
                  'Shares your current location in the emergency message.',
            ),
            const SizedBox(height: 12),
            _buildInfoTile(
              icon: Icons.message,
              title: 'SMS Notification',
              subtitle:
                  'Sends your emergency message automatically to contacts.',
            ),
            const SizedBox(height: 12),
            _buildInfoTile(
              icon: Icons.email,
              title: 'Email Alerts',
              subtitle:
                  'Send photos and location via email during emergencies.',
            ),
            const SizedBox(height: 12),
            _buildInfoTile(
              icon: Icons.camera_alt,
              title: 'Auto-Capture',
              subtitle: 'Automatically capture photos during SOS alerts.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Close',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white70, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.7), fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
