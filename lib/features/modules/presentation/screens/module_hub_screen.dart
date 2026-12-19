import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hud_theme_store.dart';
import '../../../../core/di/injector.dart';
import '../../../../core/services/welcome_greeting_store.dart';
import '../../../assistant/presentation/bloc/assistant_bloc.dart';
import '../../../widgets/reactor_widget.dart';

import '../../../assistant/presentation/screens/home_screen.dart';
import '../../../assistant/presentation/screens/provider_settings_screen.dart';
import '../../../security/presentation/screens/security_settings_screen.dart';
import 'researcher_screen.dart';
import 'wikipedia_screen.dart';
import 'cyber_lab_screen.dart';
import 'android_control_screen.dart';
import 'self_evolution_screen.dart';
import 'coding_assistant_screen.dart';
import 'module_workspace_screen.dart';

class ModuleHubScreen extends StatefulWidget {
  const ModuleHubScreen({super.key});

  @override
  State<ModuleHubScreen> createState() => _ModuleHubScreenState();
}

class _ModuleHubScreenState extends State<ModuleHubScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _playWelcomeGreeting();
    });
  }

  Future<void> _playWelcomeGreeting() async {
    try {
      final settings = await WelcomeGreetingStore.load();
      if (!mounted || settings['enabled'] != true) return;

      final templates = settings['templates'] as List<String>;
      if (templates.isEmpty) return;

      final selected = (settings['selected'] as int)
          .clamp(0, templates.length - 1)
          .toInt();
      final greeting = WelcomeGreetingStore.buildGreeting(
        name: settings['name'] as String,
        template: templates[selected],
      );

      if (greeting.isNotEmpty) {
        await Injector.ttsService.speak(greeting);
      }
    } catch (error) {
      debugPrint('Welcome greeting failed: $error');
    }
  }

  static const List<_Module> modules = [
    _Module('Cyber Lab', Icons.security_rounded, 'Cybersecurity learning'),
    _Module('Android Control', Icons.phone_android_rounded, 'Device tools and controls'),
    _Module('Local LLM', Icons.memory_rounded, 'On-device AI models'),
    _Module('Robotics', Icons.smart_toy_rounded, 'Robotics knowledge'),
    _Module('Medical Knowledge', Icons.medical_information_rounded, 'Health education'),
    _Module('Coding Assistant', Icons.code_rounded, 'Software development'),
    _Module('Updater', Icons.system_update_rounded, 'App update center'),
    _Module('Editor', Icons.edit_note_rounded, 'Writing and editing'),
    _Module('Researcher', Icons.travel_explore_rounded, 'Research workspace'),
    _Module('Daily News', Icons.newspaper_rounded, 'News and updates'),
    _Module('YouTube Handler', Icons.play_circle_rounded, 'YouTube tools'),
    _Module('Social Media', Icons.share_rounded, 'Social content studio'),
    _Module('Influencer Studio', Icons.campaign_rounded, 'Creator workspace'),
    _Module('Reader', Icons.menu_book_rounded, 'Read documents and text'),
    _Module('Wikipedia', Icons.public_rounded, 'Knowledge explorer'),
    _Module('Knowledge Base', Icons.psychology_rounded, 'General knowledge'),
    _Module('Self Repair & Evolution', Icons.auto_awesome_rounded, 'System health, learning and improvement'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ZYNORA', style: TextStyle(color: JarvisColors.neonCyan, fontWeight: FontWeight.w900, letterSpacing: 4)),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Open AI Assistant',
            icon: const Icon(Icons.mic_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HomeScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Security Settings',
            icon: const Icon(Icons.shield_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SecuritySettingsScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'AI Provider Settings',
            icon: const Icon(Icons.settings_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ProviderSettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topCenter,
            radius: 1.5,
            colors: [
              JarvisColors.neonBlue.withValues(alpha: 0.12),
              JarvisColors.background,
            ],
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '✦ ZYNORA COMMAND CENTER',
                        style: TextStyle(
                          color: JarvisColors.neonCyan,
                          fontSize: 12,
                          letterSpacing: 3,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'AI CORE • INTELLIGENCE AT YOUR COMMAND',
                        style: TextStyle(
                          color: JarvisColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${modules.length} modules • CONNECTED WORKSPACES • SELECT MODULE TO ACCESS',
                        style: const TextStyle(
                          color: JarvisColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 14),
                      BlocBuilder<AssistantBloc, AssistantState>(
                        builder: (context, state) {
                          final provider = Injector.aiRouter.activeProvider;
                          final configured = provider?.isConfigured ?? false;
                          final status = provider == null
                              ? 'NOT SELECTED'
                              : configured
                                  ? 'CONFIGURED'
                                  : 'NOT CONFIGURED';

                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0B1B30),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: JarvisColors.neonCyan.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.psychology_alt_rounded,
                                  color: JarvisColors.neonCyan,
                                  size: 22,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'ACTIVE AI PROVIDER',
                                        style: TextStyle(
                                          color: JarvisColors.textSecondary,
                                          fontSize: 10,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        provider?.name ?? 'No provider selected',
                                        style: const TextStyle(
                                          color: JarvisColors.textPrimary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  status,
                                  style: TextStyle(
                                    color: configured
                                        ? JarvisColors.success
                                        : JarvisColors.danger,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: BlocBuilder<AssistantBloc, AssistantState>(
                  builder: (context, state) => Column(
                    children: [
                      const SizedBox(height: 12),
                      ValueListenableBuilder<int>(
                        valueListenable: HudThemeStore.selected,
                        builder: (context, themeIndex, _) => ReactorWidget(
                          phase: state.phase,
                          size: 190,
                          themeIndex: themeIndex,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const HomeScreen(),
                            ),
                          ),
                        ),
                      ),
                      Text(
                        "VOICE CORE • ${state.phase.name.toUpperCase()}",
                        style: const TextStyle(color: JarvisColors.neonCyan, letterSpacing: 2, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final module = modules[index];
                      return _ModuleCard(
                        module: module,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => module.name == 'Researcher'
                                ? const ResearcherScreen()
                                : module.name == 'Wikipedia'
                                    ? const WikipediaScreen()
                                    : module.name == 'Cyber Lab'
                                        ? const CyberLabScreen()
                                            : module.name == 'Android Control'
                                                ? const AndroidControlScreen()
                                                : module.name == 'Coding Assistant'
                                                    ? const CodingAssistantScreen()
                                                : module.name == 'Self Repair & Evolution'
                                                    ? const SelfEvolutionScreen()
                                                    : ModuleWorkspaceScreen(moduleName: module.name, icon: module.icon, description: module.description),
                            ),
                          );
                        },
                      );
                    },
                    childCount: modules.length,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  child: Column(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF0B1B30),
                          border: Border.all(
                            color: JarvisColors.neonCyan.withValues(alpha: 0.7),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: JarvisColors.neonCyan.withValues(alpha: 0.2),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: const Text(
                          'ZD',
                          style: TextStyle(
                            color: JarvisColors.neonCyan,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'CREATED & DEVELOPED BY',
                        style: TextStyle(
                          color: JarvisColors.textSecondary,
                          fontSize: 10,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'ZEE DEVELOPER',
                        style: TextStyle(
                          color: JarvisColors.neonCyan,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'ZYNORA • INTELLIGENCE AT YOUR COMMAND',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: JarvisColors.textSecondary,
                          fontSize: 9,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Module {
  final String name;
  final IconData icon;
  final String description;

  const _Module(this.name, this.icon, this.description);
}

class _ModuleCard extends StatelessWidget {
  final _Module module;
  final VoidCallback onTap;

  const _ModuleCard({
    required this.module,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF0B1B30),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF12304D), Color(0xFF081426)],
            ),
            border: Border.all(
              color: JarvisColors.neonCyan.withValues(alpha: 0.55),
            ),
            boxShadow: [
              BoxShadow(
                color: JarvisColors.neonCyan.withValues(alpha: 0.13),
                blurRadius: 16,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: JarvisColors.neonCyan.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: JarvisColors.neonCyan.withValues(alpha: 0.35),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: JarvisColors.neonCyan.withValues(alpha: 0.16),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: Icon(
                  module.icon,
                  color: JarvisColors.neonCyan,
                  size: 29,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                module.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: JarvisColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                module.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: JarvisColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ModuleDetailScreen extends StatelessWidget {
  final _Module module;

  const ModuleDetailScreen({super.key, required this.module});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(module.name)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(module.icon, color: JarvisColors.neonCyan, size: 64),
              const SizedBox(height: 20),
              Text(
                module.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: JarvisColors.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                module.description,
                textAlign: TextAlign.center,
                style: const TextStyle(color: JarvisColors.textSecondary),
              ),
              const SizedBox(height: 20),
              const Text(
                'FEATURE STATUS',
                style: TextStyle(
                  color: JarvisColors.neonCyan,
                  letterSpacing: 2,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'This module is not connected to a working feature yet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: JarvisColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
