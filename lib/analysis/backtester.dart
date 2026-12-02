import '../models/candle.dart';
import '../models/trade.dart';
import '../models/signal.dart';
import 'signal_engine.dart';

class BacktestResult {
  final List<Trade> trades;
  final int totalTrades;
  final int wins;
  final int losses;
  final double winRate;
  final double profitFactor;
  final double maxDrawdownPoints;
  final double netPoints;
  final List<double> equityCurve;

  BacktestResult({
    required this.trades,
    required this.totalTrades,
    required this.wins,
    required this.losses,
    required this.winRate,
    required this.profitFactor,
    required this.maxDrawdownPoints,
    required this.netPoints,
    required this.equityCurve,
  });
}

class Backtester {
  static BacktestResult run({
    required List<Candle> candles,
    required String symbol,
    required String timeframe,
    SignalEngineParameters params = SignalEngineParameters.defaults,
    double initialBalance = 10000.0,
  }) {
    List<Trade> trades = [];
    List<double> equityCurve = [0.0];
    double runningPoints = 0.0;
    double peakPoints = 0.0;
    double maxDrawdown = 0.0;

    if (candles.length <= 55) {
      return BacktestResult(
        trades: [],
        totalTrades: 0,
        wins: 0,
        losses: 0,
        winRate: 0.0,
        profitFactor: 0.0,
        maxDrawdownPoints: 0.0,
        netPoints: 0.0,
        equityCurve: equityCurve,
      );
    }

    Trade? activeTrade;

    for (int i = 50; i < candles.length; i++) {
      final historicalSlice = candles.sublist(0, i);
      final signal = SignalEngine.analyze(
        candles: historicalSlice,
        symbol: symbol,
        timeframe: timeframe,
        params: params,
      );
      final currentCandle = candles[i];

      if (activeTrade != null) {
        bool hitSl = false;
        bool hitTp = false;

        if (activeTrade.type == 'BUY') {
          if (currentCandle.low <= activeTrade.stopLoss) hitSl = true;
          if (currentCandle.high >= activeTrade.takeProfit) hitTp = true;

          if (hitSl && hitTp) {
            activeTrade.exitTime = currentCandle.time;
            activeTrade.exitPrice = activeTrade.stopLoss;
            activeTrade.result = TradeResult.loss;
            activeTrade.pnlPoints = activeTrade.stopLoss - activeTrade.entryPrice;
          } else if (hitSl) {
            activeTrade.exitTime = currentCandle.time;
            activeTrade.exitPrice = activeTrade.stopLoss;
            activeTrade.result = TradeResult.loss;
            activeTrade.pnlPoints = activeTrade.stopLoss - activeTrade.entryPrice;
          } else if (hitTp) {
            activeTrade.exitTime = currentCandle.time;
            activeTrade.exitPrice = activeTrade.takeProfit;
            activeTrade.result = TradeResult.win;
            activeTrade.pnlPoints = activeTrade.takeProfit - activeTrade.entryPrice;
          }
        } else {
          if (currentCandle.high >= activeTrade.stopLoss) hitSl = true;
          if (currentCandle.low <= activeTrade.takeProfit) hitTp = true;

          if (hitSl && hitTp) {
            activeTrade.exitTime = currentCandle.time;
            activeTrade.exitPrice = activeTrade.stopLoss;
            activeTrade.result = TradeResult.loss;
            activeTrade.pnlPoints = activeTrade.entryPrice - activeTrade.stopLoss;
          } else if (hitSl) {
            activeTrade.exitTime = currentCandle.time;
            activeTrade.exitPrice = activeTrade.stopLoss;
            activeTrade.result = TradeResult.loss;
            activeTrade.pnlPoints = activeTrade.entryPrice - activeTrade.stopLoss;
          } else if (hitTp) {
            activeTrade.exitTime = currentCandle.time;
            activeTrade.exitPrice = activeTrade.takeProfit;
            activeTrade.result = TradeResult.win;
            activeTrade.pnlPoints = activeTrade.entryPrice - activeTrade.takeProfit;
          }
        }
        if (activeTrade.result != TradeResult.open) {
          runningPoints += activeTrade.pnlPoints;
          equityCurve.add(runningPoints);
          if (runningPoints > peakPoints) peakPoints = runningPoints;
          double drawdown = peakPoints - runningPoints;
          if (drawdown > maxDrawdown) maxDrawdown = drawdown;

          trades.add(activeTrade);
          activeTrade = null;
        }
      }

      if (activeTrade == null && (signal.type == SignalType.buy || signal.type == SignalType.sell)) {
        activeTrade = Trade(
          entryTime: currentCandle.time,
          entryPrice: currentCandle.close,
          type: signal.type == SignalType.buy ? 'BUY' : 'SELL',
          stopLoss: signal.stopLoss,
          takeProfit: signal.takeProfit,
        );
      }
    }

    if (activeTrade != null) {
      final lastCandle = candles.last;
      activeTrade.exitTime = lastCandle.time;
      activeTrade.exitPrice = lastCandle.close;
      if (activeTrade.type == 'BUY') {
        activeTrade.pnlPoints = lastCandle.close - activeTrade.entryPrice;
      } else {
        activeTrade.pnlPoints = activeTrade.entryPrice - lastCandle.close;
      }
      activeTrade.result = activeTrade.pnlPoints >= 0 ? TradeResult.win : TradeResult.loss;
      runningPoints += activeTrade.pnlPoints;
      equityCurve.add(runningPoints);
      trades.add(activeTrade);
    }

    int wins = trades.where((t) => t.result == TradeResult.win).length;
    int losses = trades.where((t) => t.result == TradeResult.loss).length;
    int total = trades.length;
    double winRate = total > 0 ? (wins / total) * 100.0 : 0.0;

    double grossProfit = trades.where((t) => t.pnlPoints > 0).fold(0.0, (sum, t) => sum + t.pnlPoints);
    double grossLoss = trades.where((t) => t.pnlPoints < 0).fold(0.0, (sum, t) => sum + t.pnlPoints.abs());
    double profitFactor = grossLoss > 0 ? grossProfit / grossLoss : (grossProfit > 0 ? 99.9 : 0.0);

    return BacktestResult(
      trades: trades.reversed.toList(),
      totalTrades: total,
      wins: wins,
      losses: losses,
      winRate: winRate,
      profitFactor: profitFactor,
      maxDrawdownPoints: maxDrawdown,
      netPoints: runningPoints,
      equityCurve: equityCurve,
    );
  }
}


