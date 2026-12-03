import 'dart:async';
import 'package:flutter/material.dart';
import 'api_service.dart';

String fmtNum(double n) =>
    n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toString();


class MonitorPage extends StatefulWidget {
  final List<String> initialIds;
  final Future<double> Function(String id) fetch;
  final String Function(String id) titleOf;
  final String Function(double value) formatValue;
  final String? Function(String input) normalize;
  final String Function(String id, double value, double amount) converted;
  final String amountLabel;
  final String addTitle;
  final String addHint;

  const MonitorPage({
    super.key,
    required this.initialIds,
    required this.fetch,
    required this.titleOf,
    required this.formatValue,
    required this.normalize,
    required this.converted,
    required this.amountLabel,
    required this.addTitle,
    required this.addHint,
  });

  @override
  State<MonitorPage> createState() => _MonitorPageState();
}

class _MonitorPageState extends State<MonitorPage> {
  late final List<String> _ids = [...widget.initialIds];
  final Map<String, double> _values = {};
  final Map<String, double> _prev = {};
  final Map<String, String> _errors = {};
  final _amount = TextEditingController(text: '1');

  Timer? _timer;
  bool _auto = false;
  bool _loading = false;
  DateTime? _updated;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _amount.dispose();
    super.dispose();
  }

  double get _amountValue =>
      double.tryParse(_amount.text.replaceAll(',', '.')) ?? 1;

  Future<void> _loadOne(String id) async {
    try {
      final v = await widget.fetch(id);
      final old = _values[id];
      if (old != null) _prev[id] = old;
      _values[id] = v;
      _errors.remove(id);
    } on ApiException catch (e) {
      _errors[id] = e.message;
    }
  }

  Future<void> _refresh() async {
    if (_loading) return;
    setState(() => _loading = true);
    await Future.wait(_ids.toList().map(_loadOne));
    if (!mounted) return;
    setState(() {
      _loading = false;
      _updated = DateTime.now();
    });
  }

  void _setAuto(bool v) {
    setState(() => _auto = v);
    _timer?.cancel();
    if (v) {
      _timer = Timer.periodic(const Duration(seconds: 60), (_) => _refresh());
    }
  }

  Future<void> _add() async {
    final controller = TextEditingController();
    final input = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.addTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: widget.addHint),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: const Text('Добавить')),
        ],
      ),
    );
    if (input == null || input.trim().isEmpty || !mounted) return;
    final id = widget.normalize(input);
    if (id == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Неверный формат')));
      return;
    }
    if (_ids.contains(id)) return;
    setState(() => _ids.add(id));
    await _loadOne(id);
    if (mounted) setState(() {});
  }

  String _time(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}:'
      '${t.second.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              children: [
                SizedBox(
                  width: 130,
                  child: TextField(
                    controller: _amount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: widget.amountLabel,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const Spacer(),
                const Text('Авто (60 с)'),
                Switch(value: _auto, onChanged: _setAuto),
                IconButton(
                  tooltip: 'Обновить',
                  onPressed: _loading ? null : _refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_updated != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Обновлено: ${_time(_updated!)}',
                  style: Theme.of(context).textTheme.bodySmall),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: _ids.length,
              itemBuilder: (context, i) => _tile(_ids[i]),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: Text(widget.addTitle),
      ),
    );
  }

  Widget _tile(String id) {
    final v = _values[id];
    final err = _errors[id];
    final prev = _prev[id];

    Widget subtitle;
    if (err != null && v == null) {
      subtitle = Text(err, style: const TextStyle(color: Colors.red));
    } else if (v == null) {
      subtitle = const Text('Загрузка...');
    } else {
      String change = 'первое значение';
      Color color = Colors.grey;
      IconData icon = Icons.remove;
      if (prev != null && prev != 0) {
        final pct = (v - prev) / prev * 100;
        if (pct > 0) {
          icon = Icons.arrow_upward;
          color = Colors.green;
        } else if (pct < 0) {
          icon = Icons.arrow_downward;
          color = Colors.red;
        }
        change = '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(3)}%';
      }
      subtitle = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.converted(id, v, _amountValue)),
          Row(children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(change, style: TextStyle(color: color)),
          ]),
          if (err != null)
            Text('Ошибка обновления: $err',
                style: const TextStyle(color: Colors.red, fontSize: 12)),
        ],
      );
    }

    return Dismissible(
      key: ValueKey(id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => setState(() {
        _ids.remove(id);
        _values.remove(id);
        _prev.remove(id);
        _errors.remove(id);
      }),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: ListTile(
          title: Text(widget.titleOf(id)),
          subtitle: subtitle,
          trailing: Text(
            v != null ? widget.formatValue(v) : '—',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
      ),
    );
  }
}
