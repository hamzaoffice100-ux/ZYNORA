import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../assistant/presentation/screens/provider_settings_screen.dart';
import '../../data/services/module_diagnostic_service.dart';

class ModuleWorkspaceScreen extends StatefulWidget {
  final String moduleName;
  final IconData icon;
  final String description;

  const ModuleWorkspaceScreen({
    super.key,
    required this.moduleName,
    required this.icon,
    required this.description,
  });

  @override
  State<ModuleWorkspaceScreen> createState() => _ModuleWorkspaceScreenState();
}

class _ModuleWorkspaceScreenState extends State<ModuleWorkspaceScreen> {
  final TextEditingController _controller = TextEditingController();
  String _output = '';
  String? _error;
  bool _loading = false;
  bool _speaking = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<String> _presets() {
    switch (widget.moduleName) {
      case 'Editor':
        return ['Proofread & Fix', 'Rewrite Professionally', 'Summarize Text', 'Translate to Urdu'];
      case 'YouTube Handler':
        return ['Video Script Outline', 'SEO Title & Tags', 'Thumbnail & Hook Ideas'];
      case 'Social Media':
        return ['Viral Post', 'Caption + Hashtags', 'Engagement Ideas'];
      case 'Influencer Studio':
        return ['7-Day Content Plan', 'Brand Pitch', 'Reel Hook Ideas'];
      case 'Medical Knowledge':
        return ['Explain Symptoms', 'Medicine Info', 'First Aid Basics'];
      case 'Robotics':
        return ['Arduino / ESP32 Code', 'Sensor Wiring Guide', 'ROS2 Concept'];
      case 'Daily News':
        return ['Tech & AI Briefing', 'World Updates', 'Science Highlights'];
      case 'Reader':
        return ['Summarize Document', 'Key Bullet Points', 'Explain Simply'];
      default:
        return ['Deep Explanation', 'Study Notes', 'Quick Quiz'];
    }
  }

  Future<void> _runAi([String? preset]) async {
    final input = _controller.text.trim();
    if (input.isEmpty && preset == null) {
      setState(() => _error = 'Please enter a topic or text first.');
      return;
    }
    if (!Injector.isConfigured) {
      setState(() => _error = 'No AI provider key configured.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    final task = preset != null && input.isNotEmpty ? '$preset:\n$input' : (preset ?? input);
    final prompt = 'Module: ${widget.moduleName} (${widget.description}). Task: $task';
    try {
      final reply = await Injector.assistantRepository.sendMessage(prompt);
      if (!mounted) return;
      setState(() { _output = reply; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _pickTextFile() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'md', 'json', 'csv', 'dart', 'log'],
        withData: true,
      );
      if (res == null || res.files.isEmpty) return;
      final bytes = res.files.first.bytes;
      if (bytes == null) return;
      final text = utf8.decode(bytes, allowMalformed: true);
      setState(() {
        _controller.text = text.length > 8000 ? text.substring(0, 8000) : text;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Could not read file: $e');
    }
  }

  Future<void> _speak(String text) async {
    if (text.trim().isEmpty) return;
    setState(() => _speaking = true);
    await Injector.ttsService.speak(text);
    if (mounted) setState(() => _speaking = false);
  }

  Future<void> _stopSpeak() async {
    await Injector.ttsService.stop();
    if (mounted) setState(() => _speaking = false);
  }

  Widget _buildUpdaterBody() {
    final audit = ModuleDiagnosticService.runAudit();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Active AI: ${Injector.aiRouter.activeProvider?.name ?? "None"} (${Injector.isConfigured ? "Ready" : "Key Missing"})',
            style: const TextStyle(color: JarvisColors.neonCyan, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        ...audit.map((r) => Card(
              color: const Color(0xFF0B1B30),
              child: ListTile(
                title: Text(r.moduleName, style: const TextStyle(color: JarvisColors.textPrimary)),
                subtitle: Text('${r.screenType} • ${r.status}', style: const TextStyle(color: JarvisColors.textSecondary, fontSize: 12)),
                trailing: Icon(r.status.contains('pending') ? Icons.hourglass_empty : Icons.check_circle,
                    color: r.status.contains('pending') ? Colors.amber : JarvisColors.success),
              ),
            )),
      ],
    );
  }

  Widget _buildLocalLlmBody() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('ON-DEVICE LOCAL LLM', style: TextStyle(color: JarvisColors.neonCyan, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const Text('On-device GGUF/llama.cpp engine is not bundled yet. Use a configured Cloud AI provider meanwhile.',
              style: TextStyle(color: JarvisColors.textSecondary, height: 1.5)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProviderSettingsScreen())),
            icon: const Icon(Icons.settings_rounded),
            label: const Text('Configure Active AI Provider'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final presets = _presets();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.moduleName),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProviderSettingsScreen())),
          ),
        ],
      ),
      body: widget.moduleName == 'Updater'
          ? _buildUpdaterBody()
          : widget.moduleName == 'Local LLM'
              ? _buildLocalLlmBody()
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(widget.description, style: const TextStyle(color: JarvisColors.textSecondary)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: presets
                          .map((p) => ActionChip(label: Text(p), onPressed: _loading ? null : () => _runAi(p)))
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _controller,
                      maxLines: 5,
                      style: const TextStyle(color: JarvisColors.textPrimary),
                      decoration: const InputDecoration(
                        hintText: 'Enter topic, prompt, or paste text...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _loading ? null : () => _runAi(),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(_loading ? 'Running...' : 'Run ${widget.moduleName}'),
                        ),
                        if (widget.moduleName == 'Reader')
                          OutlinedButton.icon(onPressed: _pickTextFile, icon: const Icon(Icons.upload_file), label: const Text('Pick File')),
                        if (widget.moduleName == 'Reader' && _controller.text.trim().isNotEmpty)
                          OutlinedButton.icon(onPressed: () => _speak(_controller.text), icon: const Icon(Icons.volume_up), label: const Text('Read Aloud')),
                      ],
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: JarvisColors.danger)),
                    ],
                    if (_output.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: const Color(0xFF0B1B30), borderRadius: BorderRadius.circular(14), border: Border.all(color: JarvisColors.neonCyan.withValues(alpha: 0.4))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const Expanded(child: Text('ZYNORA OUTPUT', style: TextStyle(color: JarvisColors.neonCyan, fontWeight: FontWeight.bold, fontSize: 12))),
                              IconButton(icon: Icon(_speaking ? Icons.stop : Icons.volume_up, color: JarvisColors.neonCyan), onPressed: () => _speaking ? _stopSpeak() : _speak(_output)),
                              IconButton(icon: const Icon(Icons.copy, color: JarvisColors.neonCyan), onPressed: () => Clipboard.setData(ClipboardData(text: _output))),
                            ]),
                            SelectableText(_output, style: const TextStyle(color: JarvisColors.textPrimary, height: 1.45)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
    );
  }
}
