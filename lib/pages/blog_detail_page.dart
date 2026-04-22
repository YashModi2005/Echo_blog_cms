import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/blog_service.dart';
import '../widgets/comment_section.dart';
import '../widgets/blog_action_bar.dart';
import '../services/toast_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'edit_blog_page.dart';
import 'user_profile_view.dart';

class BlogDetailPage extends StatefulWidget {
  final String blogId;
  final String title;
  final String content;
  final String authorEmail;
  final String? imageUrl;
  final bool isAdmin;

  const BlogDetailPage({
    super.key,
    required this.blogId,
    required this.title,
    required this.content,
    required this.authorEmail,
    this.imageUrl,
    this.isAdmin = false,
  });

  @override
  State<BlogDetailPage> createState() => _BlogDetailPageState();
}

class _BlogDetailPageState extends State<BlogDetailPage> {
  final BlogService _blogService = BlogService();
  final User? currentUser = FirebaseAuth.instance.currentUser;
  late Future<QuerySnapshot> _authorFuture;
  late Future<DocumentSnapshot> _blogDocFuture;

  @override
  void initState() {
    super.initState();
    _blogService.incrementView(widget.blogId);
    _authorFuture = FirebaseFirestore.instance
        .collection('users')
        .where('email', whereIn: [widget.authorEmail, widget.authorEmail.toLowerCase()])
        .limit(1)
        .get();
    _blogDocFuture = FirebaseFirestore.instance
        .collection('blogs')
        .doc(widget.blogId)
        .get();
  }

  String _extractPlainText(String content) {
    try {
      final json = jsonDecode(content);
      if (json is List) {
        final buffer = StringBuffer();
        for (final op in json) {
          if (op is Map && op['insert'] is String) {
            buffer.write(op['insert']);
          }
        }
        return buffer.toString().trim();
      }
    } catch (_) {}
    return content;
  }

  List<String> _generateSections(String content) {
    final paragraphs = content.split(RegExp(r'\n\n+'));
    final sections = <String>[];
    for (int i = 0; i < paragraphs.length && i < 6; i++) {
      final para = paragraphs[i].trim();
      if (para.isEmpty || para.length < 15) continue;
      final firstSentence = para.contains('.')
          ? para.substring(0, para.indexOf('.') + 1)
          : para;
      final title = firstSentence.length > 40
          ? '${firstSentence.substring(0, 37)}...'
          : firstSentence;
      sections.add(title);
    }
    return sections;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 1000;

    return Scaffold(
      backgroundColor: const Color(0xFFECECEC),
      body: FutureBuilder<DocumentSnapshot>(
        future: _blogDocFuture,
        builder: (context, blogSnapshot) {
          final blogData = blogSnapshot.hasData && blogSnapshot.data!.exists
              ? blogSnapshot.data!.data() as Map<String, dynamic>
              : <String, dynamic>{};

          final category = blogData['category'] ?? 'General';
          final readingTime = blogData['readingTime'] ??
              (widget.content.split(RegExp(r'\s+')).length / 200).ceil();
          final createdAt = blogData['createdAt'] as Timestamp?;
          final displayContent = _extractPlainText(widget.content);
          final sections = _generateSections(displayContent);

          return SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 32 : 12,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [
                      // ═══════════════════════════════════════
                      // HERO CARD (Image + Title + Meta)
                      // ═══════════════════════════════════════
                      _buildHeroCard(isDesktop, category, readingTime),

                      const SizedBox(height: 2),

                      // ═══════════════════════════════════════
                      // MAIN CONTENT CARD
                      // ═══════════════════════════════════════
                      Container(
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(20),
                            bottomRight: Radius.circular(20),
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(isDesktop ? 48 : 24),
                          child: isDesktop
                              ? _buildDesktopLayout(displayContent, sections, blogData, createdAt)
                              : _buildMobileLayout(displayContent, sections, blogData, createdAt),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // HERO CARD
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Widget _buildHeroCard(bool isDesktop, String category, int readingTime) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(20),
        topRight: Radius.circular(20),
      ),
      child: SizedBox(
        height: isDesktop ? 420 : 320,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Image
            if (widget.imageUrl != null && widget.imageUrl!.isNotEmpty)
              Image.network(
                widget.imageUrl!,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                isAntiAlias: true,
                errorBuilder: (_, __, ___) => _defaultGradient(),
              )
            else
              _defaultGradient(),

            // Gradient overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.1),
                    Colors.black.withOpacity(0.25),
                    Colors.black.withOpacity(0.7),
                  ],
                  stops: const [0.0, 0.35, 1.0],
                ),
              ),
            ),

            // Nav bar
            Positioned(
              top: 16,
              left: isDesktop ? 32 : 16,
              right: isDesktop ? 32 : 16,
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.arrow_back_ios_rounded, size: 14, color: Colors.white70),
                        const SizedBox(width: 6),
                        Container(
                          height: 28,
                          width: 28,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6366F1), Color(0xFF3B82F6)],
                            ),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: const Icon(Icons.eco_rounded, color: Colors.white, size: 15),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Echo',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                            color: Colors.white,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (widget.isAdmin)
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EditBlogPage(
                              blogId: widget.blogId,
                              title: widget.title,
                              content: widget.content,
                              authorName: widget.authorEmail,
                              imageUrl: widget.imageUrl,
                            ),
                          ),
                        ).then((updated) {
                          if (updated == true) Navigator.pop(context);
                        });
                      },
                      icon: const Icon(Icons.edit_outlined, size: 14),
                      label: Text('Edit', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: Colors.white.withOpacity(0.3)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                ],
              ),
            ),

            // Title + Meta
            Positioned(
              bottom: 28,
              left: isDesktop ? 40 : 20,
              right: isDesktop ? 40 : 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isDesktop ? 600 : double.infinity),
                    child: Text(
                      widget.title,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: isDesktop ? 36 : 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FutureBuilder<QuerySnapshot>(
                    future: _authorFuture,
                    builder: (context, snapshot) {
                      final userData = snapshot.hasData && snapshot.data!.docs.isNotEmpty
                          ? snapshot.data!.docs.first.data() as Map<String, dynamic>
                          : null;
                      final displayName = userData?['displayName'] ?? widget.authorEmail.split('@')[0];
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _chip(displayName, Icons.person_outline_rounded),
                          _chip('$readingTime Mins. Read', Icons.schedule_rounded),
                          _chip(category, null),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _defaultGradient() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E), Color(0xFF0F3460)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }

  Widget _chip(String label, IconData? icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.35),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: Colors.white70),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // DESKTOP LAYOUT (Content left + Sidebar right)
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Widget _buildDesktopLayout(
    String displayContent,
    List<String> sections,
    Map<String, dynamic> blogData,
    Timestamp? createdAt,
  ) {
    return Column(
      children: [
        // Two-column: Content + Sidebar
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // LEFT — Article
            Expanded(
              flex: 7,
              child: _buildArticleBody(displayContent),
            ),
            const SizedBox(width: 48),
            // RIGHT — Sticky Sidebar
            SizedBox(
              width: 240,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (sections.length >= 2) ...[
                    _buildTocCard(sections),
                    const SizedBox(height: 24),
                  ],
                  _buildActionBarCard(blogData, createdAt),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 48),
        const Divider(color: Color(0xFFF0F0F0), height: 1),
        const SizedBox(height: 40),

        // Author + Comments (full width)
        _buildAuthorCard(),
        const SizedBox(height: 40),
        const Divider(color: Color(0xFFF0F0F0), height: 1),
        const SizedBox(height: 40),
        CommentSection(blogId: widget.blogId),
        const SizedBox(height: 40),
      ],
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // MOBILE LAYOUT (Single column)
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Widget _buildMobileLayout(
    String displayContent,
    List<String> sections,
    Map<String, dynamic> blogData,
    Timestamp? createdAt,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildArticleBody(displayContent),

        const SizedBox(height: 32),

        _buildActionBarCard(blogData, createdAt),

        const SizedBox(height: 32),
        const Divider(color: Color(0xFFF0F0F0), height: 1),
        const SizedBox(height: 32),

        _buildAuthorCard(),

        const SizedBox(height: 32),
        const Divider(color: Color(0xFFF0F0F0), height: 1),
        const SizedBox(height: 32),

        CommentSection(blogId: widget.blogId),
        const SizedBox(height: 32),
      ],
    );
  }

  // ─── ARTICLE BODY ─────────────────────────────────────────────
  Widget _buildArticleBody(String displayContent) {
    final lines = displayContent.split(RegExp(r'\n'));
    final widgets = <Widget>[];
    final buffer = StringBuffer();
    bool isFirstParagraph = true;

    void flushBuffer() {
      final text = buffer.toString().trim();
      if (text.isEmpty) return;

      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: SelectableText(
            text,
            style: GoogleFonts.sourceSerif4(
              fontSize: isFirstParagraph ? 17.5 : 16,
              height: 1.9,
              color: const Color(0xFF374151),
              fontWeight: isFirstParagraph ? FontWeight.w400 : FontWeight.w400,
              letterSpacing: 0.1,
            ),
          ),
        ),
      );
      isFirstParagraph = false;
      buffer.clear();
    }

    for (final line in lines) {
      final trimmed = line.trim();

      if (trimmed.isEmpty) {
        flushBuffer();
        continue;
      }

      // Detect headings: short lines that don't end with common punctuation
      // and are not just numbers/symbols
      final isHeading = trimmed.length < 80 &&
          !trimmed.endsWith('.') &&
          !trimmed.endsWith(',') &&
          !trimmed.endsWith(';') &&
          !trimmed.endsWith(':') &&
          !trimmed.startsWith('"') &&
          !trimmed.startsWith('(') &&
          trimmed.split(' ').length <= 12 &&
          trimmed.length > 2 &&
          RegExp(r'[A-Z]').hasMatch(trimmed[0]);

      // Check if this looks like a list item or short fragment vs actual heading
      final looksLikeListItem = trimmed.startsWith('-') ||
          trimmed.startsWith('•') ||
          trimmed.startsWith('*') ||
          RegExp(r'^\d+[\.\)]').hasMatch(trimmed);

      if (isHeading && !looksLikeListItem && buffer.toString().trim().isNotEmpty) {
        flushBuffer();
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 12),
            child: SelectableText(
              trimmed,
              style: GoogleFonts.playfairDisplay(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF111827),
                height: 1.35,
                letterSpacing: -0.3,
              ),
            ),
          ),
        );
      } else if (isHeading && !looksLikeListItem && buffer.toString().trim().isEmpty) {
        // Heading at start or after another heading
        widgets.add(
          Padding(
            padding: EdgeInsets.only(top: widgets.isEmpty ? 0 : 8, bottom: 8),
            child: SelectableText(
              trimmed,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF4B5563),
                height: 1.5,
              ),
            ),
          ),
        );
      } else {
        if (buffer.isNotEmpty) buffer.write(' ');
        buffer.write(trimmed);
      }
    }

    flushBuffer();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  // ─── TABLE OF CONTENTS CARD ───────────────────────────────────
  Widget _buildTocCard(List<String> sections) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: sections.asMap().entries.map((entry) {
        final i = entry.key;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: i == 0 ? const Color(0xFF6366F1) : const Color(0xFFE5E7EB),
                width: 3,
              ),
            ),
          ),
          child: Text(
            entry.value,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w400,
              color: i == 0 ? const Color(0xFF111827) : const Color(0xFF6B7280),
              height: 1.4,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
    );
  }

  // ─── SHARE CARD ───────────────────────────────────────────────
  Widget _buildShareCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SHARE',
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
            color: const Color(0xFF9CA3AF),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _shareIcon(Icons.link_rounded),
            const SizedBox(width: 8),
            _shareIcon(Icons.bookmark_border_rounded),
            const SizedBox(width: 8),
            _shareIcon(Icons.share_rounded),
          ],
        ),
      ],
    );
  }

  Widget _shareIcon(IconData icon) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 16, color: const Color(0xFF374151)),
    );
  }

  // ─── ACTION BAR CARD ──────────────────────────────────────────
  Widget _buildActionBarCard(Map<String, dynamic> blogData, Timestamp? createdAt) {
    return BlogActionBar(
      data: {
        'title': widget.title,
        'content': widget.content,
        'authorName': widget.authorEmail,
        'imageUrl': widget.imageUrl,
        'status': 'approved',
        'createdAt': createdAt ?? Timestamp.now(),
      },
      blogId: widget.blogId,
      isFullPage: true,
      showDownload: true,
    );
  }

  // ─── AUTHOR CARD ──────────────────────────────────────────────
  Widget _buildAuthorCard() {
    return FutureBuilder<QuerySnapshot>(
      future: _authorFuture,
      builder: (context, snapshot) {
        final userData = snapshot.hasData && snapshot.data!.docs.isNotEmpty
            ? snapshot.data!.docs.first.data() as Map<String, dynamic>
            : null;
        final displayName = userData?['displayName'] ?? widget.authorEmail.split('@')[0];
        final bio = userData?['bio'] ?? "A passionate writer sharing insights on the Echo platform.";
        final uid = snapshot.hasData && snapshot.data!.docs.isNotEmpty
            ? snapshot.data!.docs.first.id
            : null;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF0F0F0)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF3B82F6)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    displayName[0].toUpperCase(),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WRITTEN BY',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: const Color(0xFF9CA3AF),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            displayName,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF111827),
                            ),
                          ),
                        ),
                        if (uid != null)
                          OutlinedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => UserProfileView(
                                    uid: uid,
                                    email: widget.authorEmail,
                                    role: userData?['role'] ?? 'user',
                                  ),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF374151),
                              side: const BorderSide(color: Color(0xFFE5E7EB)),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12),
                            ),
                            child: const Text('View Profile'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      bio,
                      style: GoogleFonts.inter(fontSize: 13, height: 1.6, color: const Color(0xFF6B7280)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
