import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/sos_mini_button.dart';
import '../widgets/sticker.dart';
import 'walk_details_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  // One of the three number cards at the top
  Widget statCard(
    BuildContext context,
    String value,
    String label,
    Color color,
  ) {
    return Expanded(
      child: StickerCard(
        color: color,
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 12, color: context.muted)),
          ],
        ),
      ),
    );
  }

  // One walk in the list
  Widget walkCard(BuildContext context, QueryDocumentSnapshot walk) {
    final data = walk.data() as Map<String, dynamic>;
    final start = (data['startTime'] as Timestamp).toDate();
    final done = (data['status'] ?? 'completed') == 'completed';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: StickerCard(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => WalkDetailsScreen(walk: walk),
            ),
          );
        },
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        walkName(data),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dateLabel(start),
                        style: TextStyle(fontSize: 12, color: context.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SmallTag(
                  text: done ? 'Completed' : 'Interrupted',
                  color: done ? AppColors.safe : Colors.orange,
                ),
              ],
            ),
            Divider(height: 24, thickness: 1.5, color: context.ink),
            Row(
              children: [
                const Icon(Icons.schedule, size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  done ? durationLabel(data['seconds'] ?? 0) : '—',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 20),
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  done ? distanceLabel(data['distance']) : '—',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                Icon(Icons.chevron_right, color: context.muted),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final walksRef = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('walks');

    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: walksRef.orderBy('startTime', descending: true).snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final walks = snapshot.data!.docs;

            // Work out the three numbers at the top
            int completed = 0;
            double meters = 0;
            for (final w in walks) {
              final d = w.data() as Map<String, dynamic>;
              if ((d['status'] ?? 'completed') == 'completed') completed++;
              meters += ((d['distance'] ?? 0) as num).toDouble();
            }
            final rate = walks.isEmpty
                ? '—'
                : '${(completed * 100 / walks.length).round()}%';
            final km = '${(meters / 1000).toStringAsFixed(1)} km';

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 24, 24),
              children: [
                // Title and the small SOS button
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Walk History',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap any walk to see its route and details',
                            style: TextStyle(
                              fontSize: 13,
                              color: context.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    const SosMiniButton(),
                  ],
                ),
                const SizedBox(height: 20),

                // Three number cards
                Row(
                  children: [
                    statCard(
                      context,
                      '${walks.length}',
                      'Total Walks',
                      context.mint,
                    ),
                    const SizedBox(width: 12),
                    statCard(context, km, 'Distance', context.card),
                    const SizedBox(width: 12),
                    statCard(context, rate, 'Completed', context.mint),
                  ],
                ),
                const SizedBox(height: 22),

                if (walks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Center(
                      child: Text(
                        'No walks yet. Start your first walk from Home.',
                        style: TextStyle(color: context.muted),
                      ),
                    ),
                  ),
                ...walks.map((w) => walkCard(context, w)),
              ],
            );
          },
        ),
      ),
    );
  }
}
