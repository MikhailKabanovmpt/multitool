import 'package:flutter/material.dart';
import 'api_service.dart';
import 'inspire_page.dart';
import 'monitor_page.dart';
import 'password_page.dart';

void main() {
  runApp(const MultitoolApp());
}

class MultitoolApp extends StatelessWidget {
  const MultitoolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Мультитул',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _api = ApiService();
  int _index = 0;
  late final List<Widget> _pages;

  static const _titles = [
    'Курсы валют',
    'Криптовалюты',
    'Генератор паролей',
    'Цитаты и факты',
  ];

  @override
  void initState() {
    super.initState();
    _pages = [
     
      MonitorPage(
        initialIds: const ['USD_EUR', 'EUR_USD', 'GBP_EUR', 'EUR_PLN', 'USD_JPY'],
        fetch: _api.getExchangeRate,
        titleOf: (id) => id.replaceAll('_', ' → '),
        formatValue: (v) => v.toStringAsFixed(4),
        normalize: (s) {
          final id = s.toUpperCase().replaceAll(RegExp(r'[^A-Z]+'), '_');
          return RegExp(r'^[A-Z]{3}_[A-Z]{3}$').hasMatch(id) ? id : null;
        },
        converted: (id, v, amount) {
          final p = id.split('_');
          return '${fmtNum(amount)} ${p[0]} = ${(amount * v).toStringAsFixed(2)} ${p[1]}';
        },
        amountLabel: 'Сумма',
        addTitle: 'Добавить пару',
        addHint: 'Например: USD EUR',
      ),
      
      MonitorPage(
        initialIds: const ['BTCUSDT', 'ETHUSDT', 'SOLUSDT', 'DOGEUSDT'],
        fetch: _api.getCryptoPrice,
        titleOf: (id) => id.endsWith('USDT')
            ? '${id.substring(0, id.length - 4)} / USDT'
            : id,
        formatValue: (v) =>
            '\$${v >= 1 ? v.toStringAsFixed(2) : v.toStringAsFixed(6)}',
        normalize: (s) {
          var id = s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
          if (id.isEmpty) return null;
          if (!id.endsWith('USDT') && id.length <= 5) id = '${id}USDT';
          return id.length >= 5 && id.length <= 14 ? id : null;
        },
        converted: (id, v, amount) {
          final coin = id.endsWith('USDT') ? id.substring(0, id.length - 4) : id;
          return '${fmtNum(amount)} $coin = ${(amount * v).toStringAsFixed(2)} USDT';
        },
        amountLabel: 'Количество',
        addTitle: 'Добавить монету',
        addHint: 'Например: XRP или ADAUSDT',
      ),
     
      PasswordPage(api: _api),
      
      InspirePage(api: _api),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.currency_exchange), label: 'Валюты'),
          NavigationDestination(
              icon: Icon(Icons.currency_bitcoin), label: 'Крипто'),
          NavigationDestination(icon: Icon(Icons.vpn_key), label: 'Пароли'),
          NavigationDestination(
              icon: Icon(Icons.auto_awesome), label: 'Идеи'),
        ],
      ),
    );
  }
}
