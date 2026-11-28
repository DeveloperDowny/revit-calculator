import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'calculator.dart';

void main() {
  runApp(const RevitApp());
}

const _seed = Color(0xFF1E63D6); // blue, matches the app icon

class RevitApp extends StatelessWidget {
  const RevitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Revit Calculator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _seed),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seed,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const CalculatorScreen(),
    );
  }
}

/// Saves past calculations on the phone. Only the history is kept;
/// the input boxes always start empty when the app opens.
class HistoryStore {
  static const _key = 'history';
  static const _max = 100;

  static Future<List<RevitResult>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? const [];
    final out = <RevitResult>[];
    for (final s in raw) {
      try {
        out.add(RevitResult.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {
        // Skip a damaged entry rather than lose the whole list.
      }
    }
    return out;
  }

  static Future<void> save(List<RevitResult> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      items.take(_max).map((e) => jsonEncode(e.toJson())).toList(),
    );
  }
}

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final _grossCtrl = TextEditingController();
  final _itemCtrl = TextEditingController();
  final _revitCtrl = TextEditingController(text: fmt(defaultRevitPerGross));

  String? _grossError;
  String? _itemError;
  String? _revitError;

  RevitResult? _result;
  List<RevitResult> _history = [];

  @override
  void initState() {
    super.initState();
    HistoryStore.load().then((h) {
      if (mounted) setState(() => _history = h);
    });
  }

  @override
  void dispose() {
    _grossCtrl.dispose();
    _itemCtrl.dispose();
    _revitCtrl.dispose();
    super.dispose();
  }

  void _calculate() {
    FocusScope.of(context).unfocus();
    final gross = parsePositive(_grossCtrl.text);
    final item = parsePositive(_itemCtrl.text);
    final revit = parsePositive(_revitCtrl.text);
    const msg = 'Please enter a number bigger than 0';

    setState(() {
      _grossError = gross == null ? msg : null;
      _itemError = item == null ? msg : null;
      _revitError = revit == null ? msg : null;
    });
    if (gross == null || item == null || revit == null) {
      setState(() => _result = null);
      return;
    }

    final r = calculateRevit(
      grossWeightG: gross,
      itemWeightKg: item,
      revitPerGrossG: revit,
    );
    setState(() {
      _result = r;
      _history = [r, ..._history];
    });
    HistoryStore.save(_history);
  }

  void _clear() {
    FocusScope.of(context).unfocus();
    setState(() {
      _grossCtrl.clear();
      _itemCtrl.clear();
      _revitCtrl.text = fmt(defaultRevitPerGross);
      _grossError = _itemError = _revitError = null;
      _result = null;
    });
  }

  Future<void> _openHistory() async {
    final updated = await Navigator.of(context).push<List<RevitResult>>(
      MaterialPageRoute(builder: (_) => HistoryScreen(items: _history)),
    );
    if (updated != null && mounted) setState(() => _history = updated);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Revit Calculator'),
        actions: [
          IconButton(
            tooltip: 'History',
            icon: const Icon(Icons.history),
            onPressed: _openHistory,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _Display(result: _result),
            const SizedBox(height: 24),
            _NumberField(
              controller: _grossCtrl,
              label: 'Weight of 1 gross (g)',
              hint: 'e.g. 118',
              error: _grossError,
            ),
            const SizedBox(height: 16),
            _NumberField(
              controller: _itemCtrl,
              label: 'Weight of item (kg)',
              hint: 'e.g. 25',
              error: _itemError,
            ),
            const SizedBox(height: 16),
            _NumberField(
              controller: _revitCtrl,
              label: 'Revit per gross (g)',
              helper: 'Normally 4 g. Goes back to 4 when the app reopens.',
              error: _revitError,
              onSubmitted: (_) => _calculate(),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 64,
                    child: OutlinedButton(
                      onPressed: _clear,
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text('Clear', style: TextStyle(fontSize: 20)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 64,
                    child: FilledButton(
                      onPressed: _calculate,
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text(
                        '=  Calculate',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The calculator "screen" at the top showing the answer.
class _Display extends StatelessWidget {
  const _Display({required this.result});

  final RevitResult? result;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final r = result;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'Revit needed',
            style: TextStyle(fontSize: 16, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              r == null ? '0 g' : '${fmt(r.revitG)} g',
              key: const Key('result'),
              style: TextStyle(
                fontSize: 52,
                fontWeight: FontWeight.w500,
                color: cs.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            r == null
                ? 'Fill in the boxes, then tap Calculate'
                : '${fmt(r.revitG / 1000)} kg  ·  ${fmt(r.gross)} gross',
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 16, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    this.hint,
    this.helper,
    this.error,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? helper;
  final String? error;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      textInputAction:
          onSubmitted == null ? TextInputAction.next : TextInputAction.done,
      onSubmitted: onSubmitted,
      style: const TextStyle(fontSize: 22),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        helperMaxLines: 2,
        errorText: error,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.items});

  final List<RevitResult> items;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late List<RevitResult> _items = List.of(widget.items);

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear history?'),
        content: const Text('All past calculations will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) {
      setState(() => _items = []);
      await HistoryStore.save(_items);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return PopScope<List<RevitResult>>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_items);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('History'),
          actions: [
            if (_items.isNotEmpty)
              IconButton(
                tooltip: 'Clear history',
                icon: const Icon(Icons.delete_outline),
                onPressed: _clearAll,
              ),
          ],
        ),
        body: _items.isEmpty
            ? Center(
                child: Text(
                  'No calculations yet',
                  style: TextStyle(fontSize: 18, color: cs.onSurfaceVariant),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final r = _items[i];
                  return ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    title: Text(
                      '${fmt(r.revitG)} g Revit',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${fmt(r.itemWeightKg)} kg item  ·  '
                      '${fmt(r.grossWeightG)} g per gross  ·  '
                      '${fmt(r.revitPerGrossG)} g Revit per gross\n'
                      '${_when(r.time)}',
                      style: const TextStyle(fontSize: 14, height: 1.4),
                    ),
                    isThreeLine: true,
                  );
                },
              ),
      ),
    );
  }

  static String _when(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${t.day} ${months[t.month - 1]} ${t.year}, '
        '${two(t.hour)}:${two(t.minute)}';
  }
}
