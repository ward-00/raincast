import 'dart:ui';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:raincast_v2/models/weather_day.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/forecast_provider.dart';
import '../services/forecaster.dart';
import '../theme/app_theme.dart';

// ─── Rainfall category helper ─────────────────────────────────────────────────
enum RainfallCategory { dry, light, moderate, heavy }

extension RainfallCategoryX on RainfallCategory {
  String get label {
    switch (this) {
      case RainfallCategory.dry:
        return 'Dry';
      case RainfallCategory.light:
        return 'Light';
      case RainfallCategory.moderate:
        return 'Moderate';
      case RainfallCategory.heavy:
        return 'Heavy';
    }
  }

  Color get color {
    switch (this) {
      case RainfallCategory.dry:
        return const Color(0xFF5A6B5A);
      case RainfallCategory.light:
        return const Color(0xFFE1FA54);
      case RainfallCategory.moderate:
        return const Color(0xFF4DCFB4);
      case RainfallCategory.heavy:
        return const Color(0xFFE05050);
    }
  }
}

RainfallCategory categorize(double mm) {
  if (mm < 1.0) return RainfallCategory.dry;
  if (mm < 10.0) return RainfallCategory.light;
  if (mm < 50.0) return RainfallCategory.moderate;
  return RainfallCategory.heavy;
}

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
                    _ModelSelector(),
                    const SizedBox(height: 12),
                    _FileSection(),
                    const SizedBox(height: 12),
                    _HistoricalSummarySection(),
                    _ChartSection(),
                    _ForecastDataTable(),
                    _ErrorBanner(),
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
        ],
      ),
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

// ─── File Section ─────────────────────────────────────────────────────────────
class _FileSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ForecastProvider>();
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionLabel(label: 'Input Data Source'),
                    const SizedBox(height: 6),
                    if (provider.fileName != null) ...[
                      Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              provider.fileName!,
                              style: GoogleFonts.inter(
                                color: AppColors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (provider.history != null) ...[
                        const SizedBox(height: 4),
                        _FileMetaRow(history: provider.history!),
                      ],
                    ] else
                      Text(
                        'No file selected',
                        style: GoogleFonts.inter(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _SmallButton(
                label: 'Upload .xlsx',
                icon: Icons.upload_file_rounded,
                onTap: provider.isLoading ? null : provider.pickAndLoadFile,
              ),
            ],
          ),
          if (provider.hasFile) ...[
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: provider.isLoading
                    ? null
                    : provider.runForecastAction,
                icon: provider.isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : const Icon(Icons.auto_graph_rounded, size: 18),
                label: Text(provider.isLoading ? 'Running…' : 'Run Forecast'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FileMetaRow extends StatelessWidget {
  final List<WeatherDay> history;
  const _FileMetaRow({required this.history});

  @override
  Widget build(BuildContext context) {
    final count = history.length;
    final start = history.first.date;
    final end = history.last.date;
    final dateStr =
        '${start.year}/${start.month.toString().padLeft(2, '0')}/${start.day.toString().padLeft(2, '0')}'
        ' – '
        '${end.year}/${end.month.toString().padLeft(2, '0')}/${end.day.toString().padLeft(2, '0')}';
    return Text(
      '$count rows · $dateStr',
      style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 11),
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
    final avg = total / last30.length;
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
                  icon: Icons.show_chart_rounded,
                  label: 'Daily Avg',
                  value: '${avg.toStringAsFixed(1)} mm',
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

// ─── Chart Section ────────────────────────────────────────────────────────────
class _ChartSection extends StatefulWidget {
  @override
  State<_ChartSection> createState() => _ChartSectionState();
}

class _ChartSectionState extends State<_ChartSection> {
  double _zoomLevel = 1.0;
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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ForecastProvider>();
    final historical = provider.historicalRr;
    final forecast = provider.forecastData;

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
                    'Upload a file and run forecast\nto see the chart',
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

    final histSpots = <FlSpot>[
      for (int i = 0; i < historical.length; i++)
        FlSpot(i.toDouble(), historical[i]),
    ];

    final forecastSpots = <FlSpot>[];
    if (forecast != null) {
      final offset = historical.length - 1;
      forecastSpots.add(FlSpot(offset.toDouble(), historical.last));
      for (int i = 0; i < forecast.length; i++) {
        forecastSpots.add(FlSpot((offset + i + 1).toDouble(), forecast[i]));
      }
    }

    final allValues = [...historical, ...?forecast];
    final maxY = (allValues.reduce((a, b) => a > b ? a : b) * 1.2).clamp(
      10.0,
      double.infinity,
    );
    final splitX = (historical.length - 1).toDouble();
    final totalDays = splitX + (forecast != null ? 30 : 0);

    int? peakForecastIdx;
    if (forecast != null && forecast.isNotEmpty) {
      double peak = forecast[0];
      peakForecastIdx = 0;
      for (int i = 1; i < forecast.length; i++) {
        if (forecast[i] > peak) {
          peak = forecast[i];
          peakForecastIdx = i;
        }
      }
    }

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
                _LegendDot(color: AppColors.primary, label: 'Historical'),
                const SizedBox(width: 12),
                if (forecast != null)
                  _LegendDot(color: AppColors.forecast, label: 'Forecast'),
                const SizedBox(width: 12),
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
                      for (int w = 7; w <= 28; w += 7)
                        VerticalLine(
                          x: splitX + w,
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
                                lineTouchData: LineTouchData(
                                  touchTooltipData: LineTouchTooltipData(
                                    getTooltipColor: (_) =>
                                        const Color(0xFF1A221A),
                                    tooltipBorder: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                    tooltipRoundedRadius: 10,
                                    getTooltipItems: (touchedSpots) {
                                      return touchedSpots.map((spot) {
                                        final idx = spot.x.toInt();
                                        String dateLabel = '';
                                        if (idx <
                                            provider.historicalDates.length) {
                                          final d =
                                              provider.historicalDates[idx];
                                          dateLabel =
                                              '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
                                        } else if (provider
                                            .historicalDates
                                            .isNotEmpty) {
                                          final daysAhead =
                                              idx -
                                              provider.historicalDates.length +
                                              1;
                                          final d = provider
                                              .historicalDates
                                              .last
                                              .add(Duration(days: daysAhead));
                                          dateLabel =
                                              '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
                                        }
                                        final isHist = spot.barIndex == 0;
                                        return LineTooltipItem(
                                          '$dateLabel\n${spot.y.toStringAsFixed(2)} mm',
                                          GoogleFonts.inter(
                                            color: isHist
                                                ? AppColors.primary
                                                : AppColors.forecast,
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
                                        if (idx < 0) return const SizedBox();
                                        if (value < meta.max &&
                                            (meta.max - value) <
                                                bottomInterval * 0.75) {
                                          return const SizedBox();
                                        }
                                        DateTime date;
                                        if (idx <
                                            provider.historicalDates.length) {
                                          date = provider.historicalDates[idx];
                                        } else if (provider
                                            .historicalDates
                                            .isNotEmpty) {
                                          final daysAhead =
                                              idx -
                                              provider.historicalDates.length +
                                              1;
                                          date = provider.historicalDates.last
                                              .add(Duration(days: daysAhead));
                                        } else {
                                          return const SizedBox();
                                        }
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
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: histSpots,
                                    isCurved: true,
                                    curveSmoothness: 0.35,
                                    color: AppColors.primary,
                                    barWidth: 2,
                                    dotData: FlDotData(
                                      show: true,
                                      checkToShowDot: (spot, _) =>
                                          spot.x == splitX,
                                      getDotPainter:
                                          (spot, percent, barData, index) =>
                                              FlDotCirclePainter(
                                                radius: 4,
                                                color: AppColors.primary,
                                                strokeWidth: 2,
                                                strokeColor:
                                                    AppColors.background,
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
                                  if (forecastSpots.isNotEmpty)
                                    LineChartBarData(
                                      spots: forecastSpots,
                                      isCurved: true,
                                      curveSmoothness: 0.35,
                                      color: AppColors.forecast,
                                      barWidth: 2,
                                      dashArray: [6, 4],
                                      dotData: FlDotData(
                                        show: true,
                                        checkToShowDot: (spot, _) {
                                          if (peakForecastIdx == null) {
                                            return false;
                                          }
                                          return spot.x ==
                                              splitX + peakForecastIdx + 1;
                                        },
                                        getDotPainter:
                                            (spot, percent, barData, index) =>
                                                FlDotCirclePainter(
                                                  radius: 4,
                                                  color: AppColors.forecast,
                                                  strokeWidth: 2,
                                                  strokeColor:
                                                      AppColors.background,
                                                ),
                                      ),
                                      belowBarData: BarAreaData(
                                        show: true,
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            AppColors.forecast.withAlpha(40),
                                            AppColors.forecast.withAlpha(0),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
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
            if (forecast != null) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              _ForecastSummary(forecast: forecast),
            ],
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

// ─── Forecast Summary ─────────────────────────────────────────────────────────
class _ForecastSummary extends StatelessWidget {
  final List<double> forecast;
  const _ForecastSummary({required this.forecast});

  @override
  Widget build(BuildContext context) {
    final total = forecast.fold(0.0, (a, b) => a + b);
    final avg = total / forecast.length;
    final peak = forecast.reduce((a, b) => a > b ? a : b);
    final rainyDays = forecast.where((v) => v >= 1.0).length;

    // 2×2 grid to avoid overflow on narrow screens
    return Column(
      children: [
        Row(
          children: [
            _StatChip(
              icon: Icons.water_drop_outlined,
              label: 'Total',
              value: '${total.toStringAsFixed(1)} mm',
              accent: AppColors.forecast,
            ),
            const SizedBox(width: 8),
            _StatChip(
              icon: Icons.show_chart_rounded,
              label: 'Avg/Day',
              value: '${avg.toStringAsFixed(1)} mm',
              accent: AppColors.forecast,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _StatChip(
              icon: Icons.arrow_upward_rounded,
              label: 'Peak',
              value: '${peak.toStringAsFixed(1)} mm',
              accent: AppColors.forecast,
            ),
            const SizedBox(width: 8),
            _StatChip(
              icon: Icons.cloud_outlined,
              label: 'Rainy Days',
              value: '$rainyDays / 30',
              accent: AppColors.forecast,
            ),
          ],
        ),
      ],
    );
  }
}

// ─── Forecast Data Table ──────────────────────────────────────────────────────
class _ForecastDataTable extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ForecastProvider>();
    final forecast = provider.forecastData;
    final dates = provider.historicalDates;

    if (forecast == null || forecast.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _SectionLabel(label: '30-Day Forecast Detail'),
                const Spacer(),
                _Badge(label: 'FORECAST', color: AppColors.forecast),
              ],
            ),
            const SizedBox(height: 12),
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  _HeaderCell(label: 'Day', flex: 1),
                  _HeaderCell(label: 'Date', flex: 2),
                  _HeaderCell(label: 'Rainfall', flex: 2),
                  _HeaderCell(label: 'Category', flex: 2),
                ],
              ),
            ),
            const SizedBox(height: 4),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: forecast.length,
              itemBuilder: (context, i) {
                final mm = forecast[i];
                final cat = categorize(mm);
                final date = dates.isNotEmpty
                    ? dates.last.add(Duration(days: i + 1))
                    : DateTime.now().add(Duration(days: i + 1));
                final dateStr =
                    '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
                final isEven = i % 2 == 0;

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: isEven
                        ? Colors.transparent
                        : AppColors.surfaceAlt.withAlpha(60),
                    border: const Border(
                      bottom: BorderSide(color: AppColors.border, width: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: Text(
                          '${i + 1}',
                          style: GoogleFonts.inter(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          dateStr,
                          style: GoogleFonts.inter(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          '${mm.toStringAsFixed(2)} mm',
                          style: GoogleFonts.inter(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(flex: 2, child: _CategoryChip(category: cat)),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: RainfallCategory.values.map((cat) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: cat.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${cat.label}${_rangeLabel(cat)}',
                      style: GoogleFonts.inter(
                        color: AppColors.textPrimary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  String _rangeLabel(RainfallCategory cat) {
    switch (cat) {
      case RainfallCategory.dry:
        return ' (< 1 mm)';
      case RainfallCategory.light:
        return ' (1–10 mm)';
      case RainfallCategory.moderate:
        return ' (10–50 mm)';
      case RainfallCategory.heavy:
        return ' (> 50 mm)';
    }
  }
}

// ─── Error Banner ─────────────────────────────────────────────────────────────
class _ErrorBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final error = context.watch<ForecastProvider>().errorMessage;
    if (error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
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

class _SmallButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  const _SmallButton({required this.label, required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 15),
      label: Text(label),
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

class _HeaderCell extends StatelessWidget {
  final String label;
  final int flex;
  const _HeaderCell({required this.label, required this.flex});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.inter(
          color: AppColors.textPrimary,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final RainfallCategory category;
  const _CategoryChip({required this.category});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: category.color.withAlpha(25),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: category.color.withAlpha(80)),
      ),
      child: Text(
        category.label,
        style: GoogleFonts.inter(
          color: category.color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
