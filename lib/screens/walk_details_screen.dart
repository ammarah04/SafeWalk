import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme.dart';
import '../widgets/sticker.dart';

// ---- Small helpers, also used by the History screen ----

// The name of a walk: the destination, or "Evening walk" and so on
String walkName(Map<String, dynamic> data) {
  final destination = (data['destination'] ?? '').toString();
  if (destination.isNotEmpty) return destination;

  final start = (data['startTime'] as Timestamp).toDate();
  if (start.hour < 12) return 'Morning walk';
  if (start.hour < 17) return 'Afternoon walk';
  if (start.hour < 21) return 'Evening walk';
  return 'Night walk';
}

// "Today, 7:45 PM", "Yesterday, 8:20 PM" or "Nov 19, 6:15 PM"
String dateLabel(DateTime d) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final min = d.minute.toString().padLeft(2, '0');
  final ampm = d.hour < 12 ? 'AM' : 'PM';
  final time = '$hour:$min $ampm';

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;

  if (diff == 0) return 'Today, $time';
  if (diff == 1) return 'Yesterday, $time';
  return '${months[d.month - 1]} ${d.day}, $time';
}

// "18 min" or "1 h 5 min"
String durationLabel(int seconds) {
  if (seconds < 60) return '$seconds sec';
  final minutes = seconds ~/ 60;
  if (minutes < 60) return '$minutes min';
  return '${minutes ~/ 60} h ${minutes % 60} min';
}

// "850 m" or "1.4 km"
String distanceLabel(dynamic meters) {
  if (meters == null) return '—';
  final m = (meters as num).toDouble();
  if (m < 1000) return '${m.round()} m';
  return '${(m / 1000).toStringAsFixed(1)} km';
}

// How far the map is zoomed, depending on how big the route is
double zoomFor(double span) {
  if (span < 0.001) return 17;
  if (span < 0.003) return 16;
  if (span < 0.007) return 15;
  if (span < 0.015) return 14;
  if (span < 0.03) return 13;
  if (span < 0.07) return 12;
  return 11;
}

// ---- The details screen ----

class WalkDetailsScreen extends StatelessWidget {
  final QueryDocumentSnapshot walk;

  const WalkDetailsScreen({super.key, required this.walk});

  // Asks before deleting the walk
  Future<void> confirmDelete(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this walk?'),
        content: const Text('It will be removed from your history.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.sos),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (yes != true) return;
    await walk.reference.delete();
    if (!context.mounted) return;
    Navigator.pop(context);
  }

  // A small round dot for the map
  Widget dot(Color color) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
      ),
    );
  }

  // One small box: value on top, label below
  Widget infoBox(
    BuildContext context,
    String label,
    String value,
    Color valueColor,
    Color color,
  ) {
    return Expanded(
      child: StickerCard(
        color: color,
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 12, color: context.muted)),
          ],
        ),
      ),
    );
  }

  // One row with an icon, a title and a value
  Widget infoRow(
    BuildContext context,
    IconData icon,
    String title,
    String value,
  ) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 12, color: context.muted)),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // The map, or a note if no route was saved
  Widget buildMap(BuildContext context, List<LatLng> route) {
    if (route.isEmpty) {
      return StickerCard(
        color: context.mint,
        child: SizedBox(
          height: 160,
          child: Center(
            child: Text(
              'No route saved for this walk',
              style: TextStyle(color: context.muted),
            ),
          ),
        ),
      );
    }

    // Find the middle of the route and how big it is
    double minLat = route.first.latitude;
    double maxLat = route.first.latitude;
    double minLng = route.first.longitude;
    double maxLng = route.first.longitude;
    for (final p in route) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }
    final center = LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2);
    final span = math.max(maxLat - minLat, maxLng - minLng);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.ink, width: 2),
        boxShadow: [
          BoxShadow(color: context.shadow, offset: const Offset(3, 4)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 280,
          child: FlutterMap(
            options: MapOptions(
              initialCenter: center,
              initialZoom: zoomFor(span),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.safewalk.safewalk',
              ),
              if (route.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: route,
                      strokeWidth: 5,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: route.first,
                    width: 20,
                    height: 20,
                    child: dot(AppColors.safe),
                  ),
                  if (route.length >= 2)
                    Marker(
                      point: route.last,
                      width: 20,
                      height: 20,
                      child: dot(AppColors.sos),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = walk.data() as Map<String, dynamic>;
    final start = (data['startTime'] as Timestamp).toDate();
    final done = (data['status'] ?? 'completed') == 'completed';
    final destination = (data['destination'] ?? '').toString();

    // The route points saved during the walk
    final List<LatLng> route = [];
    for (final p in (data['route'] as List? ?? [])) {
      route.add(
        LatLng((p['lat'] as num).toDouble(), (p['lng'] as num).toDouble()),
      );
    }

    // Older walks only have the last location
    if (route.isEmpty && data['lastLat'] != null && data['lastLng'] != null) {
      route.add(
        LatLng(
          (data['lastLat'] as num).toDouble(),
          (data['lastLng'] as num).toDouble(),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 24, 24),
          children: [
            // Back button and the walk name
            Row(
              children: [
                CircleIconButton(
                  icon: Icons.arrow_back,
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    walkName(data),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            buildMap(context, route),
            const SizedBox(height: 20),

            // Duration, distance, status
            Row(
              children: [
                infoBox(
                  context,
                  'Duration',
                  done ? durationLabel(data['seconds'] ?? 0) : '—',
                  AppColors.primary,
                  context.mint,
                ),
                const SizedBox(width: 12),
                infoBox(
                  context,
                  'Distance',
                  done ? distanceLabel(data['distance']) : '—',
                  AppColors.primary,
                  context.card,
                ),
                const SizedBox(width: 12),
                infoBox(
                  context,
                  'Status',
                  done ? 'Completed' : 'Interrupted',
                  done ? AppColors.safe : Colors.orange,
                  context.mint,
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Date and destination
            StickerCard(
              child: Column(
                children: [
                  infoRow(context, Icons.schedule, 'Started', dateLabel(start)),
                  Divider(height: 28, thickness: 1.5, color: context.ink),
                  infoRow(
                    context,
                    Icons.location_on_outlined,
                    'Destination',
                    destination.isEmpty ? 'Not set' : destination,
                  ),
                ],
              ),
            ),

            if (!done)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  'This walk was not ended normally, so its duration and '
                  'distance were not saved.',
                  style: TextStyle(fontSize: 12.5, color: context.muted),
                ),
              ),

            const SizedBox(height: 24),
            StickerButton(
              label: 'Delete this walk',
              icon: Icons.delete_outline,
              color: AppColors.sos,
              onPressed: () => confirmDelete(context),
            ),
          ],
        ),
      ),
    );
  }
}
