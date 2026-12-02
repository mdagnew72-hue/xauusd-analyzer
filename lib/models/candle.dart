class Candle {
  final DateTime time;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;

  Candle({
    required this.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  factory Candle.fromJson(Map<String, dynamic> json) {
    // Twelve Data JSON format: {"datetime": "2023-10-27 15:00:00", "open": "1985.50", ...}
    final timeStr = json['datetime'] as String;
    DateTime parsedTime;
    if (timeStr.length == 10) {
      // Daily format "YYYY-MM-DD"
      parsedTime = DateTime.parse('$timeStr 00:00:00');
    } else {
      parsedTime = DateTime.parse(timeStr.replaceFirst(' ', 'T'));
    }

    return Candle(
      time: parsedTime.toUtc(),
      open: double.parse(json['open'].toString()),
      high: double.parse(json['high'].toString()),
      low: double.parse(json['low'].toString()),
      close: double.parse(json['close'].toString()),
      volume: json['volume'] != null ? double.parse(json['volume'].toString()) : 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'datetime': time.toIso8601String(),
        'open': open,
        'high': high,
        'low': low,
        'close': close,
        'volume': volume,
      };

  factory Candle.fromCacheJson(Map<String, dynamic> json) {
    return Candle(
      time: DateTime.parse(json['datetime'] as String).toUtc(),
      open: (json['open'] as num).toDouble(),
      high: (json['high'] as num).toDouble(),
      low: (json['low'] as num).toDouble(),
      close: (json['close'] as num).toDouble(),
      volume: (json['volume'] as num).toDouble(),
    );
  }
}
