import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/models/weather_day.dart';
import 'package:provider/provider.dart';

import '../providers/forecast_provider.dart';
import '../services/forecaster.dart';
import '../theme/app_theme.dart';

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
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ModelSelector(),
                    const SizedBox(height: 16),
                    _FileSection(),
                    const SizedBox(height: 16),
                    _ChartSection(),
                    const SizedBox(height: 16),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Image.asset(
            'assets/design/logo_transparent.png',
            height: 36,
            width: 36,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Rainfall Forecast',
                style: GoogleFonts.inter(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'UPH Internal Research',
                style: GoogleFonts.inter(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(
              Icons.info_outline_rounded,
              color: AppColors.textSecondary,
            ),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    'About',
                    style: GoogleFonts.inter(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 18,
                    ),
                  ),
                  content: SelectableText(
                    'This application was developed to present the research conducted by Edward Alexandra, Manson Lie, and Randy Liminson under the supervision of Frans Mikael Sinaga.\n\nThe work was carried out as part of an internal research initiative at Universitas Pelita Harapan (UPH). \n\nThe full research can be accessed at: https://doi.org/10.33395/sinkron.v10i2.16003.',
                    style: GoogleFonts.inter(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.justify,
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        'Close',
                        style: GoogleFonts.inter(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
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

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Model',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 1.2,
              color: AppColors.textSecondary,
            ),
          ),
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
                    label: m.label,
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
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  const _ModelButton({
    required this.label,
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
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  fontSize: 12,
                ),
              ),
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

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Data Input',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.2,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (provider.fileName != null)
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
                      )
                    else
                      Text(
                        'No file selected',
                        style: GoogleFonts.inter(
                          color: AppColors.textSecondary,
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
                          color: AppColors.background,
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

  void _zoomIn() {
    setState(() {
      _zoomLevel = (_zoomLevel + 0.5).clamp(1.0, 10.0);
    });
  }

  void _zoomOut() {
    setState(() {
      _zoomLevel = (_zoomLevel - 0.5).clamp(1.0, 10.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ForecastProvider>();
    final historical = provider.historicalRr;
    final forecast = provider.forecastData;

    if (_lastHistory != provider.history) {
      _lastHistory = provider.history;
      _zoomLevel = 1.0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      });
    }

    if (historical.isEmpty) {
      return _Card(
        child: SizedBox(
          height: 260,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.bar_chart_rounded,
                  size: 40,
                  color: AppColors.textDisabled,
                ),
                const SizedBox(height: 12),
                Text(
                  'Upload a file and run forecast\nto see the chart',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Build combined spot lists
    final histSpots = <FlSpot>[
      for (int i = 0; i < historical.length; i++)
        FlSpot(i.toDouble(), historical[i]),
    ];

    final forecastSpots = <FlSpot>[];
    if (forecast != null) {
      final offset = historical.length - 1;
      // Connect forecast line to last historical point
      forecastSpots.add(FlSpot(offset.toDouble(), historical.last));
      for (int i = 0; i < forecast.length; i++) {
        forecastSpots.add(FlSpot((offset + i + 1).toDouble(), forecast[i]));
      }
    }

    final allValues = [...historical, if (forecast != null) ...forecast];
    final maxY = (allValues.reduce((a, b) => a > b ? a : b) * 1.15).clamp(
      10.0,
      double.infinity,
    );

    final splitX = (historical.length - 1).toDouble();
    final totalDays = splitX + (forecast != null ? 30 : 0);

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Legend and Zoom Controls
          Row(
            children: [
              _LegendDot(color: AppColors.primary, label: 'Historical'),
              const SizedBox(width: 12),
              if (forecast != null)
                _LegendDot(color: AppColors.forecast, label: 'Forecast'),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline_rounded, size: 22),
                onPressed: _zoomLevel > 1.0 ? _zoomOut : null,
                color: AppColors.primary,
                disabledColor: AppColors.textDisabled,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 32,
                child: Text(
                  '${_zoomLevel.toStringAsFixed(1)}x',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.add_circle_outline_rounded, size: 22),
                onPressed: _zoomLevel < 10.0 ? _zoomIn : null,
                color: AppColors.primary,
                disabledColor: AppColors.textDisabled,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 280,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                double chartWidth = constraints.maxWidth * _zoomLevel;
                double widthPerDay =
                    chartWidth / (totalDays > 0 ? totalDays : 1);
                // Ensure at least 80 pixels per label (for yyyy/mm/dd)
                double requiredInterval = 100.0 / widthPerDay;
                double bottomInterval = requiredInterval.ceilToDouble();
                if (bottomInterval < 1.0) bottomInterval = 1.0;

                return Scrollbar(
                  controller: _scrollController,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    scrollDirection: Axis.horizontal,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        bottom: 12,
                      ), // space for scrollbar
                      child: SizedBox(
                        width: chartWidth,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 36),
                          child: LineChart(
                            LineChartData(
                              minX: 0,
                              maxX: totalDays,
                              minY: 0,
                              maxY: maxY,
                              clipData: const FlClipData.all(),
                              lineTouchData: LineTouchData(
                                touchTooltipData: LineTouchTooltipData(
                                  getTooltipColor: (touchedSpot) =>
                                      AppColors.surfaceAlt.withAlpha(230),
                                  getTooltipItems: (touchedSpots) {
                                    return touchedSpots.map((spot) {
                                      return LineTooltipItem(
                                        '${spot.y.toStringAsFixed(2)} mm',
                                        GoogleFonts.inter(
                                          color: AppColors.textPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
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
                              borderData: FlBorderData(show: false),
                              titlesData: FlTitlesData(
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 46,
                                    interval: _niceInterval(maxY),
                                    getTitlesWidget: (value, meta) => Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: Text(
                                        value.toStringAsFixed(0),
                                        style: GoogleFonts.inter(
                                          color: AppColors.textSecondary,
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
                                    reservedSize: 28,
                                    interval: bottomInterval,
                                    getTitlesWidget: (value, meta) {
                                      final idx = value.toInt();
                                      if (idx < 0) return const SizedBox();

                                      // Skip drawing the label if it's too close to the max label to prevent overlap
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
                                        // Forecast dates
                                        final daysAhead =
                                            idx -
                                            provider.historicalDates.length +
                                            1;
                                        date = provider.historicalDates.last
                                            .add(Duration(days: daysAhead));
                                      } else {
                                        return const SizedBox();
                                      }

                                      // Format as MM/dd
                                      final dateStr =
                                          '${date.year.toString().padLeft(4, '0')}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';

                                      return Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Text(
                                          dateStr,
                                          style: GoogleFonts.inter(
                                            color: AppColors.textSecondary,
                                            fontSize: 10,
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
                                    color: AppColors.border,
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
                                        color: AppColors.textSecondary,
                                        fontSize: 9,
                                      ),
                                      labelResolver: (_) => 'Forecast →',
                                    ),
                                  ),
                                ],
                              ),
                              lineBarsData: [
                                // Historical line
                                LineChartBarData(
                                  spots: histSpots,
                                  isCurved: true,
                                  curveSmoothness: 0.3,
                                  color: AppColors.primary,
                                  barWidth: 2,
                                  dotData: const FlDotData(show: false),
                                  belowBarData: BarAreaData(
                                    show: true,
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        AppColors.primary.withAlpha(60),
                                        AppColors.primary.withAlpha(0),
                                      ],
                                    ),
                                  ),
                                ),
                                // Forecast line
                                if (forecastSpots.isNotEmpty)
                                  LineChartBarData(
                                    spots: forecastSpots,
                                    isCurved: true,
                                    curveSmoothness: 0.3,
                                    color: AppColors.forecast,
                                    barWidth: 2,
                                    dashArray: [6, 4],
                                    dotData: const FlDotData(show: false),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          AppColors.forecast.withAlpha(50),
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

// ─── Forecast summary stats ───────────────────────────────────────────────────
class _ForecastSummary extends StatelessWidget {
  final List<double> forecast;

  const _ForecastSummary({required this.forecast});

  @override
  Widget build(BuildContext context) {
    final total = forecast.fold(0.0, (a, b) => a + b);
    final avg = total / forecast.length;
    final peak = forecast.reduce((a, b) => a > b ? a : b);

    return Row(
      children: [
        _StatChip(label: 'Total', value: '${total.toStringAsFixed(1)} mm'),
        const SizedBox(width: 10),
        _StatChip(label: 'Avg/Day', value: '${avg.toStringAsFixed(1)} mm'),
        const SizedBox(width: 10),
        _StatChip(label: 'Peak', value: '${peak.toStringAsFixed(1)} mm'),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;

  const _StatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                color: AppColors.textSecondary,
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Error Banner ─────────────────────────────────────────────────────────────
class _ErrorBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final error = context.watch<ForecastProvider>().errorMessage;
    if (error == null) return const SizedBox.shrink();

    return Container(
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
    );
  }
}

// ─── Shared widgets ───────────────────────────────────────────────────────────
class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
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
      icon: Icon(icon, size: 16),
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
          width: 20,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.inter(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
