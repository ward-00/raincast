import 'dart:math' as math;
import 'dart:ui';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/weather_day.dart';
import '../providers/forecast_provider.dart';
import '../services/dataset_catalog.dart';
import '../services/forecaster.dart';
import '../services/outlook.dart';
import '../theme/app_theme.dart';

// ─── Weekly outlook styling ───────────────────────────────────────────────────
extension WeekOutlookX on WeekOutlook {
  String get label {
    switch (this) {
      case WeekOutlook.mostlyDry:
        return 'Mostly dry';
      case WeekOutlook.someShowers:
        return 'Occasional rain';
      case WeekOutlook.rainy:
        return 'Frequent rain';
      case WeekOutlook.wetMostDays:
        return 'Persistent rain';
    }
  }

  Color get color {
    switch (this) {
      case WeekOutlook.mostlyDry:
        return const Color(0xFFB9BDA8);
      case WeekOutlook.someShowers:
        return const Color(0xFFE1FA54);
      case WeekOutlook.rainy:
        return const Color(0xFF4DCFB4);
      case WeekOutlook.wetMostDays:
        return const Color(0xFF6FA8FF);
    }
  }

  IconData get icon {
    switch (this) {
      case WeekOutlook.mostlyDry:
        return Icons.wb_sunny_rounded;
      case WeekOutlook.someShowers:
        return Icons.grain_rounded;
      case WeekOutlook.rainy:
        return Icons.water_drop_rounded;
      case WeekOutlook.wetMostDays:
        return Icons.thunderstorm_rounded;
    }
  }
}

// ─── Date helpers ─────────────────────────────────────────────────────────────
const List<String> _kMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// e.g. 2026/04/06
String _fmtDate(DateTime d) =>
    '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';

/// e.g. 6 Apr
String _fmtShort(DateTime d) => '${d.day} ${_kMonths[d.month - 1]}';

/// e.g. 6 Apr 2026
String _fmtLong(DateTime d) => '${_fmtShort(d)} ${d.year}';

/// Scrolled into view once a forecast finishes.
final GlobalKey _outlookKey = GlobalKey();

// ─── Model subtitle descriptions ──────────────────────────────────────────────
const Map<ModelType, String> _modelSubtitles = {
  ModelType.lstm: 'Sequential',
  ModelType.biLstm: 'Bidirectional',
  ModelType.cnnBiLstm: 'Hybrid',
};

// ─── Home Screen ─────────────────────────────────────────────────────────────
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _AppBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DatasetPicker(),
                    const SizedBox(height: 12),
                    _ModelSelector(),
                    const SizedBox(height: 12),
                    _ErrorBanner(),
                    _OutlookSection(key: _outlookKey),
                    _ChartSection(),
                    _HistoricalSummarySection(),
                    _WhyCalmCard(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── App Bar ─────────────────────────────────────────────────────────────────
class _AppBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(
              bottom: BorderSide(color: AppColors.border, width: 1),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Image.asset(
                  'assets/design/logo_border.png',
                  height: 28,
                  width: 28,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        'rain',
                        style: GoogleFonts.inter(
                          color: AppColors.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 5,
                        ),
                      ),
                      Text(
                        'cast',
                        style: GoogleFonts.inter(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 5,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Rainfall Prediction System · UPH',
                    style: GoogleFonts.inter(
                      color: AppColors.textPrimary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              Spacer(),
              IconButton(
                icon: const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.textPrimary,
                  size: 20,
                ),
                onPressed: () => _showAboutDialog(context),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text(
          'About Raincast',
          style: GoogleFonts.inter(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        content: RichText(
          textAlign: TextAlign.justify,
          text: TextSpan(
            style: GoogleFonts.inter(
              color: AppColors.textPrimary,
              fontSize: 13,
              height: 1.6,
            ),
            children: [
              const TextSpan(
                text:
                    'This application was developed to present the research conducted by Edward Alexandra, Manson Lie, and Randy Liminson under the supervision of Frans Mikael Sinaga.\n\nThe work was carried out as part of an internal research initiative at Universitas Pelita Harapan (UPH). \n\nThe full research can be accessed at:\n',
              ),
              TextSpan(
                text: 'https://doi.org/10.33395/sinkron.v10i2.16003',
                style: GoogleFonts.inter(
                  color: AppColors.primary,
                  fontSize: 13,
                  height: 1.6,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.primary,
                ),
                recognizer: TapGestureRecognizer()
                  ..onTap = () async {
                    final uri = Uri.parse(
                      'https://doi.org/10.33395/sinkron.v10i2.16003',
                    );
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Close',
              style: GoogleFonts.inter(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Model Selector ───────────────────────────────────────────────────────────
class _ModelSelector extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ForecastProvider>();
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionLabel(label: 'Prediction Model'),
          const SizedBox(height: 10),
          Row(
            children: ModelType.values.map((m) {
              final isSelected = provider.selectedModel == m;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: m != ModelType.values.last ? 8 : 0,
                  ),
                  child: _ModelButton(
                    model: m,
                    isSelected: isSelected,
                    onTap: provider.isLoading
                        ? null
                        : () => provider.selectModel(m),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: provider.hasData && !provider.isLoading
                  ? () => _run(provider)
                  : null,
              icon: provider.isLoading && provider.hasData
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.onPrimary,
                      ),
                    )
                  : const Icon(Icons.auto_graph_rounded, size: 18),
              label: Text(
                provider.isLoading && provider.hasData
                    ? 'Running…'
                    : provider.hasData
                    ? 'Run Forecast'
                    : 'Select a dataset',
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Runs the forecast, then brings the outlook into view on small screens.
  Future<void> _run(ForecastProvider provider) async {
    await provider.runForecastAction();
    await WidgetsBinding.instance.endOfFrame;
    final target = _outlookKey.currentContext;
    if (target == null || !target.mounted) return;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }
}

class _ModelButton extends StatelessWidget {
  final ModelType model;
  final bool isSelected;
  final VoidCallback? onTap;

  const _ModelButton({
    required this.model,
    required this.isSelected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primaryDim : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isSelected ? AppColors.primary : AppColors.border,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          splashColor: AppColors.primary.withAlpha(30),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  model.label,
                  style: GoogleFonts.inter(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _modelSubtitles[model] ?? '',
                  style: GoogleFonts.inter(
                    color: isSelected
                        ? AppColors.primary.withAlpha(160)
                        : AppColors.textDisabled,
                    fontSize: 9,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Dataset Picker ───────────────────────────────────────────────────────────
class _DatasetPicker extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ForecastProvider>();

    Widget body;
    if (provider.catalogLoading) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
        ),
      );
    } else if (provider.catalogError != null || provider.datasets.isEmpty) {
      body = Text(
        provider.catalogError ??
            'No datasets yet. Add BMKG files to $kDatasetDir and list them '
                'in $kDatasetManifest.',
        style: GoogleFonts.inter(color: AppColors.error, fontSize: 12),
      );
    } else {
      body = LayoutBuilder(
        builder: (context, constraints) {
          const gap = 8.0;
          final columns = constraints.maxWidth >= 900
              ? 4
              : constraints.maxWidth >= 560
              ? 3
              : 2;
          final tileWidth =
              ((constraints.maxWidth - gap * (columns - 1)) / columns)
                  .floorToDouble();
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final ds in provider.datasets)
                SizedBox(
                  width: tileWidth,
                  child: _DatasetTile(dataset: ds),
                ),
            ],
          );
        },
      );
    }

    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionLabel(label: 'Dataset'),
          const SizedBox(height: 10),
          body,
        ],
      ),
    );
  }
}

class _DatasetTile extends StatelessWidget {
  final DemoDataset dataset;
  const _DatasetTile({required this.dataset});

  IconData get _seasonIcon {
    switch (dataset.season) {
      case DatasetSeason.rainy:
        return Icons.water_drop_rounded;
      case DatasetSeason.dry:
        return Icons.wb_sunny_rounded;
      case DatasetSeason.transition:
        return Icons.filter_drama_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ForecastProvider>();
    final isSelected = provider.selectedDataset?.id == dataset.id;
    final error = provider.datasetError(dataset);
    final isBusy = isSelected && provider.isLoading && !provider.hasData;
    final enabled = error == null && !provider.isLoading;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 104,
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primaryDim : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? AppColors.primary : AppColors.border,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? () => provider.selectDataset(dataset) : null,
          borderRadius: BorderRadius.circular(12),
          splashColor: AppColors.primary.withAlpha(30),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      error != null ? Icons.error_outline_rounded : _seasonIcon,
                      size: 18,
                      color: error != null
                          ? AppColors.error
                          : isSelected
                          ? AppColors.primary
                          : AppColors.textPrimary.withAlpha(200),
                    ),
                    const Spacer(),
                    if (isBusy)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  dataset.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  error ?? dataset.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: error != null
                        ? AppColors.error
                        : AppColors.textPrimary.withAlpha(170),
                    fontSize: error != null ? 10 : 11,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Historical Summary ───────────────────────────────────────────────────────
class _HistoricalSummarySection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ForecastProvider>();
    final history = provider.history;
    if (history == null || history.isEmpty) return const SizedBox.shrink();

    final rrs = history.map((d) => d.rr).toList();
    final last30 = rrs.length >= 30 ? rrs.sublist(rrs.length - 30) : rrs;
    final total = last30.fold(0.0, (a, b) => a + b);
    final rainyDays = last30.where(isRainyDay).length;
    final peak = last30.reduce((a, b) => a > b ? a : b);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _SectionLabel(label: 'Historical Data (Last 30 Days)'),
                const Spacer(),
                _Badge(label: 'INPUT', color: AppColors.textPrimary),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _StatChip(
                  icon: Icons.water_drop_outlined,
                  label: 'Total',
                  value: '${total.toStringAsFixed(1)} mm',
                  accent: AppColors.primary,
                ),
                const SizedBox(width: 8),
                _StatChip(
                  icon: Icons.cloud_outlined,
                  label: 'Rainy Days',
                  value: '$rainyDays / ${last30.length}',
                  accent: AppColors.primary,
                ),
                const SizedBox(width: 8),
                _StatChip(
                  icon: Icons.arrow_upward_rounded,
                  label: 'Peak',
                  value: '${peak.toStringAsFixed(1)} mm',
                  accent: AppColors.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Outlook ──────────────────────────────────────────────────────────────────
/// The headline result: rough chance of rain per week instead of daily mm,
/// with an optional reveal of what really happened.
class _OutlookSection extends StatelessWidget {
  const _OutlookSection({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ForecastProvider>();
    final dataset = provider.selectedDataset;
    final weeks = provider.weeks;
    final dates = provider.historicalDates;
    if (dataset == null || weeks.isEmpty || dates.isEmpty) {
      return const SizedBox.shrink();
    }

    final firstDay = dates.last.add(const Duration(days: 1));
    final expected = weeks.fold(0.0, (a, w) => a + w.expectedRainyDays);
    final forecastDays = weeks.fold(0, (a, w) => a + w.length);
    final lastDay = firstDay.add(Duration(days: forecastDays - 1));
    final rr = provider.historicalRr;
    final past = rr.length >= 30 ? rr.sublist(rr.length - 30) : rr;
    final pastRainy = past.where(isRainyDay).length;

    final revealed = provider.revealActual;
    final actual = provider.actualRr;
    final scored = weeks.where((w) => w.categoryDistance != null).toList();
    final hits = scored.where((w) => w.categoryDistance == 0).length;
    final near = scored.where((w) => w.categoryDistance == 1).length;
    final misses = scored.length - hits - near;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _SectionLabel(
                    label: '30-Day Outlook · ${dataset.title}',
                  ),
                ),
                const SizedBox(width: 8),
                _Badge(
                  label: provider.selectedModel.label.toUpperCase(),
                  color: AppColors.forecast,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '≈ ${expected.round()}',
                    style: GoogleFonts.inter(
                      color: AppColors.forecast,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  TextSpan(
                    text: '  expected rainy days',
                    style: GoogleFonts.inter(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${_fmtShort(firstDay)} – ${_fmtLong(lastDay)} · '
              'Previous 30 days: $pastRainy',
              style: GoogleFonts.inter(
                color: AppColors.textPrimary.withAlpha(180),
                fontSize: 12,
                height: 1.5,
              ),
            ),
            if (revealed) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryDim,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.primary.withAlpha(90)),
                ),
                child: Text(
                  'Observed: ${actual.where(isRainyDay).length} rainy days · '
                  '$hits hit, $near near, $misses miss',
                  style: GoogleFonts.inter(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            _WeekGrid(weeks: weeks, firstDay: firstDay, revealed: revealed),
            if (provider.hasActual) ...[
              const SizedBox(height: 14),
              revealed
                  ? OutlinedButton.icon(
                      onPressed: provider.toggleRevealActual,
                      icon: const Icon(Icons.visibility_off_rounded, size: 18),
                      label: const Text('Hide Observed Rainfall'),
                    )
                  : ElevatedButton.icon(
                      onPressed: provider.toggleRevealActual,
                      icon: const Icon(Icons.visibility_rounded, size: 18),
                      label: const Text('Show Observed Rainfall'),
                    ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WeekGrid extends StatelessWidget {
  final List<ForecastWeek> weeks;
  final DateTime firstDay;
  final bool revealed;

  const _WeekGrid({
    required this.weeks,
    required this.firstDay,
    required this.revealed,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final perRow = constraints.maxWidth >= 720 ? 4 : 2;
        final rows = <Widget>[];
        for (int i = 0; i < weeks.length; i += perRow) {
          if (rows.isNotEmpty) rows.add(const SizedBox(height: 8));
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int j = 0; j < perRow; j++) ...[
                    if (j > 0) const SizedBox(width: 8),
                    Expanded(
                      child: i + j < weeks.length
                          ? _WeekTile(
                              week: weeks[i + j],
                              firstDay: firstDay,
                              revealed: revealed,
                            )
                          : const SizedBox(),
                    ),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(children: rows);
      },
    );
  }
}

class _WeekTile extends StatelessWidget {
  final ForecastWeek week;
  final DateTime firstDay;
  final bool revealed;

  const _WeekTile({
    required this.week,
    required this.firstDay,
    required this.revealed,
  });

  @override
  Widget build(BuildContext context) {
    final outlook = week.outlook;
    final start = firstDay.add(Duration(days: week.startDay));
    final end = start.add(Duration(days: week.length - 1));
    final actualMm = week.actualMm;
    final actualOutlook = week.actualOutlook;
    final distance = week.categoryDistance;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: outlook.color.withAlpha(70)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'WEEK ${week.number}',
                style: GoogleFonts.inter(
                  color: AppColors.textPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              if (revealed && distance != null) _MatchBadge(distance: distance),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${_fmtShort(start)} – ${_fmtShort(end)}',
            style: GoogleFonts.inter(
              color: AppColors.textPrimary.withAlpha(170),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(outlook.icon, size: 18, color: outlook.color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  outlook.label,
                  style: GoogleFonts.inter(
                    color: outlook.color,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '≈ ${week.expectedRainyDays.round()}/${week.length} rainy days',
            style: GoogleFonts.inter(
              color: AppColors.textPrimary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          _DayStrip(
            colors: [
              for (final p in week.chances)
                AppColors.forecast.withAlpha((25 + p * 200).round()),
            ],
          ),
          if (revealed) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            if (actualMm != null && actualOutlook != null) ...[
              Text(
                'OBSERVED',
                style: GoogleFonts.inter(
                  color: AppColors.primary,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${week.actualRainyDays}/${week.length} rainy days',
                style: GoogleFonts.inter(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${week.actualTotalMm!.toStringAsFixed(0)} mm · '
                '${actualOutlook.label}',
                style: GoogleFonts.inter(
                  color: AppColors.textPrimary.withAlpha(170),
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 8),
              _DayStrip(
                colors: [
                  for (final mm in actualMm)
                    isRainyDay(mm)
                        ? AppColors.primary
                        : AppColors.primary.withAlpha(30),
                ],
              ),
            ] else
              Text(
                'No observations',
                style: GoogleFonts.inter(
                  color: AppColors.textPrimary.withAlpha(140),
                  fontSize: 11,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// One small cell per day.
class _DayStrip extends StatelessWidget {
  final List<Color> colors;
  const _DayStrip({required this.colors});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 0; i < colors.length; i++)
          Expanded(
            child: Container(
              height: 10,
              margin: EdgeInsets.only(right: i < colors.length - 1 ? 3 : 0),
              decoration: BoxDecoration(
                color: colors[i],
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
      ],
    );
  }
}

class _MatchBadge extends StatelessWidget {
  /// Categories between predicted and actual outlook.
  final int distance;
  const _MatchBadge({required this.distance});

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (distance) {
      0 => ('Hit', AppColors.success, Icons.check_rounded),
      1 => ('Near', AppColors.warning, Icons.trending_flat_rounded),
      _ => ('Miss', AppColors.error, Icons.close_rounded),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withAlpha(90)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: GoogleFonts.inter(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Chart Section ────────────────────────────────────────────────────────────
enum _Series { history, chance, actual, raw }

class _ChartSection extends StatefulWidget {
  @override
  State<_ChartSection> createState() => _ChartSectionState();
}

class _ChartSectionState extends State<_ChartSection> {
  double _zoomLevel = 1.0;
  bool _showRaw = false;
  final ScrollController _scrollController = ScrollController();
  List<WeatherDay>? _lastHistory;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _zoomIn() =>
      setState(() => _zoomLevel = (_zoomLevel + 0.5).clamp(1.0, 10.0));
  void _zoomOut() =>
      setState(() => _zoomLevel = (_zoomLevel - 0.5).clamp(1.0, 10.0));

  /// Date for chart index [idx]; indices past the history are forecast days.
  static DateTime _dateAt(int idx, List<DateTime> dates) => idx < dates.length
      ? dates[idx]
      : dates.last.add(Duration(days: idx - dates.length + 1));

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ForecastProvider>();
    final historical = provider.historicalRr;
    final dates = provider.historicalDates;
    final forecast = provider.forecastData;
    final actual = provider.actualRr;
    final showActual = forecast != null && provider.revealActual;

    if (_lastHistory != provider.history) {
      _lastHistory = provider.history;
      _zoomLevel = 1.0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) _scrollController.jumpTo(0);
      });
    }

    if (historical.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _GlassCard(
          child: SizedBox(
            height: 260,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bar_chart_rounded,
                    size: 36,
                    color: AppColors.textDisabled,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Select a dataset to view rainfall data',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final splitX = (historical.length - 1).toDouble();
    // Chart x of forecast day i (0-based); the observed days share it.
    double dayX(int i) => (historical.length + i).toDouble();
    final chances = forecast?.map(chanceOfRain).toList();

    final bars = <(_Series, LineChartBarData)>[
      (
        _Series.history,
        LineChartBarData(
          spots: [
            for (int i = 0; i < historical.length; i++)
              FlSpot(i.toDouble(), historical[i]),
          ],
          isCurved: true,
          curveSmoothness: 0.35,
          color: AppColors.primary,
          barWidth: 2,
          dotData: FlDotData(
            show: true,
            checkToShowDot: (spot, _) => spot.x == splitX,
            getDotPainter: (spot, percent, barData, index) =>
                FlDotCirclePainter(
                  radius: 4,
                  color: AppColors.primary,
                  strokeWidth: 2,
                  strokeColor: AppColors.background,
                ),
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.primary.withAlpha(50),
                AppColors.primary.withAlpha(0),
              ],
            ),
          ),
        ),
      ),
      // Invisible line along the axis so forecast days get a tooltip.
      if (chances != null)
        (
          _Series.chance,
          LineChartBarData(
            spots: [
              for (int i = 0; i < chances.length; i++) FlSpot(dayX(i), 0),
            ],
            color: Colors.transparent,
            barWidth: 0,
            dotData: const FlDotData(show: false),
          ),
        ),
      if (showActual && actual.isNotEmpty)
        (
          _Series.actual,
          LineChartBarData(
            spots: [
              FlSpot(splitX, historical.last),
              for (int i = 0; i < actual.length; i++)
                FlSpot(dayX(i), actual[i]),
            ],
            isCurved: true,
            curveSmoothness: 0.35,
            color: AppColors.primary,
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.primary.withAlpha(50),
                  AppColors.primary.withAlpha(0),
                ],
              ),
            ),
          ),
        ),
      if (forecast != null && _showRaw)
        (
          _Series.raw,
          LineChartBarData(
            spots: [
              FlSpot(splitX, historical.last),
              for (int i = 0; i < forecast.length; i++)
                FlSpot(dayX(i), forecast[i]),
            ],
            isCurved: true,
            curveSmoothness: 0.35,
            color: AppColors.forecast,
            barWidth: 2,
            dashArray: [6, 4],
            dotData: const FlDotData(show: false),
          ),
        ),
    ];

    // Observed days count toward the scale even while hidden, so revealing
    // them doesn't rescale the chart.
    final allValues = [...historical, ...?forecast, ...actual];
    final maxY = (allValues.reduce((a, b) => a > b ? a : b) * 1.2).clamp(
      10.0,
      double.infinity,
    );
    final totalDays = forecast != null
        ? dayX(forecast.length - 1) + 0.5
        : splitX;

    final chanceColumns = <VerticalRangeAnnotation>[
      if (chances != null)
        for (int i = 0; i < chances.length; i++)
          VerticalRangeAnnotation(
            x1: dayX(i) - 0.46,
            x2: dayX(i) + 0.46,
            color: AppColors.forecast.withAlpha(
              (10 + chances[i] * 110).round(),
            ),
          ),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionLabel(label: 'Rainfall Chart'),
                    const SizedBox(height: 2),
                    Text(
                      'mm / day',
                      style: GoogleFonts.inter(
                        color: AppColors.textDisabled,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                _ZoomButton(
                  icon: Icons.remove,
                  onTap: _zoomLevel > 1.0 ? _zoomOut : null,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: SizedBox(
                    width: 30,
                    child: Text(
                      '${_zoomLevel.toStringAsFixed(1)}×',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        color: AppColors.textPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                _ZoomButton(
                  icon: Icons.add,
                  onTap: _zoomLevel < 10.0 ? _zoomIn : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _LegendDot(color: AppColors.primary, label: 'Observed'),
                if (forecast != null)
                  const _LegendSwatch(label: 'Rain probability'),
                if (forecast != null)
                  _ToggleChip(
                    label: 'Raw output (mm)',
                    selected: _showRaw,
                    onTap: () => setState(() => _showRaw = !_showRaw),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 320,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final chartWidth = constraints.maxWidth * _zoomLevel;
                  final widthPerDay =
                      chartWidth / (totalDays > 0 ? totalDays : 1);
                  double bottomInterval = (90.0 / widthPerDay)
                      .ceilToDouble()
                      .clamp(1.0, double.infinity);

                  final weekLines = <VerticalLine>[
                    if (forecast != null)
                      for (final start in kWeekStarts.skip(1))
                        VerticalLine(
                          x: dayX(start) - 0.5,
                          color: AppColors.border.withAlpha(80),
                          strokeWidth: 1,
                          dashArray: [4, 6],
                        ),
                  ];

                  return Scrollbar(
                    controller: _scrollController,
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      scrollDirection: Axis.horizontal,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: SizedBox(
                          width: chartWidth,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: LineChart(
                              LineChartData(
                                minX: 0,
                                maxX: totalDays,
                                minY: 0,
                                maxY: maxY,
                                clipData: const FlClipData.all(),
                                rangeAnnotations: RangeAnnotations(
                                  verticalRangeAnnotations: chanceColumns,
                                ),
                                lineTouchData: LineTouchData(
                                  touchTooltipData: LineTouchTooltipData(
                                    getTooltipColor: (_) =>
                                        const Color(0xFF1A221A),
                                    tooltipBorder: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                    tooltipRoundedRadius: 10,
                                    maxContentWidth: 170,
                                    fitInsideHorizontally: true,
                                    fitInsideVertically: true,
                                    getTooltipItems: (touchedSpots) {
                                      var needsDate = true;
                                      return touchedSpots.map((spot) {
                                        final series = bars[spot.barIndex].$1;
                                        // The actual and raw lines start at the
                                        // last measured day; don't repeat it.
                                        if ((series == _Series.actual ||
                                                series == _Series.raw) &&
                                            spot.x == splitX) {
                                          return null;
                                        }
                                        final idx = spot.x.round();
                                        final (text, color) = switch (series) {
                                          _Series.history => (
                                            '${spot.y.toStringAsFixed(1)} mm',
                                            AppColors.primary,
                                          ),
                                          _Series.chance => (
                                            'Rain probability ≈ ${(chances![idx - historical.length] * 10).round() * 10}%',
                                            AppColors.forecast,
                                          ),
                                          _Series.actual => (
                                            'Observed: ${spot.y.toStringAsFixed(1)} mm',
                                            AppColors.primary,
                                          ),
                                          _Series.raw => (
                                            'Model: ${spot.y.toStringAsFixed(2)} mm',
                                            AppColors.forecast.withAlpha(190),
                                          ),
                                        };
                                        final date = needsDate
                                            ? '${_fmtDate(_dateAt(idx, dates))}\n'
                                            : '';
                                        needsDate = false;
                                        return LineTooltipItem(
                                          '$date$text',
                                          GoogleFonts.inter(
                                            color: color,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            height: 1.5,
                                          ),
                                        );
                                      }).toList();
                                    },
                                  ),
                                ),
                                gridData: FlGridData(
                                  show: true,
                                  drawVerticalLine: false,
                                  horizontalInterval: _niceInterval(maxY),
                                  getDrawingHorizontalLine: (_) => const FlLine(
                                    color: AppColors.chartGrid,
                                    strokeWidth: 1,
                                  ),
                                ),
                                borderData: FlBorderData(
                                  show: true,
                                  border: const Border(
                                    left: BorderSide(
                                      color: AppColors.border,
                                      width: 1,
                                    ),
                                    bottom: BorderSide(
                                      color: AppColors.border,
                                      width: 1,
                                    ),
                                  ),
                                ),
                                titlesData: FlTitlesData(
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 50,
                                      interval: _niceInterval(maxY),
                                      getTitlesWidget: (value, meta) => Padding(
                                        padding: const EdgeInsets.only(
                                          right: 8,
                                        ),
                                        child: Text(
                                          value.toStringAsFixed(0),
                                          style: GoogleFonts.inter(
                                            color: AppColors.textPrimary,
                                            fontSize: 10,
                                          ),
                                          textAlign: TextAlign.right,
                                        ),
                                      ),
                                    ),
                                  ),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 32,
                                      interval: bottomInterval,
                                      getTitlesWidget: (value, meta) {
                                        final idx = value.toInt();
                                        if (idx < 0 || dates.isEmpty) {
                                          return const SizedBox();
                                        }
                                        if (value < meta.max &&
                                            (meta.max - value) <
                                                bottomInterval * 0.75) {
                                          return const SizedBox();
                                        }
                                        final date = _dateAt(idx, dates);
                                        final isInForecast =
                                            forecast != null &&
                                            idx > splitX.toInt();
                                        final dateStr =
                                            '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            top: 6,
                                          ),
                                          child: Text(
                                            dateStr,
                                            style: GoogleFonts.inter(
                                              color: isInForecast
                                                  ? AppColors.forecast
                                                        .withAlpha(200)
                                                  : AppColors.textPrimary,
                                              fontSize: 10,
                                              fontWeight: isInForecast
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  rightTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  topTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                ),
                                extraLinesData: ExtraLinesData(
                                  verticalLines: [
                                    VerticalLine(
                                      x: splitX,
                                      color: AppColors.forecast.withAlpha(120),
                                      strokeWidth: 1.5,
                                      dashArray: [6, 4],
                                      label: VerticalLineLabel(
                                        show: forecast != null,
                                        alignment: Alignment.topRight,
                                        padding: const EdgeInsets.only(
                                          left: 6,
                                          top: 4,
                                        ),
                                        style: GoogleFonts.inter(
                                          color: AppColors.forecast.withAlpha(
                                            180,
                                          ),
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        labelResolver: (_) => 'Forecast →',
                                      ),
                                    ),
                                    ...weekLines,
                                  ],
                                ),
                                lineBarsData: [for (final b in bars) b.$2],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _niceInterval(double maxY) {
    if (maxY <= 20) return 5;
    if (maxY <= 50) return 10;
    if (maxY <= 100) return 20;
    if (maxY <= 200) return 50;
    return 100;
  }
}

// ─── Why So Calm? ─────────────────────────────────────────────────────────────
const List<(IconData, String, String)> _kReasons = [
  (
    Icons.balance_rounded,
    'It plays it safe',
    'The model was trained to be as little wrong as possible on average. '
        'When it can\'t tell which day a storm will hit, its safest bet is a '
        'little rain every day, so one big downpour gets smeared into days of '
        'drizzle.',
  ),
  (
    Icons.bolt_rounded,
    'Storms form in hours',
    'Tropical downpours grow from clouds a few kilometres wide, often in a '
        'single afternoon. Weather is chaotic: tiny differences snowball, so '
        'beyond about two weeks nobody can say which day it will pour, not '
        'even supercomputers.',
  ),
  (
    Icons.sensors_rounded,
    'It sees one weather station',
    'It reads 30 days of temperature, humidity, sunshine, wind and rain from '
        'a single station. It can\'t see satellites, ocean temperatures, or '
        'big patterns such as El Niño and the Madden–Julian Oscillation that '
        'bring wet and dry spells.',
  ),
  (
    Icons.calendar_view_week_rounded,
    'So we ask a better question',
    'Not "how many mm on 14 April?" but "how likely is a rainy week?". '
        'Long-range outlooks from weather agencies, BMKG included, also use '
        'categories and chances rather than exact amounts.',
  ),
];

String get _technicalNote =>
    'The models predict log(rain + 1) for each of the next 30 days. A hedge '
    'across many possible futures, converted back to millimetres, lands far '
    'below the storm days, and even below the true average. That is the flat '
    'line you see with "Raw output (mm)".\n\n'
    'We read each value as a wetness score instead. Dividing it by the '
    'log-rain of a typical wet day (about '
    '${(math.exp(kWetDayLogRain) - 1).round()} mm) gives a rough chance of '
    'rain, and adding up the chances gives the expected number of rainy days. '
    'It is an estimate, not a calibrated probability. "Show Observed Rainfall" '
    'shows how well it holds up.';

class _WhyCalmCard extends StatefulWidget {
  @override
  State<_WhyCalmCard> createState() => _WhyCalmCardState();
}

class _WhyCalmCardState extends State<_WhyCalmCard> {
  bool _expanded = false;
  bool _showDetails = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ForecastProvider>();
    if (provider.forecastData == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: [
                  Expanded(
                    child: _SectionLabel(
                      label: 'Why doesn\'t it predict the big storms?',
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.expand_more_rounded,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: _buildReasons(),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReasons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (icon, title, body) in _kReasons)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.primaryDim,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        body,
                        style: GoogleFonts.inter(
                          color: AppColors.textPrimary.withAlpha(200),
                          fontSize: 12.5,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        GestureDetector(
          onTap: () => setState(() => _showDetails = !_showDetails),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _showDetails
                      ? 'Hide the technical bit'
                      : 'For the curious: how the chance is worked out',
                  style: GoogleFonts.inter(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  _showDetails
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: _showDetails
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _technicalNote,
                    style: GoogleFonts.inter(
                      color: AppColors.textPrimary.withAlpha(200),
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

// ─── Error Banner ─────────────────────────────────────────────────────────────
class _ErrorBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final error = context.watch<ForecastProvider>().errorMessage;
    if (error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.error.withAlpha(20),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.error.withAlpha(80)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: AppColors.error,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                error,
                style: GoogleFonts.inter(color: AppColors.error, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Shared Widgets ───────────────────────────────────────────────────────────

/// Frosted glass card — blurred translucent surface matching the inspiration.
class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: GoogleFonts.inter(
        color: AppColors.textPrimary,
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }
}

/// Small coloured badge pill (e.g. INPUT, FORECAST).
class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

/// Legend entry for the shaded chance-of-rain columns.
class _LegendSwatch extends StatelessWidget {
  final String label;
  const _LegendSwatch({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: AppColors.forecast.withAlpha(70),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 10),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 2,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 10),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 11, color: accent.withAlpha(180)),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    color: AppColors.textPrimary,
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _ZoomButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    final active = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: active ? AppColors.surfaceAlt : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active
                ? AppColors.border
                : AppColors.textDisabled.withAlpha(60),
          ),
        ),
        child: Icon(
          icon,
          size: 14,
          color: active ? AppColors.textPrimary : AppColors.textDisabled,
        ),
      ),
    );
  }
}

/// Checkbox-style pill, e.g. for toggling an extra chart line.
class _ToggleChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.forecastDim : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? AppColors.forecast.withAlpha(120)
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded,
              size: 14,
              color: AppColors.textPrimary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
