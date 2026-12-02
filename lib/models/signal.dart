enum SignalType { buy, sell, wait }

class Signal {
  final SignalType type;
  final double entryPrice;
  final double stopLoss;
  final double takeProfit;
  final String reason;
  final DateTime time;
  final String symbol;
  final String timeframe;

  Signal({
    required this.type,
    required this.entryPrice,
    required this.stopLoss,
    required this.takeProfit,
    required this.reason,
    required this.time,
    required this.symbol,
    required this.timeframe,
  });

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'entryPrice': entryPrice,
        'stopLoss': stopLoss,
        'takeProfit': takeProfit,
        'reason': reason,
        'time': time.toIso8601String(),
        'symbol': symbol,
        'timeframe': timeframe,
      };

  factory Signal.fromJson(Map<String, dynamic> json) {
    return Signal(
      type: SignalType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => SignalType.wait,
      ),
      entryPrice: (json['entryPrice'] as num).toDouble(),
      stopLoss: (json['stopLoss'] as num).toDouble(),
      takeProfit: (json['takeProfit'] as num).toDouble(),
      reason: json['reason'] as String,
      time: DateTime.parse(json['time'] as String).toUtc(),
      symbol: json['symbol'] as String,
      timeframe: json['timeframe'] as String,
    );
  }
}
