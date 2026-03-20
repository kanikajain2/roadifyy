import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({Key? key}) : super(key: key);

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _auth = FirebaseAuth.instance;
  final _dbRef = FirebaseDatabase.instance.ref("users");

  String uid = '';
  String email = '';
  String name = '';
  String phone = '';
  String role = '';
  String location = '';
  bool isLoading = true;
  bool isEditing = false;

  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _roleController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchUserData();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _locationController.dispose();
    _roleController.dispose();
    super.dispose();
  }

  Future<void> fetchUserData() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        print("❌ No user logged in");
        if (mounted) setState(() => isLoading = false);
        return;
      }

      uid = user.uid;
      print("🔍 Logged in as: ${user.email} (UID: ${user.uid})");

      final ref = FirebaseDatabase.instance.ref("users/${user.uid}");
      final snapshot = await ref.get();

      print("📦 Data exists: ${snapshot.exists}");
      print("📄 Snapshot value: ${snapshot.value}");

      if (!snapshot.exists) {
        print("⚠️ No data found for this UID. Check Firebase path.");
        if (mounted) {
          setState(() {
            email = user.email ?? 'N/A'; // At least show email
            isLoading = false;
          });
        }
        return;
      }

      final data = Map<String, dynamic>.from(snapshot.value as Map);

      if (mounted) {
        setState(() {
          name = data['name'] ?? 'N/A';
          email = data['email'] ?? 'N/A';
          phone = data['phoneNumber'] ?? 'N/A';
          location = data['location'] ?? 'N/A';
          role = data['role'] ?? 'N/A';

          // ✅ Assign values to controllers
          _phoneController.text = phone;
          _locationController.text = location;
          _roleController.text = role;

          isLoading = false;
        });
      }
    } catch (e) {
      print("🔥 Error fetching data: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> saveProfile() async {
    if (!mounted) return;

    // Add loading state for saving
    setState(() => isLoading = true);

    try {
      await _dbRef.child(uid).update({
        'phoneNumber': _phoneController.text.trim(),
        'location': _locationController.text.trim(),
        'role': _roleController.text.trim(),
      });

      if (mounted) {
        setState(() {
          phone = _phoneController.text.trim();
          location = _locationController.text.trim();
          role = _roleController.text.trim();
          isEditing = false;
          isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Profile updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print("🔥 Error updating profile: $e");
      if (mounted) {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Failed to update profile'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.orange[50], // Light orange background
      appBar: AppBar(
        title: Text(
          "My Profile",
          style: GoogleFonts.abel(
            fontWeight: FontWeight.bold,
            color: Colors.black,
            fontSize: 25,
          ),
        ),
        backgroundColor: const Color.fromARGB(
          255,
          240,
          177,
          110,
        ), // Deep orange app bar
        elevation: 0,
        actions: [
          if (isLoading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: Colors.white),
              ),
            )
          else if (!isEditing)
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.white),
              onPressed: () => setState(() => isEditing = true),
            )
          else
            IconButton(
              icon: const Icon(Icons.save, color: Colors.white),
              onPressed: saveProfile,
            ),
        ],
      ),
      body:
          isLoading &&
              _phoneController
                  .text
                  .isEmpty // Show loading only on initial fetch
          ? Center(child: CircularProgressIndicator(color: Colors.deepOrange))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Card(
                elevation: 8,
                shadowColor: Colors.orange.shade200,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.orange[100],
                          child: Icon(
                            Icons.person,
                            size: 60,
                            color: Colors.deepOrange,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildStaticInfo(Icons.person_outline, "Name", name),
                      const SizedBox(height: 20),
                      _buildStaticInfo(Icons.email_outlined, "Email", email),
                      const SizedBox(height: 20),
                      _buildEditableField(
                        Icons.phone_outlined,
                        "Phone",
                        _phoneController,
                      ),
                      const SizedBox(height: 20),
                      _buildEditableField(
                        Icons.location_on_outlined,
                        "Location",
                        _locationController,
                      ),
                      const SizedBox(height: 20),
                      _buildStaticInfo(
                        Icons.verified_user_outlined,
                        "Role",
                        role,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildStaticInfo(IconData icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.orange.shade700, size: 28),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.abel(
                  color: Colors.grey.shade700,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.abel(color: Colors.black87, fontSize: 17),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEditableField(
    IconData icon,
    String title,
    TextEditingController controller,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.orange.shade700, size: 28),
        const SizedBox(width: 16),
        Expanded(
          child: isEditing
              ? TextField(
                  controller: controller,
                  style: GoogleFonts.abel(
                    fontSize: 17,
                    color: Colors.deepOrange.shade900,
                  ),
                  decoration: InputDecoration(
                    labelText: title,
                    labelStyle: GoogleFonts.abel(color: Colors.orange.shade700),
                    floatingLabelStyle: GoogleFonts.abel(
                      color: Colors.deepOrange,
                    ),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.orange.shade200),
                    ),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.deepOrange,
                        width: 2,
                      ),
                    ),
                  ),
                  cursorColor: Colors.deepOrange,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.abel(
                        color: Colors.grey.shade700,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      controller.text.isEmpty ? 'N/A' : controller.text,
                      style: GoogleFonts.abel(
                        color: Colors.black87,
                        fontSize: 17,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
