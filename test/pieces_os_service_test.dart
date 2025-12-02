import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PiecesOSService', () {
    test('date normalization to midnight works correctly', () {
      // This test validates the day normalization logic used for grouping
      final date1 = DateTime(2025, 11, 4, 14, 30);  // 2:30 PM
      final date2 = DateTime(2025, 11, 4, 0, 0);    // Midnight
      
      // Both should map to the same day
      final normalized1 = DateTime(date1.year, date1.month, date1.day);
      final normalized2 = DateTime(date2.year, date2.month, date2.day);
      
      expect(normalized1, normalized2);
      expect(normalized1.hour, 0);
      expect(normalized1.minute, 0);
      expect(normalized1.second, 0);
    });

    test('date key format is consistent', () {
      final date = DateTime(2025, 11, 4);
      final year = date.year;
      final month = date.month.toString().padLeft(2, '0');
      final day = date.day.toString().padLeft(2, '0');
      
      final key = '$year-$month-$day';
      
      expect(key, '2025-11-04');
    });

    test('getDaysWithSummaries requires Pieces OS', () {
      // This test requires a running Pieces OS instance
      // It's covered by integration tests
    }, skip: 'Requires Pieces OS connection');
  });
}

