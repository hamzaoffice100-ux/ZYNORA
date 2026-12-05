import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/di/injector.dart';
import 'core/theme/app_theme.dart';
import 'features/assistant/presentation/bloc/assistant_bloc.dart';
import 'features/modules/presentation/screens/module_hub_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    debugPrint('WARNING: .env not found. Gemini API key may be required.');
  }

  Injector.initialize();

  try {
    final prefs = await SharedPreferences.getInstance();
    final savedKey = prefs.getString(Injector.apiKeyPrefKey);
    if (savedKey != null && savedKey.trim().isNotEmpty) {
      Injector.geminiDatasource.updateApiKey(savedKey);
    }
  } catch (_) {}

  runApp(const SfcJarvisApp());
}

class SfcJarvisApp extends StatelessWidget {
  const SfcJarvisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AssistantBloc>(
      create: (_) => AssistantBloc(
        speechService: Injector.speechService,
        ttsService: Injector.ttsService,
        repository: Injector.assistantRepository,
        webSearchService: Injector.webSearchService,
        deviceActionService: Injector.deviceActionService,
      ),
      child: MaterialApp(
        title: 'ZYNORA',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const ModuleHubScreen(),
      ),
    );
  }
}
