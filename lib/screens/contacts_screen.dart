import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../services/emergency_service.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen>
    with TickerProviderStateMixin {
  List<Contact> _contacts = [];
  List<Contact> _filteredContacts = [];
  bool _loading = true;
  bool _permissionGranted = false;
  final List<String> _emergencyContacts = EmergencyService.emergencyContacts;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchFocused = false;

  late AnimationController _floatingController;
  late AnimationController _pulseController;
  late AnimationController _particleController;
  late Animation<double> _floatingAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _particleAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _requestContactsPermission();
    _searchController.addListener(_filterContacts);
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

    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();

    _floatingAnimation = Tween<double>(begin: -2, end: 2).animate(
        CurvedAnimation(parent: _floatingController, curve: Curves.easeInOut));

    _pulseAnimation = Tween<double>(begin: 0.98, end: 1.02).animate(
        CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));

    _particleAnimation = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _particleController, curve: Curves.linear));
  }

  Future<void> _requestContactsPermission() async {
    try {
      if (!await FlutterContacts.requestPermission()) {
        setState(() {
          _loading = false;
          _permissionGranted = false;
        });
        return;
      }

      setState(() {
        _permissionGranted = true;
      });
      await _loadContacts();
    } catch (e) {
      print('❌ Contacts permission error: $e');
      setState(() => _loading = false);
    }
  }

  Future<void> _loadContacts() async {
    try {
      final contacts = await FlutterContacts.getContacts(
        withProperties: true,
        withThumbnail: true,
      );
      setState(() {
        _contacts = contacts;
        _filteredContacts = contacts;
        _loading = false;
      });
    } catch (e) {
      print('❌ Contacts load error: $e');
      setState(() => _loading = false);
    }
  }

  void _filterContacts() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredContacts = _contacts.where((contact) {
        // Search by name
        final nameMatch = contact.displayName.toLowerCase().contains(query);

        // Search by phone number
        final phoneMatch = contact.phones.any((phone) {
          final phoneNumber =
              phone.number?.replaceAll(RegExp(r'[^0-9+]'), '') ?? '';
          final cleanQuery = query.replaceAll(RegExp(r'[^0-9+]'), '');
          return phoneNumber.contains(cleanQuery) ||
              (phone.number?.toLowerCase().contains(query) ?? false);
        });

        return nameMatch || phoneMatch;
      }).toList();
    });
  }

  void _selectContact(Contact contact) {
    if (contact.phones.isNotEmpty) {
      final phoneNumber = contact.phones.first.number;
      if (phoneNumber != null && phoneNumber.isNotEmpty) {
        final cleanedNumber = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');

        if (!_emergencyContacts.contains(cleanedNumber)) {
          EmergencyService.addContact(cleanedNumber);
          setState(() {});

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFF1a1a2e).withOpacity(0.9),
              content: Text(
                '${contact.displayName} added to emergency contacts',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFF1a1a2e).withOpacity(0.9),
              content: const Text(
                'Contact already in emergency list',
                style: TextStyle(color: Colors.white),
              ),
            ),
          );
        }
      }
    }
  }

  void _removeContact(String contactNumber) {
    EmergencyService.removeContact(contactNumber);
    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1a1a2e).withOpacity(0.9),
        content: const Text(
          'Contact removed',
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(
          [_floatingController, _pulseController, _particleController]),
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
                  'Contacts',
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
                center: Alignment.bottomLeft,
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
                // Subtle moving stars background
                ...List.generate(
                  35,
                  (index) => Positioned(
                    left: (index * 50.0) % MediaQuery.of(context).size.width,
                    top: (index * 80.0) % MediaQuery.of(context).size.height,
                    child: Transform.translate(
                      offset: Offset(
                        _particleAnimation.value * (index % 3 + 1) * 2,
                        _particleAnimation.value * (index % 2 + 1) * 1.5,
                      ),
                      child: Container(
                        width: index % 3 + 1.5,
                        height: index % 3 + 1.5,
                        decoration: BoxDecoration(
                          color: Colors.white
                              .withOpacity(0.2 + (index % 4) * 0.05),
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
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      // Emergency Contacts List
                      if (_emergencyContacts.isNotEmpty) ...[
                        Transform.translate(
                          offset: Offset(0, _floatingAnimation.value * 0.3),
                          child: Container(
                            margin: const EdgeInsets.all(16.0),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.02),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.1),
                                width: 1,
                              ),
                            ),
                            child: const Text(
                              'Emergency Contacts',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: ListView.builder(
                            itemCount: _emergencyContacts.length,
                            itemBuilder: (context, index) {
                              final contactNumber = _emergencyContacts[index];
                              return Transform.scale(
                                scale: _pulseAnimation.value,
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 16.0, vertical: 6.0),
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
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF8B0000)
                                            .withOpacity(0.2),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const CircleAvatar(
                                        backgroundColor: Colors.transparent,
                                        child: Icon(Icons.star,
                                            color: Colors.white70, size: 20),
                                      ),
                                    ),
                                    title: Text(
                                      contactNumber,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    trailing: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.05),
                                        shape: BoxShape.circle,
                                      ),
                                      child: IconButton(
                                        icon: const Icon(Icons.delete,
                                            color: Colors.white70, size: 18),
                                        onPressed: () =>
                                            _removeContact(contactNumber),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Container(
                          height: 1,
                          margin: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 10),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                Colors.white.withOpacity(0.2),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ],

                      // Permission Denied Message
                      if (!_permissionGranted && !_loading) ...[
                        Expanded(
                          child: Center(
                            child: Transform.scale(
                              scale: _pulseAnimation.value,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.02),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.contacts,
                                        size: 60, color: Colors.white60),
                                  ),
                                  const SizedBox(height: 20),
                                  const Text(
                                    'Contacts Permission Required',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.02),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'Please grant contacts permission to access your contacts',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.7),
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],

                      // Contacts List with Search
                      if (_permissionGranted) ...[
                        Transform.translate(
                          offset: Offset(0, _floatingAnimation.value * 0.3),
                          child: Container(
                            margin: const EdgeInsets.all(16.0),
                            padding: const EdgeInsets.all(16.0),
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
                                const Text(
                                  'Add from Contacts',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.02),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.1),
                                      width: 1,
                                    ),
                                  ),
                                  child: TextField(
                                    controller: _searchController,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 14),
                                    decoration: InputDecoration(
                                      hintText: 'Search by name or number...',
                                      hintStyle: TextStyle(
                                        color: Colors.white.withOpacity(0.5),
                                        fontSize: 14,
                                      ),
                                      prefixIcon: Icon(
                                        Icons.search,
                                        color: Colors.white.withOpacity(0.5),
                                        size: 20,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide.none,
                                      ),
                                      contentPadding: const EdgeInsets.all(12),
                                    ),
                                    onTap: () {
                                      setState(() {
                                        _isSearchFocused = true;
                                      });
                                    },
                                    onEditingComplete: () {
                                      setState(() {
                                        _isSearchFocused = false;
                                      });
                                      FocusScope.of(context).unfocus();
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Refresh Button
                        Transform.scale(
                          scale: _pulseAnimation.value,
                          child: Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16.0, vertical: 8.0),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.1),
                                width: 1,
                              ),
                            ),
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.refresh,
                                  color: Colors.white70, size: 18),
                              label: const Text(
                                'Reload Contacts',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onPressed: _loadContacts,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 48),
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ),

                        Expanded(
                          flex: 2,
                          child: _loading
                              ? Center(
                                  child: Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.02),
                                      shape: BoxShape.circle,
                                    ),
                                    child: CircularProgressIndicator(
                                      color: Colors.white.withOpacity(0.7),
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              : _filteredContacts.isEmpty
                                  ? Center(
                                      child: Container(
                                        padding: const EdgeInsets.all(30),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.02),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: const Text(
                                          'No contacts found',
                                          style: TextStyle(
                                            color: Colors.white60,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      itemCount: _filteredContacts.length,
                                      itemBuilder: (context, index) {
                                        final contact =
                                            _filteredContacts[index];
                                        final hasPhone =
                                            contact.phones.isNotEmpty;
                                        final phoneNumber = hasPhone
                                            ? contact.phones.first.number
                                            : 'No number';

                                        return Transform.translate(
                                          offset: Offset(0,
                                              _floatingAnimation.value * 0.2),
                                          child: Container(
                                            margin: const EdgeInsets.symmetric(
                                                horizontal: 16.0,
                                                vertical: 4.0),
                                            decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withOpacity(0.02),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: Colors.white
                                                    .withOpacity(0.05),
                                                width: 1,
                                              ),
                                            ),
                                            child: ListTile(
                                              leading: contact.thumbnail != null
                                                  ? Container(
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        border: Border.all(
                                                          color: Colors.white
                                                              .withOpacity(0.2),
                                                          width: 1,
                                                        ),
                                                      ),
                                                      child: CircleAvatar(
                                                        radius: 18,
                                                        backgroundImage:
                                                            MemoryImage(contact
                                                                .thumbnail!),
                                                      ),
                                                    )
                                                  : Container(
                                                      decoration: BoxDecoration(
                                                        color: Colors.white
                                                            .withOpacity(0.05),
                                                        shape: BoxShape.circle,
                                                      ),
                                                      child: const CircleAvatar(
                                                        radius: 18,
                                                        backgroundColor:
                                                            Colors.transparent,
                                                        child: Icon(
                                                            Icons.person,
                                                            color:
                                                                Colors.white60,
                                                            size: 18),
                                                      ),
                                                    ),
                                              title: Text(
                                                contact.displayName,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              subtitle: Text(
                                                phoneNumber,
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withOpacity(0.7),
                                                  fontSize: 12,
                                                ),
                                              ),
                                              onTap: hasPhone
                                                  ? () =>
                                                      _selectContact(contact)
                                                  : null,
                                              enabled: hasPhone,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _floatingController.dispose();
    _pulseController.dispose();
    _particleController.dispose();
    super.dispose();
  }
}
