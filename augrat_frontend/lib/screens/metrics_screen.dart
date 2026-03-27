import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class MetricsScreen extends StatefulWidget {
  const MetricsScreen({super.key});
  @override
  State<MetricsScreen> createState() => _MetricsScreenState();
}

class _MetricsScreenState extends State<MetricsScreen> {
  final _api = ApiService();
  Timer? _refreshTimer;

  Map<String, dynamic>? _summary;
  List<Map<String, dynamic>> _timeline = [];
  List<Map<String, dynamic>> _topBugs = [];
  List<Map<String, dynamic>> _recent = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        _api.getMetricsSummary(),
        _api.getMetricsTimeline(),
        _api.getTopBugs(),
        _api.getRecentJobs(),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as Map<String, dynamic>;
        _timeline = (results[1] as List).cast<Map<String, dynamic>>();
        _topBugs  = (results[2] as List).cast<Map<String, dynamic>>();
        _recent   = (results[3] as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14171F),
        title: Text('📊 Metrics Dashboard', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 18)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: Text('Auto ↻ 15s', style: GoogleFonts.inter(fontSize: 11, color: Colors.blueGrey))),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E5A0)))
          : _error != null
              ? _buildError()
              : _buildDashboard(),
    );
  }

  Widget _buildError() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.cloud_off, size: 64, color: Colors.redAccent),
      const SizedBox(height: 16),
      Text('Backend not reachable', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Text(_error!, style: GoogleFonts.inter(fontSize: 12, color: Colors.blueGrey), textAlign: TextAlign.center),
      const SizedBox(height: 20),
      FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Retry')),
    ]),
  );

  Widget _buildDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _buildSummaryCards(),
        const SizedBox(height: 20),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 2, child: _buildTimelineChart()),
          const SizedBox(width: 16),
          Expanded(flex: 1, child: _buildTopBugsCard()),
        ]),
        const SizedBox(height: 20),
        _buildRecentJobsTable(),
      ]),
    );
  }

  Widget _buildSummaryCards() {
    final s = _summary!;
    final total = s['totalJobs'] ?? 0;
    final completed = s['completedJobs'] ?? 0;
    final failed = s['failedJobs'] ?? 0;
    final rate = s['successRatePercent'] ?? 0.0;
    final avgMs = s['avgCompletionMs'] ?? 0;

    final cards = [
      _StatCardData('Total Jobs', '$total', Icons.work_outline, const Color(0xFF00E5A0)),
      _StatCardData('Completed', '$completed', Icons.check_circle_outline, Colors.greenAccent),
      _StatCardData('Failed', '$failed', Icons.error_outline, Colors.redAccent),
      _StatCardData('Success Rate', '$rate%', Icons.trending_up, const Color(0xFF7C83FD)),
      _StatCardData('Avg Duration', '${avgMs}ms', Icons.timer_outlined, Colors.amber),
    ];

    return Row(
      children: cards.map((c) => Expanded(
        child: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: _buildStatCard(c),
        ),
      )).toList(),
    );
  }

  Widget _buildStatCard(_StatCardData d) {
    return Card(
      color: const Color(0xFF1A1D27),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(d.icon, color: d.color, size: 20),
            const Spacer(),
            Container(width: 8, height: 8, decoration: BoxDecoration(color: d.color, shape: BoxShape.circle)),
          ]),
          const SizedBox(height: 12),
          Text(d.value, style: GoogleFonts.inter(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Text(d.label, style: GoogleFonts.inter(fontSize: 12, color: Colors.blueGrey)),
        ]),
      ),
    );
  }

  Widget _buildTimelineChart() {
    final max = _timeline.fold<int>(0, (m, e) => (e['total'] as int? ?? 0) > m ? (e['total'] as int) : m);
    return Card(
      color: const Color(0xFF1A1D27),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Jobs / Hour  (Last 24h)', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.blueGrey[300])),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: _timeline.isEmpty
                ? Center(child: Text('No data', style: GoogleFonts.inter(color: Colors.blueGrey)))
                : CustomPaint(
                    painter: _BarChartPainter(_timeline, max),
                    child: Container(),
                  ),
          ),
          const SizedBox(height: 8),
          Row(children: [
            _legendDot(const Color(0xFF00E5A0), 'Completed'),
            const SizedBox(width: 12),
            _legendDot(Colors.redAccent, 'Failed'),
          ]),
        ]),
      ),
    );
  }

  Widget _legendDot(Color c, String label) => Row(children: [
    Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
    const SizedBox(width: 4),
    Text(label, style: GoogleFonts.inter(fontSize: 11, color: Colors.blueGrey)),
  ]);

  Widget _buildTopBugsCard() {
    return Card(
      color: const Color(0xFF1A1D27),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Top Bug Types', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.blueGrey[300])),
          const SizedBox(height: 12),
          if (_topBugs.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Center(child: Text('Generate some jobs first!', style: GoogleFonts.inter(color: Colors.blueGrey, fontSize: 12))),
            )
          else
            ..._topBugs.take(6).map((b) {
              final rank = b['rank'] as int? ?? 0;
              final name = (b['bugName'] as String? ?? '').split(',').first.trim();
              final count = b['usageCount'] ?? 0;
              final colors = [Colors.amber, Colors.blueGrey, Colors.orange, Colors.teal, Colors.purple, Colors.pink];
              final color = colors[(rank - 1).clamp(0, colors.length - 1)];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  Container(
                    width: 24, height: 24,
                    decoration: BoxDecoration(color: color.withOpacity(0.2), shape: BoxShape.circle),
                    child: Center(child: Text('$rank', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: color))),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(name, style: GoogleFonts.inter(fontSize: 11), overflow: TextOverflow.ellipsis)),
                  Text('×$count', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
                ]),
              );
            }),
        ]),
      ),
    );
  }

  Widget _buildRecentJobsTable() {
    return Card(
      color: const Color(0xFF1A1D27),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Recent Jobs', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.blueGrey[300])),
          const SizedBox(height: 12),
          if (_recent.isEmpty)
            Center(child: Padding(padding: const EdgeInsets.all(20),
              child: Text('No jobs yet.', style: GoogleFonts.inter(color: Colors.blueGrey))))
          else
            Table(
              columnWidths: const {0: FlexColumnWidth(1.2), 1: FlexColumnWidth(1), 2: FlexColumnWidth(2), 3: FlexColumnWidth(0.8), 4: FlexColumnWidth(0.8)},
              children: [
                TableRow(
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.blueGrey.withOpacity(0.2)))),
                  children: ['Job ID', 'Status', 'Bug Names', 'Package', 'Duration']
                    .map((h) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(h, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                    )).toList(),
                ),
                ..._recent.take(10).map((j) {
                  final status = j['status'] as String? ?? '';
                  final color = status == 'COMPLETED' ? const Color(0xFF00E5A0) : status == 'FAILED' ? Colors.redAccent : Colors.amber;
                  return TableRow(children: [
                    _tableCell((j['jobId'] as String? ?? '').take(8).join() + '…'),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(4)),
                        child: Text(status, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.bold, color: color)),
                      ),
                    ),
                    _tableCell(j['bugNames'] ?? '—', maxWidth: true),
                    _tableCell(j['packageName'] ?? '—', maxWidth: true),
                    _tableCell(j['durationMs'] != null ? '${j['durationMs']}ms' : '—'),
                  ]);
                }),
              ],
            ),
        ]),
      ),
    );
  }

  Widget _tableCell(String text, {bool maxWidth = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Text(text,
      style: GoogleFonts.inter(fontSize: 11),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    ),
  );
}

class _StatCardData {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatCardData(this.label, this.value, this.icon, this.color);
}

// Custom bar chart painter
class _BarChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> data;
  final int maxVal;
  const _BarChartPainter(this.data, this.maxVal);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty || maxVal == 0) return;
    final barW = (size.width / data.length) * 0.6;
    final gap = (size.width / data.length) * 0.4;
    final paintC = Paint()..color = const Color(0xFF00E5A0).withOpacity(0.7);
    final paintF = Paint()..color = Colors.redAccent.withOpacity(0.7);

    for (int i = 0; i < data.length; i++) {
      final x = i * (barW + gap) + gap / 2;
      final total = (data[i]['total'] as int? ?? 0).toDouble();
      final failed = (data[i]['failed'] as int? ?? 0).toDouble();
      final completed = total - failed;
      final scale = size.height / maxVal;

      // completed bar
      final ch = (completed * scale).clamp(0.0, size.height);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, size.height - ch, barW, ch), const Radius.circular(3)),
        paintC,
      );
      // failed overlay
      if (failed > 0) {
        final fh = (failed * scale).clamp(0.0, size.height);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, size.height - fh, barW, fh), const Radius.circular(3)),
          paintF,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BarChartPainter old) => old.data != data;
}

extension on String {
  Iterable<String> take(int n) => split('').take(n);
}
