import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_theme.dart';

class CyberLabScreen extends StatefulWidget {
  final String mode;

  const CyberLabScreen({
    super.key,
    this.mode = 'Cyber Lab',
  });

  @override
  State<CyberLabScreen> createState() => _CyberLabScreenState();
}

class _CyberLabScreenState extends State<CyberLabScreen> {
  final TextEditingController _commandController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  final List<String> _logs = [
    'ZYNORA CYBER SYSTEM v1.0',
    'Secure learning environment initialized.',
    'Type "help" to view available commands.',
    'SYSTEM READY.',
  ];

  late bool _ethicalMode;
  Set<String> _completedLessons = {};
  int _progressLoadVersion = 0;
  Future<void> _lessonSaveQueue = Future<void>.value();

  static const Map<String, List<String>> _securityChecks = {
    'Android Device Security': [
      'Screen lock enabled hai.',
      'Android security updates check kiye hain.',
      'App permissions review ki hain.',
      'Unknown sources se app installation restricted hai.',
      'Device backup settings review ki hain.',
    ],
    'Wi-Fi & Network Safety': [
      'Router ka default admin password change hai.',
      'Wi-Fi encryption WPA2 ya WPA3 par hai.',
      'Router firmware updates check kiye hain.',
      'Guest network ki zaroorat review ki hai.',
      'Public Wi-Fi par sensitive activity se parhez karta hoon.',
    ],
    'Account Protection': [
      'Important accounts par unique passwords use karta hoon.',
      'Available accounts par two-factor authentication enabled hai.',
      'Recovery email aur phone details updated hain.',
      'Account login alerts review karta hoon.',
      'Suspicious login sessions ko account settings mein review karta hoon.',
    ],
    'Digital Privacy': [
      'Apps ki location permissions review ki hain.',
      'Camera aur microphone permissions review ki hain.',
      'Social media privacy settings check ki hain.',
      'Unused apps aur accounts review karta hoon.',
      'Personal information public share karne se pehle check karta hoon.',
    ],
  };

  Set<String> _completedSecurityChecks = {};
  int _securityProgressLoadVersion = 0;
  Future<void> _securitySaveQueue = Future<void>.value();

  int get _securityCheckCount =>
      _securityChecks.values.fold(0, (total, checks) => total + checks.length);

  int get _completedSecurityCount => _completedSecurityChecks.length;

  Future<void> _loadSecurityProgress() async {
    final loadVersion = ++_securityProgressLoadVersion;
    final prefs = await SharedPreferences.getInstance();
    final saved =
        prefs.getStringList('zynora_security_toolkit_checks') ?? [];
    if (!mounted || loadVersion != _securityProgressLoadVersion) return;
    final allowedChecks = _securityChecks.values.expand((checks) => checks).toSet();
    setState(() {
      _completedSecurityChecks =
          saved.where(allowedChecks.contains).toSet();
    });
  }

  Future<void> _toggleSecurityCheck(String check) async {
    _securityProgressLoadVersion++;
    setState(() {
      if (!_completedSecurityChecks.add(check)) {
        _completedSecurityChecks.remove(check);
      }
    });

    final snapshot = _completedSecurityChecks.toList();
    _securitySaveQueue = _securitySaveQueue
        .catchError((Object error) {})
        .then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('zynora_security_toolkit_checks', snapshot);
    });
    await _securitySaveQueue;
  }

  Future<void> _showSecurityReport() async {
    final total = _securityCheckCount;
    final completed = _completedSecurityCount;
    final pending = total - completed;
    final percent = total == 0 ? 0 : (completed * 100 / total).round();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: JarvisColors.card,
        title: const Text(
          'SECURITY REVIEW REPORT',
          style: TextStyle(color: JarvisColors.neonCyan),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$percent% checklist completion',
                style: const TextStyle(
                  color: JarvisColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Completed: $completed of $total\nPending: $pending',
                style: const TextStyle(
                  color: JarvisColors.textPrimary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Review pending checklist items and update your device or account settings where needed. This report is based only on your selections; it does not scan or verify your device, accounts, or network.',
                style: TextStyle(
                  color: JarvisColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CLOSE'),
          ),
        ],
      ),
    );
  }

  static const List<(String, String, IconData)> _cyberLessons = [
    ('Cybersecurity Fundamentals', 'Digital security ke basic concepts.', Icons.security),
    ('IP Address aur DNS', 'Internet addresses aur domain lookup.', Icons.account_tree),
    ('HTTPS aur Encryption', 'Secure communication kaise hoti hai.', Icons.lock),
    ('Password Safety', 'Accounts ko secure rakhne ke principles.', Icons.password),
    ('Phishing Awareness', 'Fake messages aur links pehchanna.', Icons.warning_amber),
    ('Android Security', 'Phone permissions aur updates.', Icons.phone_android),
    ('Network Protection', 'Wi-Fi aur router security basics.', Icons.router),
    ('Web Security Concepts', 'Websites ko secure rakhne ke concepts.', Icons.language),
    ('Digital Privacy', 'Personal information ki protection.', Icons.privacy_tip),
    ('Ethical Hacking Rules', 'Permission aur responsible practice.', Icons.verified_user),
  ];

  static const List<(String, String, IconData)> _ethicalLessons = [
    ('Cybersecurity Fundamentals', 'Digital security ke basic concepts.', Icons.security),
    ('HTTPS aur Encryption', 'Secure communication kaise hoti hai.', Icons.lock),
    ('Android Security', 'Phone permissions aur updates.', Icons.phone_android),
    ('Network Protection', 'Wi-Fi aur router security basics.', Icons.router),
    ('Web Security Concepts', 'Websites ko secure rakhne ke concepts.', Icons.language),
    ('Ethical Hacking Rules', 'Permission aur responsible practice.', Icons.verified_user),
  ];

  List<(String, String, IconData)> get _activeLessons =>
      _ethicalMode ? _ethicalLessons : _cyberLessons;

  int get _completedCount => _activeLessons.where((lesson) => _completedLessons.contains(lesson.$1)).length;

  double get _progressValue => _activeLessons.isEmpty ? 0 : _completedCount / _activeLessons.length;

  List<(String, String, IconData)> get _filteredLessons {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _activeLessons;
    return _activeLessons.where((lesson) =>
      lesson.$1.toLowerCase().contains(query) ||
      lesson.$2.toLowerCase().contains(query)
    ).toList();
  }

  @override
  void initState() {
    super.initState();
    _ethicalMode = widget.mode == 'Ethical Hacking';
    _loadProgress();
    _loadSecurityProgress();
  }

  String get _progressKey =>
      _ethicalMode ? 'zynora_ethical_completed_lessons' : 'zynora_cyber_completed_lessons';

  Future<void> _loadProgress() async {
    final loadVersion = ++_progressLoadVersion;
    final progressKey = _progressKey;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(progressKey) ?? [];

    if (!mounted || loadVersion != _progressLoadVersion) return;

    setState(() {
      _completedLessons = saved.toSet();
    });
  }

  void _setEthicalMode(bool enabled) {
    if (_ethicalMode == enabled) return;
    _progressLoadVersion++;
    setState(() {
      _ethicalMode = enabled;
      _completedLessons = {};
      _commandController.clear();
      _searchController.clear();
    });
    _loadProgress();
  }

  Future<void> _saveProgress() {
    final progressKey = _progressKey;
    final progressSnapshot = _completedLessons.toList();

    _lessonSaveQueue = _lessonSaveQueue
        .catchError((Object error) {})
        .then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(progressKey, progressSnapshot);
    });

    return _lessonSaveQueue;
  }

  Future<void> _toggleLessonCompleted(String title) async {
    _progressLoadVersion++;
    setState(() {
      if (_completedLessons.contains(title)) {
        _completedLessons.remove(title);
      } else {
        _completedLessons.add(title);
      }
    });
    await _saveProgress();
  }


  void _runCommand() {
    final command = _commandController.text.trim().toLowerCase();

    if (command.isEmpty) return;

    setState(() {
      _logs.add('operator@zynora:~\$ $command');

      switch (command) {
        case 'help':
          _logs.addAll([
            'AVAILABLE COMMANDS:',
            'help     - Show available commands',
            'status   - Show system status',
            'device   - Device security information',
            'network  - Networking learning information',
            'lessons  - Available security lessons',
            'lesson 1 - Open lesson 1 (1 to ${_activeLessons.length})',
            'about    - About this learning environment',
            'clear    - Clear terminal history',
          ]);
          break;

        case 'status':
          _logs.addAll([
            'ZYNORA STATUS: ONLINE',
            'Learning engine: READY',
            'Terminal: ACTIVE',
            'Security mode: DEFENSIVE',
            'External operations: DISABLED',
          ]);
          break;

        case 'device':
          _logs.addAll([
            'DEVICE SECURITY',
            'This module does not inspect device data yet.',
            'Learn about screen locks, app permissions,',
            'system updates and safe device practices.',
          ]);
          break;

        case 'network':
          _logs.addAll([
            'NETWORK LEARNING MODE',
            'Topics: IP addresses, DNS, HTTPS, routers',
            'and network security fundamentals.',
            'No network scanning is performed.',
          ]);
          break;

        case 'lessons':
          _logs.addAll([
            'AVAILABLE LESSONS:',
            for (var i = 0; i < _activeLessons.length; i++)
              '${i + 1}. ${_activeLessons[i].$1}',
          ]);
          break;

        case 'about':
          _logs.addAll([
            'ZYNORA CYBER LEARNING ENVIRONMENT',
            'Designed for defensive cybersecurity education.',
            'Practice only on systems you own or have',
            'explicit permission to test.',
          ]);
          break;

        case 'clear':
          _logs.clear();
          _logs.add('Terminal cleared. Type "help" to begin.');
          break;

        default:
          final match = RegExp(r'^lesson\s+(\d{1,2})$').firstMatch(command);
          if (match != null) {
            final number = int.parse(match.group(1)!);
            final titles = _activeLessons.map((lesson) => lesson.$1).toList();

            if (number >= 1 && number <= titles.length) {
              final title = titles[number - 1];
              _logs.addAll([
                'LESSON $number: $title',
                _lessonDetails(title),
              ]);
            } else {
              _logs.add('Lesson number 1 se ${_activeLessons.length} tak enter karo.');
            }
          } else {
            _logs.add('Unknown command. Type "help" for commands.');
          }
      }

      if (_logs.length > 100) {
        _logs.removeRange(0, _logs.length - 100);
      }

      _commandController.clear();
    });
  }


  String _lessonDetails(String title) {
    switch (title) {
      case 'Cybersecurity Fundamentals':
        return 'Cybersecurity ka maqsad devices, accounts aur information ko safe rakhna hai. Confidentiality, integrity aur availability iske important principles hain.\n\nSafe activity: Apne phone ke security settings aur available updates review karo.';
      case 'IP Address aur DNS':
        return 'IP address network par device ki pehchan mein madad karta hai. DNS domain name ko IP address se resolve karta hai.\n\nSafe activity: Browser mein kisi website ka domain name aur uska purpose samjho.';
      case 'HTTPS aur Encryption':
        return 'HTTPS browser aur website ke darmiyan communication ko encrypt karta hai. Encryption information ko unauthorized reading se bachane mein madad deti hai.\n\nSafe activity: Browser address bar mein HTTPS aur connection information dekho.';
      case 'Password Safety':
        return 'Har account ke liye unique aur strong password use karo. Password manager aur multi-factor authentication account protection ko behtar bana sakte hain.\n\nSafe activity: Apne accounts mein available two-step verification settings check karo.';
      case 'Phishing Awareness':
        return 'Phishing mein fake messages ya websites ke zariye logon ko sensitive information share karne par dhoka diya jata hai. Unknown links aur unexpected attachments se ehtiyat karo.\n\nSafe activity: Kisi sample message mein suspicious sender, spelling aur unusual requests identify karo.';
      case 'Android Security':
        return 'Android security mein app permissions, screen lock, system updates aur trusted app sources important hain. Sirf zaroori permissions allow karo.\n\nSafe activity: Settings mein installed apps ki permissions review karo.';
      case 'Network Protection':
        return 'Wi-Fi security ke liye router ka updated software, strong administrator password aur modern encryption important hain. Unknown networks par sensitive activity se bacho.\n\nSafe activity: Apne router ke official security guidance ko review karo.';
      case 'Web Security Concepts':
        return 'Web security ka maqsad websites aur users ke data ko protect karna hai. Secure authentication, input validation aur updates iske important concepts hain.\n\nSafe activity: Kisi educational example mein secure login aur privacy indicators identify karo.';
      case 'Digital Privacy':
        return 'Digital privacy ka matlab hai apni personal information par control rakhna. App permissions, privacy settings aur information sharing ko samajhna zaroori hai.\n\nSafe activity: Apne phone ki privacy dashboard review karo.';
      case 'Ethical Hacking Rules':
        return 'Security testing sirf apne system ya us system par ki ja sakti hai jiske liye clear permission mili ho. Scope aur rules pehle se tay hone chahiye.\n\nSafe activity: Ek imaginary practice lab ke liye written permission aur allowed activities ki checklist banao.';
      default:
        return 'Is topic ko defensive cybersecurity aur authorized learning ke perspective se samjho.';
    }
  }

  @override
  void dispose() {
    _commandController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: JarvisColors.background,
      appBar: AppBar(
        title: Text(
          _ethicalMode ? 'ETHICAL HACKING' : 'ZYNORA CYBER LAB',
          style: const TextStyle(letterSpacing: 1.5),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: JarvisColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: JarvisColors.neonCyan.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.terminal, color: JarvisColors.neonCyan, size: 30),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _ethicalMode ? 'ETHICAL OPERATIONS' : 'CYBER COMMAND CENTER',
                          style: const TextStyle(
                            color: JarvisColors.neonCyan,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ),
                      const Icon(Icons.circle, color: Colors.greenAccent, size: 10),
                      const SizedBox(width: 5),
                      const Text('READY', style: TextStyle(color: Colors.greenAccent, fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'DEFENSIVE LEARNING MODE',
                    style: TextStyle(color: Colors.greenAccent, fontSize: 11, letterSpacing: 2),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _ethicalMode
                        ? 'Learn ethical security testing through authorized practice and guided lessons.'
                        : 'Explore cybersecurity, understand threats and learn to protect your devices.',
                    style: const TextStyle(
                      color: JarvisColors.textPrimary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              children: [
                ChoiceChip(
                  label: const Text('Cyber Lab'),
                  selected: !_ethicalMode,
                  onSelected: (_) => _setEthicalMode(false),
                ),
                ChoiceChip(
                  label: const Text('Ethical Hacking'),
                  selected: _ethicalMode,
                  onSelected: (_) => _setEthicalMode(true),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'SYSTEM MONITOR',
              style: TextStyle(
                color: JarvisColors.neonCyan,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _statusCard('ENGINE', 'READY', Icons.memory),
                const SizedBox(width: 9),
                _statusCard('SECURITY', 'LEARNING', Icons.shield),
                const SizedBox(width: 9),
                _statusCard('MODE', 'SAFE', Icons.lock),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'COMMAND TERMINAL',
              style: TextStyle(
                color: JarvisColors.neonCyan,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF050B12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ZYNORA://LOCAL-TERMINAL',
                    style: TextStyle(color: Colors.greenAccent, fontSize: 11),
                  ),
                  const Divider(color: Colors.white24),
                  Container(
                    height: 210,
                    alignment: Alignment.topLeft,
                    child: ListView.builder(
                      itemCount: _logs.length,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          _logs[index],
                          style: const TextStyle(
                            color: Colors.greenAccent,
                            fontSize: 11,
                            height: 1.4,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Divider(color: Colors.white24),
                  Row(
                    children: [
                      const Text('\$', style: TextStyle(color: Colors.greenAccent)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _commandController,
                          style: const TextStyle(
                            color: Colors.greenAccent,
                            fontFamily: 'monospace',
                            fontSize: 13,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Enter command...',
                            hintStyle: TextStyle(color: Colors.white38),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                          onSubmitted: (_) => _runCommand(),
                        ),
                      ),
                      IconButton(
                        onPressed: _runCommand,
                        icon: const Icon(Icons.send, color: Colors.greenAccent),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'DEFENSIVE SECURITY TOOLKIT',
              style: TextStyle(
                color: JarvisColors.neonCyan,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$_completedSecurityCount / $_securityCheckCount checks completed',
              style: const TextStyle(color: JarvisColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: _securityCheckCount == 0
                  ? 0
                  : _completedSecurityCount / _securityCheckCount,
              minHeight: 7,
              backgroundColor: JarvisColors.card,
              valueColor: const AlwaysStoppedAnimation<Color>(JarvisColors.neonCyan),
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 10),
            ..._securityChecks.entries.map(
              (category) => Card(
                color: JarvisColors.card,
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  leading: const Icon(Icons.shield_outlined, color: JarvisColors.neonCyan),
                  title: Text(
                    category.key,
                    style: const TextStyle(
                      color: JarvisColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    '${category.value.where(_completedSecurityChecks.contains).length} / ${category.value.length} completed',
                    style: const TextStyle(color: JarvisColors.textSecondary, fontSize: 11),
                  ),
                  children: category.value.map(
                    (check) => CheckboxListTile(
                      value: _completedSecurityChecks.contains(check),
                      onChanged: (_) => _toggleSecurityCheck(check),
                      title: Text(
                        check,
                        style: const TextStyle(
                          color: JarvisColors.textPrimary,
                          fontSize: 12,
                        ),
                      ),
                      activeColor: JarvisColors.neonCyan,
                      checkColor: Colors.black,
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                  ).toList(),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _showSecurityReport,
                icon: const Icon(Icons.assessment_outlined),
                label: const Text('GENERATE SECURITY REVIEW'),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'LEARNING MODULES',
              style: TextStyle(
                color: JarvisColors.neonCyan,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'YOUR PROGRESS',
                  style: TextStyle(color: JarvisColors.textSecondary, fontSize: 11),
                ),
                Text(
                  '$_completedCount / ${_activeLessons.length} completed',
                  style: const TextStyle(color: JarvisColors.neonCyan, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: _progressValue,
              minHeight: 7,
              backgroundColor: JarvisColors.card,
              valueColor: const AlwaysStoppedAnimation<Color>(JarvisColors.neonCyan),
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(color: JarvisColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search lessons...',
                hintStyle: const TextStyle(color: JarvisColors.textSecondary),
                prefixIcon: const Icon(Icons.search, color: JarvisColors.neonCyan),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      ),
                filled: true,
                fillColor: JarvisColors.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (_filteredLessons.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No lessons found.',
                  style: TextStyle(color: JarvisColors.textSecondary),
                ),
              ),
            ..._filteredLessons.map(
              (lesson) => Card(
                color: JarvisColors.card,
                margin: const EdgeInsets.only(bottom: 9),
                child: ExpansionTile(
                  leading: Icon(lesson.$3, color: JarvisColors.neonCyan),
                  title: Text(
                    lesson.$1,
                    style: const TextStyle(
                      color: JarvisColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    lesson.$2,
                    style: const TextStyle(color: JarvisColors.textSecondary, fontSize: 12),
                  ),
                  iconColor: JarvisColors.neonCyan,
                  collapsedIconColor: JarvisColors.neonCyan,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Text(
                        '${lesson.$2}\n\n${_lessonDetails(lesson.$1)}',
                        style: const TextStyle(
                          color: JarvisColors.textPrimary,
                          height: 1.5,
                        ),
                      ),
                    ),
                    CheckboxListTile(
                      value: _completedLessons.contains(lesson.$1),
                      onChanged: (_) => _toggleLessonCompleted(lesson.$1),
                      title: const Text(
                        'Mark lesson as completed',
                        style: TextStyle(color: JarvisColors.textPrimary, fontSize: 13),
                      ),
                      activeColor: JarvisColors.neonCyan,
                      checkColor: Colors.black,
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Authorized learning only. No unauthorized device access or network testing.',
              textAlign: TextAlign.center,
              style: TextStyle(color: JarvisColors.textSecondary, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusCard(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
        decoration: BoxDecoration(
          color: JarvisColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: JarvisColors.neonCyan.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Icon(icon, color: JarvisColors.neonCyan, size: 20),
            const SizedBox(height: 7),
            Text(
              value,
              style: const TextStyle(
                color: Colors.greenAccent,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: JarvisColors.textSecondary, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }
}
