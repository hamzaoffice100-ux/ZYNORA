import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/services/ai_provider.dart';
import '../bloc/assistant_bloc.dart';

class ProviderSettingsScreen extends StatefulWidget {
  const ProviderSettingsScreen({super.key});

  @override
  State<ProviderSettingsScreen> createState() =>
      _ProviderSettingsScreenState();
}

class _ProviderSettingsScreenState extends State<ProviderSettingsScreen> {
  bool _saving = false;
  bool _fallbackEnabled = Injector.aiRouter.fallbackEnabled;

  Future<void> _setFallback(bool enabled) async {
    if (_saving) return;
    final previous = _fallbackEnabled;
    setState(() {
      _saving = true;
      _fallbackEnabled = enabled;
    });
    Injector.aiRouter.fallbackEnabled = enabled;
    final saved = await Injector.saveFallbackPreference(enabled);
    if (!saved) {
      Injector.aiRouter.fallbackEnabled = previous;
      if (mounted) setState(() => _fallbackEnabled = previous);
    }
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(saved
              ? enabled
                  ? 'Provider fallback enabled and saved.'
                  : 'Provider fallback disabled and saved.'
              : 'Could not save fallback preference. Setting reverted.'),
        ),
      );
    }
  }

  Future<void> _selectProvider(AIProvider provider) async {
    if (_saving || !provider.isConfigured) return;

    setState(() => _saving = true);

    final previousProviderId = Injector.aiRouter.activeProviderId;
    final selected = Injector.aiRouter.selectProvider(provider.id);
    final saved = selected && await Injector.saveActiveProvider();

    if (selected && !saved && previousProviderId != null) {
      Injector.aiRouter.selectProvider(previousProviderId);
    }

    if (!mounted) return;

    if (selected && saved) {
      context.read<AssistantBloc>().add(
        const AssistantConfigRefreshed(),
      );
    }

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

  Future<void> _configureProvider(AIProvider provider) async {
    if (_saving || provider.id == 'local') return;

    final controller = TextEditingController();

    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: JarvisColors.surface,
        title: Text('${provider.name} API Key'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              provider.isConfigured
                  ? 'A key is already saved. Enter a new key to replace it.'
                  : 'Enter your API key. The key will be stored securely on this device.',
              style: const TextStyle(color: JarvisColors.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.visiblePassword,
              decoration: const InputDecoration(
                labelText: 'API key',
                hintText: 'Paste API key here',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Saving a key does not verify that it is valid.',
              style: TextStyle(
                color: JarvisColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'cancel'),
            child: const Text('Cancel'),
          ),
          if (provider.isConfigured)
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'remove'),
              child: const Text(
                'Remove key',
                style: TextStyle(color: JarvisColors.danger),
              ),
            ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(dialogContext, 'save');
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (!mounted || action == null || action == 'cancel') {
      controller.dispose();
      return;
    }

    if (action == 'remove') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: JarvisColors.surface,
          title: const Text('Remove API key?'),
          content: Text(
            'Remove the saved ${provider.name} key from this device?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Remove'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) {
        controller.dispose();
        return;
      }
    }

    setState(() => _saving = true);

    final success = await Injector.saveProviderApiKey(
      provider.id,
      action == 'remove' ? '' : controller.text.trim(),
    );

    controller.dispose();

    if (!mounted) return;

    setState(() => _saving = false);

    if (success) {
      context.read<AssistantBloc>().add(
        const AssistantConfigRefreshed(),
      );
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? action == 'remove'
                  ? '${provider.name} saved key removed.'
                  : '${provider.name} key saved securely. It has not been tested.'
              : 'Could not update ${provider.name} key securely.',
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
                  onConfigure: () => _configureProvider(provider),
                ),
              const SizedBox(height: 20),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _fallbackEnabled,
                onChanged: _saving ? null : _setFallback,
                activeColor: JarvisColors.neonCyan,
                title: const Text('Allow AI provider fallback'),
                subtitle: const Text(
                  'When the selected provider fails, ZYNORA may send your '
                  'message to another configured provider. OFF keeps messages '
                  'with the selected provider only.',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'API keys are stored securely on this device. A saved key '
                'is not automatically tested. Local AI inference is not '
                'yet integrated.',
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
  final VoidCallback onConfigure;

  const _ProviderTile({
    required this.provider,
    required this.selected,
    required this.saving,
    required this.onTap,
    required this.onConfigure,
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
      child: Column(
        children: [
          ListTile(
            enabled: configured && !saving,
            onTap: configured && !saving ? onTap : null,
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
                      ? 'Configured • Key saved'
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
                ? const Icon(
                    Icons.check_circle,
                    color: JarvisColors.neonCyan,
                  )
                : configured
                    ? const Icon(
                        Icons.chevron_right,
                        color: JarvisColors.textSecondary,
                      )
                    : const Icon(
                        Icons.lock_outline,
                        color: JarvisColors.textSecondary,
                      ),
          ),
          if (!localPlaceholder)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: saving ? null : onConfigure,
                icon: const Icon(Icons.key_rounded, size: 17),
                label: Text(configured ? 'Update / Remove Key' : 'Add API Key'),
              ),
            ),
        ],
      ),
    );
  }
}
