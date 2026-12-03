import 'package:flutter/material.dart';
import 'api_service.dart';

class _Slot {
  String? text;
  String? sub;
  String? error;
  bool loading = false;
}


class InspirePage extends StatefulWidget {
  final ApiService api;
  const InspirePage({super.key, required this.api});

  @override
  State<InspirePage> createState() => _InspirePageState();
}

class _InspirePageState extends State<InspirePage> {
  final _quote = _Slot();
  final _fact = _Slot();
  final _joke = _Slot();

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _load(_Slot slot, Future<void> Function() job) async {
    setState(() {
      slot.loading = true;
      slot.error = null;
    });
    try {
      await job();
    } on ApiException catch (e) {
      slot.error = e.message;
    }
    if (mounted) setState(() => slot.loading = false);
  }

  Future<void> _loadQuote() => _load(_quote, () async {
        final q = await widget.api.getQuote();
        _quote.text = '«${q.text}»';
        _quote.sub = '— ${q.author}';
      });

  Future<void> _loadFact() => _load(_fact, () async {
        _fact.text = await widget.api.getFact();
      });

  Future<void> _loadJoke() => _load(_joke, () async {
        _joke.text = await widget.api.getJoke();
      });

  Future<void> _loadAll() =>
      Future.wait([_loadQuote(), _loadFact(), _loadJoke()]);

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _card(Icons.format_quote, 'Цитата', _quote, _loadQuote),
          _card(Icons.lightbulb, 'Интересный факт', _fact, _loadFact),
          _card(Icons.emoji_emotions, 'Шутка', _joke, _loadJoke),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _loadAll,
            icon: const Icon(Icons.casino),
            label: const Text('Обновить всё'),
          ),
        ],
      ),
    );
  }

  Widget _card(IconData icon, String title, _Slot s, VoidCallback onReload) {
    Widget body;
    if (s.loading) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(),
      );
    } else if (s.error != null) {
      body = Text(s.error!, style: const TextStyle(color: Colors.red));
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.text ?? '—', style: Theme.of(context).textTheme.bodyLarge),
          if (s.sub != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(s.sub!,
                  style: const TextStyle(fontStyle: FontStyle.italic)),
            ),
        ],
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(title,
                      style: Theme.of(context).textTheme.titleMedium)),
              IconButton(onPressed: onReload, icon: const Icon(Icons.refresh)),
            ]),
            body,
          ],
        ),
      ),
    );
  }
}
