import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/blog_service.dart';
import '../pages/admin_dashboard_page.dart';

class AdminNotifications extends StatelessWidget {
  const AdminNotifications({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<QuerySnapshot>(
      stream: BlogService().getPendingBlogs(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Icon(Icons.notifications_none_rounded, color: Color(0xFF6B7280));
        }

        final pendingCount = snapshot.data!.docs.length;
        final pendingBlogs = snapshot.data!.docs;

        return PopupMenuButton<String>(
          offset: const Offset(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          position: PopupMenuPosition.under,
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.notifications_active_rounded, color: Color(0xFF6B7280)),
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Text(
                    pendingCount.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
          onSelected: (value) {
            if (value == 'review_all') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminDashboardPage(initialIndex: 2)),
              );
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              enabled: false,
              child: Text(
                'Pending Approvals ($pendingCount)',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: const Color(0xFF111827),
                ),
              ),
            ),
            const PopupMenuDivider(),
            ...pendingBlogs.take(3).map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return PopupMenuItem(
                value: 'review_${doc.id}',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['title'] ?? 'Untitled',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'by ${data['authorName'] ?? 'Unknown'}',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                    ),
                  ],
                ),
              );
            }).toList(),
            const PopupMenuDivider(),
            PopupMenuItem(
              value: 'review_all',
              child: Center(
                child: Text(
                  'Review Now',
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
