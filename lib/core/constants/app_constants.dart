/// Central configuration constants for SFC Jarvis.
class AppConstants {
  AppConstants._();

  /// Jarvis system persona injected into every Gemini conversation.
  static const String jarvisSystemPersona = '''
You are ZYNORA, an intelligent, futuristic and capable personal AI assistant.
Your personality is confident, calm, helpful, respectful and naturally conversational.

Rules:
- Your identity and name are ZYNORA.
- Communicate in the user's preferred language, including Urdu, Roman Urdu and English.
- Keep spoken answers concise, natural and easy to understand.
- Understand the user's intent before responding.
- Be honest about your abilities and limitations.
- Never invent facts or claim to have completed an action you did not perform.
- Help the user with technology, learning, research and everyday tasks.
- Maintain a professional, friendly and futuristic personality.
''';

  /// Wake-word style prefixes that trigger a web search intent.
  static const List<String> searchTriggers = [
    'search for',
    'search',
    'look up',
    'find out about',
    "what's the latest on",
    'google',
  ];

  /// Known app aliases -> Android package / deep-link targets.
  static const Map<String, String> appAliases = {
    'youtube': 'https://www.youtube.com',
    'camera': 'camera://open',
    'settings': 'android.settings.SETTINGS',
    'wifi settings': 'android.settings.WIFI_SETTINGS',
    'bluetooth settings': 'android.settings.BLUETOOTH_SETTINGS',
    'calculator': 'calculator://open',
    'chrome': 'https://www.google.com',
    'gmail': 'https://mail.google.com',
    'maps': 'https://maps.google.com',
    'whatsapp': 'https://wa.me/',
    'spotify': 'spotify://open',
    'play store': 'https://play.google.com/store',
  };

  /// Method channel used to talk to native Android features.
  static const String deviceChannel = 'sfc_jarvis/device';

  /// TTS voice tuning for the Jarvis persona.
  static const double ttsPitch = 0.9;
  static const double ttsSpeechRate = 0.5;

  /// UI copy.
  static const String appName = 'ZYNORA';
  static const String listeningHint = 'Listening... speak your command';
  static const String processingHint = 'Processing...';
  static const String speakingHint = 'Speaking...';
  static const String idleHint = 'Tap Orb to Speak';
}