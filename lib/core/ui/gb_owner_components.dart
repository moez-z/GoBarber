import 'package:flutter/material.dart';
import 'package:gobarber/core/theme/app_theme.dart';
import 'package:gobarber/core/ui/gb_components.dart';

@immutable
class GbOwnerMetric {
  const GbOwnerMetric({required this.label, required this.value});
  final String label;
  final String value;
}

class GbOwnerRevenueCard extends StatelessWidget {
  const GbOwnerRevenueCard({
    super.key,
    required this.label,
    required this.amount,
    required this.caption,
    required this.metrics,
    this.trendValues = const [],
    this.change,
  });

  final String label;
  final String amount;
  final String caption;
  final List<GbOwnerMetric> metrics;
  final List<int> trendValues;
  final String? change;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<GoBarberColors>() ?? GoBarberColors.light;
    return GbCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: scheme.onSurfaceVariant)),
                      const SizedBox(height: 6),
                      Text(amount,
                          style: GoBarberTypography.monoMd().copyWith(
                              color: scheme.onSurface,
                              fontSize: 28,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(caption,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: scheme.tertiary)),
                    ],
                  ),
                ),
                _RevenueTrend(
                    values: trendValues, change: change, colors: colors),
              ],
            ),
          ),
          Divider(height: 1, color: scheme.outlineVariant),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                for (var index = 0; index < metrics.length; index++) ...[
                  if (index > 0)
                    SizedBox(
                        height: 40,
                        child: VerticalDivider(
                            width: 1, color: scheme.outlineVariant)),
                  Expanded(
                    child: Column(
                      children: [
                        Text(metrics[index].value,
                            style: GoBarberTypography.monoMd()
                                .copyWith(color: scheme.onSurface)),
                        const SizedBox(height: 2),
                        Text(metrics[index].label,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall
                                ?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RevenueTrend extends StatelessWidget {
  const _RevenueTrend(
      {required this.values, required this.change, required this.colors});

  final List<int> values;
  final String? change;
  final GoBarberColors colors;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maximum = values.isEmpty ? 0 : values.reduce((a, b) => a > b ? a : b);
    final bars = maximum == 0
        ? Icon(Icons.trending_up, color: colors.success, size: 28)
        : Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var index = 0; index < values.length; index++)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 3),
                  child: Container(
                    width: 6,
                    height: 8 + 28 * values[index] / maximum,
                    decoration: BoxDecoration(
                        color: index == values.length - 1
                            ? scheme.tertiary
                            : scheme.tertiaryContainer,
                        borderRadius: BorderRadius.circular(9999)),
                  ),
                ),
            ],
          );
    if (change == null) {
      return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: colors.lime, shape: BoxShape.circle),
          child: Icon(Icons.trending_up, color: scheme.onSurface, size: 18));
    }
    return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
                color: colors.lime, borderRadius: BorderRadius.circular(9999)),
            child: Text(change!,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: scheme.onSurface)),
          ),
          const SizedBox(height: 8),
          bars,
        ]);
  }
}
