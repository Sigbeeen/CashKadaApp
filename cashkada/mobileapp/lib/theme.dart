import 'package:flutter/material.dart';

const green = Color(0xFF16794C);
const darkGreen = Color(0xFF1B5E3C);
const paleGreen = Color(0xFFE9F5EC);
const background = Color(0xFFF5F8F3);
const ink = Color(0xFF1F2A24);
const muted = Color(0xFF85908A);
const line = Color(0xFFE6ECE7);

/// 11850 -> "₱ 11,850.00"
String peso(dynamic value, {bool decimals = true}) {
  final n = double.tryParse('$value') ?? 0;
  final parts = n.toStringAsFixed(decimals ? 2 : 0).split('.');
  final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return '₱ $whole${parts.length > 1 ? '.${parts[1]}' : ''}';
}

String signedAmount(Map<String, dynamic> t) =>
    '${t['direction'] == 'in' ? '+' : '-'}${peso(t['amount'])}';

/// "2026-12-10 17:00:00" -> "10/12/2026"
String shortDate(String value) {
  final d = DateTime.parse(value);
  return '${d.day}/${d.month}/${d.year}';
}

IconData iconFor(String category) => switch (category) {
      'Mobile Load' => Icons.smartphone,
      'Bill Payment' => Icons.receipt_long,
      'Online Shopping' => Icons.shopping_bag_outlined,
      'QR Payment' => Icons.qr_code_2,
      'Government Services' => Icons.account_balance_outlined,
      'Send Money' => Icons.send,
      'Money Received' || 'Cash In' => Icons.south_west,
      _ => Icons.grid_view_rounded,
    };

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

InputDecoration fieldStyle(String hint, {String? label, String? prefix}) {
  OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c));
  return InputDecoration(
    hintText: hint,
    labelText: label,
    prefixText: prefix,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.all(18),
    enabledBorder: border(line),
    focusedBorder: border(green),
    border: border(line),
  );
}

class AppCard extends StatelessWidget {
  const AppCard(
      {super.key,
      required this.child,
      this.color = Colors.white,
      this.borderColor = line,
      this.padding = const EdgeInsets.all(16),
      this.onTap});

  final Widget child;
  final Color color;
  final Color borderColor;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: borderColor)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

class IconBox extends StatelessWidget {
  const IconBox(this.icon,
      {super.key, this.color = green, this.background = paleGreen});

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
            color: background, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color),
      );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label,
      {super.key, required this.onPressed, this.busy = false});

  final String label;
  final VoidCallback onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 54,
        child: FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: green,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14))),
          onPressed: busy ? null : onPressed,
          child: busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Text(label, style: const TextStyle(fontSize: 16)),
        ),
      );
}

Widget sectionTitle(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 22, 0, 12),
      child: Text(text,
          style: const TextStyle(
              fontSize: 20, fontWeight: FontWeight.w800, color: ink)),
    );

Future<bool> confirmDialog(
    BuildContext context, String title, Map<String, String> rows) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final row in rows.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('${row.key}: ${row.value}'),
            ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Confirm')),
      ],
    ),
  );
  return ok ?? false;
}
