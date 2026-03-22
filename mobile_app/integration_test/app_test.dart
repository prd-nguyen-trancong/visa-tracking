import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:visa_tracker_app/main.dart';
import 'package:visa_tracker_app/services/api_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await dotenv.load(fileName: 'assets/.env');
  });

  group('API Data Correctness Tests', () {
    late ApiService api;

    setUp(() {
      api = ApiService();
    });

    tearDown(() {
      api.dispose();
    });

    testWidgets('Health check returns healthy status', (tester) async {
      final isHealthy = await api.healthCheck();
      expect(isHealthy, isTrue, reason: 'API should be reachable and healthy');
    });

    testWidgets('Latest bulletin returns valid EB-3 data', (tester) async {
      final latest = await api.getLatest();

      expect(latest.bulletinDate, isNotNull, reason: 'Should have a bulletin date');
      expect(latest.data, isNotEmpty, reason: 'Should have at least one entry');

      final vietnam = latest.data.where((e) => e.country == 'VIETNAM').toList();
      expect(vietnam, isNotEmpty, reason: 'Should have Vietnam data');
      expect(vietnam.first.visaCategory, equals('EB3'));
      expect(vietnam.first.tableADate, isNotNull, reason: 'Vietnam should have Table A date');

      if (vietnam.first.tableADate != null && vietnam.first.tableADate != 'C') {
        final tableA = DateTime.tryParse(vietnam.first.tableADate!);
        expect(tableA, isNotNull, reason: 'Table A date should be valid ISO format');
        expect(tableA!.isAfter(DateTime(2000)), isTrue,
            reason: 'Table A date should be after year 2000');
        expect(tableA.isBefore(DateTime.now()), isTrue,
            reason: 'Table A date should be in the past');
      }
    });

    testWidgets('History returns chronological data for Vietnam', (tester) async {
      final history = await api.getHistory(country: 'VIETNAM');

      expect(history.country, equals('VIETNAM'));
      expect(history.category, equals('EB3'));
      expect(history.totalRecords, greaterThan(50),
          reason: 'Should have 50+ historical records (2005-2026)');
      expect(history.data.length, equals(history.totalRecords));

      // Verify chronological order
      for (var i = 1; i < history.data.length; i++) {
        final prev = history.data[i - 1];
        final curr = history.data[i];
        final prevDate = prev.year * 12 + prev.month;
        final currDate = curr.year * 12 + curr.month;
        expect(currDate, greaterThanOrEqualTo(prevDate),
            reason: 'Data should be in chronological order');
      }

      // Verify Table A dates generally progress forward over time
      final firstEntry = history.data.first;
      final lastEntry = history.data.last;
      expect(firstEntry.year, lessThanOrEqualTo(2006),
          reason: 'First entry should be from 2005-2006');
      expect(lastEntry.year, greaterThanOrEqualTo(2025),
          reason: 'Last entry should be from 2025+');

      if (firstEntry.tableADateTime != null && lastEntry.tableADateTime != null) {
        expect(lastEntry.tableADateTime!.isAfter(firstEntry.tableADateTime!), isTrue,
            reason: 'Priority dates should advance over the full history');
      }
    });

    testWidgets('History returns data for Worldwide', (tester) async {
      final history = await api.getHistory(country: 'WORLDWIDE');

      expect(history.country, equals('WORLDWIDE'));
      expect(history.totalRecords, greaterThan(20),
          reason: 'Should have 20+ worldwide records');
    });

    testWidgets('Prediction returns valid estimate for backlogged PD', (tester) async {
      final prediction = await api.getPrediction(
        priorityDate: '2022-06-15',
        country: 'VIETNAM',
      );

      expect(prediction.country, equals('VIETNAM'));
      expect(prediction.priorityDate, equals('2022-06-15'));
      expect(prediction.currentTableADate, isNotNull);
      expect(prediction.backlogDistanceDays, isNotNull);
      expect(prediction.backlogDistanceDays!, greaterThan(0),
          reason: 'PD 2022-06-15 should still be backlogged for Vietnam');
      expect(prediction.avgMonthlyMovementDays, isNotNull);
      expect(prediction.avgMonthlyMovementDays!, greaterThan(0),
          reason: 'Average movement should be positive');
      expect(prediction.estimatedMonths, isNotNull);
      expect(prediction.estimatedMonths!, greaterThan(0));
      expect(prediction.estimatedCurrentDate, isNotNull);
      expect(prediction.estimatedCurrentDate, isNot(equals('CURRENT')));
      expect(prediction.disclaimer, isNotEmpty);
      expect(prediction.methodology, contains('trailing average'));
    });

    testWidgets('Prediction returns CURRENT for already-current PD', (tester) async {
      // Use a very old date that should be current for Worldwide
      final prediction = await api.getPrediction(
        priorityDate: '2020-01-01',
        country: 'WORLDWIDE',
      );

      expect(prediction.country, equals('WORLDWIDE'));
      expect(prediction.isCurrent, isTrue,
          reason: 'PD 2020-01-01 should be current for Worldwide EB-3');
      expect(prediction.estimatedCurrentDate, equals('CURRENT'));
    });

    testWidgets('Countries endpoint returns expected list', (tester) async {
      final countries = await api.getCountries();

      expect(countries, isNotEmpty);
      expect(countries, contains('VIETNAM'));
      expect(countries, contains('WORLDWIDE'));
    });

    testWidgets('Categories endpoint returns EB3', (tester) async {
      final categories = await api.getCategories();

      expect(categories, isNotEmpty);
      expect(categories, contains('EB3'));
    });

    testWidgets('News endpoint returns items', (tester) async {
      final news = await api.getNews();

      expect(news, isNotEmpty, reason: 'Should have at least one news item');
      expect(news.first.title, isNotEmpty);
      expect(news.first.body, isNotEmpty);
    });
  });

  group('App UI Integration Tests', () {
    testWidgets('Dashboard loads and displays EB-3 Vietnam data', (tester) async {
      await tester.pumpWidget(const VisaTrackerApp());

      // Wait for data to load
      await tester.pumpAndSettle(const Duration(seconds: 10));

      // Verify dashboard elements
      expect(find.text('EB-3 Tracker'), findsOneWidget);
      expect(find.text('EB-3 VIETNAM'), findsOneWidget);
      expect(find.text('ACTIVE'), findsOneWidget);

      // Verify Bento grid cards
      expect(find.text('DAYS MOVED'), findsOneWidget);
      expect(find.text('WORLDWIDE'), findsOneWidget);

      // Verify quick action buttons
      expect(find.textContaining('History'), findsOneWidget);
      expect(find.textContaining('Predict'), findsOneWidget);
      expect(find.textContaining('News'), findsOneWidget);
    });

    testWidgets('Navigate to History screen and verify chart loads', (tester) async {
      await tester.pumpWidget(const VisaTrackerApp());
      await tester.pumpAndSettle(const Duration(seconds: 10));

      // Tap on History Chart action
      await tester.tap(find.textContaining('History'));
      await tester.pumpAndSettle(const Duration(seconds: 5));

      expect(find.text('Historical Chart'), findsOneWidget);
      expect(find.text('VIETNAM'), findsAtLeast(1));
      expect(find.text('All Time'), findsOneWidget);
      expect(find.text('Yearly'), findsOneWidget);
      expect(find.text('Summary'), findsOneWidget);

      // Go back
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();
    });

    testWidgets('Navigate to Prediction screen and calculate estimate', (tester) async {
      await tester.pumpWidget(const VisaTrackerApp());
      await tester.pumpAndSettle(const Duration(seconds: 10));

      // Tap on Predict action
      await tester.tap(find.textContaining('Predict'));
      await tester.pumpAndSettle(const Duration(seconds: 5));

      expect(find.text('Predict Wait Time'), findsOneWidget);
      expect(find.text('Your Priority Date'), findsOneWidget);

      // Tap Calculate
      await tester.tap(find.text('Calculate Estimate'));
      await tester.pumpAndSettle(const Duration(seconds: 10));

      // Verify result appears
      expect(find.text('Estimated Wait'), findsOneWidget);
      expect(find.text('Calculation Details'), findsOneWidget);
      expect(find.textContaining('trailing average'), findsOneWidget);
    });

    testWidgets('Navigate to News screen and verify items', (tester) async {
      await tester.pumpWidget(const VisaTrackerApp());
      await tester.pumpAndSettle(const Duration(seconds: 10));

      // Tap on News action
      await tester.tap(find.textContaining('News'));
      await tester.pumpAndSettle(const Duration(seconds: 5));

      expect(find.text('News Feed'), findsOneWidget);
      expect(find.text('Welcome to EB-3 Visa Tracker'), findsOneWidget);
    });
  });
}
