import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';

import '../models/weather_day.dart';

// ─── Required header columns ─────────────────────────────────────────────────
const List<String> _kRequiredCols = [
  'TANGGAL', 'TN', 'TX', 'TAVG', 'RH_AVG',
  'RR', 'SS', 'FF_X', 'FF_AVG', 'DDD_X', 'DDD_CAR',
];

// ─── Values treated as missing (same as Python script) ───────────────────────
bool _isMissing(dynamic v) {
  if (v == null) return true;
  final s = v.toString().trim();
  return s.isEmpty || s == '8888' || s == '9999';
}

double _toDouble(dynamic v, {double fallback = 0.0}) {
  if (_isMissing(v)) return fallback;
  return double.tryParse(v.toString().trim()) ?? fallback;
}

DateTime? _toDate(dynamic v) {
  if (_isMissing(v)) return null;
  if (v is DateTime) return v;
  // Excel may give us a DateTimeFormatValue or a plain string
  final s = v.toString().trim();
  // Try ISO first, then d/M/yyyy (Indonesian BMKG format)
  return DateTime.tryParse(s) ?? _parseDmY(s);
}

DateTime? _parseDmY(String s) {
  // Supports dd/MM/yyyy or d-M-yyyy or d/M/yyyy
  final re = RegExp(r'^(\d{1,2})[\/\-](\d{1,2})[\/\-](\d{4})$');
  final m = re.firstMatch(s);
  if (m == null) return null;
  return DateTime(int.parse(m.group(3)!), int.parse(m.group(2)!), int.parse(m.group(1)!));
}

// ─── Main parser ─────────────────────────────────────────────────────────────
/// Parses an xlsx file (as bytes) and returns the last [limit] valid WeatherDay
/// rows. Rows 1–7 (0-indexed: 0–6) are skipped as they contain metadata.
/// The actual table starts with a header row containing 'TANGGAL'.
/// Any rows below the data table (e.g. notes) that don't parse cleanly are
/// silently skipped.
///
/// Throws a [FormatException] if:
///   - No valid header row is found.
///   - Fewer than [limit] valid data rows exist.
Future<List<WeatherDay>> parseXlsx(
  Uint8List bytes, {
  int limit = 30,
}) async {
  return compute(_parseIsolate, _ParseArgs(bytes: bytes, limit: limit));
}

class _ParseArgs {
  final Uint8List bytes;
  final int limit;
  const _ParseArgs({required this.bytes, required this.limit});
}

List<WeatherDay> _parseIsolate(_ParseArgs args) {
  final excel = Excel.decodeBytes(args.bytes);

  // Use the first sheet
  final sheetName = excel.tables.keys.first;
  final sheet = excel.tables[sheetName]!;
  final rows = sheet.rows;

  // ── Locate the header row ─────────────────────────────────────────────────
  // We scan each row (starting from row index 0) until we find one whose cells
  // contain 'TANGGAL'. Rows 1–7 (index 0–6) typically hold metadata / images.
  int headerRowIdx = -1;
  Map<String, int> colIndex = {};

  for (int r = 0; r < rows.length; r++) {
    final row = rows[r];
    final cellValues = row.map((c) => c?.value?.toString().trim().toUpperCase() ?? '').toList();

    if (cellValues.contains('TANGGAL')) {
      headerRowIdx = r;
      for (int c = 0; c < cellValues.length; c++) {
        if (cellValues[c].isNotEmpty) {
          colIndex[cellValues[c]] = c;
        }
      }
      break;
    }
  }

  if (headerRowIdx < 0) {
    throw const FormatException('File format does not match BMKG format. Please check the file.');
  }

  // Verify required columns exist
  final missing = _kRequiredCols.where((col) => !colIndex.containsKey(col)).toList();
  if (missing.isNotEmpty) {
    throw FormatException('Missing required columns: ${missing.join(', ')}');
  }

  // ── Parse data rows ───────────────────────────────────────────────────────
  final days = <WeatherDay>[];

  for (int r = headerRowIdx + 1; r < rows.length; r++) {
    final row = rows[r];
    if (row.isEmpty) continue;

    // Helper to get a cell value by column name
    dynamic cell(String col) {
      final idx = colIndex[col]!;
      if (idx >= row.length) return null;
      final c = row[idx];
      // Excel package may wrap date cells in DateTimeCellValue
      if (c?.value is DateTimeCellValue) {
        final dtv = c!.value as DateTimeCellValue;
        return DateTime(dtv.year, dtv.month, dtv.day);
      }
      return c?.value;
    }

    // Skip rows where TANGGAL is empty (notes / blank lines below the table)
    final rawDate = cell('TANGGAL');
    final date = _toDate(rawDate);
    if (date == null) continue;

    // Parse DDD_CAR: may be compass string ('N','S','C', …) or numeric
    final dddCarRaw = cell('DDD_CAR')?.toString().trim().toUpperCase() ?? '';
    final isCalm = dddCarRaw == 'C';
    final dddCarDeg = kWindMap[dddCarRaw] ?? double.tryParse(dddCarRaw) ?? 0.0;

    final dddXRaw = _toDouble(cell('DDD_X'));

    days.add(WeatherDay(
      date:      date,
      tn:        _toDouble(cell('TN')),
      tx:        _toDouble(cell('TX')),
      tavg:      _toDouble(cell('TAVG')),
      rhAvg:     _toDouble(cell('RH_AVG')),
      rr:        _toDouble(cell('RR')),
      ss:        _toDouble(cell('SS')),
      ffX:       _toDouble(cell('FF_X')),
      ffAvg:     _toDouble(cell('FF_AVG')),
      dddXDeg:   dddXRaw,
      dddCarDeg: dddCarDeg,
      isCalm:    isCalm,
    ));
  }

  if (days.length < args.limit) {
    throw FormatException(
      'Not enough data: found ${days.length} valid row(s), '
      'but at least ${args.limit} are required.',
    );
  }

  // Return all parsed rows
  return days;
}
