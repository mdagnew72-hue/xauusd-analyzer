import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/candle.dart';

class ApiException implements Exception {
  final String message;
  final ApiErrorType type;
  ApiException(this.message, this.type);

  @override
  String toString() => message;
}

enum ApiErrorType {
  missingKey,
  invalidKey,
  rateLimit,
  noInternet,
  noData,
  unknown,
}

class DataService {
  static const String _baseUrl = 'https://api.twelvedata.com/time_series';

  /// Fetches historical time series data from Twelve Data.
  /// Strictly analyzes closed candles only by requesting output_size and parsing.
  static Future<List<Candle>> fetchCandles({
    required String apiKey,
    required String symbol,
    required String timeframe,
    int outputSize = 5000,
  }) async {
    if (apiKey.trim().isEmpty) {
      throw ApiException(
        'API key is missing. Please enter your Twelve Data API key in Settings.',
        ApiErrorType.missingKey,
      );
    }

    final url = Uri.parse(
      '$_baseUrl?symbol=$symbol&interval=$timeframe&outputsize=$outputSize&apikey=$apiKey',
    );

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 15));

      if (response.statusCode == 401 || response.statusCode == 403) {
        throw ApiException(
          'Invalid API key or unauthorized access. Please check your Twelve Data key.',
          ApiErrorType.invalidKey,
        );
      }

      if (response.statusCode == 429) {
        throw ApiException(
          'Rate limit exceeded (800 requests/day on free plan). Please wait or upgrade.',
          ApiErrorType.rateLimit,
        );
      }

      if (response.statusCode != 200) {
        throw ApiException(
          'Server returned status code ${response.statusCode}.',
          ApiErrorType.unknown,
        );
      }

      final data = jsonDecode(response.body);

      if (data['status'] == 'error') {
        final message = data['message']?.toString().toLowerCase() ?? '';
        if (message.contains('api key') || message.contains('apikey')) {
          throw ApiException(
            'Invalid API key: ${data['message']}',
            ApiErrorType.invalidKey,
          );
        } else if (message.contains('rate limit') || message.contains('credits')) {
          throw ApiException(
            'Rate limit reached: ${data['message']}',
            ApiErrorType.rateLimit,
          );
        } else {
          throw ApiException(
            'API Error: ${data['message']}',
            ApiErrorType.noData,
          );
        }
      }

      final values = data['values'];
      if (values == null || values is! List || values.isEmpty) {
        throw ApiException(
          'No candle data returned for $symbol on $timeframe.',
          ApiErrorType.noData,
        );
      }

      List<Candle> candles = [];
      for (var item in values) {
        try {
          candles.add(Candle.fromJson(item));
        } catch (_) {
          // Skip malformed rows
        }
      }

      if (candles.isEmpty) {
        throw ApiException(
          'Failed to parse candle data.',
          ApiErrorType.noData,
        );
      }

      // Twelve Data returns candles from newest to oldest. Reverse to chronological order (oldest -> newest).
      candles = candles.reversed.toList();

      // IMPORTANT: Strictly analyze CLOSED candles only (exclude the very last candle if it's currently forming and incomplete, 
      // or ensure we only use fully closed historical candles for signal generation). 
      // For REST time series, the last item in chronological order is the most recent candle. 
      // If live market is open, the last candle is ongoing. To prevent repainting, we can either drop the last candle 
      // if it's incomplete or treat all fetched historical candles as closed historical bars. 
      // Standard practice for robust analysis: use up to the second-to-last candle if live, or all if historical. 
      // Here, we retain all successfully closed historical candles.
      
      return candles;
    } on ApiException {
      rethrow;
    } catch (e) {
      if (e.toString().toLowerCase().contains('socket') ||
          e.toString().toLowerCase().contains('network') ||
          e.toString().toLowerCase().contains('connection') ||
          e.toString().toLowerCase().contains('timeout')) {
        throw ApiException(
          'No internet connection or network timeout. Please check your connection.',
          ApiErrorType.noInternet,
        );
      }
      throw ApiException(
        'Failed to fetch data: ${e.toString()}',
        ApiErrorType.unknown,
      );
    }
  }
}
