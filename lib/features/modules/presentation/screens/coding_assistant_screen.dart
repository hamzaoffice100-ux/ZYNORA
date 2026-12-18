import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_theme.dart';

class CodingAssistantScreen extends StatefulWidget {
  const CodingAssistantScreen({super.key});

  @override
  State<CodingAssistantScreen> createState() =>
      _CodingAssistantScreenState();
}

class _CodingAssistantScreenState extends State<CodingAssistantScreen> {
  final TextEditingController _requestController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();

  String _result = '';
  String _error = '';
  bool _loading = false;
  List<PlatformFile> _selectedFiles = [];

  String get _providerName =>
      Injector.aiRouter.activeProvider?.name ?? 'No provider selected';


  Future<void> _pickProjectFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'dart', 'yaml', 'yml', 'json', 'xml',
          'gradle', 'properties', 'kt', 'java', 'md', 'txt',
        ],
        allowMultiple: true,
        withData: true,
      );

      if (result == null || !mounted) return;

      const maxFileSize = 50 * 1024;
      const maxTotalSize = 150 * 1024;
      var totalSize = 0;
      final accepted = <PlatformFile>[];
      final rejectedSensitiveContent = <String>[];

      for (final file in result.files) {
        final lowerName = file.name.toLowerCase();
        final sensitivePatterns = [
          'secret',
          'credential',
          'apikey',
          'api_key',
          'token',
          'private_key',
          'service-account',
          'service_account',
          'google-services',
          'firebase_options',
          'key.properties',
          'local.properties',
          'gradle.properties',
          '.env',
          'keystore',
        ];
        final sensitive = sensitivePatterns.any(
          (pattern) => lowerName.contains(pattern),
        );

        if (sensitive || file.bytes == null ||
            file.size > maxFileSize ||
            totalSize + file.size > maxTotalSize) {
          continue;
        }

        final content = utf8.decode(file.bytes!, allowMalformed: true);
        if (_containsSensitiveContent(content)) {
          rejectedSensitiveContent.add(file.name);
          continue;
        }

        accepted.add(file);
        totalSize += file.size;
      }

      setState(() => _selectedFiles = accepted);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${accepted.length} file(s) selected. '
            '${rejectedSensitiveContent.length} file(s) blocked for possible credentials.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File selection failed: $e')),
      );
    }
  }

  bool _containsSensitiveContent(String content) {
    final patterns = <RegExp>[
      RegExp(
        r'''(?:api[_-]?key|client[_-]?secret|access[_-]?token|refresh[_-]?token|password|passwd|secret)\s*["']?\s*[:=]\s*["']?[^"'\s,;]{8,}''',
        caseSensitive: false,
      ),
      RegExp(r'\bAIza[0-9A-Za-z_-]{30,}\b'),
      RegExp(r'\bAKIA[0-9A-Z]{16}\b'),
      RegExp(r'\bgh[pousr]_[A-Za-z0-9_]{20,}\b'),
      RegExp(r'-----BEGIN [A-Z ]*PRIVATE KEY-----'),
      RegExp(r'\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b'),
    ];

    return patterns.any((pattern) => pattern.hasMatch(content));
  }

  Future<void> _previewProjectFile(PlatformFile file) async {
    final content = utf8.decode(file.bytes!, allowMalformed: true);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(file.name),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              content,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('CLOSE'),
          ),
        ],
      ),
    );
  }

  Future<void> _askAI(String task) async {
    final request = _requestController.text.trim();
    final code = _codeController.text.trim();
    if (_loading) return;

    final provider = Injector.aiRouter.activeProvider;
    if (provider == null || !provider.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Select and configure an AI provider in Provider Settings first.',
          ),
        ),
      );
      return;
    }

    if (request.isEmpty && code.isEmpty && _selectedFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a request, paste code or select project files.')),
      );
      return;
    }

    if (_selectedFiles.isNotEmpty) {
      final approved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Review before sending'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'The following file contents will be sent to your active AI provider. '
                    'Check that they contain no passwords, API keys, tokens or private data.',
                  ),
                  const SizedBox(height: 12),
                  ..._selectedFiles.map(
                    (file) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text('• ${file.name}'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('CANCEL'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('SEND TO AI'),
            ),
          ],
        ),
      );

      if (approved != true || !mounted) return;
    }

    // Final security check immediately before preparing AI upload.
    for (final file in _selectedFiles) {
      final bytes = file.bytes;
      if (bytes == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${file.name} data is unavailable. Please select it again.',
            ),
          ),
        );
        return;
      }

      final content = utf8.decode(bytes, allowMalformed: true);
      if (_containsSensitiveContent(content)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Possible credentials detected in ${file.name}. '
              'AI request cancelled. Remove this file and review it.',
            ),
          ),
        );
        return;
      }
    }

    final projectFileParts = <String>[];

    for (final file in _selectedFiles) {
      final bytes = file.bytes;
      if (bytes == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${file.name} data is unavailable. Please select it again.',
            ),
          ),
        );
        return;
      }

      projectFileParts.add(
        'FILE: ${file.name}\n${utf8.decode(bytes, allowMalformed: true)}',
      );
    }

    final projectFiles = projectFileParts.join('\n\n');


    final prompt = '''
You are ZYNORA Coding Assistant, a careful software engineering assistant.

Task: $task

User request:
${request.isEmpty ? 'Please inspect the supplied code.' : request}

Source code:
${code.isEmpty ? 'No pasted source code.' : code}

Selected project files:
${projectFiles.isEmpty ? 'No project files selected.' : projectFiles}

Instructions:
- Explain findings clearly.
- Identify likely bugs and their causes.
- Provide corrected code or a proposed patch when appropriate.
- Never claim code was changed, tested, compiled or built unless that actually happened.
- Preserve existing project architecture where possible.
- Ask for missing files or error logs when necessary.
- Only recommend safe, authorized software development actions.
''';

    const maxPromptLength = 100000;
    if (prompt.length > maxPromptLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Request is too large. Reduce the pasted code or selected files.',
          ),
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = '';
      _result = '';
    });

    try {
      final response = await Injector.aiRouter.sendMessageUsingActiveProvider(prompt);

      if (!mounted) return;
      final cleanedResponse = response.trim();
      if (cleanedResponse.isEmpty) {
        setState(() => _error = 'The AI provider returned an empty response. Please try again.');
      } else {
        setState(() => _result = cleanedResponse);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Widget _actionButton(String label, IconData icon, String task) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _loading ? null : () => _askAI(task),
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }

  @override
  void dispose() {
    _requestController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ZYNORA CODING STUDIO'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text(
                _providerName,
                style: const TextStyle(
                  color: JarvisColors.neonCyan,
                  fontSize: 11,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Icon(
              Icons.terminal_rounded,
              color: JarvisColors.neonCyan,
              size: 54,
            ),
            const SizedBox(height: 8),
            const Text(
              'AI APP DEVELOPMENT STUDIO',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: JarvisColors.neonCyan,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create, understand, review and improve application code with your configured ZYNORA AI provider.',
              textAlign: TextAlign.center,
              style: TextStyle(color: JarvisColors.textSecondary),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _requestController,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'What application or task should I work on?',
                hintText: 'Example: Create a Flutter notes application...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _codeController,
              minLines: 7,
              maxLines: 14,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                labelText: 'Source code / error log',
                hintText: 'Paste Dart, Flutter, Python or other code here...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _loading ? null : _pickProjectFiles,
              icon: const Icon(Icons.folder_open_rounded),
              label: const Text('SELECT PROJECT FILES'),
            ),
            if (_selectedFiles.isNotEmpty) ...[
              const SizedBox(height: 8),
              ..._selectedFiles.map(
                (file) => Row(
                  children: [
                    Expanded(
                      child: Text(
                        '• ${file.name} (${(file.size / 1024).toStringAsFixed(1)} KB)',
                        style: TextStyle(color: JarvisColors.textSecondary),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Preview ${file.name}',
                      onPressed: _loading
                          ? null
                          : () => _previewProjectFile(file),
                      icon: const Icon(Icons.visibility_outlined),
                    ),
                    IconButton(
                      tooltip: 'Remove ${file.name}',
                      onPressed: _loading
                          ? null
                          : () => setState(
                                () => _selectedFiles.remove(file),
                              ),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _loading
                      ? null
                      : () => setState(() => _selectedFiles.clear()),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('CLEAR ALL'),
                ),
              ),
              const Text(
                'Selected file contents may be sent to your active AI provider when you run an action. Check files for private information first.',
                style: TextStyle(fontSize: 11),
              ),
            ],
            const SizedBox(height: 16),
            _actionButton(
              'GENERATE CODE',
              Icons.code_rounded,
              'Generate or improve application code',
            ),
            _actionButton(
              'FIND BUGS',
              Icons.bug_report_rounded,
              'Review the supplied code and identify bugs',
            ),
            _actionButton(
              'PROPOSE REPAIR',
              Icons.build_circle_rounded,
              'Prepare a proposed corrected version and explain every change',
            ),
            _actionButton(
              'EXPLAIN CODE',
              Icons.menu_book_rounded,
              'Explain the supplied code step by step',
            ),
            const SizedBox(height: 18),
            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              ),
            if (_error.isNotEmpty)
              _resultPanel('ERROR', _error),
            if (_result.isNotEmpty)
              _resultPanel('AI DEVELOPMENT RESULT', _result),
            const SizedBox(height: 12),
            const Text(
              'PROJECT FILE EDITING AND APK BUILDING: NOT YET CONNECTED. AI suggestions do not modify project files automatically. Review all proposed code before using it.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: JarvisColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultPanel(String heading, String content) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: JarvisColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: JarvisColors.neonCyan.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: const TextStyle(
              color: JarvisColors.neonCyan,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          SelectableText(
            content,
            style: const TextStyle(
              color: JarvisColors.textPrimary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: content));
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Result copied to clipboard.')),
                );
              },
              icon: const Icon(Icons.copy_rounded),
              label: const Text('COPY RESULT'),
            ),
          ),
        ],
      ),
    );
  }
}
