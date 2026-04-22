import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/smart_governance_service.dart';

class AdminAiAssistant extends StatefulWidget {
  final List<Map<String, dynamic>> pendingBlogs;
  
  const AdminAiAssistant({super.key, required this.pendingBlogs});

  @override
  State<AdminAiAssistant> createState() => _AdminAiAssistantState();
}

class _AdminAiAssistantState extends State<AdminAiAssistant> {
  bool _isExpanded = false;
  final List<Map<String, String>> _messages = [
    {'role': 'ai', 'text': 'Hello Admin! I am Lumina AI. How can I help you manage the platform today?'},
  ];
  final TextEditingController _controller = TextEditingController();
  final SmartGovernanceService _aiService = SmartGovernanceService();
  bool _isTyping = false;

  void _handleSend() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _isTyping = true;
      _controller.clear();
    });

    String response;
    final query = text.toLowerCase();

    if (query.contains('report') || query.contains('health') || query.contains('status')) {
      response = await _aiService.generatePlatformReport(widget.pendingBlogs);
    } else if (query.contains('safe') || query.contains('approve')) {
      final safeCount = widget.pendingBlogs.where((b) => !(b['content'] ?? '').toString().toLowerCase().contains('hate')).length;
      response = "I have analyzed the queue. $safeCount posts appear to be completely safe for immediate approval.";
    } else if (query.contains('toxic') || query.contains('danger') || query.contains('bad')) {
      final toxicCount = widget.pendingBlogs.where((b) => (b['content'] ?? '').toString().toLowerCase().contains('hate')).length;
      response = toxicCount > 0 
        ? "Warning: I have detected $toxicCount posts with high toxicity levels. Please review them manually."
        : "Good news! I haven't detected any toxic content in the current pending list.";
    } else if (query.contains('summarize') || query.contains('summary')) {
       if (widget.pendingBlogs.isNotEmpty) {
         final titles = widget.pendingBlogs.take(3).map((b) => "• ${b['title']}").join('\n');
         response = "Here are the top pending items:\n$titles\n\nWould you like me to summarize any specific one?";
       } else {
         response = "There are no pending blogs to summarize at the moment.";
       }
    } else {
      response = "I'm not sure about that. You can ask me for a 'Platform Report', to 'Find safe blogs', or to 'Summarize pending posts'.";
    }

    if (mounted) {
      setState(() {
        _isTyping = false;
        _messages.add({'role': 'ai', 'text': response});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 24,
      right: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_isExpanded) _buildChatWindow(),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            onPressed: () => setState(() => _isExpanded = !_isExpanded),
            backgroundColor: const Color(0xFF1E293B),
            icon: Icon(_isExpanded ? Icons.close_rounded : Icons.auto_awesome_rounded, color: Colors.white),
            label: Text(_isExpanded ? "Close Assistant" : "Lumina AI Assistant", 
              style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildChatWindow() {
    return Container(
      width: 350,
      height: 450,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 40, offset: const Offset(0, 10)),
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFF1E293B),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: Colors.amber, size: 20),
                const SizedBox(width: 12),
                Text("Lumina Neural Agent", style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.green.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                  child: const Text("ONLINE", style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          // Messages
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length) {
                  return _buildTypingIndicator();
                }
                final msg = _messages[index];
                final isAi = msg['role'] == 'ai';
                return _buildMessage(msg['text']!, isAi);
              },
            ),
          ),
          // Input
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    onSubmitted: (_) => _handleSend(),
                    decoration: InputDecoration(
                      hintText: "Ask me anything...",
                      hintStyle: TextStyle(fontSize: 14, color: Colors.grey.shade400),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _handleSend,
                  icon: const Icon(Icons.send_rounded),
                  style: IconButton.styleFrom(backgroundColor: const Color(0xFF1E293B)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessage(String text, bool isAi) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Align(
        alignment: isAi ? Alignment.centerLeft : Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isAi ? const Color(0xFFF1F5F9) : const Color(0xFF1E293B),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isAi ? 0 : 16),
              bottomRight: Radius.circular(isAi ? 16 : 0),
            ),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: isAi ? const Color(0xFF334155) : Colors.white,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(16)),
          child: const SizedBox(width: 20, child: LinearProgressIndicator(minHeight: 2, backgroundColor: Colors.transparent, color: Colors.indigo)),
        ),
      ),
    );
  }
}
