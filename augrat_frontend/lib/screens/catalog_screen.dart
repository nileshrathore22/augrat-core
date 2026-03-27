import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});
  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _api = ApiService();
  List<Map<String, dynamic>> _bugs = [];
  bool _loading = true;
  String? _error;
  String _filter = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final bugs = await _api.getBugCatalog();
      if (mounted) setState(() { _bugs = bugs; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  List<Map<String, dynamic>> get _filtered => _bugs.where((b) {
    final q = _filter.toLowerCase();
    return q.isEmpty ||
        (b['displayName'] as String? ?? '').toLowerCase().contains(q) ||
        (b['category'] as String? ?? '').toLowerCase().contains(q) ||
        (b['complexity'] as String? ?? '').toLowerCase().contains(q);
  }).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14171F),
        title: Text('🐛 Bug Catalog', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 18)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Chip(
              label: Text('${_bugs.length} modules', style: GoogleFonts.inter(fontSize: 11)),
              backgroundColor: Colors.purple.withOpacity(0.15),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _filter = v),
              style: GoogleFonts.inter(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Search by name, category, complexity…',
                hintStyle: GoogleFonts.inter(fontSize: 12, color: Colors.blueGrey),
                prefixIcon: const Icon(Icons.search, size: 18),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                filled: true, fillColor: const Color(0xFF1A1D27),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E5A0)))
          : _error != null
              ? _buildError()
              : _buildGrid(),
    );
  }

  Widget _buildError() => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    const Icon(Icons.cloud_off, size: 64, color: Colors.redAccent),
    const SizedBox(height: 16),
    Text('Failed to load catalog', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    Text(_error!, style: GoogleFonts.inter(fontSize: 12, color: Colors.blueGrey), textAlign: TextAlign.center),
    const SizedBox(height: 20),
    FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Retry')),
  ]));

  Widget _buildGrid() {
    final items = _filtered;
    if (items.isEmpty) return Center(child: Text('No bugs match filter.', style: GoogleFonts.inter(color: Colors.blueGrey)));
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 340, childAspectRatio: 1.25, crossAxisSpacing: 16, mainAxisSpacing: 16),
        itemCount: items.length,
        itemBuilder: (ctx, i) => _BugCard(bug: items[i], onTap: () => _showDetail(items[i])),
      ),
    );
  }

  void _showDetail(Map<String, dynamic> bug) {
    final id = bug['id'] as String? ?? '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A1D27),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _BugDetailSheet(bugId: id, api: _api, summary: bug),
    );
  }
}

class _BugCard extends StatelessWidget {
  final Map<String, dynamic> bug;
  final VoidCallback onTap;
  const _BugCard({required this.bug, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = _hexColor(bug['complexityColor'] as String? ?? '#888888');
    final complexity = bug['complexity'] as String? ?? '';
    final tags = (bug['tags'] as List?)?.cast<String>() ?? [];

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A1D27),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
          gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [color.withOpacity(0.06), const Color(0xFF1A1D27)],
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: color.withOpacity(0.2), borderRadius: BorderRadius.circular(6)),
              child: Text(complexity, style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
            ),
            const Spacer(),
            Icon(Icons.open_in_new, size: 14, color: Colors.blueGrey.withOpacity(0.5)),
          ]),
          const SizedBox(height: 10),
          Text(bug['displayName'] as String? ?? '', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold), maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Text(bug['category'] as String? ?? '', style: GoogleFonts.inter(fontSize: 11, color: Colors.blueGrey)),
          const Spacer(),
          Text(bug['shortDescription'] as String? ?? '', style: GoogleFonts.inter(fontSize: 11, color: Colors.blueGrey[400]), maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 10),
          Wrap(spacing: 4, runSpacing: 4, children: tags.take(3).map((t) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: Colors.blueGrey.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
            child: Text(t, style: GoogleFonts.inter(fontSize: 9, color: Colors.blueGrey[300])),
          )).toList()),
        ]),
      ),
    );
  }
}

class _BugDetailSheet extends StatefulWidget {
  final String bugId;
  final ApiService api;
  final Map<String, dynamic> summary;
  const _BugDetailSheet({required this.bugId, required this.api, required this.summary});
  @override
  State<_BugDetailSheet> createState() => _BugDetailSheetState();
}

class _BugDetailSheetState extends State<_BugDetailSheet> {
  Map<String, dynamic>? _detail;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await widget.api.getBugDetail(widget.bugId);
      if (mounted) setState(() { _detail = d; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _detail = widget.summary; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _hexColor(widget.summary['complexityColor'] as String? ?? '#888');
    return DraggableScrollableSheet(
      initialChildSize: 0.7, maxChildSize: 0.95, minChildSize: 0.4,
      expand: false,
      builder: (_, ctrl) => _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E5A0)))
          : ListView(controller: ctrl, padding: const EdgeInsets.all(24), children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.blueGrey.withOpacity(0.3), borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: color.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                  child: Text(_detail?['complexity'] ?? '', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
                ),
                const SizedBox(width: 10),
                Text(_detail?['category'] ?? '', style: GoogleFonts.inter(fontSize: 12, color: Colors.blueGrey)),
              ]),
              const SizedBox(height: 12),
              Text(_detail?['displayName'] ?? '', style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              _section('Impact', _detail?['impact'] ?? '—', Icons.warning_amber_outlined, Colors.amber),
              _section('Description', _detail?['fullDescription'] ?? _detail?['shortDescription'] ?? '', Icons.info_outline, Colors.blueAccent),
              _section('Java Version', _detail?['javaVersionMin'] ?? 'Java 8+', Icons.coffee, Colors.orange),
              const SizedBox(height: 12),
              Text('Tags', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: ((_detail?['tags'] as List?)?.cast<String>() ?? []).map((t) =>
                Chip(label: Text(t, style: GoogleFonts.inter(fontSize: 11)), backgroundColor: color.withOpacity(0.1), side: BorderSide(color: color.withOpacity(0.3)))
              ).toList()),
              if (_detail?['bugBlock'] != null) ...[
                const SizedBox(height: 16),
                Text('Code Preview', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0xFF0F1117), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.blueGrey.withOpacity(0.2))),
                  child: SelectableText(_detail!['bugBlock'] as String, style: GoogleFonts.jetBrainsMono(fontSize: 12, color: const Color(0xFF00E5A0))),
                ),
              ],
            ]),
    );
  }

  Widget _section(String title, String content, IconData icon, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icon, size: 15, color: color), const SizedBox(width: 6), Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13, color: color))]),
      const SizedBox(height: 6),
      Text(content, style: GoogleFonts.inter(fontSize: 12, color: Colors.blueGrey[300], height: 1.6)),
    ]),
  );
}

Color _hexColor(String hex) {
  final h = hex.replaceAll('#', '');
  if (h.length == 6) {
    return Color(int.parse('FF$h', radix: 16));
  }
  return Colors.blueGrey;
}
