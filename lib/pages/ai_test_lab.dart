import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/smart_governance_service.dart';

class AiTestLabPage extends StatefulWidget {
  const AiTestLabPage({super.key});

  @override
  State<AiTestLabPage> createState() => _AiTestLabPageState();
}

class _AiTestLabPageState extends State<AiTestLabPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final SmartGovernanceService _aiService = SmartGovernanceService();

  Map<String, dynamic>? _auditResults;
  List<String>? _summaryPoints;
  bool _isProcessing = false;

  void _runTest() async {
    setState(() => _isProcessing = true);
    
    final results = await _aiService.performSafetyAudit(
      _titleController.text, 
      _contentController.text
    );
    
    final summary = await _aiService.summarizeContent(_contentController.text);

    if (mounted) {
      setState(() {
        _auditResults = results;
        _summaryPoints = summary;
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 32),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 1, child: _buildInputSection()),
                  const SizedBox(width: 32),
                  Expanded(flex: 1, child: _buildResultsSection()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.science_rounded, color: Colors.indigo, size: 28),
            const SizedBox(width: 12),
            Text(
              "Lumina AI Test Lab",
              style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          "Stress test the content governance engine with various toxicity levels.",
          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildInputSection() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("SIMULATION INPUT", style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 11, color: Colors.indigo, letterSpacing: 1.5)),
          const SizedBox(height: 24),
          TextField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText: "Blog Title",
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: TextField(
              controller: _contentController,
              maxLines: null,
              expands: true,
              decoration: InputDecoration(
                labelText: "Content Body",
                alignLabelWithHint: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _isProcessing ? null : _runTest,
              icon: _isProcessing ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.bolt_rounded),
              label: Text(_isProcessing ? "AI PROCESSING..." : "RUN NEURAL TEST"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsSection() {
    if (_auditResults == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.auto_awesome_rounded, size: 64, color: Colors.grey.shade200),
            const SizedBox(height: 16),
            Text("Ready for Simulation", style: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }

    final score = _auditResults!['safetyScore'] as double;
    final color = score > 80 ? Colors.green : (score > 50 ? Colors.orange : Colors.red);

    return SingleChildScrollView(
      child: Column(
        children: [
          // Safety Meter Card
          _resultCard(
            title: "NEURAL SAFETY AUDIT",
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Safety Score", style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
                    Text("${score.toInt()}%", style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 24, color: color)),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(value: score / 100, color: color, backgroundColor: color.withOpacity(0.1), minHeight: 8, borderRadius: BorderRadius.circular(4)),
                const SizedBox(height: 24),
                _infoRow("Recommendation", _auditResults!['recommendation'], color),
                _infoRow("Quality Grade", _auditResults!['qualityGrade'], Colors.blue),
                _infoRow("Word Count", "${_auditResults!['wordCount']} Words", Colors.grey),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // AI Summary Card
          _resultCard(
            title: "LUMINA AI SUMMARY",
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_summaryPoints != null)
                  ..._summaryPoints!.map((p) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_outline_rounded, size: 16, color: Colors.indigo),
                        const SizedBox(width: 12),
                        Expanded(child: Text(p, style: const TextStyle(fontSize: 13, height: 1.5))),
                      ],
                    ),
                  )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 11, color: Colors.grey.shade400, letterSpacing: 1.5)),
          const SizedBox(height: 24),
          child,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
            child: Text(value, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
