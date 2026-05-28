import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/weather_day.dart';

// ─── Model type enum ─────────────────────────────────────────────────────────
enum ModelType {
  lstm('LSTM', 'assets/model/LSTM.tflite', 'assets/scaler/LSTM.json'),
  biLstm('Bi-LSTM', 'assets/model/BiLSTM.tflite', 'assets/scaler/BiLSTM.json'),
  cnnBiLstm(
    'CNN-BiLSTM',
    'assets/model/CNN-BiLSTM.tflite',
    'assets/scaler/CNN-BiLSTM.json',
  );

  const ModelType(this.label, this.modelPath, this.scalerPath);

  final String label;
  final String modelPath;
  final String scalerPath;
}

// ─── Forecaster ──────────────────────────────────────────────────────────────
/// Loads the correct TFLite model + scaler, runs a single forward pass, and
/// returns 30 predicted rainfall values in mm.
///
/// All three models are direct multi-step forecasters:
///   Input  shape: [1, 30, 16]
///   Output shape: [1, 30, 1]   ← all 30 future days at once
Future<List<double>> runForecast(
  ModelType modelType,
  List<WeatherDay> history,
) async {
  assert(history.length >= 30, 'Expected at least 30 days, got ${history.length}');

  // 1. Load scaler JSON
  final jsonStr = await rootBundle.loadString(modelType.scalerPath);
  final scaler = ScalerParams.fromJson(
    jsonDecode(jsonStr) as Map<String, dynamic>,
  );

  // 2. Build scaled input — shape [1, seqLen=30, nFeatures=16]
  //    Only use the last 30 days for inference.
  final inputHistory = history.sublist(history.length - 30);
  final input = [
    inputHistory.map((d) => scaleRow(buildFeatureRow(d), scaler)).toList(),
  ];

  // 3. Load interpreter
  final interpreter = await Interpreter.fromAsset(modelType.modelPath);

  // 4. Allocate output — shape [1, horizon=30, 1]
  final output = List.generate(
    1,
    (_) => List.generate(30, (_) => List.filled(1, 0.0)),
  );

  // 5. Single forward pass
  interpreter.run(input, output);
  interpreter.close();

  // 6. Inverse-transform scaled predictions → rainfall in mm
  return List.generate(30, (i) => inverseScaleY(output[0][i][0], scaler));
}
