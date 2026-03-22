import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  static String get baseUrl =>
      dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:18100';

  static String get latestUrl => '$baseUrl/api/v1/latest';
  static String get countriesUrl => '$baseUrl/api/v1/countries';
  static String get categoriesUrl => '$baseUrl/api/v1/categories';
  static String get newsUrl => '$baseUrl/api/v1/news';
  static String get healthUrl => '$baseUrl/health';

  static String historyUrl({String country = 'VIETNAM', String category = 'EB3'}) =>
      '$baseUrl/api/v1/history?country=$country&category=$category';

  static String predictionUrl({
    required String priorityDate,
    String country = 'VIETNAM',
    String category = 'EB3',
  }) =>
      '$baseUrl/api/v1/prediction?priority_date=$priorityDate&country=$country&category=$category';
}
