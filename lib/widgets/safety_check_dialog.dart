import 'dart:async';

import 'package:flutter/material.dart';

import '../theme.dart';

// The "Are you okay?" box with a live countdown.
// It returns: 'safe', 'continue', 'help' or 'none' (no answer in time)
class SafetyCheckDialog extends StatefulWidget {
  final String reason;
  final int seconds;

  const SafetyCheckDialog({
    super.key,
    required this.reason,
    required this.seconds,
  });

  @override
  State<SafetyCheckDialog> createState() => _SafetyCheckDialogState();
}

class _SafetyCheckDialogState extends State<SafetyCheckDialog> {
  late int left = widget.seconds;
  Timer? timer;

  @override
  void initState() {
    super.initState();

    // Count down every second. At 0 the box closes with "no answer"
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      left--;
      if (left <= 0) {
        t.cancel();
        Navigator.pop(context, 'none');
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: context.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon with the seconds badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: AppColors.violet.withAlpha(30),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.favorite_border,
                      color: AppColors.violet,
                      size: 36,
                    ),
                  ),
                  Positioned(
                    top: -8,
                    right: -16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.violet,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${left}s',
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
              const SizedBox(height: 20),
              const Text(
                'Are you okay?',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                '${widget.reason} If you do not respond before the timer '
                'ends, an SOS alert will start for your trusted contacts.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: context.muted),
              ),
              const SizedBox(height: 16),

              // Bar that shrinks as time runs out
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: left / widget.seconds,
                  minHeight: 6,
                  color: AppColors.violet,
                  backgroundColor: context.line,
                ),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.safe,
                  ),
                  onPressed: () => Navigator.pop(context, 'safe'),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text("Yes, I'm safe"),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.sos),
                  onPressed: () => Navigator.pop(context, 'help'),
                  icon: const Icon(Icons.warning_amber_rounded),
                  label: const Text('I need help'),
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.pop(context, 'continue'),
                child: Text(
                  'Continue walk',
                  style: TextStyle(color: context.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
