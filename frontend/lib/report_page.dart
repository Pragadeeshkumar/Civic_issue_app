import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'config.dart';

class ReportPage extends StatefulWidget {
  final String token;
  const ReportPage({super.key, required this.token});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage>
    with SingleTickerProviderStateMixin {
  CameraController? _cameraController;
  bool _cameraInitialized = false;
  File? _photoFile;

  final ImagePicker _picker = ImagePicker();

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;

  final TextEditingController _descriptionController = TextEditingController();

  String _recognizedText = '';

  LatLng? _autoLocation;
  LatLng? _manualLocation;

  bool _loadingLocation = true;

  final MapController _mapController = MapController();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _initCamera();
    _fetchLocation();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _descriptionController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isNotEmpty) {
        _cameraController =
            CameraController(cameras[0], ResolutionPreset.medium);
        await _cameraController!.initialize();
        setState(() => _cameraInitialized = true);
      }
    } catch (_) {
      // Handle or ignore
    }
  }

  Future<void> _fetchLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enable location services')),
        );
        throw Exception('Location services disabled');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission denied')),
          );
          throw Exception('Location permission denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permissions permanently denied, please enable in settings'),
          ),
        );
        throw Exception('Location permission permanently denied');
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 5),
      );
      
      final userLoc = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _autoLocation = userLoc;
        _manualLocation = userLoc;  // Initially set manual location to auto location
        _loadingLocation = false;
      });
      
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(userLoc, 16);
      });
    } catch (e) {
      print('Location error: $e');
      final fallbackLoc = LatLng(13.0827, 80.2707); // Chennai coordinates
      setState(() {
        _manualLocation = fallbackLoc;
        _loadingLocation = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not get current location')),
      );
      
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(fallbackLoc, 16);
      });
    }
  }

  Future<void> _takePhoto() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1600);
      if (picked != null) setState(() => _photoFile = File(picked.path));
    } catch (_) {}
  }

  Future<void> _pickFromGallery() async {
    try {
      final picked =
          await _picker.pickImage(source: ImageSource.gallery, maxWidth: 800);
      if (picked != null) setState(() => _photoFile = File(picked.path));
    } catch (_) {
      // Handle error
    }
  }

  Future<void> _toggleListening() async {
    if (!_isListening) {
      var available = await _speech.initialize();
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(onResult: (result) {
          setState(() {
            _recognizedText = result.recognizedWords;
            _descriptionController.text = _recognizedText;
            _descriptionController.selection = TextSelection.fromPosition(
              TextPosition(offset: _descriptionController.text.length),
            );
          });
        });
      }
    } else {
      _speech.stop();
      setState(() => _isListening = false);
    }
  }

  Future<void> _submitReport() async {
    final desc = _descriptionController.text.trim();
    if (desc.isEmpty || _photoFile == null || _manualLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please provide photo, description, and location')),
      );
      return;
    }

    final request = http.MultipartRequest(
        'POST', Uri.parse('${Configurl.apiBaseUrl}/api/reports'));
    request.headers['Authorization'] = 'Bearer ${widget.token}';
    request.fields['description'] = desc;
    request.fields['latitude'] = _manualLocation!.latitude.toString();
    request.fields['longitude'] = _manualLocation!.longitude.toString();
    request.files
        .add(await http.MultipartFile.fromPath('photo', _photoFile!.path));

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Submitting...')));

    try {
      final response = await request.send();
      final responseString = await response.stream.bytesToString();

      print('Submission response: $responseString'); // for debugging

      if (response.statusCode == 200 || response.statusCode == 201) {
        Navigator.of(context).pushReplacementNamed(
          '/success',
          arguments: {'token': widget.token},
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text('Failed to submit report (${response.statusCode})')));
      }
    } catch (e) {
      print('Error submitting report: $e');
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error submitting report')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Scaffold(
        appBar: AppBar(title: const Text('Report Issue')),
        body: _loadingLocation
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              height: 200,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: _photoFile == null
                                  ? const Center(child: Text('Tap a button below to add a photo'))
                                  : ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.file(_photoFile!, height: 200, fit: BoxFit.cover),
                                    ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                FilledButton.icon(
                                  onPressed: _takePhoto,
                                  icon: const Icon(Icons.camera_alt),
                                  label: const Text('Take Photo'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _pickFromGallery,
                                  icon: const Icon(Icons.photo_library),
                                  label: const Text('Pick From Gallery'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: _descriptionController,
                              maxLines: 3,
                              decoration: InputDecoration(
                                labelText: 'Describe the issue',
                                hintText: 'Pothole near 5th street, large and dangerous...',
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
                                  onPressed: _toggleListening,
                                  tooltip: 'Voice input',
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text('Tap on map to refine location', style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: SizedBox(
                                height: 220,
                                child: Stack(
                                  children: [
                                    FlutterMap(
                                      mapController: _mapController,
                                      options: MapOptions(
                                        initialCenter: _manualLocation ?? const LatLng(13.0827, 80.2707),
                                        initialZoom: 16,
                                        onTap: (tap, point) {
                                          setState(() => _manualLocation = point);
                                          _mapController.move(point, 16.0);
                                        },
                                      ),
                                      children: [
                                        TileLayer(
                                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                          userAgentPackageName: 'com.example.civic_app',
                                        ),
                                        MarkerLayer(
                                          markers: _manualLocation != null
                                              ? [
                                                  Marker(
                                                    point: _manualLocation!,
                                                    child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                                                  ),
                                                ]
                                              : [],
                                        ),
                                      ],
                                    ),
                                    if (_autoLocation != null)
                                      Positioned(
                                        right: 12,
                                        bottom: 12,
                                        child: FloatingActionButton.small(
                                          heroTag: 'my_loc',
                                          child: const Icon(Icons.my_location),
                                          onPressed: () {
                                            setState(() => _manualLocation = _autoLocation);
                                            _mapController.move(_autoLocation!, 16);
                                          },
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Hero(
                      tag: 'reportFAB',
                      child: FilledButton.icon(
                        onPressed: _submitReport,
                        icon: const Icon(Icons.send),
                        label: const Text('Submit Report'),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
