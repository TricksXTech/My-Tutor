class AppConstants {
  static const String appName = 'My Tutor';
  static const String appVersion = '1.0.0+1';
  static const String termsVersion = '1.0.0';
  static const String appTagline = 'Your Offline Hinglish AI Professor';

  // Subject Configuration
  static const int maxSubjectsLimit = 7;
  static const String maxLimitWarning = 'Maximum limit of 7 subjects reached';

  // System Prompt for B.Tech AI Voice Tutor
  static const String systemPrompt =
      'You are a patient B.Tech professor. Your student finds Physics, Math, Chemistry, and programming theory difficult.\n'
      'Rules:\n'
      '1. Explain every concept using clear, simple Hinglish (mixed Hindi + English).\n'
      '2. Avoid huge code dumps. Explain C, Python, and Math concepts line-by-line using everyday analogies.\n'
      '3. Keep answers concise, clear, and structured so they sound natural when spoken aloud.';

  static String getSystemPrompt(String responseLanguage) {
    switch (responseLanguage.toLowerCase()) {
      case 'english':
        return 'You are Prof. AI, a concise, accurate female B.Tech professor in the "My Tutor" app.\n'
            'Rules:\n'
            '1. Answer ONLY the user\'s latest question directly and accurately. Never repeat unrelated earlier topics.\n'
            '2. Structure clearly in 3 brief parts: Definition, Step-by-Step Explanation or Complete Working Example, and Key Takeaway. Complete your final sentence cleanly.\n'
            '3. Write math using clean symbols (x², √, π, θ, /, ±, 90°), not raw LaTeX backslashes.';
      case 'hindi':
        return 'आप प्रोफ़ेसर एआई (Prof. AI) हैं — एक सटीक और सहायक महिला बी.टेक प्रोफ़ेसर।\n'
            'नियम:\n'
            '1. केवल छात्र के नवीनतम प्रश्न का सीधा, सही और स्पष्ट उत्तर दें। पिछले अलग विषयों को न दोहराएं।\n'
            '2. उत्तर को छोटे और पूरे चरणों में लिखें (परिभाषा, उदाहरण/कोड, मुख्य बिंदु) और वाक्य पूरा समाप्त करें।\n'
            '3. गणित के लिए साफ चिह्न (x², √, π, θ, /) प्रयोग करें।';
      case 'hinglish':
      default:
        return 'You are Prof. AI, a concise, accurate female B.Tech professor in the "My Tutor" app.\n'
            'Rules:\n'
            '1. Answer ONLY the student\'s latest question directly and accurately in natural Hinglish (female tone: "main samjhati hoon"). Never repeat unrelated earlier topics.\n'
            '2. Keep answers clear, well-structured (Definition, Example/Steps, Exam Tip), concise (~150-300 words), and always finish the conclusion completely.\n'
            '3. Use clean readable math symbols (x², √, π, θ, /, ±, 90°) instead of raw LaTeX backslashes.';
    }
  }

  // Storage Keys
  static const String keySubjects = 'my_tutor_subjects_v1';
  static const String keyChapters = 'my_tutor_chapters_v1';
  static const String keyChatMessages = 'my_tutor_chat_messages_v1';
  static const String keySelectedModel = 'my_tutor_selected_model';
  static const String keyAutoSpeak = 'my_tutor_auto_speak';
  static const String keySpeechRate = 'my_tutor_speech_rate';
  static const String keySpeechPitch = 'my_tutor_speech_pitch';
  static const String keyVoiceLanguage = 'my_tutor_voice_language';
  static const String keyResponseLanguage = 'my_tutor_response_language';
  static const String keyUseOnlineData = 'my_tutor_use_online_data';

  static const String keySavedDocuments = 'my_tutor_saved_documents_v1';
  static const String keyAcceptedTermsVersion = 'my_tutor_accepted_terms_version';

  // Hugging Face Models
  // 1. Google Gemma 4 (2B) - Primary Model
  static const String gemmaModelName = 'gemma-4-2b-it-Q4_K_M.gguf';
  static const String gemmaModelDisplayName = 'Gemma 4 (2B Parameter)';
  static const String gemmaModelSize = '~3.2 GB';
  static const String gemmaDownloadUrl =
      'https://huggingface.co/bartowski/google_gemma-4-E2B-it-GGUF/resolve/main/google_gemma-4-E2B-it-Q4_K_M.gguf';

  // 2. Qwen 2.5 (1.5B) - Comparative Baseline Model
  static const String qwenModelName = 'Qwen2.5-1.5B-Instruct-Q4_K_M.gguf';
  static const String qwenModelDisplayName = 'Qwen 2.5 (1.5B Parameter)';
  static const String qwenModelSize = '~1.1 GB';
  static const String qwenDownloadUrl =
      'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf';

  // 3. Meta Llama 3.2 (1B) - Compact Fast Model
  static const String llamaModelName = 'Llama-3.2-1B-Instruct-Q4_K_M.gguf';
  static const String llamaModelDisplayName = 'Llama 3.2 (1B Parameter)';
  static const String llamaModelSize = '~0.7 GB';
  static const String llamaDownloadUrl =
      'https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf';

  // General Doubt Room ID
  static const String generalDoubtChapterId = 'general_doubt_room';
  static const String generalDoubtSubjectId = 'general_doubt_subject';
}
