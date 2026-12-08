import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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
  static const FlutterSecureStorage secureStorage = FlutterSecureStorage();
  static const Map<String, String> _providerKeyNames = {
    'gemini': 'provider_api_key_gemini',
    'openai': 'provider_api_key_openai',
    'claude': 'provider_api_key_claude',
    'deepseek': 'provider_api_key_deepseek',
  };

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

  static bool get isConfigured => aiRouter.activeProvider?.isConfigured ?? false;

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

  static Future<bool> applyApiKey(String key) {
    return saveProviderApiKey('gemini', key);
  }

  static Future<bool> saveProviderApiKey(
    String providerId,
    String key,
  ) async {
    final storageKey = _providerKeyNames[providerId];
    if (storageKey == null) return false;

    final trimmed = key.trim();
    try {
      if (trimmed.isEmpty) {
        await secureStorage.delete(key: storageKey);
        if (await secureStorage.read(key: storageKey) != null) {
          return false;
        }
      } else {
        await secureStorage.write(key: storageKey, value: trimmed);
        final verified = await secureStorage.read(key: storageKey);
        if (verified != trimmed) return false;
      }

      final fallbackKey = switch (providerId) {
        'gemini' => 'GEMINI_API_KEY',
        'openai' => 'OPENAI_API_KEY',
        'claude' => 'CLAUDE_API_KEY',
        'deepseek' => 'DEEPSEEK_API_KEY',
        _ => '',
      };
      final effectiveKey = trimmed.isEmpty
          ? (dotenv.env[fallbackKey] ?? '')
          : trimmed;

      switch (providerId) {
        case 'gemini':
          geminiDatasource.updateApiKey(effectiveKey);
          break;
        case 'openai':
          openaiDatasource.updateApiKey(effectiveKey);
          break;
        case 'claude':
          claudeDatasource.updateApiKey(effectiveKey);
          break;
        case 'deepseek':
          deepseekDatasource.updateApiKey(effectiveKey);
          break;
      }

      if (trimmed.isEmpty &&
          aiRouter.activeProviderId == providerId &&
          !(aiRouter.activeProvider?.isConfigured ?? false)) {
        for (final provider in aiRouter.providers) {
          if (provider.id != providerId &&
              provider.id != 'local' &&
              provider.isConfigured) {
            if (aiRouter.selectProvider(provider.id)) {
              await saveActiveProvider();
            }
            break;
          }
        }
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> loadSavedProviderApiKeys() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      // Secure storage can still be loaded if preferences are unavailable.
    }

    for (final entry in _providerKeyNames.entries) {
      final providerId = entry.key;
      final storageKey = entry.value;

      try {
        var savedKey = await secureStorage.read(key: storageKey);

        if (providerId == 'gemini') {
          final legacyKey = prefs?.getString(apiKeyPrefKey)?.trim();

          if (savedKey != null && savedKey.trim().isNotEmpty) {
            // Remove the old plaintext copy only after secure read succeeds.
            if (legacyKey != null && legacyKey.isNotEmpty) {
              await prefs?.remove(apiKeyPrefKey);
            }
          } else if (legacyKey != null &&
              legacyKey.isNotEmpty &&
              legacyKey != GeminiDatasource.placeholderKeys) {
            try {
              await secureStorage.write(
                key: storageKey,
                value: legacyKey,
              );
              final verified = await secureStorage.read(key: storageKey);

              if (verified == legacyKey) {
                savedKey = verified;
                await prefs?.remove(apiKeyPrefKey);
              } else {
                geminiDatasource.updateApiKey(legacyKey);
              }
            } catch (_) {
              // Keep the legacy copy and use it in memory if migration fails.
              geminiDatasource.updateApiKey(legacyKey);
            }
          }
        }

        if (savedKey != null && savedKey.trim().isNotEmpty) {
          switch (providerId) {
            case 'gemini':
              geminiDatasource.updateApiKey(savedKey);
              break;
            case 'openai':
              openaiDatasource.updateApiKey(savedKey);
              break;
            case 'claude':
              claudeDatasource.updateApiKey(savedKey);
              break;
            case 'deepseek':
              deepseekDatasource.updateApiKey(savedKey);
              break;
          }
        }
      } catch (_) {
        // Keep existing in-memory or dotenv credentials on storage errors.
        if (providerId == 'gemini') {
          final legacyKey = prefs?.getString(apiKeyPrefKey)?.trim();
          if (legacyKey != null &&
              legacyKey.isNotEmpty &&
              legacyKey != GeminiDatasource.placeholderKeys) {
            geminiDatasource.updateApiKey(legacyKey);
          }
        }
      }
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
