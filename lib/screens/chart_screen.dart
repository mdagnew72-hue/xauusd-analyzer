import 'package:flutter/material.dart';
import '../config/settings.dart';
import '../models/candle.dart';
import '../models/signal.dart';
import '../services/data_service.dart';
import '../services/storage_service.dart';
import '../analysis/signal_engine.dart';
import '../analysis/indicators.dart';
import '../widgets/candle_chart.dart';

class ChartScreen extends StatefulWidget {
  const ChartScreen({super.key});

  @override
  State<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends State<ChartScreen> {
  String _symbol = AppSettings.defaultSymbol;
  String _timeframe = AppSettings.defaultTimeframe;
  bool _isLoading = false;
  String? _errorMessage;

  List<Candle> _candles = [];
  List<double?> _fastEmas = [];
  List<double?> _slowEmas = [];
  List<Signal> _historicalSignals = [];

  @override
  void initState() {
    super.initState();
    _loadChartData();
  }

  Future<void> _loadChartData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      _symbol = await StorageService.loadSettingString(AppSettings.keySymbol) ?? AppSettings.defaultSymbol;
      _timeframe = await StorageService.loadSettingString(AppSettings.keyTimeframe) ?? AppSettings.defaultTimeframe;

      final fast = await StorageService.loadSettingInt(AppSettings.keyFastEma) ?? AppSettings.defaultFastEma;
      final slow = await StorageService.loadSettingInt(AppSettings.keySlowEma) ?? AppSettings.defaultSlowEma;
      final trend = await StorageService.loadSettingInt(AppSettings.keyTrendEma) ?? AppSettings.defaultTrendEma;
      final rsiP = await StorageService.loadSettingInt(AppSettings.keyRsiPeriod) ?? AppSettings.defaultRsiPeriod;
      final rsiOb = await StorageService.loadSettingDouble(AppSettings.keyRsiOverbought) ?? AppSettings.defaultRsiOverbought;
      final rsiOs = await StorageService.loadSettingDouble(AppSettings.keyRsiOversold) ?? AppSettings.defaultRsiOversold;
      final atrP = await StorageService.loadSettingInt(AppSettings.keyAtrPeriod) ?? AppSettings.defaultAtrPeriod;
      final atrSl = await StorageService.loadSettingDouble(AppSettings.keyAtrSlMultiplier) ?? AppSettings.defaultAtrSlMultiplier;
      final atrTp = await StorageService.loadSettingDouble(AppSettings.keyAtrTpMultiplier) ?? AppSettings.defaultAtrTpMultiplier;

      final params = SignalEngineParameters(
        fastEma: fast, slowEma: slow, trendEma: trend,
        rsiPeriod: rsiP, rsiOverbought: rsiOb, rsiOversold: rsiOs,
        atrPeriod: atrP, atrSlMultiplier: atrSl, atrTpMultiplier: atrTp,
      );

      // Load cache
      _candles = await StorageService.loadCandlesCache(_symbol, _timeframe);
      if (_candles.isEmpty) {
        final apiKey = await StorageService.loadSettingString(AppSettings.keyApiKey) ?? '';
        _candles = await DataService.fetchCandles(apiKey: apiKey, symbol: _symbol, timeframe: _timeframe);
        await StorageService.saveCandlesCache(_symbol, _timeframe, _candles);
      }

      _fastEmas = Indicators.calculateEma(_candles, fast);
      _slowEmas = Indicators.calculateEma(_candles, slow);

      // Compute historical signals bar-by-bar for chart arrows
      List<Signal> computedSignals = [];
      for (int i = 50; i < _candles.length; i++) {
        final subSlice = _candles.sublist(0, i + 1);
        final sig = SignalEngine.analyze(candles: subSlice, symbol: _symbol, timeframe: _timeframe, params: params);
        if (sig.type == SignalType.buy || sig.type == SignalType.sell) {
          computedSignals.add(sig);
        }
      }
      _historicalSignals = computedSignals;

    } on ApiException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (e) {
      setState(() => _errorMessage = 'Error loading chart: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('$_symbol [$_timeframe] Chart'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadChartData,
          ),
        ],
      ),
      body: _isLoading && _candles.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null && _candles.isEmpty
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_errorMessage!, style: const TextStyle(color: Colors.red))))
              : Column(
                  children: [
                    if (_errorMessage != null)
                      Container(
                        padding: const EdgeInsets.all(8),
                        color: Colors.red.withOpacity(0.2),
                        child: Text(_errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                      ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: CandleChart(
                          candles: _candles,
                          fastEma: _fastEmas,
                          slowEma: _slowEmas,
                          signals: _historicalSignals,
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
