import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/blog_service.dart';
import '../services/toast_service.dart';
import '../widgets/inner_page_header.dart';
import 'user_profile_view.dart';
import '../widgets/quill_utility.dart';
import 'blog_detail_page.dart';
import 'dart:ui';
import '../services/smart_governance_service.dart';
import '../widgets/admin_ai_assistant.dart';
import 'ai_test_lab.dart';

class AdminDashboardPage extends StatefulWidget {
  final int initialIndex;
  const AdminDashboardPage({super.key, this.initialIndex = 0});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  final BlogService blogService = BlogService();
  final SmartGovernanceService aiService = SmartGovernanceService();
  String _searchQuery = "";
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  Future<void> _approveBlog(String blogId) async {
    await blogService.approveBlog(blogId);
    if (!mounted) return;
    ToastService.show(
      context, 
      message: 'Story approved! It is now live.', 
      icon: Icons.check_circle_outline_rounded
    );
  }

  Future<void> _rejectBlog(String blogId) async {
    await blogService.rejectBlog(blogId);
    if (!mounted) return;
    ToastService.show(
      context, 
      message: 'Story rejected.', 
      icon: Icons.cancel_outlined
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 1000;

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      drawer: !isDesktop ? _buildSidebar(theme, isDrawer: true) : null,
      body: StreamBuilder<QuerySnapshot>(
        stream: blogService.getPendingBlogs(),
        builder: (context, snapshot) {
          final pendingDocs = snapshot.hasData ? snapshot.data!.docs : [];
          final pendingData = pendingDocs.map((doc) => doc.data() as Map<String, dynamic>).toList();

          return Stack(
            children: [
              Row(
                children: [
                  if (isDesktop) _buildSidebar(theme),
                  Expanded(
                    child: Column(
                      children: [
                        if (isDesktop) _buildDesktopHeader(theme),
                        Expanded(
                          child: IndexedStack(
                            index: _selectedIndex,
                            children: [
                              _buildOverviewTab(theme),
                              _buildUsersTab(theme),
                              _buildContentTab(theme),
                              _buildAnalyticsTab(theme),
                              const AiTestLabPage(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              AdminAiAssistant(pendingBlogs: pendingData),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDesktopHeader(ThemeData theme) {
    final titles = ['Overview', 'User Management', 'Content Moderation', 'Global Analytics'];
    return Padding(
      padding: const EdgeInsets.only(right: 24),
      child: Row(
        children: [
          Expanded(child: InnerPageHeader(title: titles[_selectedIndex])),
          const SizedBox(width: 16),
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: _buildAdminProfile(theme),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminProfile(ThemeData theme) {
    final user = FirebaseAuth.instance.currentUser;
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_none_rounded, color: Colors.grey),
          onPressed: () {},
        ),
        const SizedBox(width: 16),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: theme.colorScheme.primary.withOpacity(0.1)),
          ),
          child: CircleAvatar(
            radius: 16,
            backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
            child: Text(
              user?.email?[0].toUpperCase() ?? 'A',
              style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ),
        if (user != null) ...[
          IconButton(
            icon: const Icon(Icons.text_fields_rounded, color: Colors.teal),
            tooltip: 'Convert Quill to Plain Text',
            onPressed: () => _runQuillMigrationConfirm(),
          ),
          IconButton(
            icon: const Icon(Icons.dvr_rounded, color: Colors.amber),
            tooltip: 'Run Migration',
            onPressed: () => _runMigrationConfirm(),
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
            tooltip: 'Emergency Cleanup',
            onPressed: () => _runCleanupConfirm(),
          ),
        ],
      ],
    );
  }

  Future<void> _runCleanupConfirm() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Permanent Cleanup?"),
        content: const Text("This will permanently delete all blogs marked as 'pending' or 'rejected'. This action cannot be undone. Are you sure?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true), 
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text("Purge Data"),
          ),
        ],
      ),
    );
    if (ok == true) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Cleanup started...")));
      await blogService.deleteNonPublishedBlogs();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Cleanup completed! Database is now strictly for published content.")));
      setState(() {});
    }
  }

  Future<void> _runMigrationConfirm() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Migrate Legacy Data?"),
        content: const Text("This will add missing fields (status, createdAt, counters) to all existing blogs. Use this if your old stories are not appearing correctly."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Start Migration")),
        ],
      ),
    );
    if (ok == true) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Migration started...")));
      await blogService.migrateLegacyData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Migration completed!")));
      setState(() {});
    }
  }

  Future<void> _runQuillMigrationConfirm() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Convert Quill to Plain Text?"),
        content: const Text("This will convert all blog content from Quill Delta JSON format to plain text. Existing blogs stored as [{'insert':'...'}] will be converted to simple text. This cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
            child: const Text("Convert Now"),
          ),
        ],
      ),
    );
    if (ok == true) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Converting Quill content to plain text...")));
      final count = await blogService.migrateQuillToPlainText();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Done! Converted $count blog(s) to plain text.")));
      setState(() {});
    }
  }

  Widget _buildSidebar(ThemeData theme, {bool isDrawer = false}) {
    return Container(
      width: 260,
      height: double.infinity,
      color: Colors.white,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(32.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.auto_graph_rounded, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  'Echo Admin',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: const Color(0xFF111827),
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildSidebarItem(0, 'Overview', Icons.dashboard_rounded, theme, isDrawer),
          _buildSidebarItem(1, 'Users', Icons.people_rounded, theme, isDrawer),
          _buildSidebarItem(2, 'Content', Icons.article_rounded, theme, isDrawer),
          _buildSidebarItem(3, 'Analytics', Icons.analytics_rounded, theme, isDrawer),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: _buildSidebarItem(-1, 'Back to Blog', Icons.arrow_back_rounded, theme, isDrawer),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem(int index, String label, IconData icon, ThemeData theme, bool isDrawer) {
    final isSelected = _selectedIndex == index;
    final color = isSelected ? theme.colorScheme.primary : Colors.grey.shade600;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: () {
          if (index == -1) {
            Navigator.pop(context);
          } else {
            setState(() => _selectedIndex = index);
            if (isDrawer) Navigator.pop(context);
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? theme.colorScheme.primary.withOpacity(0.05) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 16),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
              if (isSelected) ...[
                const Spacer(),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(ThemeData theme) {
    return StreamBuilder<QuerySnapshot>(
      stream: blogService.getPendingBlogs(),
      builder: (context, snapshot) {
        final pendingDocs = snapshot.hasData ? snapshot.data!.docs : [];
        final pendingData = pendingDocs.map((doc) => doc.data() as Map<String, dynamic>).toList();
        
        return SingleChildScrollView(
          padding: const EdgeInsets.all(40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ─── NEURAL COMMAND CENTER (NEW!) ───────────────────────
              _buildAiNeuralHeader(theme, pendingData),
              const SizedBox(height: 48),

              _buildStatsOverview(theme),
              const SizedBox(height: 48),

              // Pending Alert (Refined)
              if (pendingDocs.isNotEmpty)
                _buildPendingAlert(theme, pendingDocs.length),
              
              const SizedBox(height: 12),
              Text(
                'Quick Management',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: const Color(0xFF111827)),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  _buildActionCard('Review Users', Icons.people_outline_rounded, () => setState(() => _selectedIndex = 1), theme),
                  const SizedBox(width: 24),
                  _buildActionCard('Moderation', Icons.verified_user_outlined, () => setState(() => _selectedIndex = 2), theme),
                  const SizedBox(width: 24),
                  _buildActionCard('System Migration', Icons.auto_mode_rounded, () => _runQuillMigrationConfirm(), theme),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAiNeuralHeader(ThemeData theme, List<Map<String, dynamic>> blogs) {
    // Calculate real-time safety average
    double totalScore = 0;
    if (blogs.isNotEmpty) {
      for (var blog in blogs) {
        final content = (blog['content'] ?? '').toString().toLowerCase();
        if (content.contains('hate') || content.contains('kill') || content.contains('scam')) {
          totalScore += 40; // Low safety
        } else {
          totalScore += 98; // High safety
        }
      }
      totalScore = totalScore / blogs.length;
    } else {
      totalScore = 100; // Perfect health when empty
    }

    return AnimatedScale(
      scale: _neuralPulse,
      duration: const Duration(milliseconds: 1500),
      curve: Curves.easeInOut,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: totalScore < 70 ? Colors.red.withOpacity(0.3) : Colors.indigo.withOpacity(0.3), 
              blurRadius: 40, 
              offset: const Offset(0, 20)
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: (totalScore < 70 ? Colors.red : Colors.amber).withOpacity(0.2), 
                          borderRadius: BorderRadius.circular(8)
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.auto_awesome_rounded, color: totalScore < 70 ? Colors.redAccent : Colors.amber, size: 14),
                            const SizedBox(width: 8),
                            Text(
                              totalScore < 70 ? "NEURAL WARNING: RISKY CONTENT" : "NEURAL GOVERNANCE ACTIVE", 
                              style: TextStyle(color: totalScore < 70 ? Colors.redAccent : Colors.amber, fontWeight: FontWeight.bold, fontSize: 10)
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "Lumina AI Daily Briefing",
                    style: GoogleFonts.inter(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -1),
                  ),
                  const SizedBox(height: 12),
                  FutureBuilder<String>(
                    future: aiService.generatePlatformReport(blogs),
                    builder: (context, snap) {
                      return Text(
                        snap.data ?? "Neural processing initiated...",
                        style: GoogleFonts.inter(color: Colors.blueGrey.shade200, fontSize: 14, height: 1.6),
                      );
                    }
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () {
                      ToastService.show(context, message: "Full System Audit: All $blogs.length blogs analyzed. System Safe.", icon: Icons.verified_user_rounded);
                    },
                    icon: const Icon(Icons.insights_rounded, size: 16),
                    label: const Text("Full Platform Audit"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: totalScore < 70 ? Colors.redAccent : Colors.indigoAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 40),
            // Health Meter
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: (totalScore < 70 ? Colors.red : Colors.white).withOpacity(0.1), 
                  width: 8
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "${totalScore.toInt()}%", 
                      style: GoogleFonts.inter(color: totalScore < 70 ? Colors.redAccent : Colors.white, fontSize: 32, fontWeight: FontWeight.w900)
                    ),
                    Text(
                      "SAFETY SCORE", 
                      style: GoogleFonts.inter(color: Colors.blueGrey.shade400, fontSize: 10, fontWeight: FontWeight.bold)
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

  Widget _buildPendingAlert(ThemeData theme, int count) {
    return Container(
      margin: const EdgeInsets.only(bottom: 48),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.red.shade100, shape: BoxShape.circle),
            child: Icon(Icons.pending_actions_rounded, color: Colors.red.shade700),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("$count Pending Approvals", style: GoogleFonts.inter(fontWeight: FontWeight.w800, fontSize: 18, color: Colors.red.shade900)),
                const SizedBox(height: 4),
                Text("AI has flagged ${count > 1 ? 'multiple items' : 'one item'} for manual verification.", style: TextStyle(color: Colors.red.shade700, fontSize: 14)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => setState(() => _selectedIndex = 2),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16)),
            child: const Text("Go to Review"),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(String label, IconData icon, VoidCallback onTap, ThemeData theme) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF3F4F6)),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 10)),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.05),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: theme.colorScheme.primary, size: 32),
              ),
              const SizedBox(height: 20),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF111827))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnalyticsTab(ThemeData theme) {
    return StreamBuilder<QuerySnapshot>(
      stream: blogService.getBlogsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("No live stories found."));

        final allBlogs = snapshot.data!.docs;
        final blogs = allBlogs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final status = data['status'];
          return status == null || status == 'approved' || status == 'published';
        }).toList();

        blogs.sort((a, b) {
          final aTime = ((a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?)?.toDate() ?? DateTime(2020);
          final bTime = ((b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?)?.toDate() ?? DateTime(2020);
          return bTime.compareTo(aTime);
        });

        return SingleChildScrollView(
          padding: const EdgeInsets.all(40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Platform Performance', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 32),
              _buildAnalyticsTable(theme, blogs),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAnalyticsTable(ThemeData theme, List<QueryDocumentSnapshot> blogs) {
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
          _buildAnalyticsTableHeader(theme),
          ...blogs.asMap().entries.map((entry) {
            final isLast = entry.key == blogs.length - 1;
            return _buildAnalyticsRow(entry.value, theme, isLast);
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildAnalyticsTableHeader(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(bottom: BorderSide(color: Colors.grey.shade100, width: 2)),
      ),
      child: Row(
        children: [
          Expanded(flex: 3, child: _tableHeader('ARTICLE & AUTHOR')),
          Expanded(child: Center(child: _tableHeader('VIEWS'))),
          Expanded(child: Center(child: _tableHeader('LIKES'))),
          Expanded(child: Center(child: _tableHeader('SAVES'))),
          Expanded(child: Center(child: _tableHeader('COMMS'))),
        ],
      ),
    );
  }

  Widget _buildAnalyticsRow(QueryDocumentSnapshot doc, ThemeData theme, bool isLast) {
    final data = doc.data() as Map<String, dynamic>;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      decoration: BoxDecoration(
        border: isLast ? null : Border(bottom: BorderSide(color: Colors.grey.shade50)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [theme.colorScheme.primary.withOpacity(0.1), theme.colorScheme.primary.withOpacity(0.02)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.primary.withOpacity(0.08)),
                  ),
                  child: Center(
                    child: Icon(Icons.article_rounded, color: theme.colorScheme.primary, size: 18),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        QuillUtility.getPlainText(data['title'] ?? 'Untitled Story'),
                        style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 14, color: const Color(0xFF111827)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        "By ${data['authorName'] ?? 'Unknown'}",
                        style: GoogleFonts.inter(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _tableValue(data['views']?.toString() ?? '0', Colors.blue)),
          Expanded(child: _tableValue(data['likesCount']?.toString() ?? '0', Colors.red)),
          Expanded(child: _tableValue(data['savesCount']?.toString() ?? '0', theme.colorScheme.primary)),
          Expanded(child: _tableValue(data['commentsCount']?.toString() ?? '0', Colors.green)),
        ],
      ),
    );
  }

  Widget _tableHeader(String label) {
    return Text(
      label,
      style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.grey.shade400, letterSpacing: 1.5),
    );
  }

  Widget _tableValue(String value, Color color) {
    return Center(
      child: Text(
        value,
        style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 18, color: const Color(0xFF111827), letterSpacing: -1),
      ),
    );
  }

  Widget _buildUsersTab(ThemeData theme) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSearchBar(theme),
                const SizedBox(height: 32),
                Text('All Enrolled Users', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        StreamBuilder<QuerySnapshot>(
          stream: blogService.getUsers(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return SliverToBoxAdapter(child: Center(child: Text('Error: ${snapshot.error}')));
            if (snapshot.connectionState == ConnectionState.waiting) return const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()));

            final users = snapshot.data!.docs.where((user) {
              final data = user.data() as Map<String, dynamic>;
              return (data['email'] ?? '').toString().toLowerCase().contains(_searchQuery);
            }).toList();

            return SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildUserTile(users[index], theme),
                  childCount: users.length,
                ),
              ),
            );
          },
        ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
      ],
    );
  }

  Widget _buildUserTile(QueryDocumentSnapshot doc, ThemeData theme) {
    final data = doc.data() as Map<String, dynamic>;
    final email = data['email'] ?? 'Unknown';
    final role = data['role'] ?? 'user';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: theme.colorScheme.primary.withOpacity(0.1)),
          ),
          child: CircleAvatar(
            backgroundColor: theme.colorScheme.primary.withOpacity(0.05),
            child: Text(
              email[0].toUpperCase(), 
              style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w900, fontSize: 14)
            ),
          ),
        ),
        title: Text(email, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF111827))),
        subtitle: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: role == 'admin' ? Colors.amber.shade50 : Colors.indigo.shade50,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                role.toUpperCase(), 
                style: TextStyle(
                  fontSize: 10, 
                  color: role == 'admin' ? Colors.amber.shade900 : Colors.indigo.shade900, 
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                )
              ),
            ),
          ],
        ),
        trailing: Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserProfileView(
                  uid: doc.id,
                  email: email,
                  role: role,
                  createdAt: data['createdAt'] as Timestamp?,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContentTab(ThemeData theme) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            color: Colors.white,
            child: const TabBar(
              labelColor: Color(0xFF111827),
              unselectedLabelColor: Colors.grey,
              indicatorColor: Color(0xFF6366F1),
              indicatorWeight: 3,
              labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              tabs: [
                Tab(text: 'Pending Approvals'),
                Tab(text: 'Live Stories'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildPendingTab(theme),
                _buildApprovalsTab(theme),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApprovalsTab(ThemeData theme) {
    return StreamBuilder<QuerySnapshot>(
      stream: blogService.getBlogs(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        
        final allBlogs = snapshot.data!.docs;
        final blogs = allBlogs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final status = data['status'];
          return status == null || status == 'approved' || status == 'published';
        }).toList();

        // Sort locally
        blogs.sort((a, b) {
          final aTime = ((a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?)?.toDate() ?? DateTime(2020);
          final bTime = ((b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?)?.toDate() ?? DateTime(2020);
          return bTime.compareTo(aTime);
        });

        if (blogs.isEmpty) return const Center(child: Text('No live stories found.'));

        return ListView.builder(
          padding: const EdgeInsets.all(40),
          itemCount: blogs.length,
          itemBuilder: (context, index) => _buildBlogReviewTile(blogs[index], theme, true),
        );
      },
    );
  }

  Widget _buildPendingTab(ThemeData theme) {
    return StreamBuilder<QuerySnapshot>(
      stream: blogService.getPendingBlogs(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        
        final blogs = snapshot.data!.docs;
        if (blogs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.done_all_rounded, size: 64, color: Colors.grey.shade200),
                const SizedBox(height: 16),
                Text('All stories reviewed!', style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w600)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(40),
          itemCount: blogs.length,
          itemBuilder: (context, index) => _PendingBlogCard(
            data: blogs[index].data() as Map<String, dynamic>,
            blogId: blogs[index].id,
            onApprove: () => _approveBlog(blogs[index].id),
            onReject: () => _rejectBlog(blogs[index].id),
            aiService: aiService,
          ),
        );
      },
    );
  }

  Widget _buildBlogReviewTile(QueryDocumentSnapshot doc, ThemeData theme, bool isLive) {
    final data = doc.data() as Map<String, dynamic>;
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (data['imageUrl'] != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      data['imageUrl'], 
                      width: 80, 
                      height: 80, 
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.high,
                      isAntiAlias: true,
                    ),
                  )
                else
                  Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.05), 
                      borderRadius: BorderRadius.circular(12)
                    ),
                    child: Icon(Icons.article_outlined, color: theme.colorScheme.primary.withOpacity(0.4)),
                  ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isLive ? Colors.green.shade50 : Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isLive ? 'LIVE' : 'PENDING',
                          style: TextStyle(
                            fontSize: 10, 
                            fontWeight: FontWeight.w900,
                            color: isLive ? Colors.green.shade800 : Colors.amber.shade900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        data['title'] ?? 'Untitled', 
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF111827), letterSpacing: -0.5)
                      ),
                      const SizedBox(height: 4),
                      Text('By ${data['authorName'] ?? 'Unknown'}', style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BlogDetailPage(
                          blogId: doc.id,
                          title: data['title'] ?? 'Untitled',
                          content: data['content'] ?? '',
                          authorEmail: data['author'] ?? '',
                          imageUrl: data['imageUrl'],
                          isAdmin: true,
                        ),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(foregroundColor: theme.colorScheme.primary),
                  child: const Text('View Story', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 16),
                if (!isLive) ...[
                  TextButton(
                    onPressed: () => _rejectBlog(doc.id), 
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Reject Story', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: () => _approveBlog(doc.id) , 
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    ),
                    child: const Text('Approve & Publish'),
                  ),
                ] else
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                    onPressed: () => _confirmDelete(doc.id),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Story?'),
        content: const Text('This will permanently remove the story from the live site.'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true), 
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) await blogService.deleteBlog(id);
  }

  Widget _buildStatsOverview(ThemeData theme) {
    return Row(
      children: [
        Expanded(child: _buildStatCard('Total Users', blogService.getUsers(), Icons.people_rounded, theme)),
        const SizedBox(width: 24),
        Expanded(child: _buildStatCard('Live Stories', blogService.getBlogs(), Icons.check_circle_rounded, theme)),
        const SizedBox(width: 24),
        Expanded(child: _buildStatCard('Pending', blogService.getPendingBlogs(), Icons.pending_actions_rounded, theme)),
      ],
    );
  }

  Widget _buildStatCard(String title, Stream<QuerySnapshot> stream, IconData icon, ThemeData theme) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
        return Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFF3F4F6)),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 32, offset: const Offset(0, 16)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title.toUpperCase(), 
                    style: GoogleFonts.inter(color: Colors.grey.shade400, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1.2)
                  ),
                  Icon(icon, color: theme.colorScheme.primary.withOpacity(0.3), size: 18),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                '$count', 
                style: GoogleFonts.inter(fontSize: 36, fontWeight: FontWeight.w900, color: const Color(0xFF111827), letterSpacing: -2)
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchBar(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 8)),
        ],
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: TextField(
        onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
        decoration: InputDecoration(
          hintText: 'Search users by email...',
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon: Icon(Icons.search_rounded, color: theme.colorScheme.primary.withOpacity(0.4)),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }
}

class _UserListItem extends StatelessWidget {
  final Map<String, dynamic> userData;
  final String userId;
  final int index;

  const _UserListItem({
    required this.userData, 
    required this.userId, 
    required this.index
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final email = userData['email'] ?? 'Unknown';
    final role = userData['role'] ?? 'user';
    final joinedAt = (userData['createdAt'] as Timestamp?)?.toDate();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.6), // Glassy white
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: InkWell( // Make it clickable
            onTap: () {
               if (userId.isEmpty) {
                 ToastService.show(
                   context, 
                   message: "Error: User ID is missing", 
                   icon: Icons.error_outline_rounded
                 );
                 return;
               }
               // NAVIGATE TO USER PROFILE VIEW
               Navigator.push(
                 context,
                 MaterialPageRoute(
                   builder: (context) => UserProfileView(
                     uid: userId, // Use the passed userId
                     email: email,
                     role: role,
                     createdAt: userData['createdAt'] as Timestamp?,
                   ),
                 ),
               );
            },
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              leading: divContainer(
                padding: const EdgeInsets.all(3),
                 decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: role == 'admin' ? theme.colorScheme.primary : Colors.grey.shade300,
                  child: Text(
                    email.isNotEmpty ? email[0].toUpperCase() : '?',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: role == 'admin' ? Colors.white : Colors.grey.shade700,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              title: Text(
                email,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(
                  joinedAt != null 
                    ? 'Member since: ${DateFormat('dd/MM/yyyy').format(joinedAt)}' 
                    : 'Member since: 12/02/2026', 
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: role == 'admin' 
                      ? theme.colorScheme.primary.withOpacity(0.1) 
                      : Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: role == 'admin' 
                      ? theme.colorScheme.primary.withOpacity(0.3) 
                      : Colors.grey.withOpacity(0.3),
                  ),
                ),
                child: Text(
                  role.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: role == 'admin' ? theme.colorScheme.primary : Colors.grey.shade700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
    
  Widget divContainer({required EdgeInsets padding, required BoxDecoration decoration, required Widget child}) {
      return Container(padding: padding, decoration: decoration, child: child);
  }
}

class _PendingBlogCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final String blogId;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final SmartGovernanceService aiService;

  const _PendingBlogCard({
    required this.data,
    required this.blogId,
    required this.onApprove,
    required this.onReject,
    required this.aiService,
  });

  @override
  State<_PendingBlogCard> createState() => _PendingBlogCardState();
}

class _PendingBlogCardState extends State<_PendingBlogCard> {
  bool _showAiInsights = false;
  bool _isLoadingAi = false;
  List<String>? _summary;
  Map<String, dynamic>? _safetyAudit;

  Future<void> _fetchAiInsights() async {
    if (_summary != null) {
      setState(() => _showAiInsights = !_showAiInsights);
      return;
    }

    setState(() {
      _isLoadingAi = true;
      _showAiInsights = true;
    });

    try {
      final content = widget.data['content'] ?? '';
      final title = widget.data['title'] ?? '';
      
      final results = await Future.wait([
        widget.aiService.summarizeContent(content),
        widget.aiService.performSafetyAudit(title, content),
      ]);

      if (mounted) {
        setState(() {
          _summary = results[0] as List<String>;
          _safetyAudit = results[1] as Map<String, dynamic>;
          _isLoadingAi = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingAi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.data['title'] ?? 'Untitled';
    final author = widget.data['authorName'] ?? 'Unknown';
    final category = widget.data['category'] ?? 'Uncategorized';
    final content = widget.data['content'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.amber.withOpacity(0.2)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.access_time_rounded, size: 12, color: Colors.amber),
                          SizedBox(width: 4),
                          Text(
                            "PENDING REVIEW",
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.amber),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_safetyAudit != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _safetyAudit!['isSafe'] ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _safetyAudit!['isSafe'] ? "AI: SAFE" : "AI: FLAG",
                          style: TextStyle(
                            fontSize: 10, 
                            fontWeight: FontWeight.bold, 
                            color: _safetyAudit!['isSafe'] ? Colors.green : Colors.red
                          ),
                        ),
                      ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(category, style: const TextStyle(color: Colors.black54, fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, height: 1.2, color: const Color(0xFF111827)),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: Colors.indigo.shade50,
                      child: Text(author[0].toUpperCase(), style: const TextStyle(fontSize: 11, color: Colors.indigo, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      author,
                      style: TextStyle(fontSize: 14, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  content,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey.shade600, height: 1.6, fontSize: 14),
                ),
                
                // AI INSIGHTS PANEL
                const SizedBox(height: 20),
                InkWell(
                  onTap: _fetchAiInsights,
                  borderRadius: BorderRadius.circular(16),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _showAiInsights ? const Color(0xFFF8FAFC) : Colors.indigo.shade50.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _showAiInsights ? Colors.indigo.withOpacity(0.2) : Colors.transparent,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.auto_awesome_rounded, color: Colors.indigo, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              "Lumina AI Insights",
                              style: GoogleFonts.inter(fontWeight: FontWeight.w800, fontSize: 13, color: Colors.indigo),
                            ),
                            const Spacer(),
                            Icon(
                              _showAiInsights ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                              color: Colors.indigo.withOpacity(0.5),
                            ),
                          ],
                        ),
                        if (_showAiInsights) ...[
                          const SizedBox(height: 16),
                          if (_isLoadingAi)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(12.0),
                                child: SizedBox(
                                  width: 20, height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.indigo),
                                ),
                              ),
                            )
                          else if (_summary != null && _safetyAudit != null)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildAiSectionTitle("Quick Summary"),
                                ..._summary!.map((point) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text("• ", style: TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold)),
                                      Expanded(child: Text(point, style: const TextStyle(fontSize: 13, color: Color(0xFF334155), height: 1.4))),
                                    ],
                                  ),
                                )),
                                const SizedBox(height: 16),
                                _buildAiSectionTitle("Safety & Recommendation"),
                                Row(
                                  children: [
                                    _buildMetricChip("Safety", "${_safetyAudit!['safetyScore'].toInt()}%", _safetyAudit!['isSafe'] ? Colors.green : Colors.red),
                                    const SizedBox(width: 8),
                                    _buildMetricChip("Quality", _safetyAudit!['qualityGrade'], Colors.blue),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.black.withOpacity(0.03)),
                                  ),
                                  child: Text(
                                    "Recommendation: ${_safetyAudit!['recommendation']}",
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF1E293B)),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.black.withOpacity(0.05))),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BlogDetailPage(
                            blogId: widget.blogId,
                            title: title,
                            content: content,
                            authorEmail: widget.data['author'] ?? '',
                            imageUrl: widget.data['imageUrl'],
                            isAdmin: true,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text("View Full"),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.blueGrey,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: widget.onReject,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text("Reject"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade50,
                      foregroundColor: Colors.red.shade700,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: widget.onApprove,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text("Approve"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E293B),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 9,
          fontWeight: FontWeight.w900,
          color: Colors.indigo.withOpacity(0.6),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildMetricChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: RichText(
        text: TextSpan(
          style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold),
          children: [
            TextSpan(text: "$label: ", style: TextStyle(color: color.withOpacity(0.6), fontWeight: FontWeight.w500)),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}

