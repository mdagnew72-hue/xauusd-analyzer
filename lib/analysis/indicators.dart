import 'dart:math';
import '../models/candle.dart';

class Indicators {
  /// Calculate Exponential Moving Average (EMA) series
  static List<double?> calculateEma(List<Candle> candles, int period) {
    final List<double?> result = List.filled(candles.length, null);
    if (candles.isEmpty || period <= 0) return result;

    double multiplier = 2.0 / (period + 1);
    double? prevEma;

    for (int i = 0; i < candles.length; i++) {
      if (i < period - 1) {
        result[i] = null;
      } else if (i == period - 1) {
        // Simple Moving Average for the first EMA seed
        double sum = 0;
        for (int j = 0; j <= i; j++) {
          sum += candles[j].close;
        }
        prevEma = sum / period;
        result[i] = prevEma;
      } else {
        prevEma = (candles[i].close - prevEma!) * multiplier + prevEma;
        result[i] = prevEma;
      }
    }
    return result;
  }

  /// Calculate Relative Strength Index (RSI) series
  static List<double?> calculateRsi(List<Candle> candles, int period) {
    final List<double?> result = List.filled(candles.length, null);
    if (candles.length <= period || period <= 0) return result;

    List<double> gains = List.filled(candles.length, 0.0);
    List<double> losses = List.filled(candles.length, 0.0);

    for (int i = 1; i < candles.length; i++) {
      double change = candles[i].close - candles[i - 1].close;
      gains[i] = change > 0 ? change : 0.0;
      losses[i] = change < 0 ? -change : 0.0;
    }

    // First averages (SMA)
    double sumGain = 0;
    double sumLoss = 0;
    for (int i = 1; i <= period; i++) {
      sumGain += gains[i];
      sumLoss += losses[i];
    }

    double avgGain = sumGain / period;
    double avgLoss = sumLoss / period;

    if (avgLoss == 0) {
      result[period] = 100.0;
    } else {
      double rs = avgGain / avgLoss;
      result[period] = 100.0 - (100.0 / (1.0 + rs));
    }

    // Subsequent values using Wilder's smoothing method
    for (int i = period + 1; i < candles.length; i++) {
      avgGain = ((avgGain * (period - 1)) + gains[i]) / period;
      avgLoss = ((avgLoss * (period - 1)) + losses[i]) / period;

      if (avgLoss == 0) {
        result[i] = 100.0;
      } else {
        double rs = avgGain / avgLoss;
        result[i] = 100.0 - (100.0 / (1.0 + rs));
      }
    }

    return result;
  }

  /// Calculate Average True Range (ATR) series
  static List<double?> calculateAtr(List<Candle> candles, int period) {
    final List<double?> result = List.filled(candles.length, null);
    if (candles.length <= 1 || period <= 0) return result;

    List<double> tr = List.filled(candles.length, 0.0);
    tr[0] = candles[0].high - candles[0].low;

    for (int i = 1; i < candles.length; i++) {
      double highLow = candles[i].high - candles[i].low;
      double highClosePrev = (candles[i].high - candles[i - 1].close).abs();
      double lowClosePrev = (candles[i].low - candles[i - 1].close).abs();
      tr[i] = max(highLow, max(highClosePrev, lowClosePrev));
    }

    if (candles.length < period) return result;

    // First ATR is SMA of TR
    double sumTr = 0;
    for (int i = 0; i < period; i++) {
      sumTr += tr[i];
    }
    double prevAtr = sumTr / period;
    result[period - 1] = prevAtr;

    // Wilder's smoothing for remaining ATR
    for (int i = period; i < candles.length; i++) {
      prevAtr = ((prevAtr * (period - 1)) + tr[i]) / period;
      result[i] = prevAtr;
    }

    return result;
  }
}
