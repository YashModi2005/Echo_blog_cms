
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/blog_service.dart';
import '../widgets/inner_page_header.dart';
import '../widgets/blog_card.dart';
import 'package:intl/intl.dart';

class ProfilePage extends StatefulWidget {
  final int initialTabIndex;
  const ProfilePage({super.key, this.initialTabIndex = 0});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> with SingleTickerProviderStateMixin {
  late int _tabIndex; // 0: Published, 1: Drafts, 2: Pending, 3: Saved, 4: Analytics
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTabIndex;
    _tabController = TabController(length: 5, vsync: this, initialIndex: _tabIndex);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final theme = Theme.of(context);
    final isDesktop = MediaQuery.of(context).size.width > 900;

    if (user == null) {
      return const Scaffold(body: Center(child: Text("Not logged in")));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: Column(
        children: [
          const InnerPageHeader(title: "Author Dashboard"),
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                
                final data = snapshot.data?.data() as Map<String, dynamic>? ?? {};
                final email = user.email ?? data['email'] ?? 'No Email';
                final displayName = data['displayName'] ?? email.split('@')[0];
                final role = data['role'] ?? 'user';
                final bio = data['bio'] ?? "";
                
                return SingleChildScrollView(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 40),
                          // Premium Profile Header Card
                          _buildProfileHeaderCard(context, theme, email, displayName, role, bio, user.uid, isDesktop),
                          const SizedBox(height: 32),
                          // Stats Section
                          _buildStatsSection(email, user.uid),
                          const SizedBox(height: 48),
                          // Tabs Section
                          _buildTabSection(theme, email, isDesktop, role),
                          const SizedBox(height: 64),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeaderCard(BuildContext context, ThemeData theme, String email, String displayName, String role, String bio, String uid, bool isDesktop) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.black.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 40, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cover Banner
          Container(
            height: 160,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [theme.colorScheme.primary.withOpacity(0.8), theme.colorScheme.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(23)),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(isDesktop ? 40 : 20, 0, isDesktop ? 40 : 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.translate(
                  offset: const Offset(0, -50),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _buildAvatar(theme, email),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                Row(
                                  children: [
                                    Text(
                                      displayName,
                                      style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 32, letterSpacing: -1, color: const Color(0xFF111827)),
                                    ),
                                    const SizedBox(width: 12),
                                    _buildRoleBadge(theme, role),
                                  ],
                                ),
                              Text(email, style: GoogleFonts.inter(fontSize: 14, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                      ),
                      if (isDesktop) _buildEditBioButton(context, uid, displayName, bio),
                    ],
                  ),
                ),
                Text(
                  "Biography",
                  style: GoogleFonts.inter(fontWeight: FontWeight.w800, fontSize: 16, color: const Color(0xFF374151)),
                ),
                const SizedBox(height: 12),
                Text(
                  bio.isEmpty ? "No biography provided yet. Tell the world about yourself!" : bio,
                  style: GoogleFonts.inter(height: 1.6, color: bio.isEmpty ? Colors.grey.shade400 : Colors.grey.shade700, fontSize: 15),
                ),
                if (!isDesktop) ...[
                  const SizedBox(height: 24),
                  _buildEditBioButton(context, uid, displayName, bio),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(ThemeData theme, String email) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: theme.colorScheme.primary.withOpacity(0.1), width: 4),
        ),
        child: CircleAvatar(
          radius: 60,
          backgroundColor: theme.colorScheme.primary.withOpacity(0.05),
          child: Text(
            email.isNotEmpty ? email[0].toUpperCase() : '?',
            style: GoogleFonts.inter(fontSize: 48, fontWeight: FontWeight.w900, color: theme.colorScheme.primary),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleBadge(ThemeData theme, String role) {
    final isAdmin = role == 'admin';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isAdmin ? Colors.amber.shade50 : theme.colorScheme.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        role.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
          color: isAdmin ? Colors.amber.shade900 : theme.colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildStatsSection(String email, String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: BlogService().getAuthorStatsBroad(email, uid),
      builder: (context, snapshot) {
        int published = 0;
        int pending = 0;
        int totalLikes = 0;

        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final status = data['status'] ?? 'pending';
            if (status == 'published' || status == 'approved') {
              published++;
            } else if (status == 'pending') {
              pending++;
            }

            final List likes = data['likes'] ?? [];
            totalLikes += likes.length;
          }
        }

        final theme = Theme.of(context);
        return Row(
          children: [
            _buildStatCard("Published", published.toString(), Icons.auto_stories_rounded, Colors.blue, theme),
            const SizedBox(width: 16),
            _buildStatCard("Pending", pending.toString(), Icons.pending_actions_rounded, Colors.orange, theme),
            const SizedBox(width: 16),
            _buildStatCard("Total Likes", totalLikes.toString(), Icons.favorite_rounded, Colors.red, theme),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, ThemeData theme) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFF3F4F6)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 32,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withOpacity(0.1)),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value, 
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w900, 
                      fontSize: 36, 
                      color: const Color(0xFF111827),
                      letterSpacing: -2,
                    )
                  ),
                  Text(
                    label.toUpperCase(), 
                    style: GoogleFonts.inter(
                      fontSize: 10, 
                      color: Colors.grey.shade500, 
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    )
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabSection(ThemeData theme, String email, bool isDesktop, String role) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox();
    
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 0),
          child: _buildAnimatedTabBar(theme),
        ),
        const SizedBox(height: 32),
        if (_tabIndex == 4) 
          _buildAnalyticsSection(theme, email, isDesktop, user.uid)
        else
          StreamBuilder<QuerySnapshot>(
            stream: _getStreamForTab(email, user.uid),
            builder: (context, blogSnapshot) {
              if (blogSnapshot.hasError) {
                return _buildErrorWidget(blogSnapshot.error.toString());
              }
              
              if (blogSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              
              if (!blogSnapshot.hasData || blogSnapshot.data!.docs.isEmpty) {
                return _buildEmptyWidget();
              }

              final List<QueryDocumentSnapshot> blogs = blogSnapshot.data!.docs;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isDesktop ? 2 : 1,
                  mainAxisExtent: 445,
                  crossAxisSpacing: 24,
                  mainAxisSpacing: 32,
                ),
                itemCount: blogs.length,
                itemBuilder: (context, index) {
                  final blogData = blogs[index].data() as Map<String, dynamic>;
                  return BlogCard(
                    data: blogData,
                    blogId: blogs[index].id,
                    isAdmin: role == 'admin',
                    onDelete: () => BlogService().deleteBlog(blogs[index].id),
                  );
                },
              );
            },
          ),
      ],
    );
  }

  Stream<QuerySnapshot> _getStreamForTab(String email, String uid) {
    switch (_tabIndex) {
      case 0: return BlogService().getAuthorBlogsByStatus(email, 'published');
      case 1: return BlogService().getAuthorBlogsByStatus(email, 'draft');
      case 2: return BlogService().getAuthorBlogsByStatus(email, 'pending');
      case 3: return BlogService().getSavedBlogs();
      default: return BlogService().getAuthorBlogsByStatus(email, 'published');
    }
  }

  Widget _buildErrorWidget(String error) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.error_outline_rounded, size: 48, color: Colors.redAccent),
            const SizedBox(height: 16),
            Text(
              "Sync Error: Contact Admin",
              style: GoogleFonts.inter(fontWeight: FontWeight.w800, color: Colors.redAccent),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyWidget() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 80),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.auto_stories_outlined, size: 64, color: Colors.grey.shade200),
            const SizedBox(height: 24),
            Text("No stories to show yet.", style: GoogleFonts.inter(color: Colors.grey.shade400, fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedTabBar(ThemeData theme) {
    return Container(
      width: 700,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.05)),
      ),
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          _tabItem(context, theme, "Published", _tabIndex == 0, 0),
          _tabItem(context, theme, "Drafts", _tabIndex == 1, 1),
          _tabItem(context, theme, "Pending", _tabIndex == 2, 2),
          _tabItem(context, theme, "Saved Library", _tabIndex == 3, 3),
          _tabItem(context, theme, "Analytics", _tabIndex == 4, 4),
        ],
      ),
    );
  }

  Widget _tabItem(BuildContext context, ThemeData theme, String label, bool active, int index) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tabIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: active ? theme.colorScheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: active ? [BoxShadow(color: theme.colorScheme.primary.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))] : [],
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              fontSize: 14,
              color: active ? Colors.white : Colors.grey.shade500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnalyticsSection(ThemeData theme, String email, bool isDesktop, String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: BlogService().getAuthorStatsBroad(email, uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(60.0),
              child: Column(
                children: [
                  Icon(Icons.analytics_outlined, size: 48, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text("Growth metrics will appear once you publish content", style: GoogleFonts.inter(color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          );
        }

        final blogs = snapshot.data!.docs;
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFF3F4F6)),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 60, offset: const Offset(0, 30)),
            ],
          ),
          child: Column(
            children: [
              // High-Fidelity Table Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border(bottom: BorderSide(color: Colors.grey.shade100, width: 2)),
                ),
                child: Row(
                  children: [
                    Expanded(flex: 5, child: Text("ARTICLE", style: _tableHeaderStyle())),
                    Expanded(flex: 2, child: Center(child: Text("VIEWS", style: _tableHeaderStyle()))),
                    Expanded(flex: 2, child: Center(child: Text("LIKES", style: _tableHeaderStyle()))),
                    Expanded(flex: 2, child: Center(child: Text("SAVES", style: _tableHeaderStyle()))),
                    Expanded(flex: 2, child: Center(child: Text("COMMS", style: _tableHeaderStyle()))),
                  ],
                ),
              ),
              // Table Body
              ...blogs.asMap().entries.map((entry) {
                final index = entry.key;
                final doc = entry.value;
                final data = doc.data() as Map<String, dynamic>;
                final isLast = index == blogs.length - 1;

                return _buildAnalyticsRow(theme, data, isLast);
              }).toList(),
            ],
          ),
        );
      },
    );
  }

  TextStyle _tableHeaderStyle() => GoogleFonts.inter(
    fontSize: 10, 
    fontWeight: FontWeight.w900, 
    color: Colors.grey.shade400, 
    letterSpacing: 1.5,
  );

  Widget _buildAnalyticsRow(ThemeData theme, Map<String, dynamic> data, bool isLast) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      decoration: BoxDecoration(
        border: isLast ? null : Border(bottom: BorderSide(color: Colors.grey.shade50)),
      ),
      child: Row(
        children: [
          // Article Info with Enhanced Visuals
          Expanded(
            flex: 5,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [theme.colorScheme.primary.withOpacity(0.1), theme.colorScheme.primary.withOpacity(0.02)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.colorScheme.primary.withOpacity(0.08)),
                  ),
                  child: Center(
                    child: Icon(Icons.article_rounded, color: theme.colorScheme.primary, size: 22),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['title'] ?? 'Untitled',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w900, 
                          fontSize: 16, 
                          color: const Color(0xFF111827),
                          letterSpacing: -0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          (data['category'] ?? "TECH").toString().toUpperCase(),
                          style: GoogleFonts.inter(
                            fontSize: 9, 
                            fontWeight: FontWeight.w900, 
                            color: Colors.grey.shade600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Metrics with Elite Scaling
          Expanded(flex: 2, child: _centerMetric(data['views'], Colors.blue)),
          Expanded(flex: 2, child: _centerMetric(data['likesCount'], Colors.red)),
          Expanded(flex: 2, child: _centerMetric(data['savesCount'], theme.colorScheme.primary)),
          Expanded(flex: 2, child: _centerMetric(data['commentsCount'], Colors.green)),
        ],
      ),
    );
  }

  Widget _centerMetric(dynamic value, Color color) {
    return Center(
      child: Text(
        (value ?? 0).toString(),
        style: GoogleFonts.inter(
          fontWeight: FontWeight.w900, 
          fontSize: 18, 
          color: const Color(0xFF111827),
          letterSpacing: -1,
        ),
      ),
    );
  }


  Widget _buildEditBioButton(BuildContext context, String uid, String currentName, String bio) {
    return ElevatedButton.icon(
      onPressed: () => _showEditProfileDialog(context, uid, currentName, bio),
      icon: const Icon(Icons.edit_note_rounded, size: 20),
      label: const Text("Edit Profile"),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        elevation: 0,
        side: BorderSide(color: Colors.grey.shade200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context, String uid, String currentName, String currentBio) {
    final nameController = TextEditingController(text: currentName);
    final bioController = TextEditingController(text: currentBio);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text("Edit Profile", style: GoogleFonts.inter(fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Your Public Information", style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 14)),
            const SizedBox(height: 24),
            Text("Display Name", style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.grey[700])),
            const SizedBox(height: 8),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                hintText: "Enter your preferred name...",
                filled: true,
                fillColor: const Color(0xFFF9FAFB),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
            ),
            const SizedBox(height: 20),
            Text("Biography", style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.grey[700])),
            const SizedBox(height: 8),
            TextField(
              controller: bioController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: "Tell us about yourself...",
                filled: true,
                fillColor: const Color(0xFFF9FAFB),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.all(20),
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: Text("Cancel", style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: Colors.grey.shade600))
          ),
          ElevatedButton(
            onPressed: () async {
              final user = FirebaseAuth.instance.currentUser;
              await FirebaseFirestore.instance.collection('users').doc(uid).set({
                'displayName': nameController.text.trim(),
                'bio': bioController.text.trim(),
                if (user?.email != null) 'email': user!.email!,
                'updatedAt': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));
              if (context.mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text("Save Changes", style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}


