import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api_service.dart';


class PasswordPage extends StatefulWidget {
  final ApiService api;
  const PasswordPage({super.key, required this.api});

  @override
  State<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends State<PasswordPage> {
  double _length = 16;

  String? _password;
  final List<String> _history = [];
  bool _loading = false;
  String? _error;

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await widget.api.generatePassword(length: _length.round());
      if (!mounted) return;
      setState(() {
        _password = p;
        _history.insert(0, p);
        if (_history.length > 5) _history.removeLast();
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Скопировано')));
  }

  (String, Color) get _strength {
    if (_length >= 24) return ('Очень надёжный', Colors.green);
    if (_length >= 16) return ('Надёжный', Colors.lightGreen);
    if (_length >= 12) return ('Средний', Colors.orange);
    return ('Слабый', Colors.red);
  }

  @override
  Widget build(BuildContext context) {
    final (label, color) = _strength;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Длина: ${_length.round()}',
                    style: Theme.of(context).textTheme.titleMedium),
                Slider(
                  value: _length,
                  min: 8,
                  max: 64,
                  divisions: 56,
                  label: _length.round().toString(),
                  onChanged: (v) => setState(() => _length = v),
                ),
                Row(children: [
                  Icon(Icons.shield, color: color),
                  const SizedBox(width: 8),
                  Text('Надёжность: $label', style: TextStyle(color: color)),
                ]),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _loading ? null : _generate,
          icon: const Icon(Icons.vpn_key),
          label: const Text('Сгенерировать'),
        ),
        const SizedBox(height: 12),
        if (_loading) const Center(child: CircularProgressIndicator()),
        if (_error != null)
          Text(_error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red)),
        if (_password != null && !_loading)
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: ListTile(
              title: SelectableText(
                _password!,
                style: const TextStyle(
                    fontFamily: 'monospace', fontSize: 18),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.copy),
                onPressed: () => _copy(_password!),
              ),
            ),
          ),
        if (_history.length > 1) ...[
          const SizedBox(height: 12),
          Text('Предыдущие', style: Theme.of(context).textTheme.titleSmall),
          ..._history.skip(1).map((p) => ListTile(
                dense: true,
                title: Text(p,
                    style: const TextStyle(fontFamily: 'monospace')),
                trailing: IconButton(
                  icon: const Icon(Icons.copy, size: 18),
                  onPressed: () => _copy(p),
                ),
              )),
        ],
      ],
    );
  }
}
