import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/assistant/data/datasources/gemini_datasource.dart';
import '../../features/assistant/data/datasources/memory_datasource.dart';
import '../../features/assistant/data/datasources/gemini_provider.dart';
import '../../features/assistant/data/datasources/openai_datasource.dart';
import '../../features/assistant/data/datasources/openai_provider.dart';
import '../../features/assistant/data/datasources/claude_datasource.dart';
import '../../features/assistant/data/datasources/claude_provider.dart';
import '../../features/assistant/data/datasources/deepseek_datasource.dart';
import '../../features/assistant/data/datasources/deepseek_provider.dart';
import '../../features/assistant/data/datasources/local_llm_datasource.dart';
import '../../features/assistant/data/datasources/local_llm_provider.dart';
import '../../features/assistant/data/repositories/assistant_repository_impl.dart';
import '../../features/assistant/domain/repositories/assistant_repository.dart';
import '../../features/assistant/domain/services/ai_router.dart';
import '../../features/commands/device_action_service.dart';
import '../../features/search/web_search_service.dart';
import '../../features/voice/services/speech_service.dart';
import '../../features/voice/services/tts_service.dart';

/// Lightweight service locator wiring the whole dependency graph.
class Injector {
  Injector._();

  static const String apiKeyPrefKey = GeminiDatasource.prefKeyName;
  static const String activeProviderPrefKey = 'active_ai_provider';

  static late final GeminiDatasource geminiDatasource;
  static late final MemoryDatasource memoryDatasource;
  static late final AssistantRepository assistantRepository;
  static late final AIRouter aiRouter;
  static late final OpenAIDatasource openaiDatasource;
  static late final OpenAIProvider openaiProvider;
  static late final ClaudeDatasource claudeDatasource;
  static late final ClaudeProvider claudeProvider;
  static late final DeepSeekDatasource deepseekDatasource;
  static late final DeepSeekProvider deepseekProvider;
  static late final LocalLLMDatasource localLLMDatasource;
  static late final LocalLLMProvider localLLMProvider;
  static late final SpeechService speechService;
  static late final TTSService ttsService;
  static late final WebSearchService webSearchService;
  static late final DeviceActionService deviceActionService;

  static bool get isConfigured => geminiDatasource.isConfigured;

  static Future<bool> saveActiveProvider() async {
    final providerId = aiRouter.activeProviderId;
    if (providerId == null) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setString(activeProviderPrefKey, providerId);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> restoreActiveProvider() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final providerId = prefs.getString(activeProviderPrefKey);

      if (providerId == null || providerId.isEmpty) return false;
      return aiRouter.selectProvider(providerId);
    } catch (_) {
      return false;
    }
  }

  static Future<void> applyApiKey(String key) async {
    final trimmed = key.trim();
    geminiDatasource.updateApiKey(trimmed);

    try {
      final prefs = await SharedPreferences.getInstance();
      if (trimmed.isEmpty) {
        await prefs.remove(apiKeyPrefKey);
      } else {
        await prefs.setString(apiKeyPrefKey, trimmed);
      }
    } catch (_) {
      // Persistence failure must never crash the UI.
    }
  }

  static void initialize() {
    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
    final model =
        dotenv.env['GEMINI_MODEL'] ?? GeminiDatasource.fallbackModel;

    geminiDatasource = GeminiDatasource(apiKey: apiKey, model: model);
    memoryDatasource = MemoryDatasource();

    openaiDatasource = OpenAIDatasource(
      apiKey: dotenv.env['OPENAI_API_KEY'] ?? '',
      model: dotenv.env['OPENAI_MODEL'] ?? 'gpt-4o-mini',
    );
    openaiProvider = OpenAIProvider(openaiDatasource);

    claudeDatasource = ClaudeDatasource(
      apiKey: dotenv.env['CLAUDE_API_KEY'] ?? '',
      model: dotenv.env['CLAUDE_MODEL'] ?? 'claude-3-5-haiku-latest',
    );
    claudeProvider = ClaudeProvider(claudeDatasource);

    deepseekDatasource = DeepSeekDatasource(
      apiKey: dotenv.env['DEEPSEEK_API_KEY'] ?? '',
      model: dotenv.env['DEEPSEEK_MODEL'] ?? 'deepseek-chat',
    );
    deepseekProvider = DeepSeekProvider(deepseekDatasource);

    localLLMDatasource = LocalLLMDatasource(
      modelPath: dotenv.env['LOCAL_LLM_MODEL_PATH'] ?? '',
    );
    localLLMProvider = LocalLLMProvider(localLLMDatasource);

    final geminiProvider = GeminiProvider(geminiDatasource);
    aiRouter = AIRouter([
      geminiProvider,
      openaiProvider,
      claudeProvider,
      deepseekProvider,
      localLLMProvider,
    ]);

    if (geminiProvider.isConfigured) {
      aiRouter.selectProvider(geminiProvider.id);
    } else if (openaiProvider.isConfigured) {
      aiRouter.selectProvider(openaiProvider.id);
    } else if (claudeProvider.isConfigured) {
      aiRouter.selectProvider(claudeProvider.id);
    } else if (deepseekProvider.isConfigured) {
      aiRouter.selectProvider(deepseekProvider.id);
    } else if (localLLMProvider.isConfigured) {
      aiRouter.selectProvider(localLLMProvider.id);
    }

    assistantRepository = AssistantRepositoryImpl(aiRouter, geminiDatasource);

    speechService = SpeechService();
    ttsService = TTSService();
    webSearchService = WebSearchService(repository: assistantRepository);
    deviceActionService = DeviceActionService();
  }
}
