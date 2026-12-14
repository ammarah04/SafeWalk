import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:telephony_sms/telephony_sms.dart';

import '../theme.dart';
import '../widgets/arrived_dialog.dart';
import '../widgets/safety_check_dialog.dart';
import '../widgets/sticker.dart';
import 'home_tab.dart' show walkDestination;
import 'sos_screen.dart';
import 'walk_details_screen.dart' show distanceLabel;

// Settings
const int stationaryAfter = 180; // seconds without moving before we ask
const int answerWithin = 30; // seconds she has to answer
const double moveLimit = 20; // metres that count as "moved"
const double routeStep = 15; // metres between saved route points
const double arriveRadius = 30; // metres from the flag that count as "arrived"

class WalkScreen extends StatefulWidget {
  const WalkScreen({super.key});

  @override
  State<WalkScreen> createState() => _WalkScreenState();
}

class _WalkScreenState extends State<WalkScreen> {
  final DateTime startTime = DateTime.now();
  final String uid = FirebaseAuth.instance.currentUser!.uid;
  final String destination = walkDestination;
  final MapController mapController = MapController();

  // The place in the database where this walk is saved
  late final DocumentReference walkRef = FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('walks')
      .doc();

  Timer? timer;
  StreamSubscription<Position>? gpsListener;
  int seconds = 0;
  int checkInEvery = 600; // seconds, loaded from Profile settings
  int sinceCheckIn = 0;
  int stillSeconds = 0;
  bool asking = false;
  bool mapReady = false;
  bool arrived = false;
  LatLng? target; // the flag she taps on the map
  DateTime? lastCheckIn;
  Position? position;
  Position? lastMovePos;
  DateTime lastSaved = DateTime(2000);
  final List<LatLng> route = [];
  double distance = 0; // metres walked
  List<Map<String, dynamic>> contacts = []; // active contacts

  @override
  void initState() {
    super.initState();

    // Save the walk as "active". If the app closes, it stays "active"
    walkRef.set({
      'startTime': startTime,
      'status': 'active',
      'destination': destination,
    });

    // Runs every second
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() {
        seconds++;
        sinceCheckIn++;
        stillSeconds++;
      });

      if (asking) return;

      // Has she reached the flag?
      final left = remaining;
      if (!arrived && left != null && left <= arriveRadius) {
        arrived = true;
        showArrived();
        return;
      }

      if (sinceCheckIn >= checkInEvery) {
        askIfSafe('Scheduled safety check-in.');
      } else if (position != null && stillSeconds >= stationaryAfter) {
        askIfSafe('You have stopped moving.');
      }
    });

    loadSettings();
    startGps();
  }

  // How many metres are left to the flag (null if we cannot tell yet)
  double? get remaining {
    if (target == null || position == null) return null;
    return Geolocator.distanceBetween(
      position!.latitude,
      position!.longitude,
      target!.latitude,
      target!.longitude,
    );
  }

  // Reads the check-in interval and the active contacts
  Future<void> loadSettings() async {
    final userRef = FirebaseFirestore.instance.collection('users').doc(uid);
    try {
      final user = await userRef.get().timeout(const Duration(seconds: 10));
      final minutes = user.data()?['checkInMinutes'] ?? 10;
      checkInEvery = (minutes as num).toInt() * 60;

      final snap = await userRef
          .collection('contacts')
          .get()
          .timeout(const Duration(seconds: 10));
      contacts = snap.docs
          .map((d) => d.data())
          .where((c) => (c['active'] ?? true) == true)
          .toList();
    } catch (e) {
      // If this fails we keep the default values
    }
    if (!mounted) return;
    setState(() {});
  }

  Future<void> startGps() async {
    // Check that location is switched on
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) return;

    // Ask the user for permission
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return;
    }

    // Get a new location every time the phone moves
    gpsListener = Geolocator.getPositionStream().listen((pos) {
      final point = LatLng(pos.latitude, pos.longitude);

      // Has she moved since the last time?
      if (lastMovePos == null) {
        lastMovePos = pos;
      } else {
        final moved = Geolocator.distanceBetween(
          lastMovePos!.latitude,
          lastMovePos!.longitude,
          pos.latitude,
          pos.longitude,
        );
        if (moved > moveLimit) {
          lastMovePos = pos;
          stillSeconds = 0;
        }
      }

      // Add a point to the route and add up the distance
      if (route.isEmpty) {
        route.add(point);
      } else {
        final step = Geolocator.distanceBetween(
          route.last.latitude,
          route.last.longitude,
          pos.latitude,
          pos.longitude,
        );
        if (step >= routeStep) {
          route.add(point);
          distance += step;
        }
      }

      // Save the last known location (at most every 10 seconds)
      final now = DateTime.now();
      if (now.difference(lastSaved).inSeconds >= 10) {
        lastSaved = now;
        FirebaseFirestore.instance.collection('users').doc(uid).set({
          'lastLat': pos.latitude,
          'lastLng': pos.longitude,
          'lastTime': now,
        }, SetOptions(merge: true));
      }

      setState(() => position = pos);

      // Keep the map centred on her
      if (mapReady) {
        mapController.move(point, mapController.camera.zoom);
      }
    });
  }

  // The "You have arrived!" box
  Future<void> showArrived() async {
    asking = true;
    final place = destination.isEmpty ? 'your destination' : destination;

    final answer = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          ArrivedDialog(place: place, contactCount: contacts.length),
    );

    if (!mounted) return;

    if (answer == 'notify') {
      await notifyContacts();
      if (!mounted) return;
      await endWalk();
      return;
    }

    if (answer == 'end') {
      await endWalk();
      return;
    }

    // Keep walking
    sinceCheckIn = 0;
    stillSeconds = 0;
    asking = false;
  }

  // Sends "arrived safely" to the active contacts (Android phone only)
  Future<void> notifyContacts() async {
    final sms = TelephonySMS();
    final name =
        FirebaseAuth.instance.currentUser?.displayName ?? 'Your friend';
    final where = destination.isEmpty ? 'their destination' : destination;
    final text = '$name has arrived safely at $where.';

    bool allowed = false;
    try {
      allowed = await sms.requestPermission().timeout(
        const Duration(seconds: 20),
      );
    } catch (e) {
      allowed = false;
    }

    int sent = 0;
    if (allowed) {
      for (final c in contacts) {
        try {
          await sms
              .sendSMS(phone: c['phone'], message: text)
              .timeout(const Duration(seconds: 20));
          sent++;
        } catch (e) {
          // Keep going with the next contact
        }
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sent > 0
              ? 'Told $sent ${sent == 1 ? 'contact' : 'contacts'} you arrived.'
              : 'Could not send the SMS from this device.',
        ),
      ),
    );
  }

  // Opens the SOS screen (the safety checks wait until it closes)
  Future<void> openSos() async {
    asking = true;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SosScreen()),
    );
    sinceCheckIn = 0;
    stillSeconds = 0;
    asking = false;
  }

  // Shows the "Are you okay?" box
  Future<void> askIfSafe(String reason) async {
    asking = true;

    final answer = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          SafetyCheckDialog(reason: reason, seconds: answerWithin),
    );

    if (!mounted) return;

    if (answer == 'safe') lastCheckIn = DateTime.now();

    // No answer, or "I need help": open the SOS screen
    if (answer == 'help' || answer == 'none') {
      await openSos();
    }

    sinceCheckIn = 0;
    stillSeconds = 0;
    asking = false;
  }

  // The "I'm Safe" button on the screen
  void markSafe() {
    setState(() {
      lastCheckIn = DateTime.now();
      sinceCheckIn = 0;
      stillSeconds = 0;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Check-in saved')));
  }

  // Asks before leaving the walk screen with the back button
  Future<void> confirmStop() async {
    final stop = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End this walk?'),
        content: const Text('Your walk will be saved in History.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep walking'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('End walk'),
          ),
        ],
      ),
    );
    if (stop == true) endWalk();
  }

  // Marks the walk as completed and goes back
  Future<void> endWalk() async {
    await walkRef.update({
      'endTime': DateTime.now(),
      'seconds': seconds,
      'status': 'completed',
      'distance': distance,
      'route': route
          .map((p) => {'lat': p.latitude, 'lng': p.longitude})
          .toList(),
      'lastLat': position?.latitude,
      'lastLng': position?.longitude,
    });

    if (!mounted) return;
    Navigator.pop(context);
  }

  // Turns seconds into 00:00 text
  String get timeText {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get checkInText {
    if (lastCheckIn == null) return 'No check-in yet';
    final minutes = DateTime.now().difference(lastCheckIn!).inMinutes;
    return minutes < 1 ? 'Checked in just now' : 'Checked in $minutes min ago';
  }

  // The text in the strip on the map
  String get stripText {
    if (target == null) {
      return destination.isEmpty
          ? 'Tap the map to set your destination'
          : 'To: $destination • tap the map to mark it';
    }
    final place = destination.isEmpty ? 'Destination' : destination;
    final left = remaining;
    return left == null
        ? 'To: $place'
        : 'To: $place • ${distanceLabel(left)} left';
  }

  @override
  void dispose() {
    timer?.cancel();
    gpsListener?.cancel();
    super.dispose();
  }

  // The map with the route, the flag and the position dot
  Widget buildMap() {
    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        initialCenter: const LatLng(33.6844, 73.0479),
        initialZoom: 16,
        onTap: (tapPosition, point) {
          setState(() {
            target = point;
            arrived = false;
          });
        },
        onMapReady: () {
          mapReady = true;
          if (position != null) {
            mapController.move(
              LatLng(position!.latitude, position!.longitude),
              16,
            );
          }
        },
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.safewalk.safewalk',
        ),
        if (route.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(points: route, strokeWidth: 5, color: AppColors.primary),
            ],
          ),
        MarkerLayer(
          markers: [
            if (route.isNotEmpty)
              Marker(
                point: route.first,
                width: 18,
                height: 18,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.safe,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                ),
              ),
            if (target != null)
              Marker(
                point: target!,
                width: 40,
                height: 40,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.sos,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                  child: const Icon(
                    Icons.flag_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            if (position != null)
              Marker(
                point: LatLng(position!.latitude, position!.longitude),
                width: 30,
                height: 30,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary, width: 5),
                    boxShadow: const [
                      BoxShadow(color: Color(0x552FA597), blurRadius: 12),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  // A white box with an outline, shown on top of the map
  Widget mapBox(Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1B1B1F), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFF1B1B1F), offset: Offset(2, 3)),
        ],
      ),
      child: child,
    );
  }

  // The little circles with contact initials
  Widget avatars() {
    const colors = [AppColors.primary, Color(0xFF5B8DEF), Color(0xFFF5A524)];
    final count = contacts.length > 3 ? 3 : contacts.length;

    return SizedBox(
      width: count == 0 ? 0 : 30.0 + (count - 1) * 20,
      height: 30,
      child: Stack(
        children: [
          for (int i = 0; i < count; i++)
            Positioned(
              left: i * 20.0,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: colors[i],
                  shape: BoxShape.circle,
                  border: Border.all(color: context.ink, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  contacts[i]['name'].toString().isEmpty
                      ? '?'
                      : contacts[i]['name'].toString()[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context);
    final due = (checkInEvery - sinceCheckIn) <= 30;
    final people = contacts.length == 1 ? 'contact' : 'contacts';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) confirmStop();
      },
      child: Scaffold(
        body: Column(
          children: [
            // Top part: the map with buttons on it
            Expanded(
              child: Stack(
                children: [
                  buildMap(),
                  Positioned(
                    top: screen.padding.top + 8,
                    left: 16,
                    child: CircleIconButton(
                      icon: Icons.arrow_back,
                      onTap: confirmStop,
                    ),
                  ),
                  Positioned(
                    top: screen.padding.top + 8,
                    right: 16,
                    child: mapBox(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.circle,
                            size: 9,
                            color: position == null
                                ? Colors.orange
                                : AppColors.safe,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            position == null ? 'Finding GPS...' : 'GPS active',
                            style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 18,
                    bottom: 26,
                    child: mapBox(
                      Row(
                        children: [
                          Icon(
                            target == null
                                ? Icons.touch_app_rounded
                                : Icons.flag_rounded,
                            color: target == null
                                ? AppColors.primary
                                : AppColors.sos,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              stripText,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.black87,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Positioned(
                    right: 8,
                    bottom: 4,
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 10, color: Colors.black54),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom part: timer, check-in and buttons
            Container(
              decoration: BoxDecoration(
                color: context.bg,
                border: Border(top: BorderSide(color: context.ink, width: 2.5)),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: screen.size.height * 0.6,
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    18,
                    24,
                    16 + screen.padding.bottom,
                  ),
                  child: Column(
                    children: [
                      // Timer card
                      StickerCard(
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'WALKING DURATION',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1,
                                          color: context.muted,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        timeText,
                                        style: const TextStyle(
                                          fontSize: 40,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    SmallTag(
                                      text: due ? 'Check-in due' : 'Walking',
                                      color: due
                                          ? Colors.orange
                                          : AppColors.safe,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      checkInText,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: context.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Divider(
                              height: 26,
                              thickness: 1.5,
                              color: context.ink,
                            ),
                            Row(
                              children: [
                                avatars(),
                                SizedBox(width: contacts.isEmpty ? 0 : 10),
                                Expanded(
                                  child: Text(
                                    contacts.isEmpty
                                        ? 'No active trusted contacts'
                                        : 'Alerts go to ${contacts.length} '
                                              'trusted $people',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: context.muted,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: asking
                                      ? null
                                      : () => askIfSafe(
                                          'This is a test check-in.',
                                        ),
                                  child: const Text(
                                    'Test Prompt',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Quick Check-in card
                      StickerCard(
                        color: context.mint,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: context.card,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: context.ink,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.check_circle_outline,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Quick Check-in',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    'Tap to say you are okay',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: context.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 112,
                              child: StickerButton(
                                label: "I'm Safe",
                                color: AppColors.safe,
                                onPressed: markSafe,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Stop Walk and SOS
                      Row(
                        children: [
                          Expanded(
                            child: StickerButton(
                              label: 'Stop Walk',
                              icon: Icons.check,
                              onPressed: endWalk,
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 92,
                            child: StickerButton(
                              label: 'SOS',
                              color: AppColors.sos,
                              onPressed: openSos,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
