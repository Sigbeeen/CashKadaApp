import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';

class SendTab extends StatefulWidget {
  const SendTab({super.key, required this.data, required this.done});

  final Map<String, dynamic> data;
  final Future<void> Function(String message) done;

  @override
  State<SendTab> createState() => _SendTabState();
}

class _SendTabState extends State<SendTab> {
  final mobile = TextEditingController();
  final amount = TextEditingController();
  final note = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    mobile.dispose();
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> review() async {
    final value = double.tryParse(amount.text.trim()) ?? 0;
    if (mobile.text.trim().isEmpty || value <= 0) {
      showMessage(context, 'Enter a mobile number and an amount.');
      return;
    }
    final ok = await confirmDialog(context, 'Review transfer', {
      'To': '+63 ${mobile.text.trim()}',
      'Amount': peso(value),
      if (note.text.trim().isNotEmpty) 'Note': note.text.trim(),
    });
    if (!ok || !mounted) return;
    setState(() => busy = true);
    try {
      await Api.post('send', {
        'mobile': mobile.text,
        'amount': amount.text,
        'note': note.text,
      });
      await widget.done('Money sent.');
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('SEND MONEY',
                  style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                      color: muted)),
              const SizedBox(height: 10),
              Text('Available balance: ${peso(widget.data['user']['balance'])}',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
            ]),
          ),
          const SizedBox(height: 22),
          TextField(
              controller: mobile,
              keyboardType: TextInputType.phone,
              decoration: fieldStyle('9171234567',
                  label: 'Recipient mobile number', prefix: '+63 ')),
          const SizedBox(height: 16),
          TextField(
              controller: amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: fieldStyle('0.00', label: 'Amount', prefix: '₱ ')),
          const SizedBox(height: 16),
          TextField(
              controller: note,
              maxLength: 100,
              decoration: fieldStyle('Note (optional)')),
          const SizedBox(height: 10),
          PrimaryButton('→  Review transfer', busy: busy, onPressed: review),
        ],
      );
}
