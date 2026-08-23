import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../models/weather_day.dart';
import '../services/forecaster.dart';
import '../services/xlsx_parser.dart';

class ForecastProvider extends ChangeNotifier {
  // ── State ──────────────────────────────────────────────────────────────────
  ModelType _selectedModel = ModelType.biLstm;
  List<WeatherDay>? _history;
  List<double>? _forecastData;
  bool _isLoading = false;
  String? _errorMessage;
  String? _fileName;

  // ── Getters ────────────────────────────────────────────────────────────────
  ModelType get selectedModel => _selectedModel;
  List<WeatherDay>? get history => _history;
  List<double>? get forecastData => _forecastData;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get fileName => _fileName;
  bool get hasFile => _history != null;

  /// Historical RR values (mm) from the uploaded file.
  List<double> get historicalRr => _history?.map((d) => d.rr).toList() ?? [];

  /// Dates for the historical window.
  List<DateTime> get historicalDates =>
      _history?.map((d) => d.date).toList() ?? [];

  // ── Actions ────────────────────────────────────────────────────────────────

  /// Switches the active model and clears any existing forecast.
  void selectModel(ModelType model) {
    if (_selectedModel == model) return;
    _selectedModel = model;
    _forecastData = null;
    _errorMessage = null;
    notifyListeners();
  }

  /// Opens the file picker, parses the xlsx, and stores the last 30 rows.
  Future<void> pickAndLoadFile() async {
    _setError(null);

    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        withData: true,
      );
    } catch (e) {
      _setError('Could not open file picker: $e');
      return;
    }

    if (result == null || result.files.isEmpty) return; // user cancelled

    final file = result.files.first;
    final bytes = file.bytes;

    if (bytes == null) {
      _setError('Could not read file bytes.');
      return;
    }

    // Clear previous state immediately so UI updates
    _history = null;
    _forecastData = null;
    _fileName = null;

    _setLoading(true);
    try {
      final days = await parseXlsx(Uint8List.fromList(bytes));
      _history = days;
      _forecastData = null;
      _fileName = file.name;
      _setError(null);
    } on FormatException catch (e) {
      _setError(e.message);
      _history = null;
    } catch (e) {
      _setError('Unexpected error while parsing file: $e');
      _history = null;
    } finally {
      _setLoading(false);
    }
  }

  /// Runs inference with the currently selected model on the loaded history.
  Future<void> runForecastAction() async {
    if (_history == null) return;
    _setError(null);
    _setLoading(true);

    try {
      final result = await runForecast(_selectedModel, _history!);
      _forecastData = result;
    } catch (e) {
      _setError('Inference failed: $e');
      _forecastData = null;
    } finally {
      _setLoading(false);
    }
  }

  // ── Private helpers ────────────────────────────────────────────────────────
  void _setLoading(bool v) {
    _isLoading = v;
    notifyListeners();
  }

  void _setError(String? msg) {
    _errorMessage = msg;
    notifyListeners();
  }
}
