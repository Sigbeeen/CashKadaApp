import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';
import 'qr_code.dart';
import 'qr_scanner.dart';

const paymentTypes = <String, (Color, Color)>{
  'Mobile Load': (Color(0xFF16794C), Color(0xFFE5F4E9)),
  'Bill Payment': (Color(0xFFC0764A), Color(0xFFFDF0E6)),
  'Online Shopping': (Color(0xFF7562A8), Color(0xFFEFEDFA)),
  'QR Payment': (Color(0xFFA8872B), Color(0xFFF9F2D9)),
  'Government Services': (Color(0xFF47789A), Color(0xFFE5F0F7)),
  'Other Services': (Color(0xFFA85670), Color(0xFFFAEAEE)),
};

class PayTab extends StatefulWidget {
  const PayTab({
    super.key,
    required this.data,
    required this.initialType,
    required this.done,
  });

  final Map<String, dynamic> data;
  final String initialType;
  final Future<void> Function(String message) done;

  @override
  State<PayTab> createState() => _PayTabState();
}

class _PayTabState extends State<PayTab> {
  final reference = TextEditingController();
  final amount = TextEditingController();
  late String type = widget.initialType;
  int? providerId;
  bool busy = false;

  @override
  void dispose() {
    reference.dispose();
    amount.dispose();
    super.dispose();
  }

  List get providers => (widget.data['providers'] as List)
      .where((p) => p['category'] == type)
      .toList();

  Future<void> review() async {
    final value = double.tryParse(amount.text.trim()) ?? 0;
    if (reference.text.trim().isEmpty || providerId == null || value <= 0) {
      showMessage(context, 'Complete all payment details.');
      return;
    }
    final provider = providers.firstWhere(
      (p) => int.parse('${p['id']}') == providerId,
    );
    final ok = await confirmDialog(context, 'Review payment', {
      'Type': type,
      'Provider': provider['name'],
      'Reference': reference.text.trim(),
      'Amount': peso(value),
    });
    if (!ok || !mounted) return;
    setState(() => busy = true);
    try {
      await Api.post('pay', {
        'provider_id': providerId,
        'reference_no': reference.text,
        'amount': amount.text,
      });
      await widget.done('Payment completed.');
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> generateQr() async {
    final value = double.tryParse(amount.text.trim()) ?? 0;
    if (reference.text.trim().isEmpty || providerId == null || value <= 0) {
      showMessage(context, 'Complete all payment details.');
      return;
    }
    final provider = providers.firstWhere(
      (p) => int.parse('${p['id']}') == providerId,
    );
    final ok = await confirmDialog(context, 'Create payment QR', {
      'Type': type,
      'Provider': provider['name'],
      'Reference': reference.text.trim(),
      'Amount': peso(value),
      'Note':
          'This creates a simulated demo request. A different CashKada account must scan and confirm it.',
    });
    if (!ok || !mounted) return;
    setState(() => busy = true);
    try {
      final request = await Api.post('payment_request_create', {
        'provider_id': providerId,
        'reference_no': reference.text.trim(),
        'amount': amount.text.trim(),
      });
      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(builder: (_) => QrCodeScreen(request: request)),
      );
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> scanQr() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => QrScannerScreen(done: widget.done),
      ),
    );
  }

  Widget typeCard(String name) {
    final (color, pale) = paymentTypes[name]!;
    final selected = name == type;
    return Expanded(
      child: AppCard(
        color: selected ? const Color(0xFFF5FCF6) : Colors.white,
        borderColor: selected ? green : line,
        padding: const EdgeInsets.all(10),
        onTap: () => setState(() {
          type = name;
          providerId = null;
        }),
        child: SizedBox(
          height: 78,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconBox(iconFor(name), color: color, background: pale),
                  const Spacer(),
                  if (selected) const Icon(Icons.check_circle, color: green),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget label(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
  );

  @override
  Widget build(BuildContext context) {
    final names = paymentTypes.keys.toList();
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'STEP 01',
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w700,
            color: muted,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Select payment type',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < names.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                typeCard(names[i]),
                const SizedBox(width: 12),
                typeCard(names[i + 1]),
              ],
            ),
          ),
        const AppCard(
          child: Row(
            children: [
              Icon(Icons.verified_user_outlined, color: green),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Check your details before you confirm.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PAYMENT DETAILS',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700,
                  color: muted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                type,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              label(
                type == 'Mobile Load'
                    ? 'Mobile number'
                    : 'Account / reference number',
              ),
              TextField(
                controller: reference,
                maxLength: 50,
                decoration: fieldStyle('Enter your payment reference'),
              ),
              label('Service provider'),
              InputDecorator(
                decoration: fieldStyle(''),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    isExpanded: true,
                    isDense: true,
                    value: providerId,
                    hint: const Text('Select service provider'),
                    items: [
                      for (final p in providers)
                        DropdownMenuItem(
                          value: int.parse('${p['id']}'),
                          child: Text(p['name']),
                        ),
                    ],
                    onChanged: (v) => setState(() => providerId = v),
                  ),
                ),
              ),
              label('Amount'),
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: fieldStyle('0.00', prefix: '₱ '),
              ),
              const SizedBox(height: 20),
              PrimaryButton('Review & pay now', busy: busy, onPressed: review),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: busy ? null : generateQr,
                icon: const Icon(Icons.qr_code_2),
                label: const Text('Generate payment QR'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: busy ? null : scanQr,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Scan payment QR'),
              ),
              const SizedBox(height: 10),
              const Text(
                'QR payments are simulated demo transactions. Scanning alone never confirms a payment.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
