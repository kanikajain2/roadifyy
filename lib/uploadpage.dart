import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:path/path.dart' as p;
import 'dart:convert';

class UploadPage extends StatefulWidget {
  final String imagePath;
  final Position location;

  const UploadPage({Key? key, required this.imagePath, required this.location})
    : super(key: key);

  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage> {
  final DatabaseReference _databaseRef = FirebaseDatabase.instance.ref('posts');
  final TextEditingController _captionController = TextEditingController();

  bool _isUploading = false;
  String? _address;

  @override
  void initState() {
    super.initState();
    _getPreciseLocation();
  }

  // 📍 Get highly accurate location + reverse geocode
  Future<void> _getPreciseLocation() async {
    try {
      // Ask for high accuracy location
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
      );

      // Get human-readable address
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        setState(() {
          _address =
              "${place.name}, ${place.street}, ${place.subLocality}, ${place.locality}, ${place.administrativeArea}, ${place.country}";
        });
      } else {
        setState(() => _address = "Address not found");
      }
    } catch (e) {
      setState(() => _address = "Error fetching location: $e");
    }
  }

  Future<void> _uploadImage() async {
    if (_captionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a caption before uploading.'),
        ),
      );
      return;
    }

    setState(() => _isUploading = true);

    try {
      File imageFile = File(widget.imagePath);

      const cloudName = "dxe2lp4t0";
      const uploadPreset = "roadify";
      final url = Uri.parse(
        "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
      );

      var request = http.MultipartRequest('POST', url);
      request.fields['upload_preset'] = uploadPreset;
      request.files.add(
        await http.MultipartFile.fromPath('file', imageFile.path),
      );

      var response = await request.send();
      final resString = await response.stream.bytesToString();
      final resData = json.decode(resString);

      if (response.statusCode != 200) {
        throw Exception("Cloudinary upload failed: ${resData['error']}");
      }

      String imageUrl = resData['secure_url'];
      String? postId = _databaseRef.push().key;
      if (postId == null) throw Exception("Could not create post key");

      Map<String, dynamic> postData = {
        'imageUrl': imageUrl,
        'caption': _captionController.text.trim(),
        'latitude': widget.location.latitude,
        'longitude': widget.location.longitude,
        'address': _address ?? "Unknown Location",
        'timestamp': ServerValue.timestamp,
      };

      await _databaseRef.child(postId).set(postData);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upload Complete & Post Created!')),
      );

      Navigator.pop(context);
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error uploading image: $e')));
    } finally {
      setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Upload')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Add a Caption & Upload',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 20),

                Image.file(File(widget.imagePath), height: 300),
                const SizedBox(height: 20),

                if (_address != null)
                  Text(
                    '📍 $_address',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  )
                else
                  const CircularProgressIndicator(),
                const SizedBox(height: 20),

                TextField(
                  controller: _captionController,
                  decoration: const InputDecoration(
                    labelText: 'Caption',
                    hintText: 'Write something about this photo...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 20),

                if (_isUploading)
                  const Column(
                    children: [
                      Text('Uploading to Cloudinary...'),
                      SizedBox(height: 10),
                      LinearProgressIndicator(),
                    ],
                  )
                else
                  ElevatedButton.icon(
                    icon: const Icon(Icons.cloud_upload),
                    label: const Text('Upload to Cloudinary'),
                    onPressed: _uploadImage,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
