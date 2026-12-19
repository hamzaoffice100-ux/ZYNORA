import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injector.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/hud_theme_store.dart';
import 'features/assistant/presentation/bloc/assistant_bloc.dart';
import 'features/security/presentation/screens/z_reactor_gate.dart';
import 'features/assistant/domain/services/task_planner.dart';
import 'features/assistant/domain/services/task_executor.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HudThemeStore.load();

  Injector.initialize();

  try {
    await Injector.loadSavedProviderApiKeys();

    final restored = await Injector.restoreActiveProvider();
    await Injector.restoreFallbackPreference();

    if (!restored && Injector.aiRouter.activeProvider == null) {
      for (final provider in Injector.aiRouter.providers) {
        if (provider.id != 'local' && provider.isConfigured) {
          Injector.aiRouter.selectProvider(provider.id);
          break;
        }
      }
    }

    final memories = await Injector.memoryDatasource.getMemories();
    final sharedContext = memories
        .map((memory) => memory['content'])
        .whereType<String>()
        .where((content) => content.trim().isNotEmpty)
        .join('\n');

    Injector.aiRouter.setSharedContext(sharedContext);
  } catch (error) {
    debugPrint('WARNING: Saved settings or memories could not be loaded.');
  }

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
        taskPlanner: TaskPlanner(),
        taskExecutor: TaskExecutor(
          searchService: Injector.webSearchService,
        ),
      ),
      child: MaterialApp(
        title: 'ZYNORA',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const ZReactorGate(),
      ),
    );
  }
}
