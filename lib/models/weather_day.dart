import 'dart:math';

// ─── Wind direction lookup ───────────────────────────────────────────────────
const Map<String, double> kWindMap = {
  'N': 360, 'C': 0, 'NE': 45, 'E': 90,
  'SE': 135, 'S': 180, 'SW': 225, 'W': 270, 'NW': 315,
};

// ─── Raw data for one day ────────────────────────────────────────────────────
class WeatherDay {
  final double tn, tx, tavg, rhAvg, rr, ss, ffX, ffAvg;
  final double dddXDeg;    // wind gust direction in degrees (0–360)
  final double dddCarDeg;  // mean wind direction in degrees; 0.0 if calm
  final bool isCalm;       // true when DDD_CAR == 'C'
  final DateTime date;

  const WeatherDay({
    required this.tn,
    required this.tx,
    required this.tavg,
    required this.rhAvg,
    required this.rr,
    required this.ss,
    required this.ffX,
    required this.ffAvg,
    required this.dddXDeg,
    required this.dddCarDeg,
    required this.isCalm,
    required this.date,
  });
}

// ─── Scaler parameters loaded from JSON ─────────────────────────────────────
class ScalerParams {
  /// Per-feature MinMaxScaler params
  final List<double> scaleX, minX;

  /// Log-RR target MinMaxScaler params
  final double scaleY, minY;

  const ScalerParams({
    required this.scaleX,
    required this.minX,
    required this.scaleY,
    required this.minY,
  });

  factory ScalerParams.fromJson(Map<String, dynamic> json) {
    final sx = json['scaler_X'] as Map<String, dynamic>;
    final sy = json['scaler_y'] as Map<String, dynamic>;
    return ScalerParams(
      scaleX: List<double>.from((sx['scale_'] as List).map((e) => (e as num).toDouble())),
      minX:   List<double>.from((sx['min_']   as List).map((e) => (e as num).toDouble())),
      scaleY: (sy['scale_'] as num).toDouble(),
      minY:   (sy['min_']   as num).toDouble(),
    );
  }
}

// ─── Feature engineering (order MUST match feature_cols in the Python script) ─
// feature_cols = ['TN','TX','TAVG','RH_AVG','RR','SS','FF_X','FF_AVG',
//                 'DDD_X_SIN','DDD_X_COS','DDD_CAR_SIN','DDD_CAR_COS',
//                 'DOY_SIN','DOY_COS','MON_SIN','MON_COS']
List<double> buildFeatureRow(WeatherDay d) {
  final dayOfYear = d.date.difference(DateTime(d.date.year, 1, 1)).inDays + 1;
  final month = d.date.month;

  final doySin = sin(2 * pi * dayOfYear / 365);
  final doyCos = cos(2 * pi * dayOfYear / 365);
  final monSin = sin(2 * pi * month / 12);
  final monCos = cos(2 * pi * month / 12);

  final dddXSin = sin(d.dddXDeg * pi / 180);
  final dddXCos = cos(d.dddXDeg * pi / 180);

  final double dddCarSin = d.isCalm ? 0.0 : sin(d.dddCarDeg * pi / 180);
  final double dddCarCos = d.isCalm ? 0.0 : cos(d.dddCarDeg * pi / 180);

  return [
    d.tn, d.tx, d.tavg, d.rhAvg, d.rr, d.ss, d.ffX, d.ffAvg,
    dddXSin, dddXCos, dddCarSin, dddCarCos,
    doySin, doyCos, monSin, monCos,
  ];
}

// ─── MinMaxScaler transform (single row) ────────────────────────────────────
List<double> scaleRow(List<double> row, ScalerParams p) =>
    List.generate(row.length, (i) => row[i] * p.scaleX[i] + p.minX[i]);

// ─── Inverse transform: scaled → log-space → mm ─────────────────────────────
double inverseScaleY(double scaled, ScalerParams p) {
  final logVal = (scaled - p.minY) / p.scaleY;
  return max(exp(logVal) - 1.0, 0.0);
}
