import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notificationsEnabled = true;

  void _showUpgradeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF1C1C1E),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Bottom sheet handle indicator
              Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
              const SizedBox(height: 24),
              
              // Diamond icon / Logo
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF2C2C2E),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white10),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFFFFD60A),
                  size: 40,
                ),
              ),
              const SizedBox(height: 16),
              
              Text(
                'Unlock Pro Membership',
                style: GoogleFonts.lexend(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Get unlimited premium access with all features',
                textAlign: TextAlign.center,
                style: GoogleFonts.lexend(
                  fontSize: 14,
                  color: const Color(0xFF8E8E93),
                ),
              ),
              const SizedBox(height: 24),
              
              // Premium feature list
              _buildFeatureItem(Icons.face_retouching_natural_rounded, 'Full-body AI avatars & styles'),
              _buildFeatureItem(Icons.style_rounded, 'Advanced high-fidelity try-ons'),
              _buildFeatureItem(Icons.all_inclusive_rounded, 'Unlimited daily look generations'),
              _buildFeatureItem(Icons.flash_on_rounded, 'Priority ultra-fast server processing'),
              
              const SizedBox(height: 28),
              
              // Plan choice box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF2C2C2E),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFFD60A).withValues(alpha: 0.5), width: 1.5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Yearly Access',
                          style: GoogleFonts.lexend(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Save 50% vs monthly',
                          style: GoogleFonts.lexend(
                            fontSize: 12,
                            color: const Color(0xFFFFD60A),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '\$59.99/year',
                          style: GoogleFonts.lexend(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '\$4.99/mo equivalent',
                          style: GoogleFonts.lexend(
                            fontSize: 11,
                            color: const Color(0xFF8E8E93),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Purchase Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Thank you! Purchase is processing...', style: GoogleFonts.lexend()),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: Colors.green[800],
                      ),
                    );
                  },
                  child: Text(
                    'Continue',
                    style: GoogleFonts.lexend(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Restore Purchases',
                  style: GoogleFonts.lexend(
                    color: const Color(0xFF8E8E93),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFeatureItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFFFD60A), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.lexend(
                color: Colors.white == null ? const Color(0xFFE5E5EA) : Colors.white,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Column(
            children: [
              // 1. Header: App Name ("closetly")
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Text(
                    'closetly',
                    style: GoogleFonts.lexend(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // 2. Profile Details (Centered)
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 86,
                      height: 86,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white12, width: 1),
                      ),
                      child: ClipOval(
                        child: Image.network(
                          'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150&q=80',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: const Color(0xFF1C1C1E),
                              child: const Icon(Icons.person_rounded, color: Colors.white54, size: 40),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Eugenia Babajanyan',
                      style: GoogleFonts.lexend(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'eugenia.bj@gmail.com',
                      style: GoogleFonts.lexend(
                        fontSize: 12,
                        color: const Color(0xFF8E8E93),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 3. Upgrade to Pro Metallic Banner
              GestureDetector(
                onTap: () => _showUpgradeSheet(context),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF14223A),
                        Color(0xFF0C1422),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: const Color(0xFF1F355C),
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Upgrade to Pro',
                              style: GoogleFonts.lexend(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Unlock full-body AI avatar, advanced try-on and unlimited looks',
                              style: GoogleFonts.lexend(
                                color: const Color(0xFF8E8E93),
                                fontSize: 11,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white12, width: 0.8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.arrow_upward_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Upgrade',
                              style: GoogleFonts.lexend(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 4. iOS Settings Group 1: Mode, Language, Notifications
              _buildIOSGroup([
                _buildIOSRowItem(
                  icon: Icons.wb_sunny_outlined,
                  title: 'Mode',
                  trailingText: 'System',
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Theme mode coming soon!', style: GoogleFonts.lexend())),
                    );
                  },
                ),
                _buildIOSRowItem(
                  icon: Icons.language_rounded,
                  title: 'Language',
                  trailingText: 'English',
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Language selection coming soon!', style: GoogleFonts.lexend())),
                    );
                  },
                ),
                _buildIOSRowItemWithWidget(
                  icon: Icons.notifications_none_rounded,
                  title: 'Notifications',
                  widget: Switch.adaptive(
                    value: _notificationsEnabled,
                    activeColor: Colors.green,
                    onChanged: (val) {
                      setState(() {
                        _notificationsEnabled = val;
                      });
                    },
                  ),
                ),
              ]),
              const SizedBox(height: 16),

              // 5. iOS Settings Group 2: Rate Us, Help, Share
              _buildIOSGroup([
                _buildIOSRowItem(
                  icon: Icons.star_outline_rounded,
                  title: 'Rate Us',
                  onTap: () {},
                ),
                _buildIOSRowItem(
                  icon: Icons.help_outline_rounded,
                  title: 'Help Center',
                  onTap: () {},
                ),
                _buildIOSRowItem(
                  icon: Icons.share_outlined,
                  title: 'Share',
                  onTap: () {},
                ),
              ]),
              const SizedBox(height: 16),

              // 6. iOS Settings Group 3: About, Terms, Privacy
              _buildIOSGroup([
                _buildIOSRowItem(
                  icon: Icons.info_outline_rounded,
                  title: 'About Closetly',
                  onTap: () {},
                ),
                _buildIOSRowItem(
                  icon: Icons.gavel_rounded,
                  title: 'Terms of Service',
                  onTap: () {},
                ),
                _buildIOSRowItem(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  onTap: () {},
                ),
              ]),
              const SizedBox(height: 32),

              // 7. Delete Account Button (Dark background, red text, red boundaries)
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D0D0F),
                    side: const BorderSide(color: Color(0xFFFF453A), width: 1.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        backgroundColor: const Color(0xFF1C1C1E),
                        title: Text(
                          'Delete Account',
                          style: GoogleFonts.lexend(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        content: Text(
                          'Are you sure you want to delete your account? This action is permanent.',
                          style: GoogleFonts.lexend(color: const Color(0xFF8E8E93)),
                        ),
                        actions: [
                          TextButton(
                            child: Text('Cancel', style: GoogleFonts.lexend(color: Colors.blueAccent)),
                            onPressed: () => Navigator.pop(context),
                          ),
                          TextButton(
                            child: Text('Delete', style: GoogleFonts.lexend(color: Colors.redAccent)),
                            onPressed: () {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Account deletion requested.', style: GoogleFonts.lexend()),
                                  behavior: SnackBarBehavior.floating,
                                  backgroundColor: Colors.red[800],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                  child: Text(
                    'Delete Account',
                    style: GoogleFonts.lexend(
                      color: const Color(0xFFFF453A),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 8. Log Out Button (Solid Red)
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF453A),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Logging out...', style: GoogleFonts.lexend()),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: Text(
                    'Log Out',
                    style: GoogleFonts.lexend(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  // Helper builder for iOS grouped table container
  Widget _buildIOSGroup(List<Widget> children) {
    List<Widget> splitChildren = [];
    for (int i = 0; i < children.length; i++) {
      splitChildren.add(children[i]);
      if (i < children.length - 1) {
        splitChildren.add(
          Padding(
            padding: const EdgeInsets.only(left: 48.0),
            child: Container(
              height: 0.5,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
        );
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D0F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.04),
          width: 0.5,
        ),
      ),
      child: Column(
        children: splitChildren,
      ),
    );
  }

  // Row item with trailing text + chevron
  Widget _buildIOSRowItem({
    required IconData icon,
    required String title,
    String? trailingText,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF8E8E93), size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.lexend(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText,
                style: GoogleFonts.lexend(
                  color: const Color(0xFF8E8E93),
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 4),
            ],
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF48484A),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // Row item with custom widget (e.g. Switch)
  Widget _buildIOSRowItemWithWidget({
    required IconData icon,
    required String title,
    required Widget widget,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF8E8E93), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.lexend(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          widget,
        ],
      ),
    );
  }
}
