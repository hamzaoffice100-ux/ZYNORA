class ModuleDiagnosticResult {
  final String moduleName;
  final String screenType;
  final String status;

  const ModuleDiagnosticResult({
    required this.moduleName,
    required this.screenType,
    required this.status,
  });
}

class ModuleDiagnosticService {
  static const Map<String, String> _dedicatedScreens = {
    'Android Control': 'android_control_screen.dart',
    'Cyber Lab': 'cyber_lab_screen.dart',
    'Researcher': 'researcher_screen.dart',
    'Wikipedia': 'wikipedia_screen.dart',
    'Coding Assistant': 'coding_assistant_screen.dart',
    'Self Repair & Evolution': 'self_evolution_screen.dart',
  };

  static const List<String> _modules = [
    'Cyber Lab',
    'Android Control',
    'Local LLM',
    'Robotics',
    'Medical Knowledge',
    'Coding Assistant',
    'Updater',
    'Editor',
    'Researcher',
    'Daily News',
    'YouTube Handler',
    'Social Media',
    'Influencer Studio',
    'Reader',
    'Wikipedia',
    'Knowledge Base',
    'Self Repair & Evolution',
  ];

  static List<ModuleDiagnosticResult> runAudit() {
    return _modules.map((module) {
      final dedicated = _dedicatedScreens.containsKey(module);

      return ModuleDiagnosticResult(
        moduleName: module,
        screenType: dedicated ? 'Dedicated Screen' : 'Generic Screen',
        status: dedicated
            ? 'Dedicated screen active'
            : (module == 'Local LLM' ? 'On-device engine pending' : 'AI Workspace connected'),
      );
    }).toList();
  }
}
