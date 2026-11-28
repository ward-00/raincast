import 'package:flutter/foundation.dart';

import '../models/weather_day.dart';
import '../services/dataset_catalog.dart';
import '../services/forecaster.dart';
import '../services/outlook.dart';

class ForecastProvider extends ChangeNotifier {
  ForecastProvider() {
    _loadCatalog();
  }

  // ── State ──────────────────────────────────────────────────────────────────
  ModelType _selectedModel = ModelType.biLstm;
  List<DemoDataset> _datasets = [];
  bool _catalogLoading = true;
  String? _catalogError;
  final Map<String, Future<LoadedDataset>> _loads = {};
  final Map<String, String> _datasetErrors = {};
  DemoDataset? _selectedDataset;
  LoadedDataset? _loaded;
  List<double>? _forecastData;
  bool _revealActual = false;
  bool _isLoading = false;
  String? _errorMessage;

  // ── Getters ────────────────────────────────────────────────────────────────
  ModelType get selectedModel => _selectedModel;
  List<DemoDataset> get datasets => _datasets;
  bool get catalogLoading => _catalogLoading;
  String? get catalogError => _catalogError;
  DemoDataset? get selectedDataset => _selectedDataset;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasData => _loaded != null;

  /// Why [ds] can't be used (missing or malformed file), or null if it's fine.
  String? datasetError(DemoDataset ds) => _datasetErrors[ds.id];

  /// Input days of the selected dataset.
  List<WeatherDay>? get history => _loaded?.input;

  /// Historical RR values (mm) of the input days.
  List<double> get historicalRr => _loaded?.input.map((d) => d.rr).toList() ?? [];

  /// Dates for the historical window.
  List<DateTime> get historicalDates =>
      _loaded?.input.map((d) => d.date).toList() ?? [];

  /// Observed rainfall (mm) for the days after the input, aligned with the
  /// forecast. Empty when the dataset has nothing to reveal.
  List<double> get actualRr => _loaded?.actual.map((d) => d.rr).toList() ?? [];

  bool get hasActual => _loaded?.actual.isNotEmpty ?? false;

  bool get revealActual => _revealActual && hasActual;

  /// Raw model output in mm. The UI presents it as chances of rain.
  List<double>? get forecastData => _forecastData;

  List<ForecastWeek> get weeks {
    final forecast = _forecastData;
    if (forecast == null) return const [];
    return buildWeeks(forecast, actualMm: actualRr);
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  /// Loads [ds] (already parsed in the background at startup) and clears any
  /// previous forecast.
  Future<void> selectDataset(DemoDataset ds) async {
    if (_isLoading) return;
    _selectedDataset = ds;
    _loaded = null;
    _clearForecast();
    _errorMessage = null;
    _setLoading(true);

    try {
      _loaded = await (_loads[ds.id] ??= loadDataset(ds));
    } on FormatException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Could not load ${ds.title}: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Switches the active model and clears any existing forecast.
  void selectModel(ModelType model) {
    if (_selectedModel == model) return;
    _selectedModel = model;
    _clearForecast();
    _errorMessage = null;
    notifyListeners();
  }

  /// Runs inference with the currently selected model on the loaded data.
  Future<void> runForecastAction() async {
    final loaded = _loaded;
    if (loaded == null || _isLoading) return;
    _errorMessage = null;
    _clearForecast();
    _setLoading(true);

    try {
      _forecastData = await runForecast(_selectedModel, loaded.input);
    } catch (e) {
      _errorMessage = 'Inference failed: $e';
    } finally {
      _setLoading(false);
    }
  }

  void toggleRevealActual() {
    _revealActual = !_revealActual;
    notifyListeners();
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  /// Reads the manifest, then parses every dataset in the background so
  /// selection is instant and broken files show up on their tile right away.
  Future<void> _loadCatalog() async {
    try {
      _datasets = await loadCatalog();
    } catch (e) {
      _catalogError = e is FormatException
          ? e.message
          : 'Could not read $kDatasetManifest: $e';
    }
    _catalogLoading = false;
    notifyListeners();

    for (final ds in _datasets) {
      final load = loadDataset(ds);
      _loads[ds.id] = load;
      load.then<void>(
        (_) {},
        onError: (Object e) {
          _datasetErrors[ds.id] = e is FormatException ? e.message : '$e';
          notifyListeners();
        },
      );
    }
  }

  void _clearForecast() {
    _forecastData = null;
    _revealActual = false;
  }

  void _setLoading(bool v) {
    _isLoading = v;
    notifyListeners();
  }
}
