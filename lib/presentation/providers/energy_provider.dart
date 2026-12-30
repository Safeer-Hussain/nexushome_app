import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/injection.dart';
import '../../data/models/billing_tariff_model.dart';
import '../../data/repositories/energy_repository.dart';
import '../../domain/entities/energy_telemetry_entity.dart';
import '../../domain/entities/utility_bill_projection.dart';
import 'recruiter_debug_provider.dart';

final energyRepositoryProvider = Provider<EnergyRepository>((ref) {
  return getIt<EnergyRepository>();
});

final energyTelemetryStreamProvider =
    StreamProvider.autoDispose<EnergyTelemetryEntity>((ref) {
      final repo = ref.watch(energyRepositoryProvider);
      return repo.getTelemetryStream();
    });

final hourlyEnergyProfileProvider = Provider<List<EnergyHourlyDataPoint>>((
  ref,
) {
  final repo = ref.watch(energyRepositoryProvider);
  return repo.get24HourEnergyProfile();
});

final historicalTariffsProvider =
    StateNotifierProvider<HistoricalTariffsNotifier, List<BillingTariffRecord>>(
      (ref) {
        final repo = ref.watch(energyRepositoryProvider);
        return HistoricalTariffsNotifier(repo);
      },
    );

class HistoricalTariffsNotifier
    extends StateNotifier<List<BillingTariffRecord>> {
  final EnergyRepository _repository;

  HistoricalTariffsNotifier(this._repository)
    : super(EnergyRepository.defaultHistoricalTariffs()) {
    loadTariffs();
  }

  Future<void> loadTariffs() async {
    try {
      final records = await _repository.getHistoricalTariffs();
      if (mounted && records.isNotEmpty) {
        state = records;
      }
    } catch (_) {
      // Keep default seeded tariffs in isolated environments
    }
  }

  Future<void> updateActiveTariff({
    required double usdPerKwh,
    required double pkrPerKwh,
    required double peakUsdPerKwh,
    required double offPeakUsdPerKwh,
    required double feedInCreditUsdPerKwh,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final current = state.isNotEmpty
        ? state.last
        : EnergyRepository.defaultHistoricalTariffs().last;

    final updated = current.copyWith(
      usdPerKwh: usdPerKwh,
      pkrPerKwh: pkrPerKwh,
      peakUsdPerKwh: peakUsdPerKwh,
      offPeakUsdPerKwh: offPeakUsdPerKwh,
      feedInCreditUsdPerKwh: feedInCreditUsdPerKwh,
      updatedAt: now,
    );

    if (state.isEmpty) {
      state = [updated];
    } else {
      state = [
        for (int i = 0; i < state.length; i++)
          if (i == state.length - 1) updated else state[i],
      ];
    }

    await _repository.upsertTariff(BillingTariffModel.fromEntity(updated));
  }
}

final utilityBillProjectionProvider = Provider<UtilityBillProjection>((ref) {
  final profile = ref.watch(hourlyEnergyProfileProvider);
  final historicalTariffs = ref.watch(historicalTariffsProvider);
  final liveTelemetry = ref.watch(energyTelemetryStreamProvider).valueOrNull;
  final peakTariffSpikeActive = ref.watch(
    recruiterDebugProvider.select((s) => s.peakTariffSpikeActive),
  );

  return UtilityBillPredictor.calculateProjection(
    hourlyProfile: profile,
    historicalTariffs: historicalTariffs,
    liveTelemetry: liveTelemetry,
    peakTariffSpikeActive: peakTariffSpikeActive,
  );
});

final topConsumersListProvider = Provider<List<PowerConsumerItem>>((ref) {
  final repo = ref.watch(energyRepositoryProvider);
  final tariffs = ref.watch(historicalTariffsProvider);
  final active = tariffs.isNotEmpty ? tariffs.last : null;
  return repo.getTopConsumers(
    usdPerKwh: active?.usdPerKwh ?? 0.16,
    pkrPerKwh: active?.pkrPerKwh ?? 48.0,
  );
});

final energyCurrencyProvider = StateProvider<String>((ref) => 'USD');
