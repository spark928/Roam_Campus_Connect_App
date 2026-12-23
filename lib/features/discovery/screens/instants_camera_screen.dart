import 'dart:io';

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

class InstantsCameraScreen extends StatefulWidget {
  const InstantsCameraScreen({super.key});

  @override
  State<InstantsCameraScreen> createState() => _InstantsCameraScreenState();
}

class _InstantsCameraScreenState extends State<InstantsCameraScreen> {
  String? _cameraError;
  CameraController? _controller;

  List<CameraDescription> _cameras = [];
  final List<XFile> _capturedPhotos = [];

  int _cameraIndex = 0;
  FlashMode _flashMode = FlashMode.off;

  bool _isCameraReady = false;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      debugPrint('STEP 1: Finding cameras');

      _cameras = await availableCameras();

      debugPrint('STEP 2: Found ${_cameras.length} cameras');

      if (_cameras.isEmpty) {
        throw Exception('No cameras detected');
      }

      final backIndex = _cameras.indexWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
      );

      _cameraIndex = backIndex == -1 ? 0 : backIndex;

      await _startCamera();
    } catch (e, stackTrace) {
      debugPrint('CAMERA ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _cameraError = e.toString();
        _isCameraReady = false;
      });
    }
  }

  Future<void> _startCamera() async {
    debugPrint('STEP 3: Starting camera');

    final oldController = _controller;
    _controller = null;

    if (oldController != null) {
      await oldController.dispose();
    }

    final controller = CameraController(
      _cameras[_cameraIndex],
      ResolutionPreset.medium,
      enableAudio: false,
    );

    _controller = controller;

    await controller.initialize().timeout(
      const Duration(seconds: 15),
    );

    debugPrint('STEP 4: Camera initialized');

    if (!mounted) return;

    setState(() {
      _isCameraReady = true;
      _cameraError = null;
    });
  }

  Future<void> _takePhoto() async {
    if (!_isCameraReady ||
        _controller == null ||
        _isCapturing ||
        _capturedPhotos.length >= 4) {
      return;
    }
    setState(() => _isCapturing = true);

    try {
      final photo = await _controller!.takePicture();

      if (!mounted) return;

      setState(() {
        _capturedPhotos.add(photo);
      });
    } catch (e) {
      debugPrint('PHOTO CAPTURE ERROR: $e');
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isCapturing) return;

    setState(() {
      _isCameraReady = false;
      _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    });

    try {
      await _startCamera();
    } catch (e) {
      debugPrint('CAMERA SWITCH ERROR: $e');
    }
  }

  Future<void> _toggleFlash() async {
    if (_controller == null || !_isCameraReady) return;

    final newMode = _flashMode == FlashMode.off
        ? FlashMode.always
        : FlashMode.off;

    try {
      await _controller!.setFlashMode(newMode);

      if (!mounted) return;

      setState(() {
        _flashMode = newMode;
      });
    } catch (e) {
      debugPrint('FLASH ERROR: $e');
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _capturedPhotos.removeAt(index);
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Live camera preview
          if (_isCameraReady && _controller != null)
            CameraPreview(_controller!)
          else
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _cameraError ?? 'Starting camera...',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),

          // Camera controls
          SafeArea(
            child: Column(
              children: [
                // Top controls
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _circleButton(
                        icon: Icons.close,
                        onTap: () => Navigator.pop(context),
                      ),
                      Text(
                        'INSTANTS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3,
                        ),
                      ),
                      _circleButton(
                        icon: _flashMode == FlashMode.off
                            ? Icons.flash_off
                            : Icons.flash_on,
                        onTap: _toggleFlash,
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Captured photo thumbnails
                if (_capturedPhotos.isNotEmpty)
                  SizedBox(
                    height: 78,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                      ),
                      scrollDirection: Axis.horizontal,
                      itemCount: _capturedPhotos.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        return Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(_capturedPhotos[index].path),
                                width: 62,
                                height: 72,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 2,
                              right: 2,
                              child: GestureDetector(
                                onTap: () => _removePhoto(index),
                                child: const CircleAvatar(
                                  radius: 10,
                                  backgroundColor: Colors.black87,
                                  child: Icon(
                                    Icons.close,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                const SizedBox(height: 16),

                // Bottom controls
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Switch camera
                      SizedBox(
                        width: 65,
                        child: _circleButton(
                          icon: Icons.flip_camera_ios,
                          onTap: _switchCamera,
                        ),
                      ),

                      // Shutter
                      GestureDetector(
                        onTap: _takePhoto,
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white,
                              width: 4,
                            ),
                          ),
                          child: Center(
                            child: Container(
                              width: 60,
                              height: 60,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: _isCapturing
                                  ? const Padding(
                                      padding: EdgeInsets.all(18),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),

                      // Publish button
                      SizedBox(
                        width: 75,
                        child: _capturedPhotos.isEmpty
                            ? const SizedBox()
                            : GestureDetector(
                                onTap: () {
                                  Navigator.pop(context, _capturedPhotos);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDCE9DD),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text(
                                    'Post',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Color(0xFF354B3A),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.35),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 21,
        ),
      ),
    );
  }
}
