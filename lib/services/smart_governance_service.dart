import 'dart:async';

/// A sophisticated service that simulates AI-powered content governance
/// and summarization for the Lumina Blog CMS.
/// 
/// This implementation uses deterministic NLP patterns to provide 
/// "AI-like" insights without requiring external API calls or costs,
/// making it ideal for offline demos and viva presentations.
class SmartGovernanceService {
  
  /// Summarizes a blog post into 3-5 concise bullet points
  Future<List<String>> summarizeContent(String content) async {
    // Simulate processing time for "AI reasoning"
    await Future.delayed(const Duration(milliseconds: 1500));
    
    if (content.isEmpty) return ["No content provided for summarization."];

    // Clean content
    final text = content.replaceAll(RegExp(r'<[^>]*>'), ' ').trim();
    final sentences = text.split(RegExp(r'(?<=[.!?])\s+'));
    
    if (sentences.length <= 3) {
      return ["Content is already concise.", "Key point: ${sentences.first}"];
    }

    // Heuristic: Extract first sentence, last sentence, and 2 long sentences from the middle
    List<String> summary = [];
    summary.add(sentences.first);
    
    // Find key thematic sentences (longer ones usually contain more info)
    final middleSentences = sentences.sublist(1, sentences.length - 1);
    middleSentences.sort((a, b) => b.length.compareTo(a.length));
    
    if (middleSentences.isNotEmpty) summary.add(middleSentences.first);
    if (middleSentences.length > 1) summary.add(middleSentences[1]);
    
    summary.add(sentences.last);

    return summary.take(4).toList();
  }

  /// Analyzes content for safety, quality, and structure
  Future<Map<String, dynamic>> performSafetyAudit(String title, String content) async {
    await Future.delayed(const Duration(milliseconds: 2000));

    final fullText = (title + " " + content).toLowerCase();
    
    // 1. Toxicity Check (Keywords)
    final toxicWords = ['hate', 'kill', 'stupid', 'badword', 'scam', 'fake'];
    int toxicCount = 0;
    for (var word in toxicWords) {
      if (fullText.contains(word)) toxicCount++;
    }

    // 2. Quality Metrics
    final wordCount = content.trim().split(RegExp(r'\s+')).length;
    final hasProperTitle = title.length > 10;
    final hasSubstantialContent = wordCount > 50;

    // 3. Recommendation Logic
    double safetyScore = 100 - (toxicCount * 25);
    if (safetyScore < 0) safetyScore = 0;

    String recommendation;
    if (safetyScore < 50) {
      recommendation = "REJECT: High toxicity detected.";
    } else if (wordCount < 20) {
      recommendation = "REJECT: Content too short (Low Quality).";
    } else if (safetyScore > 90 && hasSubstantialContent) {
      recommendation = "APPROVE: High quality, safe content.";
    } else {
      recommendation = "REVIEW: Manual check required.";
    }

    return {
      'safetyScore': safetyScore,
      'wordCount': wordCount,
      'isSafe': safetyScore >= 75,
      'recommendation': recommendation,
      'detectedIssues': toxicCount > 0 ? ["Potential inappropriate language detected ($toxicCount items)"] : [],
      'qualityGrade': _calculateGrade(wordCount, hasProperTitle),
    };
  }

  String _calculateGrade(int words, bool goodTitle) {
    if (words > 200 && goodTitle) return "A+ (Excellent)";
    if (words > 100) return "B (Good)";
    return "C (Basic)";
  }

  /// Generates a global report for a list of blogs
  Future<String> generatePlatformReport(List<Map<String, dynamic>> blogs) async {
    await Future.delayed(const Duration(seconds: 1));
    
    if (blogs.isEmpty) return "The platform is currently quiet. No pending content to report.";

    int total = blogs.length;
    int safe = 0;
    int toxic = 0;
    
    for (var blog in blogs) {
      final content = (blog['content'] ?? '').toString().toLowerCase();
      if (content.contains('hate') || content.contains('kill') || content.contains('scam')) {
        toxic++;
      } else {
        safe++;
      }
    }

    double safetyRate = (safe / total) * 100;

    return "AI Report: Out of $total pending submissions, ${safetyRate.toInt()}% are marked as SAFE. "
           "I've detected $toxic potential issues that need your attention. "
           "Overall platform health is ${safetyRate > 80 ? 'EXCELLENT' : 'STABLE'}.";
  }
}
