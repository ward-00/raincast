import 'package:flutter_test/flutter_test.dart';
import 'package:raincast_v2/models/weather_day.dart';
import 'package:raincast_v2/services/dataset_catalog.dart';

WeatherDay _day(DateTime date, {double rr = 0}) => WeatherDay(
  date: date,
  tn: 24,
  tx: 32,
  tavg: 28,
  rhAvg: 80,
  rr: rr,
  ss: 5,
  ffX: 4,
  ffAvg: 2,
  dddXDeg: 270,
  dddCarDeg: 270,
  isCalm: false,
);

List<WeatherDay> _days(DateTime start, int count) => [
  for (int i = 0; i < count; i++)
    _day(DateTime(start.year, start.month, start.day + i), rr: i.toDouble()),
];

void main() {
  group('DemoDataset.fromJson', () {
    test('reads a full entry', () {
      final ds = DemoDataset.fromJson({
        'id': 'jkt',
        'title': 'Jakarta',
        'subtitle': 'Rainy season',
        'season': 'rainy',
        'file': 'jkt.xlsx',
        'inputEnd': '2025-01-31',
      });
      expect(ds.files, ['jkt.xlsx']);
      expect(ds.season, DatasetSeason.rainy);
      expect(ds.inputEnd, DateTime.utc(2025, 1, 31));
    });

    test('accepts a list of files and defaults the optional fields', () {
      final ds = DemoDataset.fromJson({
        'id': 'x',
        'title': 'X',
        'file': ['a.xlsx', 'b.xlsx'],
      });
      expect(ds.files, ['a.xlsx', 'b.xlsx']);
      expect(ds.season, DatasetSeason.transition);
      expect(ds.inputEnd, isNull);
    });

    test('rejects entries without a file or with a bad date', () {
      expect(
        () => DemoDataset.fromJson({'id': 'x', 'title': 'X'}),
        throwsFormatException,
      );
      expect(
        () => DemoDataset.fromJson({
          'id': 'x',
          'title': 'X',
          'file': 'x.xlsx',
          'inputEnd': '31/01/2025',
        }),
        throwsFormatException,
      );
    });
  });

  group('splitDataset', () {
    final ds = DemoDataset(
      id: 'test',
      title: 'Test',
      subtitle: '',
      files: const ['test.xlsx'],
      inputEnd: DateTime.utc(2025, 1, 31),
    );

    test('splits at inputEnd and keeps at most 30 observed days', () {
      final loaded = splitDataset(ds, _days(DateTime(2025, 1, 1), 70));
      expect(loaded.input.length, 31);
      expect(loaded.input.last.date, DateTime(2025, 1, 31));
      expect(loaded.actual.length, 30);
      expect(loaded.actual.first.date, DateTime(2025, 2, 1));
    });

    test('merges overlapping files in date order', () {
      final a = _days(DateTime(2025, 1, 20), 25);
      final b = _days(DateTime(2025, 1, 1), 30);
      final loaded = splitDataset(ds, [...a, ...b]);
      expect(loaded.input.first.date, DateTime(2025, 1, 1));
      expect(loaded.actual.last.date, DateTime(2025, 2, 13));
    });

    test('rejects gaps in the dates', () {
      final days = _days(DateTime(2025, 1, 1), 40)..removeAt(10);
      expect(() => splitDataset(ds, days), throwsFormatException);
    });

    test('rejects fewer than 30 input days', () {
      expect(
        () => splitDataset(ds, _days(DateTime(2025, 1, 10), 40)),
        throwsFormatException,
      );
    });

    test('treats every day as input when inputEnd is missing', () {
      const open = DemoDataset(
        id: 'open',
        title: 'Open',
        subtitle: '',
        files: ['x.xlsx'],
      );
      final loaded = splitDataset(open, _days(DateTime(2025, 1, 1), 45));
      expect(loaded.input.length, 45);
      expect(loaded.actual, isEmpty);
    });
  });
}
