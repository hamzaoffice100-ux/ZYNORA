import 'package:flutter/material.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/services/ai_provider.dart';

class ProviderSettingsScreen extends StatefulWidget {
  const ProviderSettingsScreen({super.key});

  @override
  State<ProviderSettingsScreen> createState() =>
      _ProviderSettingsScreenState();
}

class _ProviderSettingsScreenState extends State<ProviderSettingsScreen> {
  bool _saving = false;

  Future<void> _selectProvider(AIProvider provider) async {
    if (_saving || !provider.isConfigured) return;

    setState(() => _saving = true);

    final selected = Injector.aiRouter.selectProvider(provider.id);
    final saved = selected && await Injector.saveActiveProvider();

    if (!mounted) return;

    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? '${provider.name} selected and saved.'
              : selected
                  ? '${provider.name} selected, but could not be saved. It may reset after restart.'
                  : 'Provider selection failed.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final providers = Injector.aiRouter.providers;
    final activeId = Injector.aiRouter.activeProviderId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI PROVIDER SETTINGS'),
        centerTitle: true,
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
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'SELECT AI PROVIDER',
                style: TextStyle(
                  color: JarvisColors.neonCyan,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose which configured AI service ZYNORA should use.',
                style: TextStyle(color: JarvisColors.textSecondary),
              ),
              const SizedBox(height: 18),
              for (final provider in providers)
                _ProviderTile(
                  provider: provider,
                  selected: provider.id == activeId,
                  saving: _saving,
                  onTap: () => _selectProvider(provider),
                ),
              const SizedBox(height: 16),
              const Text(
                'An unconfigured provider cannot be selected. Configure its '
                'API credentials before switching to it. Local AI inference '
                'is not yet integrated.',
                style: TextStyle(
                  color: JarvisColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProviderTile extends StatelessWidget {
  final AIProvider provider;
  final bool selected;
  final bool saving;
  final VoidCallback onTap;

  const _ProviderTile({
    required this.provider,
    required this.selected,
    required this.saving,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final configured = provider.isConfigured;
    final localPlaceholder = provider.id == 'local';

    return Card(
      color: JarvisColors.card,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected
              ? JarvisColors.neonCyan
              : JarvisColors.neonCyan.withValues(alpha: 0.2),
        ),
      ),
      child: ListTile(
        enabled: configured && !saving,
        onTap: configured ? onTap : null,
        leading: Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_off,
          color: selected
              ? JarvisColors.neonCyan
              : JarvisColors.textSecondary,
        ),
        title: Text(
          provider.name,
          style: const TextStyle(
            color: JarvisColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          selected
              ? 'Currently active'
              : configured
                  ? 'Configured • Ready to use'
                  : localPlaceholder
                      ? 'Placeholder • Offline engine not integrated'
                      : 'Not configured • Add API credentials first',
          style: TextStyle(
            color: configured
                ? JarvisColors.neonCyan
                : JarvisColors.textSecondary,
            fontSize: 11,
          ),
        ),
        trailing: selected
            ? const Icon(Icons.check_circle, color: JarvisColors.neonCyan)
            : configured
                ? const Icon(Icons.chevron_right,
                    color: JarvisColors.textSecondary)
                : const Icon(Icons.lock_outline,
                    color: JarvisColors.textSecondary),
      ),
    );
  }
}
