import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_editor_plus/image_editor_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:roadify/uploadpage.dart';

class CameraScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const CameraScreen({Key? key, required this.cameras}) : super(key: key);

  @override
  _CameraScreenState createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  Future<void>? _initializeControllerFuture;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    if (widget.cameras.isEmpty) {
      print("No cameras found");
      return;
    }
    CameraDescription selectedCamera;
    try {
      selectedCamera = widget.cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
      );
    } catch (e) {
      print("No front camera found, using first available camera.");
      selectedCamera = widget.cameras.first;
    }

    final cameraController = CameraController(
      selectedCamera,
      ResolutionPreset.medium,
    );

    _controller = cameraController;
    try {
      _initializeControllerFuture = cameraController.initialize();
      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print("Error initializing camera: $e");
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    final CameraController? cameraController = _controller;

    if (cameraController == null || !cameraController.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      cameraController.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  // --- 3. MOVED _determinePosition INSIDE THE CLASS ---
  Future<Position> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return Future.error(
        'Location permissions are permanently denied, we cannot request permissions.',
      );
    }
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.medium,
    );
  }

  // --- This is the correct _takePicture function ---
  Future<void> _takePicture() async {
    if (_controller == null || _initializeControllerFuture == null) {
      print("Error: Controller not initialized");
      return;
    }

    try {
      // 1. Request location permission and get position
      print("Getting location...");
      final Position position =
          await _determinePosition(); // Calls the function above
      print("Location found: ${position.latitude}, ${position.longitude}");

      // 2. Wait for camera to be ready
      await _initializeControllerFuture;

      // 3. Take the picture
      final XFile picture = await _controller!.takePicture();

      if (!mounted) return;

      // 4. Pass both image and location to the next screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DisplayPictureScreen(
            imagePath: picture.path,
            location: position, // Pass the location
          ),
        ),
      );
    } catch (e) {
      print("Error in _takePicture: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Take a picture')),
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          if (_controller != null && _controller!.value.isInitialized) {
            return CameraPreview(_controller!);
          } else if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(
              child: Text("Error initializing camera: ${snapshot.error}"),
            );
          } else {
            return const Center(child: Text("Camera not available"));
          }
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _takePicture, // This function now shows the result
        child: const Icon(Icons.camera_alt),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

// --- UPDATED DisplayPictureScreen WIDGET ---
class DisplayPictureScreen extends StatefulWidget {
  final String imagePath;
  final Position location; // <-- 4. FIXED: ADDED location

  const DisplayPictureScreen({
    Key? key,
    required this.imagePath,
    required this.location, // <-- 4. FIXED: ADDED location
  }) : super(key: key);

  @override
  State<DisplayPictureScreen> createState() => _DisplayPictureScreenState();
}

class _DisplayPictureScreenState extends State<DisplayPictureScreen> {
  late String _currentImagePath;

  @override
  void initState() {
    super.initState();
    _currentImagePath = widget.imagePath;
  }

  Future<void> _editImage() async {
    final imageBytes = await File(_currentImagePath).readAsBytes();

    final editedImageBytes = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ImageEditor(image: imageBytes)),
    );

    if (editedImageBytes != null) {
      final editedFile = File(_currentImagePath);
      await editedFile.writeAsBytes(editedImageBytes);
      setState(() {
        // Force reload of the image
      });
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Image edited!')));
    }
  }

  // --- 5. FIXED: REMOVED the duplicate _takePicture function from here ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Photo Preview'),
        actions: [
          IconButton(icon: const Icon(Icons.edit), onPressed: _editImage),
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () {
              // --- 6. FIXED: Pass both path and location ---
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => UploadPage(
                    imagePath: _currentImagePath,
                    location: widget.location, // Pass the location
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: Image.file(
          File(_currentImagePath),
          key: ValueKey(_currentImagePath),
        ),
      ),
    );
  }
}
