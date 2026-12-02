import '../models/candle.dart';
import '../models/signal.dart';
import 'indicators.dart';
import 'patterns.dart';

class SignalEngineParameters {
  final int fastEma;
  final int slowEma;
  final int trendEma;
  final int rsiPeriod;
  final double rsiOverbought;
  final double rsiOversold;
  final int atrPeriod;
  final double atrSlMultiplier;
  final double atrTpMultiplier;

  const SignalEngineParameters({
    required this.fastEma,
    required this.slowEma,
    required this.trendEma,
    required this.rsiPeriod,
    required this.rsiOverbought,
    required this.rsiOversold,
    required this.atrPeriod,
    required this.atrSlMultiplier,
    required this.atrTpMultiplier,
  });

  static const SignalEngineParameters defaults = SignalEngineParameters(
    fastEma: 9,
    slowEma: 21,
    trendEma: 200,
    rsiPeriod: 14,
    rsiOverbought: 70.0,
    rsiOversold: 30.0,
    atrPeriod: 14,
    atrSlMultiplier: 1.5,
    atrTpMultiplier: 2.0,
  );
}

class SignalEngine {
  static Signal analyze({
    required List<Candle> candles,
    required String symbol,
    required String timeframe,
    SignalEngineParameters params = SignalEngineParameters.defaults,
  }) {
    if (candles.length < 50) {
      return Signal(
        type: SignalType.wait,
        entryPrice: candles.isNotEmpty ? candles.last.close : 0.0,
        stopLoss: 0.0,
        takeProfit: 0.0,
        reason: 'Insufficient historical candles (need >= 50).',
        time: candles.isNotEmpty ? candles.last.time : DateTime.now().toUtc(),
        symbol: symbol,
        timeframe: timeframe,
      );
    }

    final fastEmas = Indicators.calculateEma(candles, params.fastEma);
    final slowEmas = Indicators.calculateEma(candles, params.slowEma);
    final trendEmas = Indicators.calculateEma(candles, params.trendEma);
    final rsis = Indicators.calculateRsi(candles, params.rsiPeriod);
    final atrs = Indicators.calculateAtr(candles, params.atrPeriod);

    final int idx = candles.length - 1;
    final Candle currentCandle = candles[idx];

    final double? fastEma = fastEmas[idx];
    final double? slowEma = slowEmas[idx];
    final double? trendEma = trendEmas[idx];
    final double? rsi = rsis[idx];
    final double? atr = atrs[idx];

    final double entryPrice = currentCandle.close;
    final DateTime time = currentCandle.time;

    if (fastEma == null || slowEma == null || rsi == null || atr == null) {
      return Signal(
        type: SignalType.wait,
        entryPrice: entryPrice,
        stopLoss: 0.0,
        takeProfit: 0.0,
        reason: 'Indicators warming up.',
        time: time,
        symbol: symbol,
        timeframe: timeframe,
      );
    }
    bool isUptrend = fastEma > slowEma && (trendEma == null || entryPrice > trendEma);
    bool isDowntrend = fastEma < slowEma && (trendEma == null || entryPrice < trendEma);

    bool rsiBullishFilter = rsi < params.rsiOverbought;
    bool rsiBearishFilter = rsi > params.rsiOversold;

    final CandlePatternType pattern = CandlePatterns.detectPattern(candles, idx);

    SignalType signalType = SignalType.wait;
    String reason = 'Market consolidating. No high-probability setup.';

    bool patternBullish = pattern == CandlePatternType.bullishEngulfing || pattern == CandlePatternType.bullishPinBar;
    bool patternBearish = pattern == CandlePatternType.bearishEngulfing || pattern == CandlePatternType.bearishPinBar;

    if (isUptrend && rsiBullishFilter && patternBullish) {
      signalType = SignalType.buy;
      String patName = pattern == CandlePatternType.bullishEngulfing ? 'Bullish Engulfing' : 'Bullish Pin Bar';
      reason = 'Uptrend (EMA ${params.fastEma}>${params.slowEma}), RSI healthy (${rsi.toStringAsFixed(1)}), pattern: $patName.';
    } else if (isDowntrend && rsiBearishFilter && patternBearish) {
      signalType = SignalType.sell;
      String patName = pattern == CandlePatternType.bearishEngulfing ? 'Bearish Engulfing' : 'Bearish Pin Bar';
      reason = 'Downtrend (EMA ${params.fastEma}<${params.slowEma}), RSI healthy (${rsi.toStringAsFixed(1)}), pattern: $patName.';
    } else {
      List<String> missing = [];
      if (!isUptrend && !isDowntrend) missing.add('EMA trend neutral');
      if (pattern == CandlePatternType.none) {
        missing.add('no reversal pattern');
      } else {
        if (isUptrend && patternBearish) missing.add('bearish pattern against uptrend');
        if (isDowntrend && patternBullish) missing.add('bullish pattern against downtrend');
      }
      if (isUptrend && !rsiBullishFilter) missing.add('RSI overbought (>70)');
      if (isDowntrend && !rsiBearishFilter) missing.add('RSI oversold (<30)');
      reason = 'WAIT: ${missing.join('; ')}. (RSI: ${rsi.toStringAsFixed(1)}, ATR: ${atr.toStringAsFixed(2)})';
    }

    double stopLoss = 0.0;
    double takeProfit = 0.0;

    if (signalType == SignalType.buy) {
      stopLoss = entryPrice - (atr * params.atrSlMultiplier);
      takeProfit = entryPrice + (atr * params.atrTpMultiplier);
    } else if (signalType == SignalType.sell) {
      stopLoss = entryPrice + (atr * params.atrSlMultiplier);
      takeProfit = entryPrice - (atr * params.atrTpMultiplier);
    }

    return Signal(
      type: signalType,
      entryPrice: entryPrice,
      stopLoss: stopLoss,
      takeProfit: takeProfit,
      reason: reason,
      time: time,
      symbol: symbol,
      timeframe: timeframe,
    );
  }
}

