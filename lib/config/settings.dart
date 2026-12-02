class AppSettings {
  static const String keyApiKey = 'twelve_data_api_key';
  static const String keySymbol = 'trading_symbol';
  static const String keyTimeframe = 'trading_timeframe';
  
  static const String keyFastEma = 'param_fast_ema';
  static const String keySlowEma = 'param_slow_ema';
  static const String keyTrendEma = 'param_trend_ema';
  static const String keyRsiPeriod = 'param_rsi_period';
  static const String keyRsiOverbought = 'param_rsi_overbought';
  static const String keyRsiOversold = 'param_rsi_oversold';
  static const String keyAtrPeriod = 'param_atr_period';
  static const String keyAtrSlMultiplier = 'param_atr_sl_mult';
  static const String keyAtrTpMultiplier = 'param_atr_tp_mult';
  static const String keyRiskPercent = 'param_risk_pct';
  static const String keyAutoRefresh = 'setting_auto_refresh';

  // Default values
  static const String defaultSymbol = 'XAU/USD';
  static const String defaultTimeframe = 'H1';
  static const int defaultFastEma = 9;
  static const int defaultSlowEma = 21;
  static const int defaultTrendEma = 200;
  static const int defaultRsiPeriod = 14;
  static const double defaultRsiOverbought = 70.0;
  static const double defaultRsiOversold = 30.0;
  static const int defaultAtrPeriod = 14;
  static const double defaultAtrSlMultiplier = 1.5;
  static const double defaultAtrTpMultiplier = 2.0;
  static const double defaultRiskPercent = 1.0;
  static const bool defaultAutoRefresh = false;
}
