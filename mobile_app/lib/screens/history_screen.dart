import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../models/visa_bulletin.dart';
import '../services/api_service.dart';
import '../widgets/glass_card.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _api = ApiService();
  HistoryResponse? _vietnam;
  HistoryResponse? _worldwide;
  bool _loading = true;
  String _viewMode = 'all'; // 'all' or 'yearly'
  int _selectedYear = DateTime.now().year;
  String _selectedCountry = 'VIETNAM';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _api.getHistory(country: 'VIETNAM'),
        _api.getHistory(country: 'WORLDWIDE'),
      ]);
      setState(() {
        _vietnam = results[0];
        _worldwide = results[1];
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  HistoryResponse? get _activeData =>
      _selectedCountry == 'VIETNAM' ? _vietnam : _worldwide;

  List<VisaBulletinEntry> get _filteredData {
    final data = _activeData?.data ?? [];
    if (_viewMode == 'yearly') {
      return data.where((e) => e.year == _selectedYear).toList();
    }
    return data;
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Historical Chart'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildControls(),
                  const SizedBox(height: 20),
                  _buildChart(),
                  const SizedBox(height: 20),
                  _buildSummary(),
                ],
              ),
            ),
    );
  }

  Widget _buildControls() {
    return Column(
      children: [
        Row(
          children: [
            _buildToggle('VIETNAM', _selectedCountry == 'VIETNAM', () {
              setState(() => _selectedCountry = 'VIETNAM');
            }),
            const SizedBox(width: 8),
            _buildToggle('WORLDWIDE', _selectedCountry == 'WORLDWIDE', () {
              setState(() => _selectedCountry = 'WORLDWIDE');
            }),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildToggle('All Time', _viewMode == 'all', () {
              setState(() => _viewMode = 'all');
            }),
            const SizedBox(width: 8),
            _buildToggle('Yearly', _viewMode == 'yearly', () {
              setState(() => _viewMode = 'yearly');
            }),
            if (_viewMode == 'yearly') ...[
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.chevron_left, color: AppColors.textSecondary),
                onPressed: () => setState(() => _selectedYear--),
              ),
              Text('$_selectedYear',
                  style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
              IconButton(
                icon: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                onPressed: _selectedYear < DateTime.now().year
                    ? () => setState(() => _selectedYear++)
                    : null,
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildToggle(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.divider,
          ),
        ),
        child: Text(label,
            style: TextStyle(
              color: active ? Colors.white : AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            )),
      ),
    );
  }

  Widget _buildChart() {
    final data = _filteredData;
    if (data.isEmpty) {
      return const GlassCard(
        height: 300,
        child: Center(child: Text('No data available', style: TextStyle(color: AppColors.textMuted))),
      );
    }

    final spots = <FlSpot>[];
    for (var i = 0; i < data.length; i++) {
      final d = data[i].tableADateTime;
      if (d != null) {
        spots.add(FlSpot(i.toDouble(), d.millisecondsSinceEpoch.toDouble()));
      }
    }

    if (spots.isEmpty) {
      return const GlassCard(
        height: 300,
        child: Center(child: Text('No chart data', style: TextStyle(color: AppColors.textMuted))),
      );
    }

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
      child: SizedBox(
        height: 300,
        child: LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: _calcYInterval(spots),
              getDrawingHorizontalLine: (value) => FlLine(
                color: AppColors.divider.withValues(alpha: 0.5),
                strokeWidth: 0.5,
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  interval: _calcXInterval(data.length),
                  getTitlesWidget: (value, meta) {
                    final idx = value.toInt();
                    if (idx < 0 || idx >= data.length) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _viewMode == 'yearly'
                            ? '${data[idx].month}'
                            : '${data[idx].year}',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
                      ),
                    );
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 50,
                  interval: _calcYInterval(spots),
                  getTitlesWidget: (value, meta) {
                    final date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
                    return Text(
                      DateFormat('yyyy').format(date),
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
                    );
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                curveSmoothness: 0.2,
                color: _selectedCountry == 'VIETNAM' ? AppColors.accent : AppColors.primaryLight,
                barWidth: 2.5,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      (_selectedCountry == 'VIETNAM' ? AppColors.accent : AppColors.primaryLight)
                          .withValues(alpha: 0.2),
                      (_selectedCountry == 'VIETNAM' ? AppColors.accent : AppColors.primaryLight)
                          .withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ],
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => AppColors.surfaceLight,
                tooltipBorderRadius: BorderRadius.circular(12),
                getTooltipItems: (spots) {
                  return spots.map((spot) {
                    final idx = spot.x.toInt();
                    final entry = idx < data.length ? data[idx] : null;
                    final date = DateTime.fromMillisecondsSinceEpoch(spot.y.toInt());
                    return LineTooltipItem(
                      '${entry?.bulletinDateLabel ?? ""}\n${DateFormat('MMM d, yyyy').format(date)}',
                      const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
                    );
                  }).toList();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  double _calcXInterval(int count) {
    if (count <= 12) return 1;
    if (count <= 36) return 3;
    if (count <= 60) return 6;
    return (count / 10).ceilToDouble();
  }

  double _calcYInterval(List<FlSpot> spots) {
    if (spots.isEmpty) return 1;
    final range = spots.last.y - spots.first.y;
    return range / 5;
  }

  Widget _buildSummary() {
    final data = _filteredData;
    if (data.isEmpty) return const SizedBox.shrink();

    final first = data.first;
    final last = data.last;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Summary', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          _summaryRow('Records', '${data.length}'),
          _summaryRow('Period', '${first.bulletinDateLabel} → ${last.bulletinDateLabel}'),
          _summaryRow('Earliest PD',
              first.tableADateTime != null ? DateFormat('MMM d, yyyy').format(first.tableADateTime!) : '—'),
          _summaryRow('Latest PD',
              last.tableADateTime != null ? DateFormat('MMM d, yyyy').format(last.tableADateTime!) : '—'),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
          Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
