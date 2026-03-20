import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:roadify/camerap.dart';
import 'package:roadify/explore.dart';
import 'package:roadify/main.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:roadify/page1.dart';
import 'package:roadify/profile.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({Key? key}) : super(key: key);

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  String _userName = 'Guest';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserName();
  }

  /// Fetch user name from Firebase
  Future<void> _fetchUserName() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        DatabaseReference userRef = FirebaseDatabase.instance.ref(
          'users/${user.uid}',
        );
        DataSnapshot snapshot = await userRef.get();

        if (snapshot.exists) {
          Map<String, dynamic> data = Map<String, dynamic>.from(
            snapshot.value as Map,
          );
          setState(() {
            _userName = data['name'] ?? 'User';
            _isLoading = false;
          });
        } else {
          setState(() {
            _userName = user.email ?? 'User';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _userName = 'Guest';
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching user name: $e');
      setState(() {
        _userName = 'User';
        _isLoading = false;
      });
    }
  }

  /// Opens camera with permission check
  Future<void> _openCamera(BuildContext context) async {
    var cameraStatus = await Permission.camera.request();
    var microphoneStatus = await Permission.microphone.request();

    if (!context.mounted) return;

    if (cameraStatus.isGranted && microphoneStatus.isGranted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => CameraScreen(cameras: cameras)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Camera and Microphone permissions are required.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  /// ✅ Logout function
  Future<void> _logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const Page2()),
          (route) => false,
        );
      }
    } catch (e) {
      print("Logout Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error logging out'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Dashboard",
          style: GoogleFonts.abel(
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color.fromARGB(255, 240, 177, 110),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.black),
            tooltip: 'Logout',
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color.fromARGB(255, 240, 177, 110),
              Color.fromARGB(255, 234, 155, 81),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : Text(
                        'Welcome \n$_userName!',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.aboreto(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                          height: 1.2,
                        ),
                      ),
                const SizedBox(height: 60),
                _buildDashboardButton(
                  context: context,
                  icon: Icons.explore_outlined,
                  label: 'EXPLORE',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ExplorePage(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                _buildDashboardButton(
                  context: context,
                  icon: Icons.camera_alt_outlined,
                  label: 'OPEN CAMERA',
                  onPressed: () => _openCamera(context),
                ),
                const SizedBox(height: 20),
                _buildDashboardButton(
                  context: context,
                  icon: Icons.person_outline,
                  label: 'PROFILE',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ProfilePage(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Helper widget for uniform button style
  Widget _buildDashboardButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      icon: Icon(icon, size: 24),
      label: Text(label),
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        foregroundColor: Colors.orange[700],
        backgroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30.0),
        ),
        textStyle: GoogleFonts.abel(fontSize: 18, fontWeight: FontWeight.bold),
        elevation: 5,
      ),
    );
  }
}
