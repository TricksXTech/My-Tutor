/// Manages strict token budgeting across prompt components:
/// - Fixed: System Prompt + Latest User Query
/// - Dynamic: Attachments (BM25 retrieved chunks)
/// - Sliding: Conversation History (pruned from oldest turns when context budget fills)
/// - Reserved: Generation / output tokens (1024 tokens)
class TokenBudgetManager {
  TokenBudgetManager._();

  /// Default model context window limit (2048 for fast on-device inference on mobile)
  static const int defaultContextWindow = 2048;

  /// Default reserved tokens for model completion (640 prevents half-output cutoffs)
  static const int defaultReservedGenerationTokens = 640;

  /// Hard ceiling on conversation history tokens so prompt prefill stays fast (<2s)
  /// and old turns never distract 1B-2B models onto unrelated topics.
  static const int maxHistoryTokens = 320;

  /// Maximum tokens dedicated to retrieved document attachment chunks
  static const int maxAttachmentTokens = 600;

  /// Fast token estimation: ~4 characters per token
  static int estimateTokens(String text) {
    if (text.isEmpty) return 0;
    return (text.length / 4.0).ceil();
  }

  /// Calculates the token budget available for conversation history after accounting
  /// for system prompt, user query, attachments, and reserved generation tokens.
  static int calculateAvailableHistoryBudget({
    required String systemPrompt,
    required String userQuery,
    required int attachmentTokens,
    int contextWindow = defaultContextWindow,
    int reservedGeneration = defaultReservedGenerationTokens,
  }) {
    final promptBudget = contextWindow - reservedGeneration;
    final systemTokens = estimateTokens(systemPrompt);
    final queryTokens = estimateTokens(userQuery);
    final fixedTokens = systemTokens + queryTokens + attachmentTokens;

    final available = promptBudget - fixedTokens;
    if (available <= 0) return 0;
    return available < maxHistoryTokens ? available : maxHistoryTokens;
  }

  /// Prunes [history] from oldest to newest so total history tokens stay strictly
  /// within [maxTokens], enforcing alternating user->assistant order.
  static List<Map<String, String>> pruneHistory({
    required List<Map<String, String>> history,
    required int maxTokens,
  }) {
    if (history.isEmpty || maxTokens <= 0) return [];

    // Keep at most the last 4 clean turns (2 recent Q&A pairs)
    final recent = history.length > 4 ? history.sublist(history.length - 4) : history;
    final result = <Map<String, String>>[];
    int accumulatedTokens = 0;

    // Walk backwards from most recent message towards older messages
    for (int i = recent.length - 1; i >= 0; i--) {
      final turn = recent[i];
      final rawContent = (turn['content'] ?? '').trim();
      if (rawContent.isEmpty) continue;

      // Trim overly long assistant turns in history to keep focus & speed high
      final content = (turn['role'] == 'assistant' && rawContent.length > 360)
          ? '${rawContent.substring(0, 360)}...'
          : rawContent;

      final turnTokens = estimateTokens(content);
      if (accumulatedTokens + turnTokens <= maxTokens || result.isEmpty) {
        result.add({'role': turn['role'] ?? 'user', 'content': content});
        accumulatedTokens += turnTokens;
      } else {
        break;
      }
    }

    // Reverse back to chronological order (oldest to newest)
    final chronological = result.reversed.toList();

    // Ensure history starts cleanly on a user message
    while (chronological.isNotEmpty && chronological.first['role'] == 'assistant') {
      chronological.removeAt(0);
    }

    // Ensure history alternates user/assistant and ends on assistant (before new user query)
    final cleaned = <Map<String, String>>[];
    for (final turn in chronological) {
      if (cleaned.isEmpty || cleaned.last['role'] != turn['role']) {
        cleaned.add(turn);
      }
    }
    if (cleaned.isNotEmpty && cleaned.last['role'] == 'user') {
      cleaned.removeLast();
    }

    return cleaned;
  }
}
