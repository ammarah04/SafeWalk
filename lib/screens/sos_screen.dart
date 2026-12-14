import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:telephony_sms/telephony_sms.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';
import '../widgets/sticker.dart';

class SosScreen extends StatefulWidget {
  const SosScreen({super.key});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> {
  final TelephonySMS sms = TelephonySMS();
  final String uid = FirebaseAuth.instance.currentUser!.uid;

  Timer? timer;
  int countdown = 5;
  bool sent = false;
  bool closing = false;
  String message = '';
  double? lat;
  double? lng;
  int sentCount = 0;
  List<QueryDocumentSnapshot> contacts = [];
  Map<String, bool> delivered = {}; // contact id -> was the SMS sent?

  @override
  void initState() {
    super.initState();

    // Count down 5, 4, 3, 2, 1 then send the SOS
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => countdown--);
      if (countdown == 0) {
        t.cancel();
        sendSos();
      }
    });

    loadContacts();
  }

  // Gets the active trusted contacts from the database
  Future<void> loadContacts() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('contacts')
          .get()
          .timeout(const Duration(seconds: 10));
      contacts = snap.docs
          .where((d) => (d.data()['active'] ?? true) == true)
          .toList();
    } catch (e) {
      // If this fails the list stays empty
    }
    if (!mounted) return;
    setState(() {});
  }

  Future<void> sendSos() async {
    final user = FirebaseAuth.instance.currentUser!;

    // Step 1: get the location (wait at most 10 seconds)
    String mapsLink = 'Location not available';
    try {
      await Geolocator.requestPermission().timeout(const Duration(seconds: 10));
      final pos = await Geolocator.getCurrentPosition().timeout(
        const Duration(seconds: 10),
      );
      lat = pos.latitude;
      lng = pos.longitude;
      mapsLink = 'https://www.google.com/maps?q=$lat,$lng';
    } catch (e) {
      // If location fails, we still send the SOS
    }

    final name = user.displayName ?? 'Your friend';
    message = 'SOS! $name needs help. Location: $mapsLink';

    // Step 2: make sure we have the contacts
    if (contacts.isEmpty) await loadContacts();

    // Step 3: send the SMS to every contact (Android phone only)
    bool allowed = false;
    try {
      allowed = await sms.requestPermission().timeout(
        const Duration(seconds: 20),
      );
    } catch (e) {
      allowed = false;
    }

    if (allowed) {
      for (final contact in contacts) {
        try {
          await sms
              .sendSMS(phone: contact['phone'], message: message)
              .timeout(const Duration(seconds: 20));
          delivered[contact.id] = true;
          sentCount++;
        } catch (e) {
          delivered[contact.id] = false;
        }
      }
    }

    // Step 4: save the alert in the database
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('alerts')
          .add({
            'time': DateTime.now(),
            'lat': lat,
            'lng': lng,
            'message': message,
            'contacts': contacts.length,
            'smsSent': sentCount,
          })
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      // If this fails, the SMS was still sent
    }

    if (!mounted) return;
    setState(() => sent = true);
  }

  // A dark message at the bottom of the screen
  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.midnight,
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: AppColors.safe),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text, style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void cancel() {
    timer?.cancel();
    showMessage('SOS alert cancelled. Glad you are safe.');
    Navigator.pop(context);
  }

  // "I am safe": tells the contacts who got the alert, then closes
  Future<void> iAmSafe() async {
    setState(() => closing = true);

    int told = 0;
    for (final contact in contacts) {
      if (delivered[contact.id] != true) continue;
      try {
        await sms
            .sendSMS(
              phone: contact['phone'],
              message: 'False alarm. I am safe now. Sorry for the scare.',
            )
            .timeout(const Duration(seconds: 20));
        told++;
      } catch (e) {
        // Keep going with the next contact
      }
    }

    if (!mounted) return;
    showMessage(
      told > 0
          ? 'Follow-up sent to $told ${told == 1 ? 'contact' : 'contacts'}.'
          : 'Alert closed.',
    );
    Navigator.pop(context);
  }

  // Backup: opens the messaging app with the text already written
  void sendSmsApp(String phone) {
    final link = 'sms:$phone?body=${Uri.encodeComponent(message)}';
    launchUrl(Uri.parse(link));
  }

  void openMap() {
    if (lat == null || lng == null) return;
    launchUrl(Uri.parse('https://www.google.com/maps?q=$lat,$lng'));
  }

  void copyMessage() {
    Clipboard.setData(ClipboardData(text: message));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Message copied')));
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  // Screen 1: the countdown
  Widget countdownView() {
    // Countdown finished, waiting for the alert to be sent
    if (countdown <= 0) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 20),
            Text(
              'Sending alert...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    final names = contacts.map((c) => c['name'].toString()).toList();
    final text = names.isEmpty
        ? 'You have no active trusted contacts, so nobody will be messaged. '
              'The alert will still be saved.'
        : 'Your location link will be sent by SMS to ${names.join(', ')}.';

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 28, 24),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Big white circle with the countdown number
                    Container(
                      width: 210,
                      height: 210,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(
                          color: const Color(0xFF1B1B1F),
                          width: 3,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF1B1B1F),
                            offset: Offset(4, 6),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$countdown',
                            style: const TextStyle(
                              color: AppColors.sos,
                              fontSize: 90,
                              fontWeight: FontWeight.w800,
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'SECONDS',
                            style: TextStyle(
                              color: AppColors.sos,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),
                    const Text(
                      'Sending your location to trusted contacts',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xE6FFFFFF),
                        fontSize: 14.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          StickerButton(
            label: 'Cancel SOS',
            color: Colors.white,
            textColor: AppColors.sos,
            onPressed: cancel,
          ),
          const SizedBox(height: 12),
          const Text(
            'Tap above if triggered by mistake',
            style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 12),
          ),
        ],
      ),
    );
  }

  // Screen 2: after the alert is saved and sent
  Widget sentView() {
    final total = contacts.length;
    final word = total == 1 ? 'contact' : 'contacts';
    String title;
    String subtitle;

    if (total == 0) {
      title = 'Alert saved';
      subtitle =
          'You have no active trusted contacts, so nobody was '
          'messaged. Add contacts in the Contacts tab.';
    } else if (sentCount == total) {
      title = 'Emergency Alert Sent!';
      subtitle =
          'Your location link was sent by SMS to '
          '${total == 1 ? 'your trusted contact' : 'all $total trusted contacts'}.';
    } else if (sentCount > 0) {
      title = 'Alert partly sent';
      subtitle =
          'Sent to $sentCount of $total $word. '
          'Use the buttons below for the rest.';
    } else {
      title = 'Alert saved';
      subtitle =
          'The SMS could not be sent from this device. '
          'Use the buttons below to send it yourself.';
    }

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 20, 28, 12),
            child: Column(
              children: [
                // Top pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF1B1B1F),
                      width: 2,
                    ),
                  ),
                  child: const Text(
                    'EMERGENCY ALERT MODE',
                    style: TextStyle(
                      color: AppColors.sos,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 26),

                // White circle with the warning sign
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(
                      color: const Color(0xFF1B1B1F),
                      width: 3,
                    ),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFF1B1B1F), offset: Offset(4, 5)),
                    ],
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.sos,
                    size: 62,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xE6FFFFFF),
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 20),

                // Location card
                SizedBox(
                  width: double.infinity,
                  child: StickerCard(
                    onTap: openMap,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: AppColors.sos,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            lat == null
                                ? 'Location not available'
                                : 'Location shared • Open in Maps',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // One card for each contact
                ...contacts.map((contact) {
                  final ok = delivered[contact.id] == true;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: StickerCard(
                        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    contact['name'],
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  SmallTag(
                                    text: ok ? 'SMS sent' : 'Not sent',
                                    color: ok ? AppColors.safe : Colors.orange,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.sms,
                                color: AppColors.primary,
                              ),
                              tooltip: 'Send SMS yourself',
                              onPressed: () => sendSmsApp(contact['phone']),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                TextButton.icon(
                  onPressed: copyMessage,
                  icon: const Icon(Icons.copy, color: Colors.white, size: 18),
                  label: const Text(
                    'Copy message',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Bottom button
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 28, 16),
          child: Column(
            children: [
              StickerButton(
                label: closing
                    ? 'Please wait...'
                    : (sentCount > 0
                          ? 'I Am Safe — Tell my contacts'
                          : 'Close'),
                color: Colors.white,
                textColor: AppColors.sos,
                onPressed: closing ? null : iAmSafe,
              ),
              if (sentCount > 0)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    'Sends a follow-up SMS: false alarm, I am safe',
                    style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // The phone's back button cancels the countdown
      canPop: sent || countdown <= 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) cancel();
      },
      child: Scaffold(
        backgroundColor: AppColors.sos,
        body: SafeArea(child: sent ? sentView() : countdownView()),
      ),
    );
  }
}
