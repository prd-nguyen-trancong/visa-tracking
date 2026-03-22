import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/visa_bulletin.dart';

class ApiService {
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<LatestBulletinResponse> getLatest() async {
    final response = await _client.get(Uri.parse(ApiConfig.latestUrl));
    _checkResponse(response);
    return LatestBulletinResponse.fromJson(jsonDecode(response.body));
  }

  Future<HistoryResponse> getHistory({
    String country = 'VIETNAM',
    String category = 'EB3',
  }) async {
    final url = ApiConfig.historyUrl(country: country, category: category);
    final response = await _client.get(Uri.parse(url));
    _checkResponse(response);
    return HistoryResponse.fromJson(jsonDecode(response.body));
  }

  Future<PredictionResponse> getPrediction({
    required String priorityDate,
    String country = 'VIETNAM',
    String category = 'EB3',
  }) async {
    final url = ApiConfig.predictionUrl(
      priorityDate: priorityDate,
      country: country,
      category: category,
    );
    final response = await _client.get(Uri.parse(url));
    _checkResponse(response);
    return PredictionResponse.fromJson(jsonDecode(response.body));
  }

  Future<List<String>> getCountries() async {
    final response = await _client.get(Uri.parse(ApiConfig.countriesUrl));
    _checkResponse(response);
    return List<String>.from(jsonDecode(response.body));
  }

  Future<List<String>> getCategories() async {
    final response = await _client.get(Uri.parse(ApiConfig.categoriesUrl));
    _checkResponse(response);
    return List<String>.from(jsonDecode(response.body));
  }

  Future<List<NewsItem>> getNews() async {
    final response = await _client.get(Uri.parse(ApiConfig.newsUrl));
    _checkResponse(response);
    final list = jsonDecode(response.body) as List;
    return list.map((e) => NewsItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<bool> healthCheck() async {
    try {
      final response = await _client
          .get(Uri.parse(ApiConfig.healthUrl))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  void _checkResponse(http.Response response) {
    if (response.statusCode != 200) {
      throw ApiException(
        'API error: ${response.statusCode}',
        statusCode: response.statusCode,
        body: response.body,
      );
    }
  }

  void dispose() => _client.close();
}

class ApiException implements Exception {
  final String message;
  final int statusCode;
  final String? body;

  ApiException(this.message, {required this.statusCode, this.body});

  @override
  String toString() => 'ApiException($statusCode): $message';
}
