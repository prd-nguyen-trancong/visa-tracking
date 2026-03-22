import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:visa_tracker_app/models/visa_bulletin.dart';

void main() {
  group('VisaBulletinEntry', () {
    test('parses from JSON correctly', () {
      final json = {
        'id': 1,
        'year': 2026,
        'month': 3,
        'visa_category': 'EB3',
        'country': 'VIETNAM',
        'table_a_date': '2021-09-01',
        'table_b_date': '2023-07-01',
        'bulletin_url': 'https://example.com',
        'created_at': '2026-03-22T00:00:00',
        'updated_at': '2026-03-22T00:00:00',
      };

      final entry = VisaBulletinEntry.fromJson(json);

      expect(entry.id, 1);
      expect(entry.year, 2026);
      expect(entry.month, 3);
      expect(entry.visaCategory, 'EB3');
      expect(entry.country, 'VIETNAM');
      expect(entry.tableADate, '2021-09-01');
      expect(entry.tableBDate, '2023-07-01');
      expect(entry.bulletinDateLabel, '2026-03');
    });

    test('tableADateTime parses valid dates', () {
      final entry = VisaBulletinEntry(
        id: 1, year: 2026, month: 3,
        visaCategory: 'EB3', country: 'VIETNAM',
        tableADate: '2021-09-01',
      );

      expect(entry.tableADateTime, isNotNull);
      expect(entry.tableADateTime!.year, 2021);
      expect(entry.tableADateTime!.month, 9);
    });

    test('tableADateTime returns null for C (current)', () {
      final entry = VisaBulletinEntry(
        id: 1, year: 2026, month: 3,
        visaCategory: 'EB3', country: 'WORLDWIDE',
        tableADate: 'C',
      );

      expect(entry.tableADateTime, isNull);
    });
  });

  group('LatestBulletinResponse', () {
    test('parses from JSON correctly', () {
      final json = {
        'bulletin_date': '2026-03',
        'data': [
          {
            'id': 1,
            'year': 2026,
            'month': 3,
            'visa_category': 'EB3',
            'country': 'VIETNAM',
            'table_a_date': '2021-09-01',
            'table_b_date': '2023-07-01',
            'bulletin_url': null,
          },
        ],
      };

      final response = LatestBulletinResponse.fromJson(json);

      expect(response.bulletinDate, '2026-03');
      expect(response.data.length, 1);
      expect(response.data.first.country, 'VIETNAM');
    });
  });

  group('PredictionResponse', () {
    test('parses backlogged prediction', () {
      final json = {
        'priority_date': '2022-06-15',
        'country': 'VIETNAM',
        'current_table_a_date': '2021-09-01',
        'backlog_distance_days': 287,
        'avg_monthly_movement_days': 50.8,
        'estimated_months': 5.7,
        'estimated_current_date': '2026-09-10',
        'disclaimer': 'Test disclaimer',
        'methodology': '12-month trailing average velocity',
      };

      final prediction = PredictionResponse.fromJson(json);

      expect(prediction.isCurrent, isFalse);
      expect(prediction.estimatedMonths, 5.7);
      expect(prediction.backlogDistanceDays, 287);
    });

    test('detects CURRENT status', () {
      final json = {
        'priority_date': '2020-01-01',
        'country': 'WORLDWIDE',
        'current_table_a_date': '2025-04-01',
        'backlog_distance_days': -90,
        'avg_monthly_movement_days': 116.7,
        'estimated_months': 0.0,
        'estimated_current_date': 'CURRENT',
        'disclaimer': 'Your priority date is current!',
        'methodology': '12-month trailing average velocity',
      };

      final prediction = PredictionResponse.fromJson(json);

      expect(prediction.isCurrent, isTrue);
    });
  });

  group('NewsItem', () {
    test('parses from JSON correctly', () {
      final json = {
        'id': 1,
        'title': 'Test News',
        'body': 'Test body content',
        'bulletin_year': 2026,
        'bulletin_month': 3,
        'published_at': '2026-03-22T00:00:00',
      };

      final item = NewsItem.fromJson(json);

      expect(item.id, 1);
      expect(item.title, 'Test News');
      expect(item.bulletinYear, 2026);
    });
  });
}
