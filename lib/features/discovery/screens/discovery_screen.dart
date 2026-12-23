import 'dart:ui';
import 'package:roam_campus_connect/features/discovery/services/story_service.dart';
import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roam_campus_connect/features/discovery/screens/instants_camera_screen.dart';

class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({super.key});

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  final PageController _storyController = PageController();

  final Map<int, int> _currentImage = {};

  final StoryService _storyService = StoryService();

  List<Map<String, dynamic>> _stories = [];

  bool _isLoadingStories = true;
  bool _isPublishingStory = false;
  String? _storyLoadError;

  @override
  void initState() {
    super.initState();
    _loadStories();
  }

  Future<void> _loadStories() async {
    if (mounted) {
      setState(() {
        _isLoadingStories = true;
        _storyLoadError = null;
      });
    }

    try {
      final stories = await _storyService.fetchActiveStories();

      if (!mounted) return;

      setState(() {
        _stories = stories;
        _currentImage.clear();
        _storyLoadError = null;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _storyController.hasClients) {
          _storyController.jumpToPage(0);
        }
      });
    } catch (error) {
      debugPrint('Loading stories failed: $error');

      if (!mounted) return;

      setState(() {
        _storyLoadError = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingStories = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _storyController.dispose();
    super.dispose();
  }

  // OPEN CUSTOM CAMERA
  Future<void> _openCamera() async {
    if (_isPublishingStory) return;

    final photos = await Navigator.push<List<XFile>>(
      context,
      MaterialPageRoute(
        builder: (_) => const InstantsCameraScreen(),
      ),
    );

    if (!mounted || photos == null || photos.isEmpty) return;

    setState(() {
      _isPublishingStory = true;
    });

    try {
      await _storyService.publishPhotos(photos);

      await _loadStories();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your story is live!'),
        ),
      );
    } catch (error) {
      debugPrint('Story publishing failed: $error');

      if (!mounted) return;

      final message = error.toString().contains('DAILY_STORY_LIMIT')
          ? "You've reached today's 4-photo story limit."
          : 'Could not publish your story. Please try again.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPublishingStory = false;
        });
      }
    }
  }

  // NEXT STORY IMAGE
  void _nextImage(int studentIndex) {
    if (studentIndex >= _stories.length) return;

    final images = _stories[studentIndex]['images'] as List<dynamic>;
    final current = _currentImage[studentIndex] ?? 0;

    if (current < images.length - 1) {
      setState(() {
        _currentImage[studentIndex] = current + 1;
      });
    } else if (studentIndex < _stories.length - 1) {
      _storyController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  // PREVIOUS STORY IMAGE
  void _previousImage(int studentIndex) {
    if (studentIndex < 0 || studentIndex >= _stories.length) return;

    final current = _currentImage[studentIndex] ?? 0;

    if (current > 0) {
      setState(() {
        _currentImage[studentIndex] = current - 1;
      });
    } else if (studentIndex > 0) {
      final previousImages =
          _stories[studentIndex - 1]['images'] as List<dynamic>;

      setState(() {
        _currentImage[studentIndex - 1] = previousImages.length - 1;
      });

      _storyController.previousPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090A0B),
      body: SafeArea(
        child: Padding(
          // Reserve space for the floating glass navigation.
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 108),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),

              const SizedBox(height: 20),

              // IMMERSIVE STORY FEED
              Expanded(
                child: _buildStoryFeed(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // HEADER
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ROAM',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 3,
                color: Color(0xFF999DA1),
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Discover',
              style: TextStyle(
                fontSize: 29,
                fontWeight: FontWeight.w700,
                letterSpacing: -1,
                color: Color(0xFFF4F4F4),
              ),
            ),
          ],
        ),

        // HEADER ACTIONS
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // PRIMARY ADD STORY BUTTON
            _buildCameraButton(),
          ],
        ),
      ],
    );
  }

  // GLASS ICON BUTTON
  Widget _buildGlassIconButton({
    required IconData icon,
    required VoidCallback onTap,
    double size = 43,
  }) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 20,
          sigmaY: 20,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
              child: Icon(
                icon,
                color: const Color(0xFFE8E8E8),
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ADD STORY CAMERA BUTTON
  Widget _buildCameraButton() {
    return Tooltip(
      message: 'Add to your story',
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 22,
            sigmaY: 22,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _openCamera,
              customBorder: const CircleBorder(),
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.19),
                      Colors.white.withValues(alpha: 0.07),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.30),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: _isPublishingStory
                    ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.add_a_photo_outlined,
                        color: Colors.white,
                        size: 22,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // STORY FEED
  Widget _buildStoryFeed() {
    if (_isLoadingStories) {
      return const Center(
        child: CircularProgressIndicator(
          color: Colors.white,
          strokeWidth: 2,
        ),
      );
    }

    if (_storyLoadError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 38,
              color: Color(0xFF858A8F),
            ),
            const SizedBox(height: 12),
            const Text(
              'Could not load stories',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _loadStories,
              child: const Text(
                'Try again',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }

    if (_stories.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.camera_alt_outlined,
              size: 42,
              color: Color(0xFF74797E),
            ),
            const SizedBox(height: 14),
            const Text(
              'Nothing happening yet',
              style: TextStyle(
                color: Color(0xFFF0F0F0),
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Be the first to share a campus moment.',
              style: TextStyle(
                color: Color(0xFF858A8F),
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: PageView.builder(
        controller: _storyController,
        scrollDirection: Axis.vertical,
        itemCount: _stories.length,
        itemBuilder: (context, index) {
          return _buildStudentStories(
            _stories[index],
            index,
          );
        },
      ),
    );
  }

  // STUDENT STORY
  Widget _buildStudentStories(
    Map<String, dynamic> student,
    int studentIndex,
  ) {
    final images = student['images'] as List<dynamic>;
    final imageIndex = _currentImage[studentIndex] ?? 0;
    final image = images[imageIndex];

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            if (details.localPosition.dx < constraints.maxWidth / 2) {
              _previousImage(studentIndex);
            } else {
              _nextImage(studentIndex);
            }
          },
          child: _buildStoryImage(
            student,
            image,
            imageIndex,
            images.length,
          ),
        );
      },
    );
  }

  // STORY IMAGE
  Widget _buildStoryImage(
    Map<String, dynamic> student,
    Map<String, dynamic> image,
    int imageIndex,
    int totalImages,
  ) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // FULL-COLOUR PHOTO
        Image.network(
          image['image'] as String,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) {
            return Container(
              color: const Color(0xFF202326),
              child: const Icon(
                Icons.image_outlined,
                size: 60,
                color: Color(0xFF858A8F),
              ),
            );
          },
        ),

        // STORY GRADIENT
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x88000000),
                Colors.transparent,
                Color(0xAA000000),
              ],
              stops: [0, 0.42, 1],
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // PROGRESS BARS
              Row(
                children: List.generate(
                  totalImages,
                  (i) => Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 2,
                      ),
                      decoration: BoxDecoration(
                        color: i <= imageIndex
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 17),

              // STUDENT DETAILS
              Row(
                children: [
                  Text(
                    student['name'] as String,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      student['department'] as String,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    image['time'] as String? ?? '',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),

              const Spacer(),

              // CAPTION
              Text(
                image['caption'] as String,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                '${imageIndex + 1} / $totalImages',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
