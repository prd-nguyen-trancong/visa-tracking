class VisaBulletinEntry {
  final int id;
  final int year;
  final int month;
  final String visaCategory;
  final String country;
  final String? tableADate;
  final String? tableBDate;
  final String? bulletinUrl;

  VisaBulletinEntry({
    required this.id,
    required this.year,
    required this.month,
    required this.visaCategory,
    required this.country,
    this.tableADate,
    this.tableBDate,
    this.bulletinUrl,
  });

  factory VisaBulletinEntry.fromJson(Map<String, dynamic> json) {
    return VisaBulletinEntry(
      id: json['id'] as int,
      year: json['year'] as int,
      month: json['month'] as int,
      visaCategory: json['visa_category'] as String,
      country: json['country'] as String,
      tableADate: json['table_a_date'] as String?,
      tableBDate: json['table_b_date'] as String?,
      bulletinUrl: json['bulletin_url'] as String?,
    );
  }

  DateTime? get tableADateTime => _parseDate(tableADate);
  DateTime? get tableBDateTime => _parseDate(tableBDate);
  String get bulletinDateLabel => '$year-${month.toString().padLeft(2, '0')}';

  static DateTime? _parseDate(String? s) {
    if (s == null || s == 'C' || s == 'U') return null;
    return DateTime.tryParse(s);
  }
}

class LatestBulletinResponse {
  final String? bulletinDate;
  final List<VisaBulletinEntry> data;

  LatestBulletinResponse({this.bulletinDate, required this.data});

  factory LatestBulletinResponse.fromJson(Map<String, dynamic> json) {
    return LatestBulletinResponse(
      bulletinDate: json['bulletin_date'] as String?,
      data: (json['data'] as List)
          .map((e) => VisaBulletinEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class HistoryResponse {
  final String country;
  final String category;
  final int totalRecords;
  final List<VisaBulletinEntry> data;

  HistoryResponse({
    required this.country,
    required this.category,
    required this.totalRecords,
    required this.data,
  });

  factory HistoryResponse.fromJson(Map<String, dynamic> json) {
    return HistoryResponse(
      country: json['country'] as String,
      category: json['category'] as String,
      totalRecords: json['total_records'] as int,
      data: (json['data'] as List)
          .map((e) => VisaBulletinEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PredictionResponse {
  final String priorityDate;
  final String country;
  final String? currentTableADate;
  final int? backlogDistanceDays;
  final double? avgMonthlyMovementDays;
  final double? estimatedMonths;
  final String? estimatedCurrentDate;
  final String disclaimer;
  final String methodology;

  PredictionResponse({
    required this.priorityDate,
    required this.country,
    this.currentTableADate,
    this.backlogDistanceDays,
    this.avgMonthlyMovementDays,
    this.estimatedMonths,
    this.estimatedCurrentDate,
    required this.disclaimer,
    required this.methodology,
  });

  factory PredictionResponse.fromJson(Map<String, dynamic> json) {
    return PredictionResponse(
      priorityDate: json['priority_date'] as String,
      country: json['country'] as String,
      currentTableADate: json['current_table_a_date'] as String?,
      backlogDistanceDays: json['backlog_distance_days'] as int?,
      avgMonthlyMovementDays: (json['avg_monthly_movement_days'] as num?)?.toDouble(),
      estimatedMonths: (json['estimated_months'] as num?)?.toDouble(),
      estimatedCurrentDate: json['estimated_current_date'] as String?,
      disclaimer: json['disclaimer'] as String,
      methodology: json['methodology'] as String,
    );
  }

  bool get isCurrent => estimatedCurrentDate == 'CURRENT';
}

class NewsItem {
  final int id;
  final String title;
  final String body;
  final int? bulletinYear;
  final int? bulletinMonth;
  final String? publishedAt;

  NewsItem({
    required this.id,
    required this.title,
    required this.body,
    this.bulletinYear,
    this.bulletinMonth,
    this.publishedAt,
  });

  factory NewsItem.fromJson(Map<String, dynamic> json) {
    return NewsItem(
      id: json['id'] as int,
      title: json['title'] as String,
      body: json['body'] as String,
      bulletinYear: json['bulletin_year'] as int?,
      bulletinMonth: json['bulletin_month'] as int?,
      publishedAt: json['published_at'] as String?,
    );
  }
}
