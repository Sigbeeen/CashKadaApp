import 'package:flutter/material.dart';
import '../theme.dart';

class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key, required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final items = data['transactions'] as List;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        if (items.isEmpty) const Text('No transactions yet.'),
        for (final t in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: AppCard(
              child: Row(children: [
                IconBox(iconFor(t['category'])),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t['title'],
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(
                          '${t['category']} · ${shortDate(t['created_at'])}',
                          style: const TextStyle(fontSize: 12, color: muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(signedAmount(t),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: paleGreen,
                          borderRadius: BorderRadius.circular(20)),
                      child: Text(t['status'],
                          style: const TextStyle(
                              fontSize: 11,
                              color: green,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ]),
            ),
          ),
      ],
    );
  }
}
