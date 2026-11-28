import 'dart:math';

// ─── Rain-chance conversion ──────────────────────────────────────────────────
/// Rainfall (mm) at or above which a day counts as a rainy day.
const double kRainyDayMm = 1.0;

/// Typical log(1 + mm) on a rainy day. 2.3 ≈ a 9 mm day.
///
/// The models predict log(1 + RR) and are trained to minimise average error,
/// so each output behaves like an expected log-rainfall:
///   E[log(1 + RR)] ≈ P(rain) × E[log(1 + RR) | rain]
/// Dividing by this constant turns an output into a rough chance of rain.
/// Replace it with the mean of log(1 + RR) over the training set's rainy days
/// for a better estimate.
const double kWetDayLogRain = 2.3;

/// Rough chance (0–1) that a day with a predicted [mm] of rain is rainy.
double chanceOfRain(double mm) =>
    (log(1 + max(mm, 0.0)) / kWetDayLogRain).clamp(0.0, 1.0);

bool isRainyDay(double mm) => mm >= kRainyDayMm;

// ─── Weekly outlook ──────────────────────────────────────────────────────────
enum WeekOutlook { mostlyDry, someShowers, rainy, wetMostDays }

/// Buckets the share of rainy days in a week (0–1) into a [WeekOutlook].
WeekOutlook outlookForFraction(double rainyFraction) {
  if (rainyFraction < 0.2) return WeekOutlook.mostlyDry;
  if (rainyFraction < 0.4) return WeekOutlook.someShowers;
  if (rainyFraction < 0.6) return WeekOutlook.rainy;
  return WeekOutlook.wetMostDays;
}

/// First forecast day (0-based) of each week. The last week runs to the end
/// of the forecast, so a 30-day forecast splits into 7 + 7 + 7 + 9 days.
const List<int> kWeekStarts = [0, 7, 14, 21];

class ForecastWeek {
  /// 1-based week number.
  final int number;

  /// Offset of the week's first day within the forecast (0-based).
  final int startDay;

  /// Rough chance of rain for each day of the week.
  final List<double> chances;

  /// Observed rainfall for each day, or null when the dataset doesn't cover
  /// the whole week.
  final List<double>? actualMm;

  const ForecastWeek({
    required this.number,
    required this.startDay,
    required this.chances,
    this.actualMm,
  });

  int get length => chances.length;

  double get expectedRainyDays => chances.fold(0.0, (a, b) => a + b);

  WeekOutlook get outlook => outlookForFraction(expectedRainyDays / length);

  int? get actualRainyDays => actualMm?.where(isRainyDay).length;

  double? get actualTotalMm => actualMm?.fold<double>(0.0, (a, b) => a + b);

  WeekOutlook? get actualOutlook {
    final rainy = actualRainyDays;
    return rainy == null ? null : outlookForFraction(rainy / length);
  }

  /// How many categories apart the outlook and the real week were:
  /// 0 = spot on, 1 = close, 2+ = missed. Null without observed data.
  int? get categoryDistance {
    final actual = actualOutlook;
    return actual == null ? null : (outlook.index - actual.index).abs();
  }
}

/// Groups a daily forecast (mm) into weeks, attaching observed rainfall
/// ([actualMm], aligned to the same days) wherever it covers a full week.
List<ForecastWeek> buildWeeks(
  List<double> forecastMm, {
  List<double> actualMm = const [],
}) {
  final weeks = <ForecastWeek>[];
  for (int w = 0; w < kWeekStarts.length; w++) {
    final start = kWeekStarts[w];
    if (start >= forecastMm.length) break;
    final end = w + 1 < kWeekStarts.length
        ? min(kWeekStarts[w + 1], forecastMm.length)
        : forecastMm.length;
    weeks.add(
      ForecastWeek(
        number: w + 1,
        startDay: start,
        chances: [for (int i = start; i < end; i++) chanceOfRain(forecastMm[i])],
        actualMm: actualMm.length >= end ? actualMm.sublist(start, end) : null,
      ),
    );
  }
  return weeks;
}
