import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../theme.dart';

class QrCodeScreen extends StatefulWidget {
  const QrCodeScreen({super.key, required this.request});

  final Map<String, dynamic> request;

  @override
  State<QrCodeScreen> createState() => _QrCodeScreenState();
}

class _QrCodeScreenState extends State<QrCodeScreen> {
  final qrKey = GlobalKey();
  late Map<String, dynamic> request = Map<String, dynamic>.from(widget.request);
  bool busy = false;

  Future<Uint8List> _imageBytes() async {
    final context = qrKey.currentContext;
    final renderObject = context?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      throw StateError('The QR image is not ready yet.');
    }
    final image = await renderObject.toImage(pixelRatio: 3);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Could not encode the QR image.');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<File> _saveImage() async {
    final directory = await getApplicationDocumentsDirectory();
    final transactionId = request['transaction_id'] as String;
    final file = File(
      '${directory.path}${Platform.pathSeparator}cashkada_qr_$transactionId.png',
    );
    await file.writeAsBytes(await _imageBytes(), flush: true);
    return file;
  }

  Future<void> saveQr() async {
    setState(() => busy = true);
    try {
      final file = await _saveImage();
      if (mounted) showMessage(context, 'QR image saved to ${file.path}');
    } on Exception catch (e) {
      if (mounted) showMessage(context, 'Could not save QR image: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> shareQr() async {
    setState(() => busy = true);
    try {
      final file = await _saveImage();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'CashKada simulated payment QR · ${request['transaction_id']}',
        ),
      );
    } on Exception catch (e) {
      if (mounted) showMessage(context, 'Could not share QR image: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> refreshStatus() async {
    setState(() => busy = true);
    try {
      final result = await Api.post('payment_request_status', {
        'transaction_id': request['transaction_id'],
      });
      if (!mounted) return;
      final updated = {...request, ...result};
      updated['qr_data'] = jsonEncode({
        'format': 'cashkada.payment.v1',
        'transaction_id': updated['transaction_id'],
        'reference_no': updated['reference_no'],
        'provider': updated['provider'],
        'amount': updated['amount'],
        'status': updated['status'],
      });
      setState(() => request = updated);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 108,
          child: Text(label, style: const TextStyle(color: muted)),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final qrData = request['qr_data'] as String;
    return Scaffold(
      appBar: AppBar(title: const Text('Payment QR')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const AppCard(
            child: Row(
              children: [
                Icon(Icons.info_outline, color: green),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Demo only — the QR is a request, not proof of payment. The other account must verify and confirm it.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          RepaintBoundary(
            key: qrKey,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  QrImageView(
                    data: qrData,
                    version: QrVersions.auto,
                    size: 240,
                    gapless: false,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                  ),
                  const SizedBox(height: 12),
                  detail('Provider', '${request['provider']}'),
                  detail('Amount', peso(request['amount'])),
                  detail('Reference', '${request['reference_no']}'),
                  detail('Transaction ID', '${request['transaction_id']}'),
                  detail('Status', '${request['status']}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy ? null : saveQr,
                  icon: const Icon(Icons.save_alt),
                  label: const Text('Save QR'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: busy ? null : shareQr,
                  icon: const Icon(Icons.share),
                  label: const Text('Share QR'),
                ),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: busy ? null : refreshStatus,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh payment status'),
          ),
          if (busy) const LinearProgressIndicator(),
          if (request['expires_at'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Expires: ${request['expires_at']}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: muted, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
