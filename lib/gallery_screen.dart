import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:path_provider/path_provider.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  bool _loading = true;
  bool _hasPermission = false;
  List<AssetEntity> _assets = [];
  String _activeSegment = 'All'; // 'Years', 'Months', 'Days', 'All'
  final Map<String, Uint8List> _thumbnailCache = {};
  
  // Mock image URLs for premium SwiftUI visual fallback
  final List<String> _mockImages = [
    'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=400&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=400&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1513829096999-4978602297a7?w=400&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1476514525535-07fb3b4ae5f1?w=400&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1492691527719-9d1e07e534b4?w=400&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=400&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1520250497591-112f2f40a3f4?w=400&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1447752875215-b2761acb3c5d?w=400&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?w=400&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1501854140801-50d01698950b?w=400&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1441974231531-c6227db76b6e?w=400&auto=format&fit=crop&q=80',
  ];

  @override
  void initState() {
    super.initState();
    _requestGalleryPermission();
  }

  Future<void> _requestGalleryPermission() async {
    try {
      final PermissionState state = await PhotoManager.requestPermissionExtend();
      if (state == PermissionState.authorized || state == PermissionState.limited) {
        setState(() {
          _hasPermission = true;
        });
        await _loadGalleryPhotos();
      } else {
        setState(() {
          _hasPermission = false;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error requesting permission: $e');
      setState(() {
        _hasPermission = false;
        _loading = false;
      });
    }
  }

  Future<void> _loadGalleryPhotos() async {
    try {
      final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
      );
      if (albums.isNotEmpty) {
        final List<AssetEntity> photos = await albums[0].getAssetListRange(
          start: 0,
          end: 120, // Load first 120 photos for SwiftUI performance
        );
        setState(() {
          _assets = photos;
          _loading = false;
        });
      } else {
        setState(() {
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading photos: $e');
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _selectRealPhoto(AssetEntity asset) async {
    setState(() {
      _loading = true;
    });
    try {
      final File? file = await asset.file;
      if (file != null && mounted) {
        Navigator.pop(context, file);
      } else {
        _showError('Could not load original image file.');
      }
    } catch (e) {
      _showError('Error reading photo: $e');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _selectMockImage(int index) async {
    setState(() {
      _loading = true;
    });
    try {
      // Load one of our beautiful offline assets to ensure absolute stability
      final assetPath = index % 2 == 0 
          ? 'assets/images/pose.png' 
          : 'assets/images/viewfinder_moody_scene.png';
      
      final byteData = await rootBundle.load(assetPath);
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/gallery_selected_${index}_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes));
      
      if (mounted) {
        Navigator.pop(context, file);
      }
    } catch (e) {
      _showError('Failed to load sample image: $e');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.lexend(color: Colors.white)),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showMockData = !_hasPermission || _assets.isEmpty;
    final totalPhotos = showMockData ? _mockImages.length : _assets.length;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leadingWidth: 80,
        leading: TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          child: Text(
            'Cancel',
            style: GoogleFonts.lexend(
              color: const Color(0xFF007AFF), // iOS standard blue
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        title: Text(
          'Library',
          style: GoogleFonts.lexend(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () {},
            child: Text(
              'Select',
              style: GoogleFonts.lexend(
                color: const Color(0xFF007AFF),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. SwiftUI Segment Control
              _buildSegmentControl(),
              
              // Helper info banner for mockup / permission notice
              if (showMockData)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1C1E),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, color: Color(0xFF007AFF), size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            !_hasPermission 
                              ? 'Access denied. Displaying sample library.' 
                              : 'Library empty. Displaying sample library.',
                            style: GoogleFonts.lexend(
                              color: Colors.grey.shade400,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // 2. Photos Grid
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(color: Color(0xFF007AFF)),
                      )
                    : GridView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.all(4),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 2,
                          mainAxisSpacing: 2,
                          childAspectRatio: 1.0,
                        ),
                        itemCount: totalPhotos,
                        itemBuilder: (context, index) {
                          if (showMockData) {
                            return GestureDetector(
                              onTap: () => _selectMockImage(index),
                              child: Container(
                                color: const Color(0xFF1C1C1E),
                                child: Image.network(
                                  _mockImages[index],
                                  fit: BoxFit.cover,
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return const Center(
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 1.5,
                                          color: Colors.white24,
                                        ),
                                      ),
                                    );
                                  },
                                  errorBuilder: (context, error, stackTrace) {
                                    return Center(
                                      child: Icon(
                                        Icons.image_outlined,
                                        color: Colors.grey.shade700,
                                        size: 24,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          } else {
                            final asset = _assets[index];
                            return GalleryThumbnail(
                              asset: asset,
                              cache: _thumbnailCache,
                              onTap: () => _selectRealPhoto(asset),
                            );
                          }
                        },
                      ),
              ),
              
              // Bottom bar margin
              const SizedBox(height: 70),
            ],
          ),
          
          // 3. iOS Bottom Blur Tab Bar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildBottomTabBar(totalPhotos),
          ),
        ],
      ),
    );
  }

  // SwiftUI Styled Segmented Control
  Widget _buildSegmentControl() {
    final segments = ['Years', 'Months', 'Days', 'All'];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: segments.map((seg) {
          final isSelected = _activeSegment == seg;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _activeSegment = seg;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF636366) : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Center(
                  child: Text(
                    seg,
                    style: GoogleFonts.lexend(
                      color: isSelected ? Colors.white : Colors.grey.shade400,
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // SwiftUI iOS Bottom TabBar with glassmorphism layout
  Widget _buildBottomTabBar(int photoCount) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F10).withValues(alpha: 0.85),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Text(
              '$photoCount Photos',
              style: GoogleFonts.lexend(
                color: Colors.grey.shade400,
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildTabItem(Icons.photo_library_rounded, 'Library', true),
                _buildTabItem(Icons.favorite_rounded, 'For You', false),
                _buildTabItem(Icons.folder_copy_rounded, 'Albums', false),
                _buildTabItem(Icons.search_rounded, 'Search', false),
              ],
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _buildTabItem(IconData icon, String label, bool active) {
    final activeColor = const Color(0xFF007AFF);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: active ? activeColor : const Color(0xFF8E8E93),
            size: 22,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: GoogleFonts.lexend(
              color: active ? activeColor : const Color(0xFF8E8E93),
              fontSize: 10,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class GalleryThumbnail extends StatefulWidget {
  final AssetEntity asset;
  final Map<String, Uint8List> cache;
  final VoidCallback onTap;

  const GalleryThumbnail({
    super.key,
    required this.asset,
    required this.cache,
    required this.onTap,
  });

  @override
  State<GalleryThumbnail> createState() => _GalleryThumbnailState();
}

class _GalleryThumbnailState extends State<GalleryThumbnail> {
  Uint8List? _bytes;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant GalleryThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset.id != widget.asset.id) {
      _loadThumbnail();
    }
  }

  Future<void> _loadThumbnail() async {
    if (widget.cache.containsKey(widget.asset.id)) {
      if (mounted) {
        setState(() {
          _bytes = widget.cache[widget.asset.id];
        });
      }
      return;
    }

    if (_loading) return;
    _loading = true;

    try {
      final bytes = await widget.asset.thumbnailData;
      if (bytes != null) {
        widget.cache[widget.asset.id] = bytes;
        if (mounted) {
          setState(() {
            _bytes = bytes;
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading thumbnail: $e');
    } finally {
      _loading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        color: const Color(0xFF1C1C1E),
        child: _bytes != null
            ? Image.memory(
                _bytes!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              )
            : const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: Colors.white24,
                  ),
                ),
              ),
      ),
    );
  }
}
