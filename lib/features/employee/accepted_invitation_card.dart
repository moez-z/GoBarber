import 'package:flutter/material.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/ui/ui.dart';
import 'package:gobarber/models/employee_invitation.dart';

/// Read-only summary of the invitation that created this employee's membership.
class AcceptedInvitationCard extends StatelessWidget {
  const AcceptedInvitationCard({super.key, required this.invitation});

  final EmployeeInvitation invitation;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return GbCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.mail_outline, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
              child: Text(l.employmentInvitation,
                  style: theme.textTheme.titleMedium)),
          GbClientStatusBadge(
              status: GbClientStatus.completed, label: l.invitationAccepted),
        ]),
        if (invitation.shopName.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(invitation.shopName, style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 4),
        Text(
            invitation.employeeType == EmployeeType.barber
                ? l.employeeTypeBarber
                : l.employeeTypeNonBarber,
            style: theme.textTheme.bodySmall),
      ]),
    );
  }
}
