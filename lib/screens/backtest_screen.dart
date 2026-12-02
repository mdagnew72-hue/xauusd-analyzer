import 'package:flutter/material.dart';
import '../config/settings.dart';
import '../models/candle.dart';
import '../models/signal.dart';
import '../services/data_service.dart';
import '../services/storage_service.dart';
import '../analysis/signal_engine.dart';
import '../analysis/backtester.dart';

class BacktestScreen extends StatefulWidget {
  const BacktestScreen({super.key});

  @override
  State<BacktestScreen> createState() => _BacktestScreenState();
}

class _BacktestScreenState extends State<BacktestScreen> {
  bool _isLoading = false;
  String? _errorMessage;
  BacktestResult? _result;
  String _symbol = AppSettings.defaultSymbol;
  String _timeframe = AppSettings.defaultTimeframe;

  @override
  void initState() {
    super.initState();
    _runBacktest();
  }

  Future<void> _runBacktest() async {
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

      List<Candle> candles = await StorageService.loadCandlesCache(_symbol, _timeframe);
      if (candles.length < 100) {
        final apiKey = await StorageService.loadSettingString(AppSettings.keyApiKey) ?? '';
        candles = await DataService.fetchCandles(apiKey: apiKey, symbol: _symbol, timeframe: _timeframe, outputSize: 5000);
        await StorageService.saveCandlesCache(_symbol, _timeframe, candles);
      }

      final result = Backtester.run(candles: candles, symbol: _symbol, timeframe: _timeframe, params: params);
      setState(() => _result = result);
    } on ApiException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (e) {
      setState(() => _errorMessage = 'Backtest error: ${e.toString()}');
    } finally {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('$_symbol [$_timeframe] Backtest'),
        actions: [
          IconButton(icon: const Icon(Icons.play_arrow), onPressed: _isLoading ? null : _runBacktest),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_errorMessage!, style: const TextStyle(color: Colors.red))))
              : _result == null
                  ? const Center(child: Text('Press play to run backtest simulation.'))
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.amber.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.amber.withOpacity(0.5)),
                          ),
                          child: const Text('Note: Simulation uses closed candles with conservative SL-first collision handling.', style: TextStyle(fontSize: 12)),
                        ),
                        const SizedBox(height: 16),
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: 2.2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          children: [
                            _buildStatCard('Total Trades', '${_result!.totalTrades}', Icons.list_alt),
                            _buildStatCard('Win Rate', '${_result!.winRate.toStringAsFixed(1)}%', Icons.pie_chart),
                            _buildStatCard('Profit Factor', _result!.profitFactor.toStringAsFixed(2), Icons.trending_up),
                            _buildStatCard('Max Drawdown', '${_result!.maxDrawdownPoints.toStringAsFixed(1)} pts', Icons.trending_down),
                            _buildStatCard('Net Points', '${_result!.netPoints >= 0 ? '+' : ''}${_result!.netPoints.toStringAsFixed(1)} pts', Icons.attach_money, color: _result!.netPoints >= 0 ? Colors.green : Colors.red),
                            _buildStatCard('Win / Loss', '${_result!.wins}W / ${_result!.losses}L', Icons.check_circle),
                          ],
                        ),
                        const SizedBox(height: 24),
                        const Text('Trade History', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        if (_result!.trades.isEmpty)
                          const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No trades generated.')))
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _result!.trades.length,
                            itemBuilder: (context, index) {
                              final trade = _result!.trades[index];
                              final isWin = trade.pnlPoints >= 0;
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: (isWin ? Colors.green : Colors.red).withOpacity(0.2),
                                    child: Icon(isWin ? Icons.check : Icons.close, color: isWin ? Colors.green : Colors.red),
                                  ),
                                  title: Text('${trade.type} @ ${trade.entryPrice.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Text('Exit: ${trade.exitPrice?.toStringAsFixed(2) ?? 'Open'} | SL: ${trade.stopLoss.toStringAsFixed(2)} | TP: ${trade.takeProfit.toStringAsFixed(2)}'),
                                  trailing: Text('${trade.pnlPoints >= 0 ? '+' : ''}${trade.pnlPoints.toStringAsFixed(1)} pts', style: TextStyle(fontWeight: FontWeight.bold, color: isWin ? Colors.green : Colors.red)),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, {Color? color}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, color: color ?? Colors.amber, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

      setState(() => _isLoading = false);
    }
  }
