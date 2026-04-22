import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/blog_service.dart';
import '../services/pdf_service.dart';
import '../services/toast_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart'; 

class CommentSection extends StatefulWidget {
  final String blogId;

  const CommentSection({super.key, required this.blogId});

  @override
  State<CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends State<CommentSection> {
  final TextEditingController _commentController = TextEditingController();
  final BlogService _blogService = BlogService();
  User? get _authUser => FirebaseAuth.instance.currentUser;
  String? _currentUserName;
  bool _isAdmin = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }
  
  Future<void> _fetchUserData() async {
    final user = _authUser;
    if (user == null) return;
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (userDoc.exists && mounted) {
        final data = userDoc.data();
        setState(() {
          _isAdmin = data?['role'] == 'admin';
          _currentUserName = data?['displayName'];
        });
      }
    } catch (e) {
      debugPrint("Error fetching user data: $e");
    }
  }

  Future<void> _submitComment() async {
    if (_commentController.text.trim().isEmpty) return;
    final user = _authUser;
    if (user == null) {
        ToastService.showLoginToast(context);
        return;
    }
    
    setState(() => _isLoading = true);
    try {
      await _blogService.addComment(
        widget.blogId, 
        _commentController.text.trim(), 
        user.email ?? 'Anonymous',
        authorUid: user.uid,
      );
      _commentController.clear();
      FocusManager.instance.primaryFocus?.unfocus();
    } catch (e) {
       ToastService.show(context, message: "Error: $e", icon: Icons.error_outline_rounded);
    } finally {
      if(mounted) setState(() => _isLoading = false);
    }
  }
  
  Future<void> _deleteComment(String commentId) async {
    await _blogService.deleteComment(widget.blogId, commentId);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Community Discussion',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w800,
                    fontSize: 26,
                    color: const Color(0xFF0F172A),
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Share your thoughts with the community',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
            StreamBuilder<QuerySnapshot>(
              stream: _blogService.getComments(widget.blogId),
              builder: (context, snapshot) {
                final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: theme.colorScheme.primary.withOpacity(0.1)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.chat_bubble_rounded, size: 14, color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        '$count',
                        style: GoogleFonts.inter(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 32),
        
        // INPUT FIELD - Redesigned
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 40,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                     // Visible Avatar
                     Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [theme.colorScheme.primary, theme.colorScheme.primary.withOpacity(0.7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: theme.colorScheme.primary.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 4)),
                        ],
                      ),
                      child: Center(
                        child: _authUser == null 
                          ? const Icon(Icons.person_rounded, color: Colors.white, size: 24)
                          : Text(
                              (_currentUserName ?? _authUser?.email ?? "U")[0].toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                              ),
                            ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: TextField(
                          controller: _commentController,
                          maxLines: null,
                          minLines: 1,
                          decoration: InputDecoration(
                            hintText: 'Join the conversation...',
                            hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 16),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            isDense: true,
                            filled: false,
                          ),
                          style: GoogleFonts.inter(
                            fontSize: 16, 
                            color: const Color(0xFF1E293B), 
                            height: 1.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'Markdown supported',
                      style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF94A3B8)),
                    ),
                    const SizedBox(width: 16),
                    _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : ElevatedButton(
                          onPressed: _submitComment,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                            elevation: 0,
                          ),
                          child: Text(
                            "Post Comment",
                            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 56),

        // COMMENTS LIST
        StreamBuilder<QuerySnapshot>(
          stream: _blogService.getComments(widget.blogId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.chat_bubble_outline_rounded, size: 40, color: Color(0xFF94A3B8)),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'No thoughts shared yet.',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 18, color: const Color(0xFF475569)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Start the discussion by sharing your opinion.',
                        style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 14),
                      ),
                    ],
                  ),
                ),
              );
            }

            final comments = snapshot.data!.docs;
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: comments.length,
              separatorBuilder: (_, __) => const SizedBox(height: 40),
              itemBuilder: (context, index) {
                final commentDoc = comments[index];
                final comment = commentDoc.data() as Map<String, dynamic>;
                final authorEmail = comment['author'] as String;
                final authorUid = comment['authorUid'] as String?;
                final dateStr = comment['createdAt'] != null 
                    ? DateFormat.yMMMd().format((comment['createdAt'] as Timestamp).toDate()) 
                    : 'Just now';

                return FutureBuilder<String>(
                  future: _getAuthorName(authorEmail, uid: authorUid),
                  initialData: authorEmail.split('@')[0],
                  builder: (context, nameSnapshot) {
                    final authorName = nameSnapshot.data ?? authorEmail.split('@')[0];
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Center(
                            child: Text(
                              authorName[0].toUpperCase(),
                              style: GoogleFonts.inter(
                                color: const Color(0xFF475569),
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    authorName,
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (authorEmail == _authUser?.email)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primary.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'You',
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                                      ),
                                    ),
                                  const Spacer(),
                                  Text(
                                    dateStr,
                                    style: GoogleFonts.inter(
                                      color: const Color(0xFF94A3B8),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (_authUser?.email == authorEmail || _isAdmin)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                                        onPressed: () => _deleteComment(commentDoc.id),
                                        color: const Color(0xFF94A3B8),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: const BorderRadius.only(
                                    topRight: Radius.circular(16),
                                    bottomLeft: Radius.circular(16),
                                    bottomRight: Radius.circular(16),
                                  ),
                                  border: Border.all(color: const Color(0xFFF1F5F9)),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                child: Text(
                                  comment['text'],
                                  style: GoogleFonts.inter(
                                    color: const Color(0xFF334155),
                                    height: 1.6,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }

  // Adding the missing helper method similar to home_page for consistency
  static final Map<String, String> _nameCache = {};
  Future<String> _getAuthorName(String email, {String? uid}) async {
    if (uid != null && _nameCache.containsKey(uid)) return _nameCache[uid]!;
    if (_nameCache.containsKey(email)) return _nameCache[email]!;
    
    // 1. Try UID lookup (usually more reliable permissions)
    if (uid != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
        if (doc.exists) {
          final name = doc.data()?['displayName'];
          if (name != null) {
            _nameCache[uid] = name;
            return name;
          }
        }
      } catch (_) {}
    }

    // 2. Fallback to Email lookup (requires list permissions)
    try {
      final query = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();
      if (query.docs.isNotEmpty) {
        final name = query.docs.first.data()['displayName'] ?? email.split('@')[0];
        _nameCache[email] = name;
        return name;
      }
    } catch (_) {}
    
    return email.split('@')[0];
  }
}
