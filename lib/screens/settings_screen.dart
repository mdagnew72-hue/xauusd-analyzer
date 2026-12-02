import 'package:flutter/material.dart';
import '../config/settings.dart';
import '../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  const SettingsScreen({super.key, required this.onToggleTheme});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiKeyController = TextEditingController();
  String _symbol = AppSettings.defaultSymbol;
  String _timeframe = AppSettings.defaultTimeframe;

  final _fastEmaController = TextEditingController();
  final _slowEmaController = TextEditingController();
  final _trendEmaController = TextEditingController();
  final _rsiPeriodController = TextEditingController();
  final _rsiObController = TextEditingController();
  final _rsiOsController = TextEditingController();
  final _atrPeriodController = TextEditingController();
  final _atrSlController = TextEditingController();
  final _atrTpController = TextEditingController();
  final _riskController = TextEditingController();

  bool _isLoading = true;
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final apiKey = await StorageService.loadSettingString(AppSettings.keyApiKey) ?? '';
    _symbol = await StorageService.loadSettingString(AppSettings.keySymbol) ?? AppSettings.defaultSymbol;
    _timeframe = await StorageService.loadSettingString(AppSettings.keyTimeframe) ?? AppSettings.defaultTimeframe;

    setState(() {
      _apiKeyController.text = apiKey;
      _fastEmaController.text = '9';
      _slowEmaController.text = '21';
      _trendEmaController.text = '200';
      _rsiPeriodController.text = '14';
      _rsiObController.text = '70';
      _rsiOsController.text = '30';
      _atrPeriodController.text = '14';
      _atrSlController.text = '1.5';
      _atrTpController.text = '2.0';
      _riskController.text = '1.0';
      _isLoading = false;
    });
  }

  Future<void> _saveSettings() async {
    await StorageService.saveSettingString(AppSettings.keyApiKey, _apiKeyController.text.trim());
    await StorageService.saveSettingString(AppSettings.keySymbol, _symbol);
    await StorageService.saveSettingString(AppSettings.keyTimeframe, _timeframe);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Settings saved!')));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(icon: const Icon(Icons.brightness_6), onPressed: widget.onToggleTheme),
          IconButton(icon: const Icon(Icons.save), onPressed: _saveSettings),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _apiKeyController,
              obscureText: _obscureKey,
              decoration: InputDecoration(
                labelText: 'Twelve Data API Key',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(_obscureKey ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscureKey = !_obscureKey),
                ),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _symbol,
              decoration: const InputDecoration(labelText: 'Symbol', border: OutlineInputBorder()),
              items: ['XAU/USD', 'XAU/EUR', 'XAU/GBP', 'GC=F'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setState(() => _symbol = v!),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _timeframe,
              decoration: const InputDecoration(labelText: 'Timeframe', border: OutlineInputBorder()),
              items: ['M5', 'M15', 'H1', 'H4', '1D'].map((tf) => DropdownMenuItem(value: tf, child: Text(tf))).toList(),
              onChanged: (v) => setState(() => _timeframe = v!),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Save Settings'),
              onPressed: _saveSettings,
            ),
          ],
        ),
      ),
    );
  }
}
