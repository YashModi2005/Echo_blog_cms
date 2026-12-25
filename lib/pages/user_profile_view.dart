import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/blog_service.dart';
import '../widgets/inner_page_header.dart';
import '../widgets/blog_card.dart';
import 'package:intl/intl.dart';

class UserProfileView extends StatelessWidget {
  final String uid;
  final String email;
  final String role;
  final Timestamp? createdAt;

  const UserProfileView({
    super.key,
    required this.uid,
    required this.email,
    required this.role,
    this.createdAt,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: Column(
        children: [
          const InnerPageHeader(title: "User Insights"),
          Expanded(
            child: FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                
                final data = snapshot.data?.data() as Map<String, dynamic>? ?? {};
                final displayName = data['displayName'] ?? email.split('@')[0];
                final bio = data['bio'] as String? ?? "No bio provided.";
                
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(isDesktop ? 40.0 : 20.0),
                            child: Container(
                              padding: EdgeInsets.all(isDesktop ? 48.0 : 24.0),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 40, offset: const Offset(0, 10)),
                                ],
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: theme.colorScheme.primary.withOpacity(0.1), width: 4),
                                    ),
                                    child: CircleAvatar(
                                      radius: 50,
                                      backgroundColor: theme.colorScheme.primary.withOpacity(0.05),
                                      child: Text(
                                        email.isNotEmpty ? email[0].toUpperCase() : '?',
                                        style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: theme.colorScheme.primary),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Text(
                                    displayName,
                                    style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -0.5, color: const Color(0xFF111827)),
                                  ),
                                  Text(email, style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: role == 'admin' ? Colors.amber.shade50 : theme.colorScheme.primary.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      role.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1,
                                        color: role == 'admin' ? Colors.amber.shade900 : theme.colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Text(
                                    bio,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(height: 1.6, color: Colors.grey.shade700, fontSize: 15),
                                  ),
                                  const SizedBox(height: 48),
                                  Row(
                                    children: [
                                      Container(
                                        width: 4, height: 16,
                                        decoration: BoxDecoration(color: theme.colorScheme.primary, borderRadius: BorderRadius.circular(2)),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        "Stories by $displayName", 
                                        style: GoogleFonts.inter(fontWeight: FontWeight.w800, fontSize: 16, color: const Color(0xFF111827)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        
                        StreamBuilder<QuerySnapshot>(
                          stream: BlogService().getUserBlogs(email),
                          builder: (context, blogSnapshot) {
                            if (blogSnapshot.connectionState == ConnectionState.waiting) return const SliverToBoxAdapter(child: SizedBox());
                            if (!blogSnapshot.hasData || blogSnapshot.data!.docs.isEmpty) {
                              return SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 40),
                                  child: Center(
                                    child: Column(
                                      children: [
                                        Icon(Icons.auto_stories_outlined, size: 48, color: Colors.grey.shade200),
                                        const SizedBox(height: 16),
                                        Text("No published stories yet.", style: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.w600)),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }
              
                            final blogs = blogSnapshot.data!.docs;
                            return SliverPadding(
                              padding: EdgeInsets.symmetric(horizontal: isDesktop ? 40 : 20),
                              sliver: SliverGrid(
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: isDesktop ? 2 : 1,
                                  childAspectRatio: 0.9,
                                  crossAxisSpacing: 24,
                                  mainAxisSpacing: 24,
                                ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final blogData = blogs[index].data() as Map<String, dynamic>;
                                    return BlogCard(
                                      data: blogData,
                                      blogId: blogs[index].id,
                                      isAdmin: false, 
                                      onDelete: () => BlogService().deleteBlog(blogs[index].id),
                                      index: index,
                                    );
                                  },
                                  childCount: blogs.length,
                                ),
                              ),
                            );
                          },
                        ),
                        const SliverPadding(padding: EdgeInsets.only(bottom: 64)),
                      ],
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
}
