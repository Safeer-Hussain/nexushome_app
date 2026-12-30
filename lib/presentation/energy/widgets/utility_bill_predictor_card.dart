import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../domain/entities/utility_bill_projection.dart';
import '../../providers/energy_provider.dart';
import 'configure_tariff_sheet.dart';

class UtilityBillPredictorCard extends ConsumerWidget {
  final UtilityBillProjection projection;

  const UtilityBillPredictorCard({super.key, required this.projection});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(energyCurrencyProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final pkrFormat = NumberFormat('#,##0');

    final estimatedCostText = currency == 'USD'
        ? '\$${projection.estimatedMonthlyCostUsd.toStringAsFixed(2)}'
        : 'PKR ${pkrFormat.format(projection.estimatedMonthlyCostPkr.round())}';

    final savingsText = currency == 'USD'
        ? '-\$${projection.netSolarSavingsUsd.toStringAsFixed(2)}'
        : '-PKR ${pkrFormat.format(projection.netSolarSavingsPkr.round())}';

    final rateText = currency == 'USD'
        ? '\$${projection.blendedUsdPerKwh.toStringAsFixed(3)}/kWh'
        : 'PKR ${projection.blendedPkrPerKwh.toStringAsFixed(1)}/kWh';

    final maxHistoricalUsd = projection.historicalTariffs.isEmpty
        ? 1.0
        : max(
            projection.estimatedMonthlyCostUsd,
            projection.historicalTariffs.map((t) => t.totalBillUsd).reduce(max),
          );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: projection.peakTariffSpikeActive
              ? colorScheme.error.withValues(alpha: 0.5)
              : colorScheme.outlineVariant,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Utility Bill & Carbon Offset',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      'OLS Regression • EPA ${UtilityBillProjection.epaLbsCo2PerKwh.toStringAsFixed(2)} lbs CO2/kWh',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  projection.loadTrendLabel.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              IconButton(
                key: const Key('btn_edit_tariff'),
                visualDensity: VisualDensity.compact,
                tooltip: 'Configure Tariff Rates',
                icon: Icon(
                  Icons.tune_rounded,
                  size: 18,
                  color: colorScheme.primary,
                ),
                onPressed: () =>
                    ConfigureTariffSheet.show(context, projection.activeTariff),
              ),
            ],
          ),
          if (projection.peakTariffSpikeActive) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 15,
                    color: colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Peak Tariff Spike Active: Regression forecast adjusted for elevated surcharge.',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _PredictorKpiTile(
                  key: const Key('kpi_estimated_monthly_bill'),
                  icon: Icons.receipt_long_rounded,
                  label: 'Est. Monthly Bill ($currency)',
                  value: estimatedCostText,
                  subtitle: 'Solar saved $savingsText',
                  accentColor: projection.peakTariffSpikeActive
                      ? colorScheme.error
                      : colorScheme.secondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PredictorKpiTile(
                  key: const Key('kpi_cumulative_co2_saved'),
                  icon: Icons.eco_rounded,
                  label: 'Cycle CO2 Saved',
                  value:
                      '${projection.cumulativeKgCo2Saved.toStringAsFixed(1)} kg CO2',
                  subtitle:
                      'Day ${projection.cycleDay}/${projection.daysInCycle} • ${projection.cumulativeLbsCo2Saved.toStringAsFixed(0)} lbs',
                  accentColor: colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: projection.cycleProgress,
              minHeight: 6,
              backgroundColor: colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _InlineMetric(
                label: 'Monthly Offset',
                value:
                    '${projection.projectedMonthlyKgCo2Saved.toStringAsFixed(1)} kg',
                color: colorScheme.primary,
              ),
              _InlineMetric(
                label: 'Tree Equiv.',
                value:
                    '${projection.projectedMonthlyTreesEquivalent.toStringAsFixed(1)} trees',
                color: colorScheme.tertiary,
              ),
              _InlineMetric(
                label: 'Blended Rate',
                value: rateText,
                color: colorScheme.secondary,
              ),
              _InlineMetric(
                label: 'Solar Cover',
                value:
                    '${projection.solarSelfSufficiencyPercent.toStringAsFixed(0)}%',
                color: colorScheme.primary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    Text(
                      '6-Month Billing Trend & Projection',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      'm=${projection.loadRegression.slope.toStringAsFixed(3)} • R2=${projection.loadRegression.rSquared.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 62,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      ...projection.historicalTariffs.map((t) {
                        final ratio = maxHistoricalUsd > 0
                            ? (t.totalBillUsd / maxHistoricalUsd).clamp(
                                0.12,
                                1.0,
                              )
                            : 0.2;
                        final monthLabel = t.billingMonth.length >= 7
                            ? t.billingMonth.substring(5, 7)
                            : t.billingMonth;
                        return Expanded(
                          child: _HistoryBar(
                            label: 'M$monthLabel',
                            heightFactor: ratio,
                            color: colorScheme.onSurfaceVariant.withValues(
                              alpha: 0.45,
                            ),
                          ),
                        );
                      }),
                      Expanded(
                        child: _HistoryBar(
                          label: 'EST',
                          heightFactor: maxHistoricalUsd > 0
                              ? (projection.estimatedMonthlyCostUsd /
                                        maxHistoricalUsd)
                                    .clamp(0.12, 1.0)
                              : 0.2,
                          color: projection.peakTariffSpikeActive
                              ? colorScheme.error
                              : colorScheme.primary,
                          isHighlighted: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Grid Import: ${projection.projectedMonthlyGridImportKwh.toStringAsFixed(0)} kWh • Export: ${projection.projectedMonthlyGridExportKwh.toStringAsFixed(0)} kWh',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.edit_outlined, size: 14),
                label: const Text('Tariff', style: TextStyle(fontSize: 11)),
                onPressed: () =>
                    ConfigureTariffSheet.show(context, projection.activeTariff),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PredictorKpiTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color accentColor;

  const _PredictorKpiTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: accentColor),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: accentColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _InlineMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          '$label: ',
          style: TextStyle(fontSize: 10, color: colorScheme.onSurfaceVariant),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _HistoryBar extends StatelessWidget {
  final String label;
  final double heightFactor;
  final Color color;
  final bool isHighlighted;

  const _HistoryBar({
    required this.label,
    required this.heightFactor,
    required this.color,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: heightFactor,
                widthFactor: 0.72,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: isHighlighted ? FontWeight.w800 : FontWeight.w500,
              color: isHighlighted
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
