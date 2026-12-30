import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../domain/entities/utility_bill_projection.dart';
import '../../providers/energy_provider.dart';

class ConfigureTariffSheet extends ConsumerStatefulWidget {
  final BillingTariffRecord activeTariff;

  const ConfigureTariffSheet({super.key, required this.activeTariff});

  static Future<void> show(
    BuildContext context,
    BillingTariffRecord activeTariff,
  ) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ConfigureTariffSheet(activeTariff: activeTariff),
    );
  }

  @override
  ConsumerState<ConfigureTariffSheet> createState() =>
      _ConfigureTariffSheetState();
}

class _ConfigureTariffSheetState extends ConsumerState<ConfigureTariffSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _usdController;
  late final TextEditingController _pkrController;
  late final TextEditingController _peakUsdController;
  late final TextEditingController _offPeakUsdController;
  late final TextEditingController _feedInUsdController;

  @override
  void initState() {
    super.initState();
    final t = widget.activeTariff;
    _usdController = TextEditingController(
      text: t.usdPerKwh.toStringAsFixed(2),
    );
    _pkrController = TextEditingController(
      text: t.pkrPerKwh.toStringAsFixed(1),
    );
    _peakUsdController = TextEditingController(
      text: t.peakUsdPerKwh.toStringAsFixed(2),
    );
    _offPeakUsdController = TextEditingController(
      text: t.offPeakUsdPerKwh.toStringAsFixed(2),
    );
    _feedInUsdController = TextEditingController(
      text: t.feedInCreditUsdPerKwh.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _usdController.dispose();
    _pkrController.dispose();
    _peakUsdController.dispose();
    _offPeakUsdController.dispose();
    _feedInUsdController.dispose();
    super.dispose();
  }

  String? _validateRate(
    String? raw, {
    required String fieldName,
    double min = 0.01,
    double max = 5.0,
  }) {
    if (raw == null || raw.trim().isEmpty) {
      return '$fieldName is required.';
    }
    final value = double.tryParse(raw.trim());
    if (value == null) {
      return 'Enter a valid numeric rate.';
    }
    if (value < min || value > max) {
      return '$fieldName must be between $min and $max.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final usdRate = double.parse(_usdController.text.trim());
    final pkrRate = double.parse(_pkrController.text.trim());
    final peakUsd = double.parse(_peakUsdController.text.trim());
    final offPeakUsd = double.parse(_offPeakUsdController.text.trim());
    final feedInUsd = double.parse(_feedInUsdController.text.trim());

    await ref
        .read(historicalTariffsProvider.notifier)
        .updateActiveTariff(
          usdPerKwh: usdRate,
          pkrPerKwh: pkrRate,
          peakUsdPerKwh: peakUsd,
          offPeakUsdPerKwh: offPeakUsd,
          feedInCreditUsdPerKwh: feedInUsd,
        );

    if (!mounted) return;
    Navigator.pop(context);
    AppFeedback.showSuccess(
      context,
      'Utility tariff rates saved to SQLite. Billing regression updated.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Configure Billing Tariff Rates',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Cycle ${widget.activeTariff.billingMonth} • Updates regression bill predictor locally in SQLite.',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('field_tariff_usd'),
                        controller: _usdController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Standard (USD/kWh)',
                          prefixIcon: const Icon(
                            Icons.attach_money_rounded,
                            size: 18,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (v) => _validateRate(
                          v,
                          fieldName: 'USD rate',
                          min: 0.01,
                          max: 2.50,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        key: const Key('field_tariff_pkr'),
                        controller: _pkrController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Standard (PKR/kWh)',
                          prefixIcon: const Icon(
                            Icons.currency_exchange_rounded,
                            size: 18,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (v) => _validateRate(
                          v,
                          fieldName: 'PKR rate',
                          min: 1.0,
                          max: 500.0,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('field_tariff_peak'),
                        controller: _peakUsdController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Peak 17-21 (USD)',
                          prefixIcon: const Icon(
                            Icons.trending_up_rounded,
                            size: 18,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (v) {
                          final baseErr = _validateRate(
                            v,
                            fieldName: 'Peak rate',
                            min: 0.01,
                            max: 5.0,
                          );
                          if (baseErr != null) return baseErr;
                          final peak = double.parse(v!.trim());
                          final offPeak = double.tryParse(
                            _offPeakUsdController.text.trim(),
                          );
                          if (offPeak != null && peak < offPeak) {
                            return 'Must be >= off-peak.';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        key: const Key('field_tariff_offpeak'),
                        controller: _offPeakUsdController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Off-Peak (USD)',
                          prefixIcon: const Icon(
                            Icons.nightlight_round,
                            size: 18,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (v) => _validateRate(
                          v,
                          fieldName: 'Off-peak rate',
                          min: 0.01,
                          max: 2.50,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('field_tariff_feedin'),
                  controller: _feedInUsdController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Solar Net-Metering Feed-in Credit (USD/kWh)',
                    prefixIcon: const Icon(Icons.solar_power_rounded, size: 18),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) => _validateRate(
                    v,
                    fieldName: 'Feed-in credit',
                    min: 0.0,
                    max: 2.0,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    key: const Key('btn_save_tariff_rates'),
                    icon: const Icon(Icons.save_rounded),
                    label: const Text(
                      'Save Tariff & Recalculate Bill',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
