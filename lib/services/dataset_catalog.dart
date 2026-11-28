import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/weather_day.dart';
import 'xlsx_parser.dart';

// ─── Locations ───────────────────────────────────────────────────────────────
const String kDatasetDir = 'assets/datasets/';
const String kDatasetManifest = '${kDatasetDir}datasets.json';

/// Days the models read as input, and days they forecast.
const int kWindowDays = 30;

// ─── Dataset metadata (one entry of datasets.json) ───────────────────────────
enum DatasetSeason { rainy, dry, transition }

class DemoDataset {
  final String id;
  final String title;
  final String subtitle;
  final DatasetSeason season;

  /// BMKG .xlsx exports inside [kDatasetDir], merged in order.
  final List<String> files;

  /// Last day the model sees. Days after it are held back as the real outcome.
  /// When null, every row is input and there is nothing to reveal.
  final DateTime? inputEnd;

  const DemoDataset({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.files,
    this.season = DatasetSeason.transition,
    this.inputEnd,
  });

  factory DemoDataset.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final file = json['file'];
    final files = switch (file) {
      String f => [f],
      List l => l.map((e) => e.toString()).toList(),
      _ => <String>[],
    };
    if (id is! String || title is! String || files.isEmpty) {
      throw FormatException(
        'Each dataset needs "id", "title" and "file": ${jsonEncode(json)}',
      );
    }

    final inputEndRaw = json['inputEnd'];
    DateTime? inputEnd;
    if (inputEndRaw != null) {
      final parsed = DateTime.tryParse(inputEndRaw.toString());
      if (parsed == null) {
        throw FormatException('$id: "inputEnd" must be YYYY-MM-DD');
      }
      inputEnd = dateOnly(parsed);
    }

    return DemoDataset(
      id: id,
      title: title,
      subtitle: json['subtitle'] as String? ?? '',
      season:
          DatasetSeason.values.asNameMap()[json['season']] ??
          DatasetSeason.transition,
      files: files,
      inputEnd: inputEnd,
    );
  }
}

// ─── Loaded dataset ──────────────────────────────────────────────────────────
class LoadedDataset {
  final DemoDataset meta;

  /// Every day up to and including [DemoDataset.inputEnd].
  final List<WeatherDay> input;

  /// Up to [kWindowDays] observed days after [DemoDataset.inputEnd].
  final List<WeatherDay> actual;

  const LoadedDataset({
    required this.meta,
    required this.input,
    required this.actual,
  });
}

// ─── Loading ─────────────────────────────────────────────────────────────────
Future<List<DemoDataset>> loadCatalog() async {
  final raw = await rootBundle.loadString(kDatasetManifest);
  final json = jsonDecode(raw) as Map<String, dynamic>;
  final list = json['datasets'] as List? ?? const [];
  return list
      .map((e) => DemoDataset.fromJson(e as Map<String, dynamic>))
      .toList();
}

/// Loads and parses every file of [ds], then splits it at its input end.
///
/// Throws a [FormatException] with a readable message if a file is missing,
/// can't be parsed, or the dates don't form a usable window.
Future<LoadedDataset> loadDataset(DemoDataset ds) async {
  final days = <WeatherDay>[];
  for (final file in ds.files) {
    final ByteData data;
    try {
      data = await rootBundle.load('$kDatasetDir$file');
    } catch (_) {
      throw FormatException('Missing file $kDatasetDir$file');
    }
    try {
      days.addAll(await parseXlsx(data.buffer.asUint8List(), limit: 1));
    } on FormatException catch (e) {
      throw FormatException('$file: ${e.message}');
    }
  }
  return splitDataset(ds, days);
}

/// Sorts and de-duplicates [days] by date, checks there are no gaps, and
/// splits them into model input and the held-back real outcome.
LoadedDataset splitDataset(DemoDataset ds, List<WeatherDay> days) {
  final byDate = {for (final d in days) dateOnly(d.date): d};
  final dates = byDate.keys.toList()..sort();

  for (int i = 1; i < dates.length; i++) {
    if (dates[i].difference(dates[i - 1]).inDays != 1) {
      throw FormatException(
        '${ds.id}: dates jump from ${_iso(dates[i - 1])} to ${_iso(dates[i])}. '
        'The data must cover consecutive days.',
      );
    }
  }

  final cut = ds.inputEnd;
  final inputDates = cut == null
      ? dates
      : dates.where((d) => !d.isAfter(cut)).toList();
  final actualDates = cut == null
      ? const <DateTime>[]
      : dates.where((d) => d.isAfter(cut)).take(kWindowDays).toList();

  if (inputDates.length < kWindowDays) {
    throw FormatException(
      '${ds.id}: needs $kWindowDays days of data'
      '${cut == null ? '' : ' up to ${_iso(cut)}'}, '
      'found ${inputDates.length}.',
    );
  }

  return LoadedDataset(
    meta: ds,
    input: [for (final d in inputDates) byDate[d]!],
    actual: [for (final d in actualDates) byDate[d]!],
  );
}

/// Calendar date in UTC, so day arithmetic isn't affected by DST.
DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);

String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
