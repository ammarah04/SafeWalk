import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/sticker.dart';

class LostPhoneScreen extends StatelessWidget {
  const LostPhoneScreen({super.key});

  // Opens Google Maps at the saved location
  void openMap(double lat, double lng) {
    launchUrl(Uri.parse('https://www.google.com/maps?q=$lat,$lng'));
  }

  // "2 min ago", "3 h ago"
  String agoText(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    return '${diff.inDays} days ago';
  }

  // Sends a password reset email. A new password logs out the lost phone
  Future<void> logOutLostPhone(BuildContext context) async {
    final email = FirebaseAuth.instance.currentUser!.email!;
    final error = await AuthService().resetPassword(email);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Reset email sent to $email')),
    );
  }

  // The card with the map and the last saved location
  Widget locationCard(BuildContext context, Map<String, dynamic>? data) {
    final lat = data?['lastLat'];
    final lng = data?['lastLng'];
    final time = data?['lastTime'];

    if (lat == null || lng == null) {
      return StickerCard(
        color: context.mint,
        child: Row(
          children: [
            const Icon(Icons.location_off, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'No location saved yet. Start a walk first.',
                style: TextStyle(color: context.muted),
              ),
            ),
          ],
        ),
      );
    }

    final point = LatLng((lat as num).toDouble(), (lng as num).toDouble());
    final saved = time == null ? null : (time as Timestamp).toDate();

    return StickerCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SmallTag(text: 'Device finder', color: AppColors.primary),
          const SizedBox(height: 10),
          const Text(
            'Last saved location',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            saved == null ? 'Time not known' : 'Saved ${agoText(saved)}',
            style: TextStyle(fontSize: 13, color: context.muted),
          ),
          const SizedBox(height: 12),

          // The map
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.ink, width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 220,
                child: FlutterMap(
                  options: MapOptions(initialCenter: point, initialZoom: 16),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.safewalk.safewalk',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: point,
                          width: 44,
                          height: 44,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.sos,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                            ),
                            child: const Icon(
                              Icons.phone_android,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          StickerButton(
            label: 'Open in Maps',
            icon: Icons.map,
            onPressed: () => openMap(point.latitude, point.longitude),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 24, 24),
          children: [
            // Back button and title
            Row(
              children: [
                CircleIconButton(
                  icon: Icons.arrow_back,
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text(
                    'Lost Phone',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Last known location
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .snapshots(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data() as Map<String, dynamic>?;
                return locationCard(context, data);
              },
            ),
            const SizedBox(height: 10),
            Text(
              'Only the last location that was saved is available. A phone '
              'that is switched off or has no internet cannot update it.',
              style: TextStyle(fontSize: 12.5, color: context.muted),
            ),
            const SizedBox(height: 20),

            // What to do
            StickerCard(
              color: context.pink,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SmallTag(
                    text: 'Lost your phone?',
                    color: AppColors.coral,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'What to do',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '1. Log in to SafeWalk on another phone with your email '
                    'and password. Your contacts and walk history are already '
                    'in your account.\n\n'
                    '2. Open Lost Phone to see the last saved location.\n\n'
                    '3. Tap the button below, then set a new password from '
                    'the email. The lost phone is logged out.\n\n'
                    '4. To ring or lock the phone, use Google Find Hub. '
                    'SafeWalk cannot do that.',
                    style: TextStyle(fontSize: 13.5, color: context.muted),
                  ),
                  const SizedBox(height: 16),
                  StickerButton(
                    label: 'Log out the lost phone',
                    icon: Icons.phonelink_erase,
                    color: AppColors.sos,
                    onPressed: () => logOutLostPhone(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
