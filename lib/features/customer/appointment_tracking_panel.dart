import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/providers/appointment_provider.dart';

class AppointmentTrackingPanel extends StatefulWidget {
  const AppointmentTrackingPanel({
    super.key,
    required this.appointment,
    required this.provider,
  });

  final Appointment appointment;
  final AppointmentProvider provider;

  @override
  State<AppointmentTrackingPanel> createState() =>
      _AppointmentTrackingPanelState();
}

class _AppointmentTrackingPanelState extends State<AppointmentTrackingPanel> {
  late Stream<int> _ahead;
  late DateTime _now;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _ahead = widget.provider.checkedInAhead(widget.appointment);
    _now = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void didUpdateWidget(covariant AppointmentTrackingPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appointment.id != widget.appointment.id ||
        oldWidget.provider != widget.provider) {
      _ahead = widget.provider.checkedInAhead(widget.appointment);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final secondsLeft = widget.appointment.start.difference(_now).inSeconds;
    final countdown = secondsLeft <= 0
        ? l.appointmentStarting
        : () {
            final totalMinutes = (secondsLeft + 59) ~/ 60;
            return l.appointmentTimeRemaining(
                totalMinutes ~/ 60, totalMinutes % 60);
          }();

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.amber.withValues(alpha: .25)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.hourglass_bottom, size: 18, color: C.amber),
          const SizedBox(width: 8),
          Expanded(child: Text(countdown, style: muted)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          const Icon(Icons.people_outline, size: 18, color: C.amber),
          const SizedBox(width: 8),
          Expanded(
            child: StreamBuilder<int>(
              stream: _ahead,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text(l.queueUnavailable, style: muted);
                }
                if (!snapshot.hasData) {
                  return const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  );
                }
                return Text(l.queueAhead(snapshot.data!), style: muted);
              },
            ),
          ),
        ]),
      ]),
    );
  }
}
