import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:roadify/login.dart';
import 'package:roadify/page1.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class Registration extends StatefulWidget {
  const Registration({super.key});

  @override
  State<Registration> createState() => _RegistrationState();
}

class _RegistrationState extends State<Registration> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final emailtextcontroller = TextEditingController();
  final passtextcontroller = TextEditingController();
  final confirmPasstextcontroller = TextEditingController();
  final phonetextcontroller = TextEditingController();
  final locationController = TextEditingController();

  final List<String> _roles = ['Local', 'Higher Authorities'];
  String? _selectedRole;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _database = FirebaseDatabase.instance.ref();

  bool _isLoading = false;

  @override
  void dispose() {
    nameController.dispose();
    emailtextcontroller.dispose();
    passtextcontroller.dispose();
    confirmPasstextcontroller.dispose();
    phonetextcontroller.dispose();
    locationController.dispose();
    super.dispose();
  }

  void _registerUser() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        UserCredential userCredential = await _auth
            .createUserWithEmailAndPassword(
              email: emailtextcontroller.text.trim(),
              password: passtextcontroller.text.trim(),
            );

        if (userCredential.user != null) {
          String userId = userCredential.user!.uid;
          await _database.child('users').child(userId).set({
            'name': nameController.text.trim(),
            'email': emailtextcontroller.text.trim(),
            'phoneNumber': phonetextcontroller.text.trim(),
            'role': _selectedRole,
            'location': locationController.text.trim(),
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Registration successful!')),
            );

            Navigator.push(context, MaterialPageRoute(builder: (_) => Page2()));
          }
        }
      } on FirebaseAuthException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                e.message ?? "An unknown authentication error occurred.",
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('An unexpected error occurred: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 16),
          child: Center(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const Page2(),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_back),
                      ),
                    ],
                  ),
                  Image.asset("assets/images/logo.png", height: 150),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15.0),
                    child: Column(
                      children: [
                        Text(
                          "CREATE ACCOUNT",
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                            color: const Color.fromARGB(255, 255, 123, 0),
                          ),
                        ),
                        const SizedBox(height: 10),

                        TextFormField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            hintText: "Full Name",
                            prefixIcon: Icon(Icons.person),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your name';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),

                        TextFormField(
                          controller: emailtextcontroller,
                          decoration: const InputDecoration(
                            hintText: "E-mail Address",
                            prefixIcon: Icon(Icons.email),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your email';
                            }
                            if (!RegExp(r'\S+@\S+\.\S+').hasMatch(value)) {
                              return 'Please enter a valid email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),

                        TextFormField(
                          controller: phonetextcontroller,
                          decoration: const InputDecoration(
                            hintText: "Phone Number",
                            prefixIcon: Icon(Icons.phone),
                          ),
                          keyboardType: TextInputType.phone,
                          validator: (value) => (value == null || value.isEmpty)
                              ? 'Please enter your phone number'
                              : null,
                        ),
                        const SizedBox(height: 8),

                        TextFormField(
                          controller: locationController,
                          decoration: const InputDecoration(
                            hintText: "Location",
                            prefixIcon: Icon(Icons.person),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your loaction';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),

                        DropdownButtonFormField<String>(
                          dropdownColor: Colors.orange[300],
                          focusColor: Colors.orange[200],
                          decoration: InputDecoration(
                            hintText: 'Select Role',
                            hintStyle: GoogleFonts.abel(),
                            prefixIcon: const Icon(Icons.person_search),
                          ),
                          value: _selectedRole,
                          items: _roles
                              .map(
                                (role) => DropdownMenuItem(
                                  value: role,
                                  child: Text(role),
                                ),
                              )
                              .toList(),
                          onChanged: (newValue) =>
                              setState(() => _selectedRole = newValue),
                          validator: (value) => (value == null || value.isEmpty)
                              ? 'Please select a role'
                              : null,
                        ),
                        const SizedBox(height: 8),

                        TextFormField(
                          controller: passtextcontroller,
                          decoration: const InputDecoration(
                            hintText: "Create Password",
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          obscureText: true,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter a password';
                            }
                            if (value.length < 6) {
                              return 'Password must be at least 6 characters long';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),

                        TextFormField(
                          controller: confirmPasstextcontroller,
                          decoration: const InputDecoration(
                            hintText: "Confirm Password",
                            prefixIcon: Icon(Icons.lock),
                          ),
                          obscureText: true,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please confirm your password';
                            }
                            if (value != passtextcontroller.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        _isLoading
                            ? const CircularProgressIndicator()
                            : ElevatedButton(
                                onPressed: _registerUser,
                                style: ElevatedButton.styleFrom(
                                  elevation: 8,
                                  padding: const EdgeInsets.all(0),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  shadowColor: Colors.black26,
                                ),
                                child: Ink(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color.fromARGB(255, 255, 112, 30),
                                        Color.fromARGB(255, 255, 165, 63),
                                        Color.fromARGB(255, 253, 112, 30),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Container(
                                    width: 150,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                      horizontal: 20,
                                    ),
                                    child: Center(
                                      child: Text(
                                        "REGISTER",
                                        style: GoogleFonts.manrope(
                                          color: Colors.black,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                        InkWell(
                          child: const Text("Already have an account"),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const Login(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
