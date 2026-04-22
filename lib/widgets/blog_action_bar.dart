import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/blog_service.dart';
import '../services/pdf_service.dart';
import '../services/toast_service.dart';
import '../auth/login_page.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/smart_governance_service.dart';

class BlogActionBar extends StatefulWidget {
  final Map<String, dynamic> data;
  final String blogId;
  final bool isFullPage;
  final bool showDownload;

  const BlogActionBar({
    super.key,
    required this.data,
    required this.blogId,
    this.isFullPage = false,
    this.showDownload = true,
  });

  @override
  State<BlogActionBar> createState() => _BlogActionBarState();
}

class _BlogActionBarState extends State<BlogActionBar> with TickerProviderStateMixin {
  final BlogService _blogService = BlogService();
  final SmartGovernanceService _aiService = SmartGovernanceService();
  User? get currentUser => FirebaseAuth.instance.currentUser;
  late AnimationController _likeController;
  late AnimationController _saveController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _saveScaleAnimation;
  bool _isDownloading = false;
  bool _isSummarizing = false;
  


  @override
  void initState() {
    super.initState();
    _likeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.4), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.4, end: 1.0), weight: 50),
    ]).animate(_likeController);

    _saveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _saveScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.4), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.4, end: 1.0), weight: 50),
    ]).animate(_saveController);

  }



  @override
  void dispose() {
    _likeController.dispose();
    _saveController.dispose();
    super.dispose();
  }

  void _handleLike() async {
    if (currentUser == null) {
      _showLoginMessage();
      return;
    }
    _likeController.forward(from: 0);
    await _blogService.toggleLike(widget.blogId);
  }

  void _handleSave() async {
    if (currentUser == null) {
      ToastService.show(
        context, 
        message: "Please login to save blogs", 
        icon: Icons.login_rounded,
        actionLabel: "Login",
        onActionPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const LoginPage()),
          );
        },
      );
      return;
    }
    _saveController.forward(from: 0);
    try {
      await _blogService.toggleSave(widget.blogId);
    } catch (e) {
      if (mounted) {
        ToastService.show(
          context, 
          message: e.toString().contains('permission-denied') 
              ? "Permission Denied: Update Firestore Rules" 
              : "Error saving blog: $e", 
          icon: Icons.error_outline_rounded
        );
      }
    }
  }

  void _handleDownload() async {
    if (widget.data['status'] != 'approved' && widget.data['status'] != 'published') {
      ToastService.show(
        context, 
        message: 'Only approved blogs can be downloaded', 
        icon: Icons.info_outline_rounded
      );
      return;
    }

    setState(() => _isDownloading = true);
    try {
      await PdfService.generateBlogPdf(
        title: widget.data['title'] ?? 'Untitled',
        content: widget.data['content'] ?? 'No content',
        author: widget.data['authorName'] ?? widget.data['author'] ?? 'Unknown',
        date: (widget.data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
    } catch (e) {
      ToastService.show(
        context, 
        message: 'Error generating PDF: $e', 
        icon: Icons.error_outline_rounded
      );
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  void _handleAiSummary() async {
    if (currentUser == null) {
      ToastService.show(
        context, 
        message: "Login to unlock AI Summary ✨", 
        icon: Icons.auto_awesome_rounded,
        actionLabel: "Login",
        onActionPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const LoginPage()),
          );
        },
      );
      return;
    }

    setState(() => _isSummarizing = true);
    try {
      final summary = await _aiService.summarizeContent(widget.data['content'] ?? '');
      if (mounted) {
        _showSummaryDialog(summary);
      }
    } catch (e) {
      if (mounted) {
        ToastService.show(context, message: "Could not generate summary", icon: Icons.error_outline_rounded);
      }
    } finally {
      if (mounted) setState(() => _isSummarizing = false);
    }
  }

  void _showSummaryDialog(List<String> points) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.auto_awesome_rounded, color: Colors.indigo, size: 20),
            const SizedBox(width: 12),
            Text(
              "Lumina AI Summary",
              style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 18),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Here are the key takeaways from this story:",
              style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 20),
            ...points.map((p) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    width: 6, height: 6,
                    decoration: const BoxDecoration(color: Colors.indigo, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      p,
                      style: GoogleFonts.inter(fontSize: 14, height: 1.5, color: const Color(0xFF1E293B)),
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("Close", style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: Colors.indigo)),
          ),
        ],
      ),
    );
  }

  void _showLoginMessage() {
    ToastService.showLoginToast(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(vertical: widget.isFullPage ? 16 : 8),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          _buildLikeItem(),
          _buildSaveItem(),
          _buildAiSummaryItem(),
          if (widget.showDownload && (widget.data['status'] == 'approved' || widget.data['status'] == 'published'))
            _buildDownloadItem(),
        ],
      ),
    );
  }

  Widget _buildLikeItem() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('blogs').doc(widget.blogId).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return _actionButton(Icons.favorite_outline, "0", Colors.grey, _handleLike);
        
        final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};
        final List likes = data['likes'] ?? [];
        final isLiked = currentUser != null && likes.contains(currentUser!.uid);

        return ScaleTransition(
          scale: _scaleAnimation,
          child: _actionButton(
            isLiked ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
            likes.length.toString(),
            isLiked ? Colors.red : Colors.grey.shade600,
            _handleLike,
            active: isLiked,
          ),
        );
      },
    );
  }

  Widget _buildSaveItem() {
    return StreamBuilder<bool>(
      stream: _blogService.isSaved(widget.blogId),
      builder: (context, snapshot) {
        final theme = Theme.of(context);
        final isSaved = snapshot.data ?? false;
        return ScaleTransition(
          scale: _saveScaleAnimation,
          child: _actionButton(
            isSaved ? Icons.bookmark : Icons.bookmark_border,
            isSaved ? "Saved" : "Save",
            isSaved ? theme.colorScheme.primary : Colors.grey.shade600,
            _handleSave,
            active: isSaved,
          ),
        );
      },
    );
  }

  Widget _buildDownloadItem() {
    return _isDownloading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey),
          )
        : _actionButton(
            Icons.download_rounded,
            "Download Blog",
            Colors.grey.shade600,
            _handleDownload,
          );
  }

  Widget _buildAiSummaryItem() {
    return _isSummarizing
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.indigo),
          )
        : _actionButton(
            Icons.auto_awesome_rounded,
            "AI Summary",
            Colors.indigo,
            _handleAiSummary,
            active: true,
          );
  }

  Widget _actionButton(IconData icon, String label, Color color, VoidCallback onTap, {bool active = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
