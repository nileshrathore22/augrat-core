import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_highlighter/flutter_highlighter.dart';
import 'package:flutter_highlighter/themes/darcula.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class GeneratorScreen extends StatefulWidget {
  const GeneratorScreen({super.key});
  @override
  State<GeneratorScreen> createState() => _GeneratorScreenState();
}

class _GeneratorScreenState extends State<GeneratorScreen> {
  final _api = ApiService();
  final _pkgCtrl = TextEditingController(text: 'com.example.buggy');
  final _clsCtrl = TextEditingController(text: 'BuggyApp');

  final Map<String, Map<String, dynamic>> _allBugs = {
    'InefficientO(N^2)Loop': {
      'methodName': 'triggerInefficientLoop(context);',
      'bugBlock': ['long sum=0;', 'for(int i=0;i<5000;i++){', '  for(int j=0;j<5000;j++){', '    sum+=i*j;', '  }', '}'],
      'headers': ['android.content.Context', 'android.widget.Toast'],
      'color': 0xFFFF6B6B, 'badge': 'HIGH',
    },
    'StaticHashMapMemoryLeak': {
      'methodName': 'triggerMemoryLeak(context);',
      'bugBlock': ['for(int i=0;i<1000;i++){', '  byte[] mb = new byte[1024 * 1024];', '  LEAKMAP.put(i, mb);', '}'],
      'headers': ['android.content.Context', 'java.util.HashMap'],
      'color': 0xFFFF3030, 'badge': 'CRITICAL',
    },
    'InfiniteRecursionBug': {
      'methodName': 'recurse();',
      'bugBlock': ['public static void recurse() { recurse(); }'],
      'headers': ['android.content.Context'],
      'color': 0xFFC0392B, 'badge': 'CRITICAL',
    },
    'ThreadPoolExhaustion': {
      'methodName': 'triggerThreadExhaustion(context);',
      'bugBlock': ['for(int i=0;i<200;i++){', '  new Thread(() -> {', '    try { Thread.sleep(60000); } catch(Exception e) {}', '  }).start();', '}'],
      'headers': ['android.content.Context'],
      'color': 0xFFE67E22, 'badge': 'HIGH',
    },
    'SynchronizedDeadlock': {
      'methodName': 'triggerDeadlock(context);',
      'bugBlock': ['Object l1=new Object(),l2=new Object();', 'new Thread(()->{ synchronized(l1){ synchronized(l2){} } }).start();', 'new Thread(()->{ synchronized(l2){ synchronized(l1){} } }).start();'],
      'headers': ['android.content.Context'],
      'color': 0xFFE67E22, 'badge': 'HIGH',
    },
    'StringConcatInLoop': {
      'methodName': 'triggerStringConcatBug(context);',
      'bugBlock': ['String r=""; for(int i=0;i<10000;i++){ r+="item_"+i+","; }'],
      'headers': ['android.content.Context'],
      'color': 0xFFF39C12, 'badge': 'MEDIUM',
    },
    'BlockingMainThread': {
      'methodName': 'triggerBlockingMainThread(context);',
      'bugBlock': ['try { Thread.sleep(8000); } catch(InterruptedException e) { Thread.currentThread().interrupt(); }'],
      'headers': ['android.content.Context'],
      'color': 0xFFFF6B6B, 'badge': 'HIGH',
    },
    'NullPointerChain': {
      'methodName': 'triggerNullPointerChain(context);',
      'bugBlock': ['java.util.List<String> data=new java.util.ArrayList<>();', 'String v=data.get(0).trim().toLowerCase();'],
      'headers': ['android.content.Context', 'java.util.ArrayList'],
      'color': 0xFF3498DB, 'badge': 'MEDIUM',
    },
  };

  final Set<String> _selectedBugs = {'InefficientO(N^2)Loop'};
  bool _isGenerating = false;
  String _jobStatus = '';
  String? _generatedCode;
  String? _errorMessage;
  String? _currentJobId;
  Timer? _pollingTimer;
  List<Map<String, dynamic>> _history = [];

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    try {
      final h = await _api.getHistory();
      if (mounted) setState(() => _history = h);
    } catch (_) {}
  }

  Future<void> _startGeneration() async {
    if (_selectedBugs.isEmpty) return;
    setState(() {
      _isGenerating = true;
      _jobStatus = 'Submitting job...';
      _generatedCode = null;
      _errorMessage = null;
    });
    try {
      final bugs = _selectedBugs.map((id) {
        final b = _allBugs[id]!;
        return {
          'nameOfBug': id,
          'methodName': b['methodName'],
          'bugBlock': List<String>.from(b['bugBlock']),
          'headers': List<String>.from(b['headers']),
        };
      }).toList();

      final jobId = await _api.submitGenerationJob(
        packageName: _pkgCtrl.text,
        className: _clsCtrl.text,
        bugs: bugs,
      );
      _currentJobId = jobId;
      setState(() => _jobStatus = 'Job queued — ID: ${jobId.substring(0, 8)}…');
      _fetchHistory();
      _startPolling(jobId);
    } catch (e) {
      setState(() {
        _isGenerating = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _startPolling(String jobId) {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(milliseconds: 1500), (t) async {
      try {
        final r = await _api.checkJobStatus(jobId);
        final s = r['status'] as String;
        if (!mounted) { t.cancel(); return; }
        setState(() => _jobStatus = 'Status: $s');
        if (s == 'COMPLETED') {
          t.cancel();
          setState(() { _isGenerating = false; _generatedCode = r['code']; });
          _fetchHistory();
        } else if (s == 'FAILED') {
          t.cancel();
          setState(() { _isGenerating = false; _errorMessage = r['error'] ?? 'Unknown error'; });
          _fetchHistory();
        }
      } catch (e) {
        t.cancel();
        if (mounted) setState(() { _isGenerating = false; _errorMessage = 'Poll error: $e'; });
      }
    });
  }

  void _copyCode() {
    if (_generatedCode == null) return;
    Clipboard.setData(ClipboardData(text: _generatedCode!));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Code copied to clipboard!'), duration: Duration(seconds: 2)),
    );
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _pkgCtrl.dispose();
    _clsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14171F),
        title: Text('⚡ Code Generator', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 18)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchHistory, tooltip: 'Refresh History'),
          if (_history.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Chip(
                label: Text('${_history.length} jobs', style: GoogleFonts.inter(fontSize: 11)),
                backgroundColor: const Color(0xFF00E5A0).withOpacity(0.15),
              ),
            ),
        ],
      ),
      drawer: _buildHistoryDrawer(),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(flex: 1, child: _buildConfigPanel()),
          const SizedBox(width: 16),
          Expanded(flex: 2, child: _buildOutputPanel()),
        ]),
      ),
    );
  }

  Widget _buildConfigPanel() {
    return Card(
      color: const Color(0xFF1A1D27),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Configuration', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF00E5A0))),
          const SizedBox(height: 20),
          _buildTextField(_pkgCtrl, 'Package Name', Icons.folder_outlined),
          const SizedBox(height: 12),
          _buildTextField(_clsCtrl, 'Class Name', Icons.code),
          const SizedBox(height: 20),
          Text('Select Bug Modules', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.blueGrey[300])),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(children: _allBugs.entries.map((e) {
              final selected = _selectedBugs.contains(e.key);
              final color = Color(e.value['color'] as int);
              final badge = e.value['badge'] as String;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: selected ? color.withOpacity(0.12) : const Color(0xFF0F1117),
                  border: Border.all(color: selected ? color.withOpacity(0.5) : Colors.blueGrey.withOpacity(0.2)),
                ),
                child: CheckboxListTile(
                  dense: true,
                  value: selected,
                  activeColor: color,
                  checkboxShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  title: Text(e.key, style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w500)),
                  secondary: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: color.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                    child: Text(badge, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.bold, color: color)),
                  ),
                  onChanged: (v) => setState(() {
                    if (v == true) _selectedBugs.add(e.key);
                    else _selectedBugs.remove(e.key);
                  }),
                ),
              );
            }).toList()),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity, height: 52,
            child: FilledButton.icon(
              onPressed: (_isGenerating || _selectedBugs.isEmpty) ? null : _startGeneration,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF00E5A0),
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: _isGenerating
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                  : const Icon(Icons.flash_on),
              label: Text(_isGenerating ? 'Generating…' : 'Generate (${_selectedBugs.length})',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, IconData icon) {
    return TextFormField(
      controller: ctrl,
      style: GoogleFonts.jetBrainsMono(fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        filled: true,
        fillColor: const Color(0xFF0F1117),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        labelStyle: TextStyle(color: Colors.blueGrey[400], fontSize: 12),
      ),
    );
  }

  Widget _buildOutputPanel() {
    return Card(
      color: const Color(0xFF1A1D27),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Output', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blueGrey[300])),
            const Spacer(),
            if (_jobStatus.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF00E5A0).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF00E5A0).withOpacity(0.3)),
                ),
                child: Text(_jobStatus, style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF00E5A0))),
              ),
            if (_generatedCode != null) ...[
              const SizedBox(width: 8),
              IconButton(icon: const Icon(Icons.copy, size: 20), onPressed: _copyCode, tooltip: 'Copy code'),
            ],
          ]),
          if (_isGenerating) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(
              backgroundColor: Colors.blueGrey.withOpacity(0.2),
              color: const Color(0xFF00E5A0),
              borderRadius: BorderRadius.circular(4),
            ),
          ],
          const SizedBox(height: 12),
          if (_errorMessage != null)
            Container(
              padding: const EdgeInsets.all(12),
              width: double.infinity,
              decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.red.withOpacity(0.3))),
              child: SelectableText('⚠ $_errorMessage', style: GoogleFonts.inter(color: Colors.redAccent, fontSize: 12)),
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: _generatedCode != null
                  ? Container(
                      key: ValueKey(_generatedCode!.hashCode),
                      decoration: BoxDecoration(color: const Color(0xFF2B2B2B), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blueGrey.withOpacity(0.3))),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(4),
                        child: HighlightView(_generatedCode!, language: 'java', theme: darculaTheme,
                            textStyle: GoogleFonts.jetBrainsMono(fontSize: 13)),
                      ),
                    )
                  : Container(
                      key: const ValueKey('empty'),
                      decoration: BoxDecoration(border: Border.all(color: Colors.blueGrey.withOpacity(0.15)), borderRadius: BorderRadius.circular(12)),
                      child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.code_off, size: 48, color: Colors.blueGrey.withOpacity(0.3)),
                        const SizedBox(height: 12),
                        Text('Select bugs and click Generate', style: GoogleFonts.inter(color: Colors.blueGrey.withOpacity(0.5), fontSize: 14)),
                      ])),
                    ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildHistoryDrawer() {
    return NavigationDrawer(
      backgroundColor: const Color(0xFF14171F),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Text('Job History', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 18, color: const Color(0xFF00E5A0))),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text('${_history.length} total jobs', style: GoogleFonts.inter(fontSize: 12, color: Colors.blueGrey)),
        ),
        const Divider(height: 24),
        if (_history.isEmpty)
          Padding(padding: const EdgeInsets.all(20), child: Text('No jobs yet.', style: GoogleFonts.inter(color: Colors.blueGrey)))
        else
          ..._history.take(30).map((job) {
            final status = job['status'] as String? ?? '';
            final jobId = job['jobId'] as String? ?? '';
            final color = status == 'COMPLETED' ? const Color(0xFF00E5A0) : status == 'FAILED' ? Colors.redAccent : Colors.amber;
            final icon = status == 'COMPLETED' ? Icons.check_circle : status == 'FAILED' ? Icons.error : Icons.hourglass_top;
            return ListTile(
              dense: true,
              leading: Icon(icon, color: color, size: 20),
              title: Text(jobId.length > 8 ? '${jobId.substring(0, 8)}…' : jobId, style: GoogleFonts.jetBrainsMono(fontSize: 12)),
              subtitle: Text(job['bugNames'] ?? job['className'] ?? '', style: GoogleFonts.inter(fontSize: 10, color: Colors.blueGrey)),
              trailing: Text(status, style: GoogleFonts.inter(fontSize: 10, color: color)),
              onTap: () {
                Navigator.pop(context);
                if (jobId.isNotEmpty) _startPolling(jobId);
              },
            );
          }),
      ],
    );
  }
}
