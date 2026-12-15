import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';
import 'history.dart';
import 'home.dart';
import 'login.dart';
import 'pay.dart';
import 'qr_scanner.dart';
import 'send.dart';
import 'wallet.dart';

/// Header, bottom navigation and the data shared by all five tabs.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  Map<String, dynamic>? data;
  String? error;
  int tab = 0;
  String payType = 'Mobile Load';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final result = await Api.get('dashboard');
      if (mounted) {
        setState(() {
          data = result;
          error = null;
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.unauthorized) {
        await toLogin();
      } else if (data == null) {
        setState(() => error = e.message);
      } else {
        showMessage(context, e.message);
      }
    }
  }

  Future<void> toLogin() async {
    await Api.saveToken(null);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Future<void> logout() async {
    try {
      await Api.post('logout');
    } on ApiException {
      // Log out on the phone even if the server cannot be reached.
    }
    await toLogin();
  }

  void open(int index, [String? type]) => setState(() {
    tab = index;
    if (type != null) payType = type;
  });

  Future<void> scanQr() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => QrScannerScreen(done: done)),
    );
  }

  /// Called after a payment or transfer succeeds.
  Future<void> done(String message) async {
    await load();
    if (!mounted) return;
    showMessage(context, message);
    open(3);
  }

  Widget page() {
    final d = data!;
    return switch (tab) {
      0 => HomeTab(data: d, open: open, scan: scanQr),
      1 => PayTab(
        key: ValueKey(payType),
        data: d,
        initialType: payType,
        done: done,
      ),
      2 => SendTab(data: d, done: done),
      3 => HistoryTab(data: d),
      _ => WalletTab(data: d),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(18, 6, 8, 6),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/cashkada_mark.png',
                    width: 52,
                    height: 44,
                    fit: BoxFit.contain,
                    semanticLabel: 'CashKada logo',
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'cashkada',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                        Text(
                          'Safe. Fast. Convenient.',
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: paleGreen,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Live',
                      style: TextStyle(
                        color: green,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Log out',
                    onPressed: logout,
                    icon: const Icon(Icons.logout, color: muted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: data == null
                  ? Center(
                      child: error == null
                          ? const CircularProgressIndicator()
                          : Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(error!, textAlign: TextAlign.center),
                                  TextButton(
                                    onPressed: load,
                                    child: const Text('Try again'),
                                  ),
                                ],
                              ),
                            ),
                    )
                  : RefreshIndicator(onRefresh: load, child: page()),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: paleGreen,
        selectedIndex: tab,
        onDestinationSelected: open,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Pay'),
          NavigationDestination(icon: Icon(Icons.send), label: 'Send'),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet),
            label: 'Wallet',
          ),
        ],
      ),
    );
  }
}
