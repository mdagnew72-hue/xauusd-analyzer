import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/candle.dart';
import '../models/signal.dart';
import '../models/trade.dart';
import '../config/settings.dart';

class StorageService {
  static const String _prefixCache = 'cache_candles_';
  static const String _keySignalsHistory = 'signals_history_list';

  /// Save candles cache for a specific symbol and timeframe (up to 5,000 candles)
  static Future<void> saveCandlesCache(String symbol, String timeframe, List<Candle> candles) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Keep at most 5,000 candles
      final listToSave = candles.length > 5000 ? candles.sublist(candles.length - 5000) : candles;
      final jsonList = listToSave.map((c) => c.toJson()).toList();
      await prefs.setString('${_prefixCache}_${symbol}_$timeframe', jsonEncode(jsonList));
    } catch (_) {}
  }

  /// Load cached candles for a specific symbol and timeframe
  static Future<List<Candle>> loadCandlesCache(String symbol, String timeframe) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('${_prefixCache}_${symbol}_$timeframe');
      if (jsonString == null) return [];
      
      final List<dynamic> decoded = jsonDecode(jsonString);
      return decoded.map((item) => Candle.fromCacheJson(item)).toList();
    } catch (_) {
      return [];
    }
  }

  /// Save settings helper
  static Future<void> saveSettingString(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  static Future<String?> loadSettingString(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  static Future<void> saveSettingInt(String key, int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, value);
  }

  static Future<int?> loadSettingInt(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(key);
  }

  static Future<void> saveSettingDouble(String key, double value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(key, value);
  }

  static Future<double?> loadSettingDouble(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(key);
  }

  static Future<void> saveSettingBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  static Future<bool?> loadSettingBool(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(key);
  }

  /// Save recent signal to local history
  static Future<void> addSignalHistory(Signal signal) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = await getSignalHistory();
      // Insert at beginning
      list.insert(0, signal);
      // Keep max 50 recent signals
      if (list.length > 50) {
        list.removeRange(50, list.length);
      }
      final jsonList = list.map((s) => s.toJson()).toList();
      await prefs.setString(_keySignalsHistory, jsonEncode(jsonList));
    } catch (_) {}
  }

  static Future<List<Signal>> getSignalHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_keySignalsHistory);
      if (jsonString == null) return [];
      final List<dynamic> decoded = jsonDecode(jsonString);
      return decoded.map((item) => Signal.fromJson(item)).toList();
    } catch (_) {
      return [];
    }
  }
}
