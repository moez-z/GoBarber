import 'package:flutter/material.dart';
import 'package:gobarber/core/l10n_ext.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/ui.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.onContinue});
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const white = GoBarberColors.onHeroInk;
    const ink = GoBarberColors.heroInk;
    return Scaffold(
      body: Stack(fit: StackFit.expand, children: [
        Image.asset('assets/images/welcome_hero.png', fit: BoxFit.cover),
        DecoratedBox(
            decoration: BoxDecoration(
                gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            theme.colorScheme.shadow.withValues(alpha: .9),
            theme.colorScheme.shadow.withValues(alpha: .45),
            theme.colorScheme.shadow.withValues(alpha: .15)
          ],
        ))),
        SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(context.l10n.welcomeTitle,
                                textAlign: TextAlign.center,
                                style: GbCustomerText.page(context).copyWith(
                                    color: white, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 24),
                            FilledButton(
                                onPressed: onContinue,
                                style: FilledButton.styleFrom(
                                    backgroundColor: white,
                                    foregroundColor: ink,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 16),
                                    shape: const StadiumBorder()),
                                child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(context.l10n.welcomeAction),
                                      const SizedBox(width: 8),
                                      const Icon(Icons.arrow_right_alt),
                                    ])),
                            const SizedBox(height: 16),
                            Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(context.l10n.poweredBy,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(color: white)),
                                  const SizedBox(width: 8),
                                  const GbPoweredByMark(),
                                  const SizedBox(width: 6),
                                  Text('GOBARBER',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                              color: white,
                                              fontWeight: FontWeight.w700)),
                                ]),
                          ])))),
        ),
      ]),
    );
  }
}
