import 'dart:ui';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../services/blog_service.dart';
import '../services/toast_service.dart';
import '../widgets/admin_notifications.dart';
import '../widgets/blog_action_bar.dart';
import '../widgets/quill_utility.dart';
import 'add_blog_page.dart';
import 'profile_page.dart';
import 'admin_dashboard_page.dart';
import 'blog_detail_page.dart';
import 'edit_blog_page.dart';
import '../auth/login_page.dart';
import 'settings_page.dart';

class HomePage extends StatefulWidget {
  final String role;
  final String email;

  const HomePage({
    super.key,
    required this.role,
    required this.email,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  final BlogService blogService = BlogService();
  late bool isAdmin;
  final ScrollController _scrollController = ScrollController();
  String _searchQuery = "";
  String _selectedCategory = "All";
  final List<String> _categories = ["All", "Technology", "Design", "Product", "Engineering", "Business"];

  bool _isSearchHovered = false;
  final FocusNode _searchFocusNode = FocusNode();
  final Map<String, bool> _chipHoverStates = {};
  bool _isSidebarOpen = true;
  bool _isSurprising = false;

  late Stream<QuerySnapshot> _blogsStream;
  Stream<DocumentSnapshot>? _userStream;

  // Premium Animation Controller
  late AnimationController _entranceController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    isAdmin = widget.role == 'admin';
    _searchFocusNode.addListener(() {
      setState(() {});
    });

    _blogsStream = blogService.getBlogs();
    
    if (widget.role != 'guest' && FirebaseAuth.instance.currentUser != null) {
      _userStream = FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser!.uid)
          .snapshots();
    }

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.1, 0.7, curve: Curves.easeOutCubic),
    ));

    _entranceController.forward();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchFocusNode.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _deleteBlog(String blogId) async {
    try {
      await blogService.deleteBlog(blogId);
      if (!mounted) return;
      ToastService.show(
        context,
        message: 'Story deleted',
        icon: Icons.delete_outline_rounded
      );
    } catch (e) {
      if (!mounted) return;
      ToastService.show(
        context,
        message: 'Error: $e',
        icon: Icons.error_outline_rounded
      );
    }
  }

  Future<void> _navigateToRandomStory() async {
    setState(() => _isSurprising = true);
    try {
      final snapshot = await blogService.fetchBlogs();
      final docs = snapshot.docs.where((doc) {
        final status = (doc.data() as Map<String, dynamic>)['status'];
        return status == 'published' || status == 'approved';
      }).toList();

      if (docs.isEmpty) {
        if (mounted) {
          ToastService.show(context, message: 'No stories found yet!', icon: Icons.info_outline_rounded);
        }
      } else {
        final randomIdx = Random().nextInt(docs.length);
        final randomDoc = docs[randomIdx];
        final data = randomDoc.data() as Map<String, dynamic>;

        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BlogDetailPage(
                blogId: randomDoc.id,
                title: data['title'] ?? '',
                content: data['content'] ?? '',
                authorEmail: data['author'] ?? '',
                imageUrl: data['imageUrl'],
                isAdmin: isAdmin,
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ToastService.show(context, message: 'Something went wrong', icon: Icons.error_outline_rounded);
      }
    } finally {
      if (mounted) setState(() => _isSurprising = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = MediaQuery.of(context).size.width > 1100;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: !isDesktop ? _buildAppBar(theme) : null,
      drawer: !isDesktop ? _buildSidebar(theme, isDrawer: true) : null,
      body: Row(
        children: [
          if (isDesktop) _buildSidebar(theme),
          Expanded(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 48, left: 32, right: 32, bottom: 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isDesktop) _buildDesktopNavbar(theme),
                            const SizedBox(height: 24),
                            _buildHeroSection(theme, isDesktop),
                            const SizedBox(height: 64),
                            _buildIntegratedSearchFilter(theme),
                            const SizedBox(height: 56),
                          ],
                        ),
                      ),
                    ),
                    _buildBlogGrid(theme, isDesktop),
                    const SliverPadding(padding: EdgeInsets.only(bottom: 120)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: (widget.role != 'guest')
          ? _buildGradientFAB(theme)
          : null,
    );
  }

  Widget _buildGradientFAB(ThemeData theme) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      curve: Curves.elasticOut,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF8B5CF6), Color(0xFF3B82F6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(100),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6366F1).withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: FloatingActionButton.extended(
              onPressed: () {
                if (widget.role == 'guest') {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginPage()));
                } else {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AddBlogPage()));
                }
              },
              backgroundColor: Colors.transparent,
              elevation: 0,
              highlightElevation: 0,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: Text(
                "Create Story",
                style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDesktopNavbar(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          _buildUserActionSection(theme),
        ],
      ),
    );
  }

  Widget _buildUserActionSection(ThemeData theme) {
    final bool isGuest = widget.role == 'guest';
    
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isGuest) ...[
          OutlinedButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginPage())),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF64748B),
              side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
              textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            child: const Text('Sign in'),
          ),
          const SizedBox(width: 12),
        ],
        
        // Random Blog Button (Visible to everyone)
        _isSurprising 
            ? Container(
                width: 140,
                height: 46,
                alignment: Alignment.center,
                child: const SizedBox(
                  height: 20, 
                  width: 20, 
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF6366F1))
                ),
              )
            : Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
                  ),
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6366F1).withOpacity(0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: _navigateToRandomStory,
                  icon: const Icon(Icons.casino_rounded, size: 16),
                  label: const Text('Random Blog'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                    textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ),

        if (!isGuest) ...[
          const SizedBox(width: 12),
          if (isAdmin) ...[
            const AdminNotifications(),
            const SizedBox(width: 8),
          ],
          if (_userStream != null)
            StreamBuilder<DocumentSnapshot>(
              stream: _userStream,
              builder: (context, userSnapshot) {
                final userData = userSnapshot.data?.data() as Map<String, dynamic>?;
                final displayName = userData?['displayName'] ?? '';
                final initial = displayName.isNotEmpty
                    ? displayName[0].toUpperCase()
                    : widget.email.isNotEmpty ? widget.email[0].toUpperCase() : '?';

                return InkWell(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage())),
                  borderRadius: BorderRadius.circular(100),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF3B82F6)],
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: Colors.white,
                      child: Text(
                        initial,
                        style: GoogleFonts.inter(
                          color: const Color(0xFF6366F1),
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ],
    );
  }

  Widget _buildSidebar(ThemeData theme, {bool isDrawer = false}) {
    final showContent = _isSidebarOpen || isDrawer;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      width: showContent ? 280 : 80,
      height: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          right: BorderSide(color: const Color(0xFFE2E8F0), width: isDrawer ? 0 : 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 40,
            offset: const Offset(4, 0),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  showContent ? 24 : 0,
                  48,
                  showContent ? 12 : 0,
                  40
                ),
                child: showContent
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const NeverScrollableScrollPhysics(),
                      child: SizedBox(
                        width: 244, // 280 - 24 (left) - 12 (right)
                        child: Row(
                          children: [
                            Container(
                              height: 40,
                              width: 40,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF6366F1), Color(0xFF3B82F6)],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF6366F1).withOpacity(0.3),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.eco_rounded, color: Colors.white, size: 24),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Echo',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w800,
                                fontSize: 24,
                                color: const Color(0xFF0F172A),
                                letterSpacing: -1,
                              ),
                            ),
                            const Spacer(),
                            if (!isDrawer)
                              IconButton(
                                onPressed: () => setState(() => _isSidebarOpen = !_isSidebarOpen),
                                icon: Icon(
                                  _isSidebarOpen ? Icons.menu_open_rounded : Icons.menu_rounded,
                                  color: const Color(0xFF64748B),
                                  size: 22,
                                ),
                                tooltip: 'Collapse Sidebar',
                                splashRadius: 20,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                              ),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        Container(
                          height: 40,
                          width: 40,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6366F1), Color(0xFF3B82F6)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.eco_rounded, color: Colors.white, size: 24),
                        ),
                        const SizedBox(height: 24),
                        if (!isDrawer)
                          IconButton(
                            onPressed: () => setState(() => _isSidebarOpen = !_isSidebarOpen),
                            icon: const Icon(Icons.menu_rounded, color: Color(0xFF64748B), size: 22),
                            tooltip: 'Expand Sidebar',
                            splashRadius: 20,
                          ),
                      ],
                    ),
              ),
               _buildSidebarItem(Icons.grid_view_rounded, 'Feed', true, () {}, showLabel: showContent),
               _buildSidebarItem(Icons.bookmark_outline_rounded, 'Saved', false, () {
                 if (FirebaseAuth.instance.currentUser == null) {
                   ToastService.showLoginToast(context);
                   return;
                 }
                 Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage(initialTabIndex: 3)));
               }, showLabel: showContent),
               _buildSidebarItem(Icons.person_outline_rounded, 'Profile', false, () {
                 Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage()));
               }, showLabel: showContent),
               if (isAdmin)
                 _buildSidebarItem(Icons.admin_panel_settings_outlined, 'Admin Console', false, () {
                   Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminDashboardPage()));
                 }, showLabel: showContent),
               const Spacer(),
               Divider(
                 indent: showContent ? 32 : 16,
                 endIndent: showContent ? 32 : 16,
                 color: const Color(0xFFE2E8F0)
               ),
               _buildSidebarItem(Icons.settings_outlined, 'Settings', false, () {
                 Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage()));
               }, showLabel: showContent),
               const SizedBox(height: 24),
              ],
            ),
    );
  }

  Widget _buildSidebarItem(IconData icon, String label, bool isSelected, VoidCallback onTap, {bool showLabel = true}) {
    final activeColor = const Color(0xFF6366F1);
    final inactiveColor = const Color(0xFF64748B);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: showLabel ? 16 : 12, vertical: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.symmetric(
              horizontal: showLabel ? 20 : 0,
              vertical: 14
            ),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFF0EFFE) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: showLabel ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: isSelected ? activeColor : inactiveColor,
                ),
                if (showLabel) ...[
                  const SizedBox(width: 16),
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? activeColor : inactiveColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(ThemeData theme) {
    return AppBar(
      elevation: 0,
      backgroundColor: Colors.white.withOpacity(0.9),
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(color: Colors.transparent),
        ),
      ),
      title: Text(
        'Echo',
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w800,
          color: const Color(0xFF0F172A),
          fontSize: 22,
          letterSpacing: -1,
        ),
      ),
      centerTitle: true,
      actions: [
        _buildUserActionSection(theme),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildHeroSection(ThemeData theme, bool isDesktop) {
    if (_userStream == null) {
       return _buildHeroContent(isDesktop, widget.email.split('@')[0], theme);
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: _userStream,
      builder: (context, userSnapshot) {
        final userData = userSnapshot.data?.data() as Map<String, dynamic>?;
        final displayName = userData?['displayName'] ?? widget.email.split('@')[0];
        
        return _buildHeroContent(isDesktop, displayName, theme);
      },
    );
  }

  Widget _buildHeroContent(bool isDesktop, String displayName, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1).withOpacity(0.1),
                borderRadius: BorderRadius.circular(100),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.stars_rounded, size: 14, color: Color(0xFF6366F1)),
                  const SizedBox(width: 8),
                  Text(
                    "Discover · Share · Inspire",
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF6366F1),
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: RichText(
            text: TextSpan(
              style: GoogleFonts.poppins(
                fontSize: isDesktop ? 64 : 42,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F1B33),
                letterSpacing: -2.0,
                height: 1.1,
              ),
              children: [
                TextSpan(text: widget.role == 'guest' ? 'Write stories\n' : 'Welcome back,\n'),
                TextSpan(
                  text: widget.role == 'guest' ? 'your way.' : displayName,
                  style: const TextStyle(color: Color(0xFF6366F1)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Text(
            widget.role == 'guest'
                ? 'Join a community of thousands sharing their stories. Create a beautiful, minimal blog that fits your story.'
                : "Discover the latest insights from your favorite authors or start a new chapter today.",
            style: GoogleFonts.inter(
              color: const Color(0xFF64748B),
              fontSize: 18,
              height: 1.6,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(height: 40),
        _buildActionButtons(theme),
      ],
    );
  }

  Widget _buildActionButtons(ThemeData theme) {
    return Row(
      children: [
        _buildGradientButton(
          onTap: () {
             if (widget.role == 'guest') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginPage()));
              } else {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AddBlogPage()));
              }
          },
          label: widget.role == 'guest' ? 'Start Writing' : 'New Story',
          icon: Icons.edit_note_rounded,
        ),
        const SizedBox(width: 16),
        _buildOutlineButton(
          onTap: () {
            _scrollController.animateTo(
              800,
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeInOutQuart,
            );
          },
          label: 'Explore Stories',
          icon: Icons.explore_outlined,
        ),
      ],
    );
  }

  Widget _buildGradientButton({required VoidCallback onTap, required String label, required IconData icon}) {
    return _HoverScaleWrapper(
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6366F1).withOpacity(0.25),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 20, color: Colors.white),
          label: Text(label),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            shadowColor: Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
            textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
    );
  }

  Widget _buildOutlineButton({required VoidCallback onTap, required String label, IconData? icon}) {
    return _HoverScaleWrapper(
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: icon != null ? Icon(icon, size: 20) : const SizedBox.shrink(),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          foregroundColor: const Color(0xFF0F172A),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
    );
  }

  Widget _buildIntegratedSearchFilter(ThemeData theme) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Heading ────────────────────────────────
        Text(
          "Recent Stories",
          style: GoogleFonts.playfairDisplay(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF111827),
            letterSpacing: -0.5,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Explore the latest thinking from across the community",
          style: GoogleFonts.inter(
            fontSize: 15,
            color: const Color(0xFF94A3B8),
            fontWeight: FontWeight.w400,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 28),

        // ── Tabs + Search Row ──────────────────────
        isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSearchInput(theme),
                  const SizedBox(height: 20),
                  _buildCategoryTabs(theme),
                ],
              )
            : Row(
                children: [
                  Expanded(child: _buildCategoryTabs(theme)),
                  const SizedBox(width: 24),
                  _buildSearchInput(theme),
                ],
              ),
      ],
    );
  }

  Widget _buildSearchInput(ThemeData theme) {
    final isFocused = _searchFocusNode.hasFocus;
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktopWidth = screenWidth > 768;

    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: isDesktopWidth ? 280 : double.infinity,
        maxWidth: isDesktopWidth ? 360 : double.infinity,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isFocused ? const Color(0xFF6366F1) : const Color(0xFFD1D5DB),
            width: isFocused ? 1.5 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isFocused
                  ? const Color(0xFF6366F1).withOpacity(0.10)
                  : Colors.black.withOpacity(0.04),
              spreadRadius: isFocused ? 3 : 0,
              blurRadius: isFocused ? 0 : 8,
              offset: isFocused ? Offset.zero : const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          focusNode: _searchFocusNode,
          onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
          style: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF111827),
          ),
          textAlignVertical: TextAlignVertical.center,
          decoration: InputDecoration(
            hintText: 'Search stories...',
            hintStyle: GoogleFonts.inter(
              color: const Color(0xFFB0B7C3),
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 14, right: 10),
              child: Icon(Icons.search_rounded, color: Color(0xFFB0B7C3), size: 20),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 44),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryTabs(ThemeData theme) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _categories.map((category) {
            final isSelected = _selectedCategory == category;

            return GestureDetector(
              onTap: () => setState(() => _selectedCategory = category),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                onEnter: (_) => setState(() => _chipHoverStates[category] = true),
                onExit: (_) => setState(() => _chipHoverStates[category] = false),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.only(bottom: 14),
                  margin: const EdgeInsets.only(right: 32),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isSelected ? const Color(0xFF6366F1) : Colors.transparent,
                        width: 3,
                      ),
                    ),
                  ),
                  child: Text(
                    category,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected
                          ? const Color(0xFF6366F1)
                          : (_chipHoverStates[category] ?? false)
                              ? const Color(0xFF1F2937)
                              : const Color(0xFF6B7280),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildBlogGrid(ThemeData theme, bool isDesktop) {
    return StreamBuilder<QuerySnapshot>(
      stream: _blogsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) return SliverToBoxAdapter(child: Center(child: Text('Error: ${snapshot.error}')));
        if (snapshot.connectionState == ConnectionState.waiting) {
           return const SliverFillRemaining(child: Center(child: CircularProgressIndicator()));
        }

        if (!snapshot.hasData || snapshot.data == null) {
          return const SliverFillRemaining(child: Center(child: Text("No stories available")));
        }

        final blogs = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final title = (data['title'] ?? '').toString().toLowerCase();
          final category = (data['category'] ?? 'All').toString().toLowerCase();
          final status = data['status'];

          final matchesSearch = title.contains(_searchQuery.toLowerCase());
          final matchesCategory = _selectedCategory == "All" || category == _selectedCategory.toLowerCase();
          final isPublished = status == 'published' || status == 'approved' || status == null;

          return matchesSearch && matchesCategory && isPublished;
        }).toList();

        blogs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final aTime = (aData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(2020);
          final bTime = (bData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(2020);
          return bTime.compareTo(aTime);
        });

        if (blogs.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 80),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 24),
                      ],
                    ),
                    child: Icon(Icons.search_off_rounded, size: 56, color: const Color(0xFF4F46E5).withOpacity(0.2)),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    "No stories found",
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 24, color: const Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Try using different keywords or categories.",
                    style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 16),
                  ),
                ],
              ),
            ),
          );
        }

        final int crossAxisCount = MediaQuery.of(context).size.width > 1600 ? 3 : (MediaQuery.of(context).size.width > 700 ? 2 : 1);

        return SliverPadding(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 64 : 24,
            vertical: 24,
          ),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 32,
              crossAxisSpacing: 32,
              mainAxisExtent: 520,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final doc = blogs[index];
                return _EnhancedBlogCard(
                  data: doc.data() as Map<String, dynamic>,
                  blogId: doc.id,
                  isAdmin: isAdmin,
                  onDelete: () => _deleteBlog(doc.id),
                );
              },
              childCount: blogs.length,
            ),
          ),
        );
      },
    );
  }
}

// ── CUSTOM SHARED HELPER ──────────────────────────────────────────────

class _HoverScaleWrapper extends StatefulWidget {
  final Widget child;
  const _HoverScaleWrapper({required this.child});

  @override
  State<_HoverScaleWrapper> createState() => _HoverScaleWrapperState();
}

class _HoverScaleWrapperState extends State<_HoverScaleWrapper> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        scale: _isHovered ? 1.03 : 1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

// ── ENHANCED BLOG CARD (LOCALIZED) ───────────────────────────────────

class _EnhancedBlogCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final String blogId;
  final bool isAdmin;
  final VoidCallback onDelete;

  const _EnhancedBlogCard({
    required this.data,
    required this.blogId,
    required this.isAdmin,
    required this.onDelete,
  });

  @override
  State<_EnhancedBlogCard> createState() => _EnhancedBlogCardState();
}

class _EnhancedBlogCardState extends State<_EnhancedBlogCard> {
  bool _isHovered = false;
  static final _dateFormat = DateFormat('MMM d, yyyy');

  // Static cache to avoid redundant Firestore queries across card instances
  static final Map<String, String> _nameCache = {};
  late Future<String> _authorNameFuture;

  @override
  void initState() {
    super.initState();
    final email = widget.data['author'] ?? 'Unknown';
    final uid = widget.data['authorUid'];
    _authorNameFuture = _getAuthorName(email, uid);
  }

  Future<String> _getAuthorName(String email, String? uid) async {
    // 1. Check cache first
    if (_nameCache.containsKey(email)) return _nameCache[email]!;

    try {
      DocumentSnapshot? userDoc;

      // 2. Try fetching by UID if available (more reliable/direct)
      if (uid != null && uid.isNotEmpty) {
        userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      }

      // 3. Fallback to Email query if UID is missing or userDoc not found
      if (userDoc == null || !userDoc.exists) {
        final query = await FirebaseFirestore.instance
            .collection('users')
            .where('email', isEqualTo: email)
            .limit(1)
            .get();
        if (query.docs.isNotEmpty) {
          userDoc = query.docs.first;
        }
      }

      if (userDoc != null && userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        final dynamicName = data['displayName'] ?? email.split('@')[0];
        _nameCache[email] = dynamicName; // Update cache
        return dynamicName;
      }
    } catch (e) {
      debugPrint('Error fetching author name: $e');
    }

    // 4. Ultimate fallback to stored name or email prefix
    return widget.data['authorName'] ?? email.split('@')[0];
  }

  @override
  Widget build(BuildContext context) {
    final String snippet = QuillUtility.getPlainText(widget.data['content'] ?? '');
    final category = widget.data['category'] ?? 'General';
    final imageUrl = widget.data['imageUrl'] ?? '';
    final title = widget.data['title'] ?? 'Untitled';
    final authorEmail = widget.data['author'] ?? 'Unknown';
    final timestamp = widget.data['createdAt'] as dynamic;

    // Estimate Read Time
    final wordCount = snippet.split(' ').length;
    final readTime = (wordCount / 200).ceil().clamp(1, 60);

    String dateStr = '';
    if (timestamp != null) {
      final DateTime dt = (timestamp is DateTime) ? timestamp : (timestamp as Timestamp).toDate();
      dateStr = _dateFormat.format(dt);
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        transform: Matrix4.identity()..translate(0.0, _isHovered ? -8.0 : 0.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _isHovered ? const Color(0xFF6366F1).withOpacity(0.3) : const Color(0xFFE2E8F0),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(_isHovered ? 0.08 : 0.03),
              blurRadius: _isHovered ? 32 : 12,
              offset: Offset(0, _isHovered ? 16 : 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BlogDetailPage(
                blogId: widget.blogId,
                title: title,
                content: widget.data['content'] ?? '',
                authorEmail: authorEmail,
                imageUrl: imageUrl,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image Section
              Stack(
                children: [
                  Container(
                    height: 240,
                    width: double.infinity,
                    color: const Color(0xFFF1F5F9),
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_rounded, color: Color(0xFFCBD5E1)),
                          )
                        : const Icon(Icons.article_rounded, size: 48, color: Color(0xFFCBD5E1)),
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0.0),
                            Colors.black.withOpacity(_isHovered ? 0.5 : 0.3),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 16,
                    left: 16,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(color: Colors.white.withOpacity(0.3)),
                          ),
                          child: Text(
                            category.toString().toUpperCase(),
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // Content Section
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, size: 12, color: Color(0xFF94A3B8)),
                          const SizedBox(width: 8),
                          Text(
                            dateStr.isNotEmpty ? dateStr : 'Recently',
                            style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                          const Spacer(),
                          const Icon(Icons.timer_outlined, size: 12, color: Color(0xFF94A3B8)),
                          const SizedBox(width: 4),
                          Text(
                            '$readTime min read',
                            style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                          fontSize: 20,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        snippet,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          height: 1.6,
                          color: const Color(0xFF64748B).withOpacity(0.85),
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      const Divider(height: 32, color: Color(0xFFF1F5F9)),
                      FutureBuilder<String>(
                        future: _authorNameFuture,
                        initialData: widget.data['authorName'] ?? authorEmail.split('@')[0],
                        builder: (context, snapshot) {
                          final name = snapshot.data ?? authorEmail.split('@')[0];
                          return Row(
                            children: [
                              CircleAvatar(
                                radius: 12,
                                backgroundColor: const Color(0xFF6366F1).withOpacity(0.1),
                                child: Text(
                                  name.substring(0, 1).toUpperCase(),
                                  style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w800, color: const Color(0xFF6366F1)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  name,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                              if (widget.isAdmin || (FirebaseAuth.instance.currentUser?.email == authorEmail))
                                _buildAdminMenu(context, category, title),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdminMenu(BuildContext context, String category, String title) {
    return PopupMenuButton<String>(
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 12,
      shadowColor: Colors.black.withOpacity(0.2),
      icon: Container(
        height: 36,
        width: 36,
        decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(10)),
        child: const Icon(Icons.more_horiz_rounded, size: 20, color: Color(0xFF64748B)),
      ),
      onSelected: (value) {
        if (value == 'edit') {
           Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => EditBlogPage(
                blogId: widget.blogId,
                title: title,
                content: widget.data['content'],
                authorName: widget.data['authorName'] ?? widget.data['author'] ?? '',
                imageUrl: widget.data['imageUrl'],
                category: category,
              ),
            ),
          );
        } else if (value == 'delete') {
           _showDeleteDialog(context);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'edit',
          child: Row(
            children: [
              const Icon(Icons.edit_rounded, size: 18, color: Color(0xFF4F46E5)),
              const SizedBox(width: 12),
              Text('Edit Story', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13)),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'delete',
          child: Row(
            children: [
              const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFEF4444)),
              const SizedBox(width: 12),
              Text('Delete Story', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: const Color(0xFFEF4444))),
            ],
          ),
        ),
      ],
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Delete Story?', style: GoogleFonts.poppins(fontWeight: FontWeight.w800)),
        content: Text('This action cannot be undone. Permanent deletion.', style: GoogleFonts.inter(color: const Color(0xFF64748B))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: const Color(0xFF64748B)))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              widget.onDelete();
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
