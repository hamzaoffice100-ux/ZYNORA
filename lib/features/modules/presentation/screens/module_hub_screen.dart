import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../assistant/presentation/screens/home_screen.dart';
import 'researcher_screen.dart';
import 'wikipedia_screen.dart';
import 'cyber_lab_screen.dart';

import 'android_control_screen.dart';
import 'self_evolution_screen.dart';
import 'coding_assistant_screen.dart';
import '../../../assistant/presentation/screens/provider_settings_screen.dart';
class ModuleHubScreen extends StatelessWidget {
  const ModuleHubScreen({super.key});

  static const List<_Module> modules = [
    _Module('Cyber Lab', Icons.security_rounded, 'Cybersecurity learning'),
    _Module('Ethical Hacking', Icons.shield_rounded, 'Legal security education'),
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
        title: const Text('ZYNORA MODULE HUB'),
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
                        'SYSTEM MODULES',
                        style: TextStyle(
                          color: JarvisColors.neonCyan,
                          fontSize: 12,
                          letterSpacing: 3,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your intelligence. Your command.',
                        style: TextStyle(
                          color: JarvisColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${modules.length} modules • Select a module to explore',
                        style: const TextStyle(
                          color: JarvisColors.textSecondary,
                          fontSize: 12,
                        ),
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
                                        : module.name == 'Ethical Hacking'
                                            ? const CyberLabScreen(mode: 'Ethical Hacking')
                                            : module.name == 'Android Control'
                                                ? const AndroidControlScreen()
                                                : module.name == 'Coding Assistant'
                                                    ? const CodingAssistantScreen()
                                                : module.name == 'Self Repair & Evolution'
                                                    ? const SelfEvolutionScreen()
                                                    : ModuleDetailScreen(module: module),
                            ),
                          );
                        },
                      );
                    },
                    childCount: modules.length,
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
      color: JarvisColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: JarvisColors.neonCyan.withValues(alpha: 0.28),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(module.icon, color: JarvisColors.neonCyan, size: 29),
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
                'MODULE INITIALIZING',
                style: TextStyle(
                  color: JarvisColors.neonCyan,
                  letterSpacing: 2,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'This module interface is ready. Its working features will be integrated in the next development steps.',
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
