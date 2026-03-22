import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../models/visa_bulletin.dart';
import '../services/api_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/status_chip.dart';
import 'history_screen.dart';
import 'prediction_screen.dart';
import 'news_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _api = ApiService();
  LatestBulletinResponse? _latest;
  HistoryResponse? _history;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _api.getLatest(),
        _api.getHistory(country: 'VIETNAM'),
      ]);
      setState(() {
        _latest = results[0] as LatestBulletinResponse;
        _history = results[1] as HistoryResponse;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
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
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary))
            : _error != null
                ? _buildError()
                : RefreshIndicator(
                    onRefresh: _loadData,
                    color: AppColors.primary,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        _buildHeader(),
                        SliverPadding(
                          padding: const EdgeInsets.all(16),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              _buildMainCard(),
                              const SizedBox(height: 16),
                              _buildBentoRow(),
                              const SizedBox(height: 16),
                              _buildQuickActions(),
                              const SizedBox(height: 24),
                            ]),
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 64, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text('Connection Error',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(_error!, style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  SliverAppBar _buildHeader() {
    return SliverAppBar(
      floating: true,
      backgroundColor: AppColors.background,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.accent],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.flight_takeoff, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          const Text('EB-3 Tracker'),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.mail_outline_rounded, color: AppColors.textSecondary),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const NewsScreen())),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildMainCard() {
    final vietnam = _latest?.data.where((e) => e.country == 'VIETNAM').firstOrNull;
    if (vietnam == null) return const SizedBox.shrink();

    final tableA = vietnam.tableADateTime;
    final tableB = vietnam.tableBDateTime;

    return GlassCard(
      borderColor: AppColors.primary.withValues(alpha: 0.3),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('EB-3 VIETNAM',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.primary, letterSpacing: 1.5)),
                  const SizedBox(height: 4),
                  Text('Visa Bulletin ${_latest?.bulletinDate ?? ""}',
                      style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
              StatusChip(
                label: 'ACTIVE',
                color: AppColors.accentGreen,
                icon: Icons.circle,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _buildDateBlock(
                  'Final Action Date',
                  tableA != null ? DateFormat('MMM d, yyyy').format(tableA) : '—',
                  AppColors.accent,
                  Icons.gavel_rounded,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildDateBlock(
                  'Dates for Filing',
                  tableB != null ? DateFormat('MMM d, yyyy').format(tableB) : '—',
                  AppColors.primaryLight,
                  Icons.edit_calendar_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateBlock(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label,
                    style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildBentoRow() {
    final vietnam = _latest?.data.where((e) => e.country == 'VIETNAM').firstOrNull;
    final worldwide = _latest?.data.where((e) => e.country == 'WORLDWIDE').firstOrNull;

    int? daysMovedVN;
    if (_history != null && _history!.data.length >= 2) {
      final latest = _history!.data.last;
      final prev = _history!.data[_history!.data.length - 2];
      final latestDate = latest.tableADateTime;
      final prevDate = prev.tableADateTime;
      if (latestDate != null && prevDate != null) {
        daysMovedVN = latestDate.difference(prevDate).inDays;
      }
    }

    return Row(
      children: [
        Expanded(
          child: GlassCard(
            height: 130,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('DAYS MOVED',
                    style: Theme.of(context).textTheme.labelSmall),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      daysMovedVN != null ? '+$daysMovedVN' : '—',
                      style: TextStyle(
                        color: (daysMovedVN ?? 0) > 0
                            ? AppColors.accentGreen
                            : AppColors.accentRed,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (daysMovedVN != null)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 4, left: 4),
                        child: Text('days', style: TextStyle(
                            color: AppColors.textMuted, fontSize: 13)),
                      ),
                  ],
                ),
                Text('Vietnam (last month)',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GlassCard(
            height: 130,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('WORLDWIDE',
                    style: Theme.of(context).textTheme.labelSmall),
                Text(
                  worldwide?.tableADateTime != null
                      ? DateFormat('MMM yyyy').format(worldwide!.tableADateTime!)
                      : '—',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text('Table A (Final Action)',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text('Quick Actions',
              style: Theme.of(context).textTheme.titleLarge),
        ),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                'History\nChart',
                Icons.show_chart_rounded,
                AppColors.accent,
                () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const HistoryScreen())),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                'Predict\nWait Time',
                Icons.auto_graph_rounded,
                AppColors.primary,
                () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const PredictionScreen())),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                'News\nFeed',
                Icons.newspaper_rounded,
                AppColors.accentOrange,
                () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const NewsScreen())),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        height: 110,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            Text(label,
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.3)),
          ],
        ),
      ),
    );
  }
}
