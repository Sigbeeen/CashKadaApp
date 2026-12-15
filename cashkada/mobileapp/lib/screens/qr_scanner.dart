import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../api.dart';
import '../theme.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key, required this.done});

  final Future<void> Function(String message) done;

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  Map<String, dynamic>? payment;
  bool busy = false;
  bool paused = false;
  String? error;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> onDetect(BarcodeCapture capture) async {
    if (busy || paused || payment != null) return;
    final values = capture.barcodes
        .map((barcode) => barcode.rawValue)
        .whereType<String>()
        .toList();
    if (values.isEmpty) return;
    final raw = values.first;

    setState(() {
      busy = true;
      paused = true;
      error = null;
    });
    try {
      await controller.stop();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> ||
          decoded['format'] != 'cashkada.payment.v1' ||
          decoded['transaction_id'] is! String) {
        throw const FormatException('This is not a CashKada payment QR.');
      }
      final verified = await Api.post('payment_request_validate', {
        'transaction_id': decoded['transaction_id'],
      });
      if (!mounted) return;
      setState(() => payment = verified);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } on FormatException catch (e) {
      if (mounted) {
        setState(
          () => error = e.message.isEmpty ? 'Invalid QR data.' : e.message,
        );
      }
    } on Exception catch (e) {
      if (mounted) setState(() => error = 'Could not verify this QR: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> scanAgain() async {
    setState(() {
      error = null;
      paused = false;
      payment = null;
    });
    await controller.start();
  }

  Future<void> confirmPayment() async {
    final details = payment;
    if (details == null || busy) return;
    final ok = await confirmDialog(context, 'Confirm demo payment', {
      'Provider': '${details['provider']}',
      'Category': '${details['category']}',
      'Reference': '${details['reference_no']}',
      'Amount': peso(details['amount']),
      'Transaction ID': '${details['transaction_id']}',
      'Status': '${details['status']}',
      'Payment type':
          'Simulated CashKada wallet debit — no real payment gateway',
    });
    if (!ok || !mounted) return;
    setState(() => busy = true);
    try {
      await Api.post('payment_request_confirm', {
        'transaction_id': details['transaction_id'],
      });
      if (!mounted) return;
      Navigator.pop(context);
      await widget.done('Demo QR payment confirmed and added to history.');
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget paymentDetails(Map<String, dynamic> details) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'VERIFIED BY CASHKADA SERVER',
          style: TextStyle(
            color: green,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        sectionTitle('Review payment'),
        Text('Provider: ${details['provider']}'),
        Text('Category: ${details['category']}'),
        Text('Reference: ${details['reference_no']}'),
        Text('Amount: ${peso(details['amount'])}'),
        Text('Transaction ID: ${details['transaction_id']}'),
        Text('Status: ${details['status']}'),
        const SizedBox(height: 12),
        const Text(
          'This is a simulated demo payment. Confirming will debit this CashKada account; scanning by itself does not move money.',
          style: TextStyle(color: muted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          'Confirm demo payment',
          busy: busy,
          onPressed: confirmPayment,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scan payment QR')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Point the camera at a CashKada payment QR. The server will check its status and details before asking you to confirm.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 14),
        if (payment == null)
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 340,
              child: MobileScanner(controller: controller, onDetect: onDetect),
            ),
          )
        else
          paymentDetails(payment!),
        if (busy) const LinearProgressIndicator(),
        if (error != null) ...[
          const SizedBox(height: 12),
          Text(error!, style: const TextStyle(color: Colors.red)),
          OutlinedButton.icon(
            onPressed: busy ? null : scanAgain,
            icon: const Icon(Icons.refresh),
            label: const Text('Scan another QR'),
          ),
        ],
        if (payment != null)
          TextButton(
            onPressed: busy ? null : scanAgain,
            child: const Text('Cancel and scan another QR'),
          ),
      ],
    ),
  );
}
