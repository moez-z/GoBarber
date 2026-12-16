import 'package:flutter/material.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/widgets/ui.dart';
import 'package:gobarber/models/employee_invitation.dart';

/// Read-only summary of the invitation that created this employee's membership.
class AcceptedInvitationCard extends StatelessWidget {
  const AcceptedInvitationCard({super.key, required this.invitation});

  final EmployeeInvitation invitation;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return box(
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.mail_outline, color: C.amberHi),
          const SizedBox(width: 8),
          Expanded(
              child: Text(l.employmentInvitation,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16))),
          pill(l.invitationAccepted, C.ok),
        ]),
        if (invitation.shopName.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(invitation.shopName, style: muted),
        ],
        const SizedBox(height: 4),
        Text(
            invitation.employeeType == EmployeeType.barber
                ? l.employeeTypeBarber
                : l.employeeTypeNonBarber,
            style: muted),
      ]),
    );
  }
}
