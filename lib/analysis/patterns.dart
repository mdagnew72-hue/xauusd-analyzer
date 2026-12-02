import '../models/candle.dart';

enum CandlePatternType {
  none,
  bullishEngulfing,
  bearishEngulfing,
  bullishPinBar,
  bearishPinBar,
}

class CandlePatterns {
  /// Detects candle pattern on the given candle (index i) relative to previous candle (index i-1).
  static CandlePatternType detectPattern(List<Candle> candles, int i) {
    if (i <= 0 || i >= candles.length) return CandlePatternType.none;

    final curr = candles[i];
    final prev = candles[i - 1];

    final currBody = (curr.close - curr.open).abs();
    final currRange = curr.high - curr.low;
    if (currRange == 0) return CandlePatternType.none;

    final prevBody = (prev.close - prev.open).abs();
    final prevRange = prev.high - prev.low;

    // 1. Bullish Engulfing
    // Previous candle is bearish (close < open), current candle is bullish (close > open)
    // Current body completely engulfs previous body
    bool isPrevBearish = prev.close < prev.open;
    bool isCurrBullish = curr.close > curr.open;
    if (isPrevBearish && isCurrBullish) {
      if (curr.open <= prev.close && curr.close >= prev.open && currBody > prevBody * 1.1) {
        return CandlePatternType.bullishEngulfing;
      }
    }

    // 2. Bearish Engulfing
    // Previous candle is bullish (close > open), current candle is bearish (close < open)
    bool isPrevBullish = prev.close > prev.open;
    bool isCurrBearish = curr.close < curr.open;
    if (isPrevBullish && isCurrBearish) {
      if (curr.open >= prev.close && curr.close <= prev.open && currBody > prevBody * 1.1) {
        return CandlePatternType.bearishEngulfing;
      }
    }

    // 3. Pin Bar (Hammer / Shooting Star)
    // Small body in upper/lower third, long wick (at least 2x-3x the body), small opposite wick
    double upperWick = curr.high - (curr.close > curr.open ? curr.close : curr.open);
    double lowerWick = (curr.close < curr.open ? curr.close : curr.open) - curr.low;

    // Bullish Pin Bar (Hammer): long lower wick
    if (lowerWick >= currRange * 0.6 && upperWick <= currRange * 0.2 && currBody <= currRange * 0.3) {
      return CandlePatternType.bullishPinBar;
    }

    // Bearish Pin Bar (Shooting Star): long upper wick
    if (upperWick >= currRange * 0.6 && lowerWick <= currRange * 0.2 && currBody <= currRange * 0.3) {
      return CandlePatternType.bearishPinBar;
    }

    return CandlePatternType.none;
  }
}
