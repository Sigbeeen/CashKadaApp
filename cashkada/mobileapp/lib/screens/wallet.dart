import 'package:flutter/material.dart';
import '../theme.dart';

class WalletTab extends StatelessWidget {
  const WalletTab({super.key, required this.data});

  final Map<String, dynamic> data;

  Widget total(String label, dynamic value, Color color) => Expanded(
        child: AppCard(
          color: color,
          borderColor: color,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: muted)),
            const SizedBox(height: 6),
            Text(peso(value, decimals: false),
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final user = data['user'];
    final mobile = user['mobile'] as String;
    final items = data['transactions'] as List;
    const light = TextStyle(color: Color(0xFFD5EBDD));
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        AppCard(
          color: darkGreen,
          borderColor: darkGreen,
          padding: const EdgeInsets.all(24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Available balance', style: light),
            const SizedBox(height: 10),
            Text(peso(user['balance']),
                style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Primary wallet', style: light),
                Text('•••• ${mobile.substring(mobile.length - 4)}',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700)),
              ],
            ),
          ]),
        ),
        const SizedBox(height: 18),
        Row(children: [
          total('Income', data['income'], paleGreen),
          const SizedBox(width: 14),
          total('Spent', data['spent'], const Color(0xFFFDF1E7)),
        ]),
        sectionTitle('Wallet activity'),
        if (items.isEmpty) const Text('No transactions yet.'),
        for (final t in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              child: Row(children: [
                CircleAvatar(
                  backgroundColor: paleGreen,
                  child: Icon(
                      t['direction'] == 'in'
                          ? Icons.arrow_downward
                          : Icons.arrow_upward,
                      color: green),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t['title'],
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${t['category']} · ${shortDate(t['created_at'])}',
                          style: const TextStyle(fontSize: 12, color: muted)),
                    ],
                  ),
                ),
                Text(signedAmount(t),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
      ],
    );
  }
}
