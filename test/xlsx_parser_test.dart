import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raincast_v2/services/xlsx_parser.dart';

const _header = [
  'TANGGAL', 'TN', 'TX', 'TAVG', 'RH_AVG', 'RR',
  'SS', 'FF_X', 'DDD_X', 'FF_AVG', 'DDD_CAR',
];

/// BMKG-style sheet: metadata rows, header, then one row per day.
/// Each day is `[TN, RR]`; other columns get fixed valid values.
Uint8List _sheet(List<List<Object>> days) {
  final excel = Excel.createExcel();
  final sheet = excel['Sheet1'];
  sheet.appendRow([TextCellValue('ID WMO : 96031')]);
  sheet.appendRow(_header.map(TextCellValue.new).toList());
  for (int i = 0; i < days.length; i++) {
    CellValue cell(Object v) =>
        v is num ? DoubleCellValue(v.toDouble()) : TextCellValue('$v');
    sheet.appendRow([
      TextCellValue('${(i + 1).toString().padLeft(2, '0')}-01-2025'),
      cell(days[i][0]), DoubleCellValue(32), DoubleCellValue(28),
      DoubleCellValue(80), cell(days[i][1]), DoubleCellValue(5),
      DoubleCellValue(4), DoubleCellValue(270), DoubleCellValue(2),
      TextCellValue('W'),
    ]);
  }
  return Uint8List.fromList(excel.save()!);
}

void main() {
  test('fills gaps from the previous 1-3 days', () async {
    final days = await parseXlsx(
      _sheet([
        [24.0, 5.0],
        [8888, 8888],
        [25.0, '-'],
        [9999, ''],
      ]),
      limit: 1,
    );
    expect(days.map((d) => d.tn), [24, 24, 25, 25]);
    expect(days.map((d) => d.rr), [5, 5, 5, 5]);
  });

  test('falls back to the 7-day median when the last 3 days are missing', () async {
    final days = await parseXlsx(
      _sheet([
        [8888, 0.0],
        [24.0, 2.0],
        [26.0, 10.0],
        [25.0, 4.0],
      ]),
      limit: 1,
    );
    expect(days.first.tn, 25); // median of 24, 26, 25
  });

  test('drops days that cannot be imputed', () async {
    final days = await parseXlsx(
      _sheet([
        for (int i = 0; i < 8; i++) [8888, 1.0],
        [24.0, 1.0],
      ]),
      limit: 1,
    );
    // Days 1-5 are more than 3 days from any value; 6-8 reach day 9.
    expect(days.length, 4);
    expect(days.every((d) => d.tn == 24), isTrue);
  });
}
