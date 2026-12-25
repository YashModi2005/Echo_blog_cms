import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';


class BlogService {
  final CollectionReference blogs =
      FirebaseFirestore.instance.collection('blogs');
  final FirebaseStorage storage = FirebaseStorage.instance;

  // READ PUBLIC BLOGS (ONE-TIME FETCH)
  Future<QuerySnapshot> fetchBlogs() {
    return blogs.where('status', whereIn: ['published', 'approved']).get();
  }

  // READ PUBLIC BLOGS (STREAM)
  // Supports both 'published' and legacy 'approved' statuses
  Stream<QuerySnapshot> getBlogs() {
    return blogs
        .where('status', whereIn: ['published', 'approved'])
        .snapshots();
  }

  // READ PENDING BLOGS (ADMIN ONLY)
  Stream<QuerySnapshot> getPendingBlogs() {
    return blogs
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  // READ USER BLOGS BY STATUS
  Stream<QuerySnapshot> getAuthorBlogsByStatus(String email, String status) {
    // If asking for 'published', also include legacy 'approved'
    if (status == 'published') {
      return blogs
          .where('author', isEqualTo: email)
          .where('status', whereIn: ['published', 'approved'])
          .orderBy('createdAt', descending: true)
          .snapshots();
    }
    
    return blogs
        .where('author', isEqualTo: email)
        .where('status', isEqualTo: status)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // READ USER BLOGS
  Stream<QuerySnapshot> getUserBlogs(String email) {
    return blogs
        .where('author', isEqualTo: email)
        .where('status', whereIn: ['published', 'approved'])
        .snapshots();
  }

  // CREATE
  Future<void> addBlog({
    required String title,
    required String content, // Stored as JSON Delta string for Rich Text
    required String author,
    String? authorName,
    String? authorAvatar, // New field
    String? imageUrl,
    required String category,
    required String status,
    int? readingTime, // New field
  }) async {
    await blogs.add({
      'title': title,
      'content': content,
      'author': author,
      'authorName': authorName ?? author.split('@')[0],
      'authorAvatar': authorAvatar,
      'imageUrl': imageUrl,
      'category': category,
      'status': status,
      'readingTime': readingTime ?? calculateReadingTime(content),
      'createdAt': Timestamp.now(),
      'updatedAt': Timestamp.now(),
      'likes': [],
      'dislikes': [],
      'savedBy': [],
      'views': 0,
      'likesCount': 0,
      'savesCount': 0,
      'commentsCount': 0,
      'wordCount': content.split(RegExp(r'\s+')).length,
    });
  }

  // UPDATE
  Future<void> updateBlog({
    required String blogId,
    required String title,
    required String content,
    String? authorName,
    String? authorAvatar,
    String? imageUrl,
    required String category,
    String? status,
    int? readingTime,
  }) async {
    await blogs.doc(blogId).update({
      'title': title,
      'content': content,
      if (authorName != null) 'authorName': authorName,
      if (authorAvatar != null) 'authorAvatar': authorAvatar,
      if (imageUrl != null) 'imageUrl': imageUrl,
      'category': category,
      if (status != null) 'status': status,
      'readingTime': readingTime ?? calculateReadingTime(content),
      'updatedAt': Timestamp.now(),
      'wordCount': content.split(RegExp(r'\s+')).length,
    });
  }

  // IMAGE UPLOAD TO STORAGE
  Future<String?> uploadCoverImage(File imageFile, String blogId) async {
    try {
      final ref = storage.ref().child('blog_covers').child('$blogId.jpg');
      await ref.putFile(imageFile);
      return await ref.getDownloadURL();
    } catch (e) {
      print('Error uploading image: $e');
      return null;
    }
  }

  // UTILITY: Calculate Reading Time
  int calculateReadingTime(String content) {
    // Average reading speed is 200-250 words per minute
    final words = content.split(RegExp(r'\s+')).length;
    return (words / 200).ceil();
  }

  // MODERATION ACTIONS
  Future<void> approveBlog(String blogId) async {
    await blogs.doc(blogId).update({'status': 'published'});
  }

  Future<void> rejectBlog(String blogId) async {
    // For now, rejection simply deletes the blog request. 
    // Alternatively, we could set status to 'rejected' if we want to show history.
    await blogs.doc(blogId).delete();
  }

  // DELETE
  Future<void> deleteBlog(String blogId) async {
    await blogs.doc(blogId).delete();
  }

  // 💬 COMMENTS SUB-COLLECTION

  Stream<QuerySnapshot> getComments(String blogId) {
    return blogs
        .doc(blogId)
        .collection('comments')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> addComment(String blogId, String text, String author, {String? authorUid}) async {
    await blogs.doc(blogId).collection('comments').add({
      'text': text,
      'author': author,
      if (authorUid != null) 'authorUid': authorUid,
      'createdAt': Timestamp.now(),
    });
    await blogs.doc(blogId).update({
      'commentsCount': FieldValue.increment(1)
    });
  }

  Future<void> deleteComment(String blogId, String commentId) async {
    await blogs.doc(blogId).collection('comments').doc(commentId).delete();
    await blogs.doc(blogId).update({
      'commentsCount': FieldValue.increment(-1)
    });
  }

  // ❤️ LIKES & DISLIKES
  Future<void> toggleLike(String blogId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final docRef = blogs.doc(blogId);
    final doc = await docRef.get();

    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      final List<dynamic> likes = data['likes'] is List ? data['likes'] : [];

      if (likes.contains(user.uid)) {
        // Unlike
        await docRef.update({
          'likes': FieldValue.arrayRemove([user.uid]),
          'likesCount': FieldValue.increment(-1),
        });
      } else {
        // Like (and remove from dislikes if present)
        await docRef.update({
          'likes': FieldValue.arrayUnion([user.uid]),
          'likesCount': FieldValue.increment(1),
          'dislikes': FieldValue.arrayRemove([user.uid])
        });
      }
    }
  }

  Future<void> toggleDislike(String blogId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final docRef = blogs.doc(blogId);
    final doc = await docRef.get();

    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      final List<dynamic> dislikes =
          data['dislikes'] is List ? data['dislikes'] : [];

      if (dislikes.contains(user.uid)) {
        // Un-dislike
        await docRef.update({
          'dislikes': FieldValue.arrayRemove([user.uid])
        });
      } else {
        // Dislike (and remove from likes if present)
        await docRef.update({
          'dislikes': FieldValue.arrayUnion([user.uid]),
          'likes': FieldValue.arrayRemove([user.uid])
        });
      }
    }
  }

  // 🔖 SAVE (BOOKMARK)
  Future<void> toggleSave(String blogId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final savedRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('savedBlogs')
        .doc(blogId);

    final doc = await savedRef.get();

    if (doc.exists) {
      // Unsave
      await Future.wait([
        savedRef.delete(),
        blogs.doc(blogId).update({
          'savedBy': FieldValue.arrayRemove([user.uid]),
          'savesCount': FieldValue.increment(-1),
        }),
      ]);
    } else {
      // Save
      await Future.wait([
        savedRef.set({
          'savedAt': Timestamp.now(),
          'blogId': blogId,
        }),
        blogs.doc(blogId).update({
          'savedBy': FieldValue.arrayUnion([user.uid]),
          'savesCount': FieldValue.increment(1),
        }),
      ]);
    }
  }

  // Increment views
  Future<void> incrementView(String blogId) async {
    try {
      await blogs.doc(blogId).update({
        'views': FieldValue.increment(1)
      });
    } catch (e) {
      debugPrint('Error incrementing view: $e');
    }
  }

  // Check if saved (Real-time)
  Stream<bool> isSaved(String blogId) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(false);

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('savedBlogs')
        .doc(blogId)
        .snapshots()
        .map((doc) => doc.exists);
  }

  // READ SAVED BLOGS (Refined for subcollection)
  Stream<QuerySnapshot> getSavedBlogs() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Stream.empty();

    return blogs
        .where('savedBy', arrayContains: user.uid)
        .snapshots();
  }

  // READ ALL AUTHOR BLOGS (FOR STATS) - supports both email and UID identifiers
  Stream<QuerySnapshot> getAuthorStatsBroad(String email, String uid) {
    return blogs
        .where('author', whereIn: [email, uid])
        .snapshots();
  }

  @Deprecated("Use getAuthorStatsBroad")
  Stream<QuerySnapshot> getAuthorStats(String email) {
    return blogs
        .where('author', isEqualTo: email)
        .snapshots();
  }

  // READ ALL BLOGS FOR ADMIN
  Stream<QuerySnapshot> getBlogsStream() {
    return blogs.snapshots();
  }

  // MIGRATION UTILITY: Call this once to fix legacy data
  Future<void> migrateLegacyData() async {
    final snapshot = await blogs.get();
    final batch = FirebaseFirestore.instance.batch();
    
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final Map<String, dynamic> updates = {};
      
      if (data['status'] == null || data['status'] == 'approved') updates['status'] = 'published';
      if (data['createdAt'] == null) updates['createdAt'] = Timestamp.now();
      if (data['views'] == null) updates['views'] = 0;
      if (data['likesCount'] == null) updates['likesCount'] = (data['likes'] as List?)?.length ?? 0;
      if (data['savesCount'] == null) updates['savesCount'] = (data['savedBy'] as List?)?.length ?? 0;
      if (data['commentsCount'] == null) updates['commentsCount'] = 0; // Requires subcollection count, default 0
      
      if (updates.isNotEmpty) {
        batch.update(doc.reference, updates);
      }
    }
    await batch.commit();
  }

  // CLEANUP UTILITY: Permanently remove all non-published blogs
  Future<void> deleteNonPublishedBlogs() async {
    final snapshot = await blogs.get();
    final batch = FirebaseFirestore.instance.batch();
    int deletedCount = 0;
    
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final status = data['status'];
      
      // Delete if status is pending, rejected, or something else that isn't 'published'
      if (status != 'published' && status != null) {
        batch.delete(doc.reference);
        deletedCount++;
      }
    }
    
    if (deletedCount > 0) {
      await batch.commit();
    }
  }

  // 👥 USERS
  Stream<QuerySnapshot> getUsers() {
    return FirebaseFirestore.instance
        .collection('users')
        .snapshots();
  }

  // 🔄 MIGRATION: Convert Quill Delta JSON content to plain text
  Future<int> migrateQuillToPlainText() async {
    final snapshot = await blogs.get();
    final batch = FirebaseFirestore.instance.batch();
    int migratedCount = 0;

    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final content = data['content'] as String?;
      if (content == null) continue;

      // Check if content is Quill Delta JSON
      try {
        final json = _tryDecodeJson(content);
        if (json is List) {
          final buffer = StringBuffer();
          for (final op in json) {
            if (op is Map && op['insert'] is String) {
              buffer.write(op['insert']);
            }
          }
          final plainText = buffer.toString().trim();
          if (plainText.isNotEmpty) {
            batch.update(doc.reference, {'content': plainText});
            migratedCount++;
          }
        }
      } catch (_) {
        // Already plain text, skip
      }
    }

    if (migratedCount > 0) {
      await batch.commit();
    }
    return migratedCount;
  }

  static dynamic _tryDecodeJson(String content) {
    try {
      // Only attempt if it looks like JSON
      if (content.trimLeft().startsWith('[')) {
        return _jsonDecode(content);
      }
    } catch (_) {}
    return null;
  }

  static dynamic _jsonDecode(String source) {
    // Inline decode to avoid adding import at top
    return (const JsonCodec()).decode(source);
  }
}
