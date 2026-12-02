enum TradeResult { win, loss, open }

class Trade {
  final DateTime entryTime;
  final double entryPrice;
  final String type; // 'BUY' or 'SELL'
  final double stopLoss;
  final double takeProfit;
  
  DateTime? exitTime;
  double? exitPrice;
  TradeResult result;
  double pnlPoints;

  Trade({
    required this.entryTime,
    required this.entryPrice,
    required this.type,
    required this.stopLoss,
    required this.takeProfit,
    this.exitTime,
    this.exitPrice,
    this.result = TradeResult.open,
    this.pnlPoints = 0.0,
  });

  Map<String, dynamic> toJson() => {
        'entryTime': entryTime.toIso8601String(),
        'entryPrice': entryPrice,
        'type': type,
        'stopLoss': stopLoss,
        'takeProfit': takeProfit,
        'exitTime': exitTime?.toIso8601String(),
        'exitPrice': exitPrice,
        'result': result.name,
        'pnlPoints': pnlPoints,
      };

  factory Trade.fromJson(Map<String, dynamic> json) {
    return Trade(
      entryTime: DateTime.parse(json['entryTime'] as String),
      entryPrice: (json['entryPrice'] as num).toDouble(),
      type: json['type'] as String,
      stopLoss: (json['stopLoss'] as num).toDouble(),
      takeProfit: (json['takeProfit'] as num).toDouble(),
      exitTime: json['exitTime'] != null ? DateTime.parse(json['exitTime'] as String) : null,
      exitPrice: json['exitPrice'] != null ? (json['exitPrice'] as num).toDouble() : null,
      result: TradeResult.values.firstWhere(
        (e) => e.name == json['result'],
        orElse: () => TradeResult.open,
      ),
      pnlPoints: (json['pnlPoints'] as num).toDouble(),
    );
  }
}
