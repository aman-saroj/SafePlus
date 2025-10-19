import 'package:flutter/material.dart';
import '../services/emergency_service.dart';
import '../services/camera_service.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _backgroundController;
  late AnimationController _particleController;
  late AnimationController _floatingController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _backgroundAnimation;
  late Animation<double> _particleAnimation;
  late Animation<double> _floatingAnimation;

  // SOS state variables
  bool _isSosActive = false;
  bool _cameraEnabled = true;
  int _selectedIntervalSeconds = 30;

  // Predefined interval options
  final List<Map<String, dynamic>> _intervalOptions = [
    {'label': '10 seconds', 'seconds': 10},
    {'label': '30 seconds', 'seconds': 30},
    {'label': '1 minute', 'seconds': 60},
    {'label': '2 minutes', 'seconds': 120},
    {'label': '5 minutes', 'seconds': 300},
    {'label': '10 minutes', 'seconds': 600},
    {'label': '15 minutes', 'seconds': 900},
    {'label': '30 minutes', 'seconds': 1800},
  ];

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeSosState();

    // Listen to SOS status changes
    EmergencyService.sosStatusStream.listen((isActive) {
      if (mounted) {
        setState(() {
          _isSosActive = isActive;
        });
      }
    });
  }

  void _initializeAnimations() {
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    _floatingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _floatingAnimation = Tween<double>(begin: -3, end: 3).animate(
        CurvedAnimation(parent: _floatingController, curve: Curves.easeInOut));

    _backgroundAnimation = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _backgroundController, curve: Curves.linear));

    _particleAnimation = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _particleController, curve: Curves.easeInOut));
  }

  Future<void> _initializeSosState() async {
    await EmergencyService.init();
    if (mounted) {
      setState(() {
        _isSosActive = EmergencyService.isSosActive;
        _cameraEnabled = EmergencyService.isCameraEnabled;
        _selectedIntervalSeconds = EmergencyService.sosIntervalSeconds;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _backgroundController.dispose();
    _particleController.dispose();
    _floatingController.dispose();
    super.dispose();
  }

  Future<void> _toggleSos() async {
    if (_isSosActive) {
      // Stop SOS
      await EmergencyService.stopPeriodicSos();
      // Immediately update UI state
      setState(() {
        _isSosActive = false;
      });
      _showSosStoppedDialog();
    } else {
      // Start SOS
      if (EmergencyService.emergencyContacts.isEmpty) {
        _showNoContactsDialog();
        return;
      }

      final success = await EmergencyService.startPeriodicSos();
      // Immediately update UI state
      setState(() {
        _isSosActive = success;
      });

      if (success) {
        _showSosStartedDialog();
      } else {
        _showSosErrorDialog();
      }
    }
  }

  Future<void> _updateSosInterval(int seconds) async {
    await EmergencyService.setSosInterval(seconds);
    setState(() {
      _selectedIntervalSeconds = seconds;
    });
  }

  Future<void> _toggleCamera() async {
    final newValue = !_cameraEnabled;
    await EmergencyService.setCameraEnabled(newValue);
    setState(() {
      _cameraEnabled = newValue;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          newValue
              ? 'Camera enabled - Photos will be captured during SOS'
              : 'Camera disabled',
        ),
        backgroundColor: const Color(0xFF1a1a2e),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _showIntervalSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1a1a2e).withOpacity(0.95),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.02),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Select SOS Interval',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: List.generate(_intervalOptions.length, (index) {
                    final option = _intervalOptions[index];
                    final isSelected =
                        option['seconds'] == _selectedIntervalSeconds;

                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withOpacity(0.1)
                            : Colors.white.withOpacity(0.02),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected
                              ? Colors.white.withOpacity(0.3)
                              : Colors.white.withOpacity(0.1),
                          width: 1,
                        ),
                      ),
                      child: ListTile(
                        title: Text(
                          option['label'],
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.white70,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check, color: Colors.white)
                            : null,
                        onTap: () {
                          _updateSosInterval(option['seconds']);
                          Navigator.pop(context);
                        },
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  void _showSosStartedDialog() {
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
            color: const Color(0xFF228B22).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'SOS Started',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
        ),
        content: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Periodic SOS alerts are now active.\nLocation updates will be sent every ${EmergencyService.getFormattedInterval()}.',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              if (_cameraEnabled) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.camera_alt,
                      color: Colors.white.withOpacity(0.7),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Photos will be captured automatically',
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        actions: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'OK',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSosStoppedDialog() {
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
            color: const Color(0xFF8B0000).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'SOS Stopped',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
        ),
        content: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'Periodic SOS alerts have been stopped.\nNo more location updates will be sent.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ),
        actions: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'OK',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showNoContactsDialog() {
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
            color: const Color(0xFFFF8C00).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'No Emergency Contacts',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
        ),
        content: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'Please add emergency contacts before starting SOS alerts.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ),
        actions: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'OK',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSosErrorDialog() {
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
            color: const Color(0xFFDC143C).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'SOS Error',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
        ),
        content: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'Failed to start SOS alerts. Please try again.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ),
        actions: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'OK',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _controller,
        _backgroundController,
        _particleController,
        _floatingController
      ]),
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
                  'SafePlus Emergency',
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
            actions: [
              Transform.translate(
                offset: Offset(0, _floatingAnimation.value * 0.2),
                child: Container(
                  margin: const EdgeInsets.only(right: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.1),
                      width: 1,
                    ),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.settings,
                        size: 24, color: Colors.white),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SettingsScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          body: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topLeft,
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
                ...List.generate(50, (index) {
                  final offset = _particleAnimation.value * (index % 3 + 1);
                  return Positioned(
                    left: (index * 67.0) % MediaQuery.of(context).size.width,
                    top: (index * 89.0) % MediaQuery.of(context).size.height,
                    child: Transform.translate(
                      offset: Offset(
                        offset * (index % 2 - 0.5) * 5,
                        offset * (index % 3 - 1) * 3,
                      ),
                      child: Container(
                        width: index % 3 + 1.0,
                        height: index % 3 + 1.0,
                        decoration: BoxDecoration(
                          color:
                              Colors.white.withOpacity(0.3 + (index % 5) * 0.1),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withOpacity(0.2),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                // Orbital rings
                Center(
                  child: Transform.rotate(
                    angle: _backgroundAnimation.value * 2 * 3.14159 * 0.1,
                    child: Container(
                      width: 400,
                      height: 400,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.05),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),

                Center(
                  child: Transform.rotate(
                    angle: -_backgroundAnimation.value * 2 * 3.14159 * 0.08,
                    child: Container(
                      width: 320,
                      height: 320,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.03),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),

                // Main content
                Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 100),

                        // SOS Status Indicator
                        if (_isSosActive) ...[
                          Transform.translate(
                            offset: Offset(0, _floatingAnimation.value * 0.3),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF228B22).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color:
                                      const Color(0xFF228B22).withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.radio_button_checked,
                                    color: Color(0xFF228B22),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'SOS ACTIVE - ${EmergencyService.getFormattedInterval()}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Camera Toggle (Only when SOS is not active)
                        if (!_isSosActive)
                          Transform.translate(
                            offset: Offset(0, _floatingAnimation.value * 0.2),
                            child: Container(
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 40),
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
                                      _cameraEnabled
                                          ? Icons.camera_alt
                                          : Icons.camera_alt_outlined,
                                      color: _cameraEnabled
                                          ? Colors.white
                                          : Colors.white54,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Auto-Capture Photos',
                                      style: TextStyle(
                                        color: _cameraEnabled
                                            ? Colors.white
                                            : Colors.white70,
                                        fontWeight: FontWeight.w500,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                value: _cameraEnabled,
                                onChanged: (value) => _toggleCamera(),
                                activeColor: const Color(0xFF228B22),
                                inactiveThumbColor: Colors.white38,
                              ),
                            ),
                          ),

                        if (!_isSosActive) const SizedBox(height: 16),

                        // Interval Selector
                        Transform.translate(
                          offset: Offset(0, _floatingAnimation.value * 0.2),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 40),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.03),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.1),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'SOS Interval',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.8),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                GestureDetector(
                                  onTap: _isSosActive
                                      ? null
                                      : _showIntervalSelector,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: _isSosActive
                                          ? Colors.white.withOpacity(0.02)
                                          : Colors.white.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _isSosActive
                                            ? Colors.white.withOpacity(0.1)
                                            : Colors.white.withOpacity(0.2),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          EmergencyService
                                              .getFormattedInterval(),
                                          style: TextStyle(
                                            color: _isSosActive
                                                ? Colors.white.withOpacity(0.6)
                                                : Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        if (!_isSosActive) ...[
                                          const SizedBox(width: 8),
                                          Icon(
                                            Icons.arrow_drop_down,
                                            color:
                                                Colors.white.withOpacity(0.7),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                                if (_isSosActive) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Stop SOS to change interval',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.5),
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 40),

                        // SOS Toggle Button
                        Transform.translate(
                          offset: Offset(0, _floatingAnimation.value),
                          child: ScaleTransition(
                            scale: _pulseAnimation,
                            child: Container(
                              width: 200,
                              height: 200,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: _isSosActive
                                      ? [
                                          const Color(0xFF8B0000),
                                          const Color(0xFFDC143C),
                                          const Color(0xFF800000),
                                        ]
                                      : [
                                          const Color(0xFF8B0000),
                                          const Color(0xFFDC143C),
                                          const Color(0xFF800000),
                                        ],
                                  stops: const [0.0, 0.7, 1.0],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFDC143C)
                                        .withOpacity(0.3),
                                    blurRadius: 30,
                                    spreadRadius: 5,
                                  ),
                                  BoxShadow(
                                    color: const Color(0xFF8B0000)
                                        .withOpacity(0.4),
                                    blurRadius: 50,
                                    spreadRadius: 10,
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(100),
                                  splashColor: Colors.white.withOpacity(0.2),
                                  onTap: _toggleSos,
                                  child: Container(
                                    width: 200,
                                    height: 200,
                                    decoration: const BoxDecoration(
                                        shape: BoxShape.circle),
                                    child: Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            _isSosActive ? 'STOP' : 'START',
                                            style: const TextStyle(
                                              fontSize: 32,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                              letterSpacing: 4,
                                              shadows: [
                                                Shadow(
                                                  color: Colors.black54,
                                                  blurRadius: 8,
                                                  offset: Offset(2, 2),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          const Text(
                                            'SOS',
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                              letterSpacing: 2,
                                              shadows: [
                                                Shadow(
                                                  color: Colors.black54,
                                                  blurRadius: 6,
                                                  offset: Offset(1, 1),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 40),

                        // Instruction text
                        Transform.translate(
                          offset: Offset(0, _floatingAnimation.value * 0.3),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.02),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.1),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              _isSosActive
                                  ? 'Tap to Stop SOS Alerts'
                                  : 'Tap to Start Periodic SOS Alerts',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 60),

                        // Status indicators
                        Transform.translate(
                          offset: Offset(_floatingAnimation.value * 0.2, 0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildStatusDot(Colors.white.withOpacity(0.3)),
                              const SizedBox(width: 12),
                              _buildStatusDot(_isSosActive
                                  ? const Color(0xFF228B22).withOpacity(0.8)
                                  : Colors.white.withOpacity(0.2)),
                              const SizedBox(width: 12),
                              _buildStatusDot(Colors.white.withOpacity(0.4)),
                              const SizedBox(width: 12),
                              _buildStatusDot(Colors.white.withOpacity(0.25)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusDot(Color color) {
    return Transform.scale(
      scale: _pulseAnimation.value * 0.8 + 0.2,
      child: Container(
        width: 4,
        height: 4,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.5),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
    );
  }
}
