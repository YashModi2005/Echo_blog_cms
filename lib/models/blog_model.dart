import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';

class Blog {
  final String id;
  final String title;
  final String content;
  final String author;
  final String authorName;
  final String? imageUrl;
  final String category;
  final String status; // 'draft', 'pending', 'published'
  final DateTime createdAt;
  final List<String> likes;
  final List<String> dislikes;
  final List<String> savedBy;
  final int views;
  final int likesCount;
  final int savesCount;
  final int commentsCount;

  Blog({
    required this.id,
    required this.title,
    required this.content,
    required this.author,
    required this.authorName,
    this.imageUrl,
    required this.category,
    required this.status,
    required this.createdAt,
    required this.likes,
    required this.dislikes,
    required this.savedBy,
    required this.views,
    required this.likesCount,
    required this.savesCount,
    required this.commentsCount,
  });

  factory Blog.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Blog(
      id: doc.id,
      title: data['title'] ?? '',
      content: (data['content'] is String) ? data['content'] : jsonEncode(data['content'] ?? []),
      author: data['author'] ?? '',
      authorName: data['authorName'] ?? '',
      imageUrl: data['imageUrl'],
      category: data['category'] ?? '',
      status: data['status'] ?? 'published', // Default to published for legacy
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      likes: List<String>.from(data['likes'] ?? []),
      dislikes: List<String>.from(data['dislikes'] ?? []),
      savedBy: List<String>.from(data['savedBy'] ?? []),
      views: data['views'] ?? 0,
      likesCount: data['likesCount'] ?? 0,
      savesCount: data['savesCount'] ?? 0,
      commentsCount: data['commentsCount'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'content': content,
      'author': author,
      'authorName': authorName,
      'imageUrl': imageUrl,
      'category': category,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'likes': likes,
      'dislikes': dislikes,
      'savedBy': savedBy,
      'views': views,
      'likesCount': likesCount,
      'savesCount': savesCount,
      'commentsCount': commentsCount,
    };
  }
}
