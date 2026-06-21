import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PinterestScreen extends StatefulWidget {
  const PinterestScreen({super.key});

  @override
  State<PinterestScreen> createState() => _PinterestScreenState();
}

class _PinterestScreenState extends State<PinterestScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';
  String _searchQuery = '';

  // Track saved/pinned items by their index or unique title
  final Set<String> _savedPinTitles = {};

  final List<String> _categories = [
    'All',
    'Recipes',
    'Decor',
    'Fashion',
    'Art',
  ];

  final List<PinItem> _pins = [
    const PinItem(
      title: 'Neon Bloom Abstract',
      imageUrl: 'https://images.unsplash.com/photo-1579783900882-c0d3dad7b119?w=500&q=80',
      height: 260,
      category: 'Art',
    ),
    const PinItem(
      title: 'Dark Roast & Croissant',
      imageUrl: 'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=500&q=80',
      height: 230,
      category: 'Recipes',
    ),
    const PinItem(
      title: 'Silk & Gold Wave',
      imageUrl: 'https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?w=500&q=80',
      height: 180,
      category: 'Art',
    ),
    const PinItem(
      title: 'Neo-Tokyo Midnight',
      imageUrl: 'https://images.unsplash.com/photo-1515621061946-eff1c2a352bd?w=500&q=80',
      height: 310,
      category: 'Fashion',
    ),
    const PinItem(
      title: 'Berry Chocolate Tart',
      imageUrl: 'https://images.unsplash.com/photo-1511018556340-d16986a1c194?w=500&q=80',
      height: 290,
      category: 'Recipes',
    ),
    const PinItem(
      title: 'Wabi-Sabi Lounge',
      imageUrl: 'https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?w=500&q=80',
      height: 220,
      category: 'Decor',
    ),
    const PinItem(
      title: 'Jungle Shadows',
      imageUrl: 'https://images.unsplash.com/photo-1502082553048-f009c37129b9?w=500&q=80',
      height: 240,
      category: 'Decor',
    ),
    const PinItem(
      title: 'Midnight Stealth Concept',
      imageUrl: 'https://images.unsplash.com/photo-1617788138017-80ad40651399?w=500&q=80',
      height: 280,
      category: 'Fashion',
    ),
    const PinItem(
      title: 'Rustic Artisan Sourdough',
      imageUrl: 'https://images.unsplash.com/photo-1549931319-a545dcf3bc73?w=500&q=80',
      height: 210,
      category: 'Recipes',
    ),
    const PinItem(
      title: 'Cosmic Dust Orbit',
      imageUrl: 'https://images.unsplash.com/photo-1506318137071-a8e063b4bec0?w=500&q=80',
      height: 200,
      category: 'Art',
    ),
    const PinItem(
      title: 'Brutalist Retreat',
      imageUrl: 'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=500&q=80',
      height: 270,
      category: 'Decor',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<PinItem> _getFilteredPins() {
    return _pins.where((pin) {
      final matchesCategory = _selectedCategory == 'All' || pin.category == _selectedCategory;
      final matchesSearch = _searchQuery.isEmpty || pin.title.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();
  }

  void _toggleSavePin(String title) {
    setState(() {
      if (_savedPinTitles.contains(title)) {
        _savedPinTitles.remove(title);
      } else {
        _savedPinTitles.add(title);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final filteredPins = _getFilteredPins();

    // Split filtered pins into two columns to build the staggered masonry layout
    final List<PinItem> leftColumnPins = [];
    final List<PinItem> rightColumnPins = [];

    for (int i = 0; i < filteredPins.length; i++) {
      if (i % 2 == 0) {
        leftColumnPins.add(filteredPins[i]);
      } else {
        rightColumnPins.add(filteredPins[i]);
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Pinterest Header: Search Input + Plus + Message actions
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C1C1E),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) {
                          setState(() {
                            _searchQuery = val;
                          });
                        },
                        style: GoogleFonts.lexend(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search',
                          hintStyle: GoogleFonts.lexend(
                            color: const Color(0xFF8E8E93),
                            fontSize: 14,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: Color(0xFF8E8E93),
                            size: 20,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Your boards coming soon!', style: GoogleFonts.lexend()),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(Icons.space_dashboard_rounded, color: Colors.white, size: 24),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),

            // 2. Categories Horizontal scroll bar
            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  final isSelected = _selectedCategory == cat;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedCategory = cat;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 8.0),
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white : const Color(0xFF1C1C1E),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        cat,
                        style: GoogleFonts.lexend(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected ? Colors.black : Colors.white70,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // 3. Staggered Masonry Grid Area
            Expanded(
              child: filteredPins.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.search_off_rounded, size: 48, color: Color(0xFF262629)),
                          const SizedBox(height: 8),
                          Text(
                            'No pins found',
                            style: GoogleFonts.lexend(color: Colors.white70, fontSize: 16),
                          ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              children: leftColumnPins.map((pin) => _buildPinCard(pin)).toList(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              children: rightColumnPins.map((pin) => _buildPinCard(pin)).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPinCard(PinItem pin) {
    final isSaved = _savedPinTitles.contains(pin.title);

    return Container(
      margin: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => _toggleSavePin(pin.title),
            child: Stack(
              children: [
                // Image container
                ClipRRect(
                  borderRadius: BorderRadius.circular(16.0),
                  child: Image.network(
                    pin.imageUrl,
                    height: pin.height,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        height: pin.height,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [const Color(0xFF1C1C1E), const Color(0xFF0D0D0F)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white30,
                            ),
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      // High quality placeholder card in case image load fails
                      return Container(
                        height: pin.height,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16.0),
                          gradient: LinearGradient(
                            colors: [const Color(0xFF2C2C2E), const Color(0xFF1C1C1E)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(color: Colors.white10, width: 0.5),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                pin.category == 'Recipes'
                                    ? Icons.restaurant_rounded
                                    : pin.category == 'Decor'
                                        ? Icons.home_work_rounded
                                        : pin.category == 'Fashion'
                                            ? Icons.style_rounded
                                            : Icons.brush_rounded,
                                color: Colors.white30,
                                size: 28,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                pin.category,
                                style: GoogleFonts.lexend(
                                  color: Colors.white38,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Save badge overlays on top
                Positioned(
                  top: 8,
                  right: 8,
                  child: AnimatedScale(
                    scale: isSaved ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 150),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE60023), // Pinterest Red
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Saved',
                        style: GoogleFonts.lexend(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Text(
              pin.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.lexend(
                color: Colors.white == null ? const Color(0xFFE5E5EA) : Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PinItem {
  final String title;
  final String imageUrl;
  final double height;
  final String category;

  const PinItem({
    required this.title,
    required this.imageUrl,
    required this.height,
    required this.category,
  });
}
