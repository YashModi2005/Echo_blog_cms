import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/blog_service.dart';
import '../services/toast_service.dart';

class AddBlogPage extends StatefulWidget {
  const AddBlogPage({super.key});

  @override
  State<AddBlogPage> createState() => _AddBlogPageState();
}

class _AddBlogPageState extends State<AddBlogPage> {
  final _formKey = GlobalKey<FormState>();
  final BlogService blogService = BlogService();
  
  final titleController = TextEditingController();
  final imageController = TextEditingController();
  late DocumentReference _newBlogRef; // Pre-generate for stable storage ID
  final contentController = TextEditingController();
  
  String _selectedCategory = "Technology";
  final List<String> _categories = ["Technology", "Design", "Product", "Engineering", "Business"];

  File? _coverImage;
  String? _manualImageUrl;
  bool _isLoading = false;
  bool _isPreviewMode = false;
  int _wordCount = 0;
  int _readingTime = 0;

  // Autosave status
  Timer? _autosaveTimer;
  String _saveStatus = "Draft"; // "Draft", "Saving...", "Saved"
  bool _hasChanges = false;
  String _currentAuthorName = "Loading...";


  @override
  void initState() {
    super.initState();
    _newBlogRef = blogService.blogs.doc(); 
    imageController.addListener(() {
      setState(() => _manualImageUrl = imageController.text);
      _markAsChanged();
    });
    contentController.addListener(() {
      _updateStats();
      _markAsChanged();
    });
    titleController.addListener(() {
      _updateStats();
      _markAsChanged();
    });

    _fetchAuthorName();
    
    _autosaveTimer = Timer.periodic(const Duration(seconds: 30), (timer) {

      if (_hasChanges) {
        _autosave();
      }
    });
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    titleController.dispose();
    imageController.dispose();
    contentController.dispose();
    super.dispose();
  }

  void _updateStats() {
    final text = contentController.text;
    setState(() {
      _wordCount = text.trim().isEmpty ? 0 : text.trim().split(RegExp(r'\s+')).length;
      _readingTime = (_wordCount / 200).ceil();
    });
  }

  void _markAsChanged() {
    if (!_hasChanges) {
      setState(() => _hasChanges = true);
    }
  }

  Future<void> _fetchAuthorName() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        final userData = userDoc.data() as Map<String, dynamic>?;
        setState(() {
          _currentAuthorName = userData?['displayName'] ?? user.displayName ?? user.email!.split('@')[0];
        });
      }
    } catch (e) {
      setState(() => _currentAuthorName = "Unknown Author");
    }
  }

  Future<void> _autosave() async {

    if (titleController.text.trim().isEmpty) return;
    
    setState(() => _saveStatus = "Saving...");
    try {
      // In a real app, we might want to store a temporary draft ID
      // For now, we'll just simulate a successful save to UI
      await Future.delayed(const Duration(seconds: 1)); 
      if (mounted) {
        setState(() {
          _saveStatus = "Saved";
          _hasChanges = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _saveStatus = "Error");
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 100, // Ensure maximum quality
    );
    if (pickedFile != null) {
      setState(() {
        _coverImage = File(pickedFile.path);
        _hasChanges = true;
      });
    }
  }

  Future<void> saveBlog(String status) async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ToastService.showLoginToast(context);
        return;
      }

      String? finalImageUrl = imageController.text.trim().isEmpty ? null : imageController.text.trim();
      final contentText = contentController.text.trim();

      // Fetch custom display name from Firestore users collection
      final customDisplayName = _currentAuthorName;


      // 1. Create the document FIRST (without the image) to satisfy Storage rules
      await _newBlogRef.set({
        'title': titleController.text.trim(),
        'content': contentText,
        'author': user.email!, // Use email as unique identifier
        'authorUid': user.uid, // Add UID for robust lookups
        'authorName': customDisplayName,
        'authorAvatar': user.photoURL,
        'imageUrl': finalImageUrl, 
        'category': _selectedCategory,
        'status': status,
        'readingTime': _readingTime,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'likes': [],
        'dislikes': [],
        'savedBy': [],
        'views': 0,
        'likesCount': 0,
        'savesCount': 0,
        'commentsCount': 0,
        'wordCount': contentText.split(RegExp(r'\s+')).length,
      });

      // 2. Upload the image if a file was picked
      if (_coverImage != null) {
        final uploadedUrl = await blogService.uploadCoverImage(_coverImage!, _newBlogRef.id);
        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
          finalImageUrl = uploadedUrl;
          // 3. Update the document with the real download URL
          await _newBlogRef.update({'imageUrl': finalImageUrl});
        } else {
          if (mounted) {
            ToastService.show(context, message: 'Upload failed, showing manual URL if provided', icon: Icons.warning_amber_rounded);
          }
        }
      }

      if (!mounted) return;
      
      // Inform the user about the final image status
      final String imageInfo = finalImageUrl != null 
          ? (finalImageUrl.contains('firebasestorage') ? 'Image uploaded!' : 'URL saved!')
          : 'No image attached';
      
      ToastService.show(
        context, 
        message: status == 'draft' ? 'Draft saved! ($imageInfo)' : 'Story submitted! ($imageInfo)',
        icon: Icons.check_circle_outline_rounded
      );
      Navigator.pop(context);
    } catch (e) {
      ToastService.show(context, message: 'Error: $e', icon: Icons.error_outline_rounded);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 900;

    return Scaffold(
      backgroundColor: const Color(0xFFE8EEF4), // Light blue-ish background
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Container(
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Create New Blog Post',
                      style: GoogleFonts.poppins(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F4C5C), // Dark teal
                      ),
                    ),
                    const SizedBox(height: 48),
                    _buildFormField(
                      label: 'Title',
                      child: TextFormField(
                        controller: titleController,
                        decoration: _inputDecoration('Enter an engaging title...'),
                        validator: (v) => v!.isEmpty ? 'Title is required' : null,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildImageSelectionUI(theme),
                    const SizedBox(height: 24),
                    _buildFormField(
                      label: 'Cover Image URL (Direct Link)',
                      child: TextFormField(
                        controller: imageController,
                        decoration: _inputDecoration('https://example.com/image.jpg'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildFormField(
                      label: 'Category',
                      child: DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (v) => setState(() => _selectedCategory = v!),
                        decoration: _inputDecoration('Select a category'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildFormField(
                      label: 'Author',
                      child: TextFormField(
                        controller: TextEditingController(text: _currentAuthorName),
                        enabled: false,
                        decoration: _inputDecoration(''),
                      ),
                    ),

                    const SizedBox(height: 24),
                    _buildFormField(
                      label: 'Content',
                      child: TextFormField(
                        controller: contentController,
                        maxLines: 12,
                        minLines: 8,
                        decoration: _inputDecoration('Share your story...'),
                        validator: (v) => v!.trim().isEmpty ? 'Content is required' : null,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          height: 1.7,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    const SizedBox(height: 48),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey[600], fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          onPressed: () => saveBlog('draft'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black87,
                            elevation: 0,
                            side: const BorderSide(color: Color(0xFFE2E8F0)),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text('Save as Draft 💾', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          onPressed: () => saveBlog('pending'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1E293B), // Dark slate/navy
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text('Submit 🚀', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormField({required String label, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  Widget _buildImageSelectionUI(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFormField(
          label: 'Story Cover',
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Upload from Device'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.2)),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_coverImage != null || (_manualImageUrl != null && _manualImageUrl!.isNotEmpty))
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.grey[100],
                image: DecorationImage(
                  image: _coverImage != null 
                    ? FileImage(_coverImage!) as ImageProvider 
                    : NetworkImage(_manualImageUrl!),
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.high,
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: 8, top: 8,
                    child: IconButton(
                      icon: const CircleAvatar(
                        backgroundColor: Colors.white,
                        radius: 12,
                        child: Icon(Icons.close, size: 16, color: Colors.red),
                      ),
                      onPressed: () => setState(() {
                        _coverImage = null;
                        _manualImageUrl = null;
                        imageController.clear();
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(color: Colors.blueGrey[200], fontSize: 14),
      filled: true,
      fillColor: const Color(0xFFF0F4F8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
      ),
    );
  }



}
