import 'package:flutter/material.dart';
import '../theme.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({
    super.key,
    required this.data,
    required this.open,
    required this.scan,
  });

  final Map<String, dynamic> data;
  final void Function(int tab, [String? payType]) open;
  final VoidCallback scan;

  Widget action(String label, IconData icon, VoidCallback onTap) => Expanded(
    child: AppCard(
      onTap: onTap,
      child: Column(
        children: [
          IconBox(icon),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final recent = (data['transactions'] as List).take(5);
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Wallet balance', style: TextStyle(color: muted)),
              const SizedBox(height: 8),
              Text(
                peso(data['user']['balance']),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
            ],
          ),
        ),
        sectionTitle('Quick actions'),
        Row(
          children: [
            action('Transfer', Icons.send, () => open(2)),
            const SizedBox(width: 14),
            action('Bills', Icons.receipt_long, () => open(1, 'Bill Payment')),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            action('Top up', Icons.smartphone, () => open(1, 'Mobile Load')),
            const SizedBox(width: 14),
            action('Scan', Icons.qr_code_2, scan),
          ],
        ),
        sectionTitle('Recent activity'),
        if (recent.isEmpty) const Text('No transactions yet.'),
        for (final t in recent)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              child: Row(
                children: [
                  IconBox(
                    iconFor(t['category']),
                    background: const Color(0xFFFAEAEE),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t['category'],
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          t['title'],
                          style: const TextStyle(fontSize: 13, color: muted),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    signedAmount(t),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
