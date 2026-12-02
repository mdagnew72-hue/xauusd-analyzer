import 'dart:async';
import 'package:flutter/material.dart';
import '../config/settings.dart';
import '../models/candle.dart';
import '../models/signal.dart';
import '../services/data_service.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../analysis/signal_engine.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _symbol = AppSettings.defaultSymbol;
  String _timeframe = AppSettings.defaultTimeframe;
  
  bool _isLoading = false;
  String? _errorMessage;

  List<Candle> _candles = [];
  Signal? _latestSignal;
  List<Signal> _signalHistory = [];

  bool _isAutoRefreshActive = false;
  Timer? _autoRefreshTimer;
  SignalEngineParameters _params = SignalEngineParameters.defaults;

  @override
  void initState() {
    super.initState();
    _loadSettingsAndData();
  }

import 'dart:async';
import 'package:flutter/material.dart';
import '../config/settings.dart';
import '../models/candle.dart';
import '../models/signal.dart';
import '../services/data_service.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../analysis/signal_engine.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _symbol = AppSettings.defaultSymbol;
  String _timeframe = AppSettings.defaultTimeframe;
  
  bool _isLoading = false;
  String? _errorMessage;

  List<Candle> _candles = [];
  Signal? _latestSignal;
  List<Signal> _signalHistory = [];

  bool _isAutoRefreshActive = false;
  Timer? _autoRefreshTimer;
  SignalEngineParameters _params = SignalEngineParameters.defaults;

  @override
  void initState() {
    super.initState();
    _loadSettingsAndData();
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSettingsAndData({bool forceRefresh = false}) async {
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

      _params = SignalEngineParameters(
        fastEma: fast, slowEma: slow, trendEma: trend,
        rsiPeriod: rsiP, rsiOverbought: rsiOb, rsiOversold: rsiOs,
        atrPeriod: atrP, atrSlMultiplier: atrSl, atrTpMultiplier: atrTp,
      );

      if (!forceRefresh) {
        final cached = await StorageService.loadCandlesCache(_symbol, _timeframe);
        if (cached.isNotEmpty) {
          _candles = cached;
          _computeSignal();
        }
      }

      final apiKey = await StorageService.loadSettingString(AppSettings.keyApiKey) ?? '';
      _candles = await DataService.fetchCandles(apiKey: apiKey, symbol: _symbol, timeframe: _timeframe);
      await StorageService.saveCandlesCache(_symbol, _timeframe, _candles);
      _computeSignal();

      _signalHistory = await StorageService.getSignalHistory();
    } on ApiException catch (e) {
      setState(() => _errorMessage = e.message);
      if (_candles.isEmpty) {
        final cached = await StorageService.loadCandlesCache(_symbol, _timeframe);
        if (cached.isNotEmpty) {
          _candles = cached;
          _computeSignal();
        }
      }
    } catch (e) {
      setState(() => _errorMessage = 'Unexpected error: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _computeSignal() {
    if (_candles.isEmpty) return;
    final signal = SignalEngine.analyze(candles: _candles, symbol: _symbol, timeframe: _timeframe, params: _params);
    setState(() => _latestSignal = signal);

    StorageService.addSignalHistory(signal).then((_) {
      StorageService.getSignalHistory().then((list) {
        if (mounted) setState(() => _signalHistory = list);
      });
    });

    if (signal.type == SignalType.buy || signal.type == SignalType.sell) {
      NotificationService.instance.showSignalNotification(
        title: 'New ${signal.type.name.toUpperCase()} Signal - ${signal.symbol} (${signal.timeframe})',
        body: 'Entry: ${signal.entryPrice.toStringAsFixed(2)} | SL: ${signal.stopLoss.toStringAsFixed(2)} | TP: ${signal.takeProfit.toStringAsFixed(2)}',
      );
    }
  }

  void _toggleAutoRefresh(bool active) {
    setState(() => _isAutoRefreshActive = active);
    _autoRefreshTimer?.cancel();
    if (active) {
      _autoRefreshTimer = Timer.periodic(const Duration(minutes: 1), (_) => _loadSettingsAndData(forceRefresh: true));
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('1-Minute Live Auto-Refresh Enabled')));
    }
  }

}

