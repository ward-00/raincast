import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:raincast_v2/services/outlook.dart';

void main() {
  group('chanceOfRain', () {
    test('is 0 for no rain and never negative', () {
      expect(chanceOfRain(0), 0);
      expect(chanceOfRain(-3), 0);
    });

    test('reaches certainty at a typical wet day and caps there', () {
      final wetDay = exp(kWetDayLogRain) - 1;
      expect(chanceOfRain(wetDay), closeTo(1, 1e-9));
      expect(chanceOfRain(80), 1);
    });

    test('maps the flat 1-3 mm model output to moderate chances', () {
      expect(chanceOfRain(1.7), inInclusiveRange(0.3, 0.6));
    });
  });

  group('buildWeeks', () {
    final forecast = List<double>.filled(30, 0);

    test('splits 30 days into 7 + 7 + 7 + 9', () {
      final weeks = buildWeeks(forecast);
      expect(weeks.map((w) => w.length), [7, 7, 7, 9]);
      expect(weeks.map((w) => w.startDay), [0, 7, 14, 21]);
      expect(weeks.map((w) => w.number), [1, 2, 3, 4]);
    });

    test('sums daily chances into expected rainy days', () {
      final wetDay = exp(kWetDayLogRain) - 1;
      final weeks = buildWeeks([...List.filled(7, wetDay), ...forecast.skip(7)]);
      expect(weeks.first.expectedRainyDays, closeTo(7, 1e-9));
      expect(weeks.first.outlook, WeekOutlook.wetMostDays);
      expect(weeks[1].outlook, WeekOutlook.mostlyDry);
    });

    test('attaches observed rain only to fully covered weeks', () {
      final actual = [...List.filled(7, 12.0), ...List.filled(7, 0.0), 5.0];
      final weeks = buildWeeks(forecast, actualMm: actual);
      expect(weeks[0].actualRainyDays, 7);
      expect(weeks[0].actualTotalMm, 84);
      expect(weeks[1].actualRainyDays, 0);
      expect(weeks[2].actualMm, isNull);
      expect(weeks[3].actualMm, isNull);
    });

    test('scores how far the outlook was from reality', () {
      final actual = [...List.filled(7, 12.0), ...List.filled(23, 0.0)];
      final weeks = buildWeeks(forecast, actualMm: actual);
      expect(weeks[0].categoryDistance, 3); // predicted dry, was wet
      expect(weeks[1].categoryDistance, 0);
    });
  });

  test('outlookForFraction buckets the share of rainy days', () {
    expect(outlookForFraction(0.1), WeekOutlook.mostlyDry);
    expect(outlookForFraction(0.3), WeekOutlook.someShowers);
    expect(outlookForFraction(0.5), WeekOutlook.rainy);
    expect(outlookForFraction(0.8), WeekOutlook.wetMostDays);
  });
}
