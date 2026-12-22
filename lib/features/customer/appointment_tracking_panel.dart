import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/ui.dart';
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
    final totalMinutes = (secondsLeft + 59) ~/ 60;
    final countdown = secondsLeft <= 0
        ? l.appointmentStarting
        : '${l.waitingIn} ${totalMinutes ~/ 60} ${l.hoursShort} ${l.minutesShort(totalMinutes % 60)}';
    final colors =
        Theme.of(context).extension<GoBarberColors>() ?? GoBarberColors.light;
    return StreamBuilder<int>(
      stream: _ahead,
      builder: (context, snapshot) => Row(children: [
        Icon(Icons.schedule, size: 16, color: colors.amberInk),
        const SizedBox(width: 6),
        Expanded(
            child: Text(
                snapshot.hasData && !snapshot.hasError
                    ? '$countdown • ${snapshot.data} ${snapshot.data == 1 ? l.personAhead : l.peopleAhead}'
                    : countdown,
                style: GbCustomerText.muted(context))),
      ]),
    );
  }
}
