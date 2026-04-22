import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../pages/blog_detail_page.dart';
import '../pages/edit_blog_page.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../widgets/blog_action_bar.dart';
import '../widgets/quill_utility.dart';

class BlogCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final String blogId;
  final bool isAdmin;
  final VoidCallback onDelete;
  final int index;

  const BlogCard({
    super.key,
    required this.data,
    required this.blogId,
    required this.isAdmin,
    required this.onDelete,
    this.index = 0,
  });

  @override
  State<BlogCard> createState() => _BlogCardState();
}

class _BlogCardState extends State<BlogCard> {
  bool _isHovered = false;
  late String _plainTextSnippet;
  static final _dateFormat = DateFormat('MMM d, yyyy');

  @override
  void initState() {
    super.initState();
    _plainTextSnippet = QuillUtility.getPlainText(widget.data['content'] ?? '');
  }

  @override
  void didUpdateWidget(BlogCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data['content'] != widget.data['content']) {
      _plainTextSnippet = QuillUtility.getPlainText(widget.data['content'] ?? '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final category = widget.data['category'] ?? 'Technology';
    final imageUrl = widget.data['imageUrl'] ?? '';
    final title = widget.data['title'] ?? 'Untitled';
    final content = widget.data['content'] ?? '';
    final authorEmail = widget.data['author'] ?? 'Unknown';
    final authorName = widget.data['authorName'] ?? authorEmail.split('@')[0];
    final timestamp = widget.data['createdAt'] as dynamic;

    String dateStr = '';
    if (timestamp != null) {
      final DateTime dt =
          (timestamp is DateTime) ? timestamp : timestamp.toDate();
      dateStr = _dateFormat.format(dt);
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _isHovered ? -4 : 0, 0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isHovered
                ? theme.colorScheme.primary.withOpacity(0.18)
                : const Color(0xFFE5E7EB),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(_isHovered ? 0.10 : 0.05),
              blurRadius: _isHovered ? 28 : 12,
              offset: Offset(0, _isHovered ? 14 : 4),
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
                content: content,
                authorEmail: authorEmail,
                imageUrl: imageUrl,
                isAdmin: widget.isAdmin,
              ),
            ),
          ),
          // Stack content top-down, NO spaceBetween
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.max,
            children: [
              // ── IMAGE ──────────────────────────────────────────────
              Stack(
                children: [
                  SizedBox(
                    height: 220,
                    width: double.infinity,
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.low, // Significant performance gain
                            cacheWidth: 600, // Constraint memory usage
                            isAntiAlias: false, // Less expensive rendering
                            errorBuilder: (_, __, ___) =>
                                _buildPlaceholder(theme),
                          )
                        : _buildPlaceholder(theme),
                  ),
                  // Gradient overlay
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.30),
                          ],
                          stops: const [0.5, 1.0],
                        ),
                      ),
                    ),
                  ),
                  // Category badge
                  Positioned(
                    top: 14,
                    left: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        category.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // ── BODY ───────────────────────────────────────────────
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.max,
                  children: [
                    // Meta row
                    Row(
                      children: [
                        Icon(Icons.calendar_today_outlined,
                            size: 11, color: Colors.grey.shade400),
                        const SizedBox(width: 5),
                        Text(
                          dateStr.isNotEmpty ? dateStr : 'Recently',
                          style: const TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('·',
                            style: TextStyle(
                                color: Color(0xFFD1D5DB), fontSize: 12)),
                        const SizedBox(width: 8),
                        const Text('5 min read',
                            style: TextStyle(
                              color: Color(0xFF9CA3AF),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            )),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Title
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                        fontSize: 17,
                        height: 1.3,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    // Content Snippet
                    Flexible(
                      child: Text(
                        _plainTextSnippet,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                          color: const Color(0xFF6B7280),
                          fontSize: 13,
                        ),
                      ),
                    ),

                    const SizedBox(height: 4),
                    
                    // ── FOOTER ─────────────────────────────────────
                    const Divider(height: 16, thickness: 1, color: Color(0xFFF3F4F6)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: BlogActionBar(
                            data: widget.data, 
                            blogId: widget.blogId,
                            showDownload: false,
                          ),
                        ),
                        if (widget.isAdmin)
                          _buildAdminMenu(context, category, theme),
                      ],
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

  Widget _buildPlaceholder(ThemeData theme) {
    return Container(
      color: const Color(0xFFF9FAFB),
      child: Center(
        child: Icon(Icons.article_outlined,
            size: 32, color: Colors.grey.shade200),
      ),
    );
  }

  Widget _buildAdminMenu(
      BuildContext context, String category, ThemeData theme) {
    return PopupMenuButton<String>(
      offset: const Offset(0, 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 8,
      shadowColor: Colors.black.withOpacity(0.2),
      padding: EdgeInsets.zero,
      icon: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.more_horiz_rounded, size: 18, color: Colors.grey.shade600),
      ),
      onSelected: (value) {
        if (value == 'edit') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => EditBlogPage(
                blogId: widget.blogId,
                title: widget.data['title'],
                content: widget.data['content'],
                authorName: widget.data['authorName'] ??
                    widget.data['author'] ?? '',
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.edit_rounded, size: 16, color: Colors.blue.shade700),
              ),
              const SizedBox(width: 14),
              Text(
                'Edit Story',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF111827),
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'delete',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.delete_outline_rounded, size: 16, color: Colors.red.shade700),
              ),
              const SizedBox(width: 14),
              Text(
                'Delete Story',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.red.shade700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showDeleteDialog(BuildContext context) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.warning_amber_rounded, color: Colors.red.shade700, size: 24),
            ),
            const SizedBox(width: 16),
            Text(
              'Delete Story?',
              style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 20, color: const Color(0xFF111827)),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete this story? This action cannot be undone and will permanently remove the content.',
          style: GoogleFonts.inter(fontSize: 15, color: const Color(0xFF4B5563), height: 1.5),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    backgroundColor: Colors.grey.shade50,
                  ),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: const Color(0xFF6B7280)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    widget.onDelete();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    'Delete',
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
