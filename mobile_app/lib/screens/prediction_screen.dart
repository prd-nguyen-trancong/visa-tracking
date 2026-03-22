import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../models/visa_bulletin.dart';
import '../services/api_service.dart';
import '../widgets/glass_card.dart';

class PredictionScreen extends StatefulWidget {
  const PredictionScreen({super.key});

  @override
  State<PredictionScreen> createState() => _PredictionScreenState();
}

class _PredictionScreenState extends State<PredictionScreen> {
  final _api = ApiService();
  DateTime _selectedDate = DateTime(2022, 6, 15);
  String _selectedCountry = 'VIETNAM';
  PredictionResponse? _prediction;
  bool _loading = false;
  bool _hasResult = false;

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  Future<void> _predict() async {
    setState(() {
      _loading = true;
      _hasResult = false;
    });
    try {
      final result = await _api.getPrediction(
        priorityDate: DateFormat('yyyy-MM-dd').format(_selectedDate),
        country: _selectedCountry,
      );
      setState(() {
        _prediction = result;
        _loading = false;
        _hasResult = true;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.accentRed),
        );
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              surface: AppColors.surface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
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
        title: const Text('Predict Wait Time'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildInputCard(),
            const SizedBox(height: 16),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _loading ? null : _predict,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: _loading
                    ? const SizedBox(
                        height: 22, width: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Calculate Estimate',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
            if (_hasResult && _prediction != null) ...[
              const SizedBox(height: 24),
              _buildResultCard(),
              const SizedBox(height: 16),
              _buildDetailsCard(),
              const SizedBox(height: 16),
              _buildDisclaimerCard(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInputCard() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your Priority Date', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('Select your EB-3 priority date from your I-140 approval.',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_rounded, color: AppColors.accent, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    DateFormat('MMMM d, yyyy').format(_selectedDate),
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  const Icon(Icons.edit, color: AppColors.textMuted, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Country', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              _countryChip('VIETNAM', '🇻🇳'),
              const SizedBox(width: 8),
              _countryChip('WORLDWIDE', '🌍'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _countryChip(String country, String flag) {
    final active = _selectedCountry == country;
    return GestureDetector(
      onTap: () => setState(() => _selectedCountry = country),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.primary.withValues(alpha: 0.2) : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? AppColors.primary : AppColors.divider),
        ),
        child: Row(
          children: [
            Text(flag, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Text(country,
                style: TextStyle(
                  color: active ? AppColors.primary : AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    final p = _prediction!;
    final isCurrent = p.isCurrent;

    return GlassCard(
      borderColor: isCurrent
          ? AppColors.accentGreen.withValues(alpha: 0.4)
          : AppColors.accent.withValues(alpha: 0.3),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(
            isCurrent ? Icons.celebration_rounded : Icons.hourglass_bottom_rounded,
            color: isCurrent ? AppColors.accentGreen : AppColors.accent,
            size: 48,
          ),
          const SizedBox(height: 16),
          Text(
            isCurrent ? 'Your PD is CURRENT!' : 'Estimated Wait',
            style: TextStyle(
              color: isCurrent ? AppColors.accentGreen : AppColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isCurrent
                ? 'You may be eligible to file!'
                : '~${p.estimatedMonths?.toStringAsFixed(1) ?? "?"} months',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: isCurrent ? 20 : 36,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (!isCurrent && p.estimatedCurrentDate != null) ...[
            const SizedBox(height: 8),
            Text(
              'Estimated current by ${p.estimatedCurrentDate}',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailsCard() {
    final p = _prediction!;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Calculation Details', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          _detailRow('Your Priority Date', p.priorityDate),
          _detailRow('Current Table A', p.currentTableADate ?? '—'),
          _detailRow('Backlog Distance',
              p.backlogDistanceDays != null ? '${p.backlogDistanceDays} days' : '—'),
          _detailRow('Avg Monthly Movement',
              p.avgMonthlyMovementDays != null ? '${p.avgMonthlyMovementDays} days/mo' : '—'),
          _detailRow('Methodology', p.methodology),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 13))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }

  Widget _buildDisclaimerCard() {
    return GlassCard(
      borderColor: AppColors.accentOrange.withValues(alpha: 0.3),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.accentOrange, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _prediction!.disclaimer,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
