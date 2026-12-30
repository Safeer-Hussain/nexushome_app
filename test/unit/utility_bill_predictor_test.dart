import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_home_app/core/database/app_database.dart';
import 'package:nexus_home_app/core/platform/matter_native_bridge.dart';
import 'package:nexus_home_app/data/models/energy_telemetry_model.dart';
import 'package:nexus_home_app/data/repositories/energy_repository.dart';
import 'package:nexus_home_app/domain/entities/utility_bill_projection.dart';
import 'package:nexus_home_app/presentation/providers/energy_provider.dart';

import '../helpers/mock_repositories.dart';

void main() {
  group('UtilityBillPredictor Mathematical Regression & EPA Carbon Tests', () {
    test('computeLinearRegression solves exact linear trend with R2 = 1.0', () {
      final xs = [0.0, 1.0, 2.0, 3.0, 4.0];
      final ys = [2.0, 5.0, 8.0, 11.0, 14.0]; // y = 3x + 2

      final result = UtilityBillPredictor.computeLinearRegression(xs, ys);
      expect(result.slope, closeTo(3.0, 1e-9));
      expect(result.intercept, closeTo(2.0, 1e-9));
      expect(result.rSquared, closeTo(1.0, 1e-9));
      expect(result.predict(5.0), closeTo(17.0, 1e-9));
    });

    test(
      'computeLinearRegression handles empty, single, and constant input',
      () {
        final empty = UtilityBillPredictor.computeLinearRegression([], []);
        expect(empty.slope, equals(0.0));
        expect(empty.rSquared, equals(0.0));

        final single = UtilityBillPredictor.computeLinearRegression(
          [4.0],
          [7.5],
        );
        expect(single.slope, equals(0.0));
        expect(single.intercept, equals(7.5));
        expect(single.rSquared, equals(1.0));

        final flat = UtilityBillPredictor.computeLinearRegression(
          [0.0, 1.0, 2.0],
          [3.0, 3.0, 3.0],
        );
        expect(flat.slope, equals(0.0));
        expect(flat.intercept, closeTo(3.0, 1e-9));
        expect(flat.rSquared, equals(1.0));
      },
    );

    test('EPA carbon offset strictly applies 0.85 lbs CO2 per kWh factor', () {
      const solarKwh = 1000.0;
      final lbs = UtilityBillPredictor.solarKwhToLbsCo2(solarKwh);
      final kg = UtilityBillPredictor.solarKwhToKgCo2(solarKwh);

      expect(lbs, closeTo(850.0, 1e-6));
      expect(kg, closeTo(850.0 * 0.45359237, 1e-6));
      expect(UtilityBillPredictor.solarKwhToKgCo2(-50.0), equals(0.0));
    });

    test(
      'calculateProjection computes USD/PKR cost, solar savings, and cycle CO2',
      () {
        final repo = FakeEnergyRepository();
        final profile = repo.get24HourEnergyProfile();
        final tariffs = EnergyRepository.defaultHistoricalTariffs();

        final day10 = UtilityBillPredictor.calculateProjection(
          hourlyProfile: profile,
          historicalTariffs: tariffs,
          referenceDate: DateTime(2026, 12, 10, 12, 0),
        );
        final day25 = UtilityBillPredictor.calculateProjection(
          hourlyProfile: profile,
          historicalTariffs: tariffs,
          referenceDate: DateTime(2026, 12, 25, 12, 0),
        );

        expect(day10.estimatedMonthlyCostUsd, greaterThan(0.0));
        expect(
          day10.estimatedMonthlyCostPkr,
          closeTo(
            day10.estimatedMonthlyCostUsd * day10.activeTariff.pkrPerUsdRatio,
            0.01,
          ),
        );
        expect(day10.netSolarSavingsUsd, greaterThan(0.0));
        expect(day10.regressionLinePoints.length, equals(24));
        expect(
          day25.cumulativeKgCo2Saved,
          greaterThan(day10.cumulativeKgCo2Saved),
        );
        expect(day25.cycleDay, equals(25));
        expect(day25.daysInCycle, equals(31));
        expect(day25.projectedMonthlyTreesEquivalent, greaterThan(0.0));
      },
    );

    test(
      'Peak tariff spike and live telemetry increase forecast dynamically',
      () {
        final repo = FakeEnergyRepository();
        final profile = repo.get24HourEnergyProfile();
        final tariffs = EnergyRepository.defaultHistoricalTariffs();
        final refDate = DateTime(2026, 12, 15, 18, 0);

        final baseline = UtilityBillPredictor.calculateProjection(
          hourlyProfile: profile,
          historicalTariffs: tariffs,
          referenceDate: refDate,
        );

        final spiked = UtilityBillPredictor.calculateProjection(
          hourlyProfile: profile,
          historicalTariffs: tariffs,
          referenceDate: refDate,
          peakTariffSpikeActive: true,
        );

        final highLoadLive = UtilityBillPredictor.calculateProjection(
          hourlyProfile: profile,
          historicalTariffs: tariffs,
          referenceDate: refDate,
          liveTelemetry: EnergyTelemetryModel(
            timestamp: refDate.millisecondsSinceEpoch,
            homeLoadWatts: 9500,
            solarGenerationWatts: 1200,
            batterySocPercent: 55.0,
            gridImportExportKw: 8.3,
            lineVoltageV: 228.5,
            threadMeshLatencyMs: 13,
          ),
        );

        expect(
          spiked.estimatedMonthlyCostUsd,
          greaterThan(baseline.estimatedMonthlyCostUsd),
        );
        expect(
          highLoadLive.projectedMonthlyLoadKwh,
          greaterThan(baseline.projectedMonthlyLoadKwh),
        );
        expect(
          highLoadLive.estimatedMonthlyCostUsd,
          greaterThan(baseline.estimatedMonthlyCostUsd),
        );
      },
    );

    test('HistoricalTariffsNotifier persists tariff updates immutably to repository', () async {
      final repo = FakeEnergyRepository();
      final notifier = HistoricalTariffsNotifier(repo);
      await notifier.loadTariffs();

      final initialCount = notifier.state.length;
      expect(initialCount, equals(6));

      await notifier.updateActiveTariff(
        usdPerKwh: 0.22,
        pkrPerKwh: 66.0,
        peakUsdPerKwh: 0.58,
        offPeakUsdPerKwh: 0.10,
        feedInCreditUsdPerKwh: 0.09,
      );

      expect(notifier.state.length, equals(initialCount));
      expect(notifier.state.last.usdPerKwh, equals(0.22));
      expect(notifier.state.last.pkrPerKwh, equals(66.0));
      expect(repo.tariffs.last.peakUsdPerKwh, equals(0.58));
    });

    test('AppDatabase v3 seeds billing_tariffs and persists tariff upserts in memory', () async {
      final db = AppDatabase.instance;
      await db.initInMemory();
      addTearDown(() async => db.close());

      final repo = EnergyRepository(
        matterBridge: MatterNativeBridge(),
        appDatabase: db,
      );
      final seeded = await repo.getHistoricalTariffs();
      expect(seeded.length, equals(6));
      expect(seeded.first.billingMonth, equals('2026-07'));
      expect(seeded.last.billingMonth, equals('2026-12'));

      final modified = seeded.last.copyWith(usdPerKwh: 0.25, pkrPerKwh: 75.0);
      final rows = await db.database;
      await rows.update(
        'billing_tariffs',
        {'usd_per_kwh': modified.usdPerKwh, 'pkr_per_kwh': modified.pkrPerKwh},
        where: 'id = ?',
        whereArgs: [modified.id],
      );

      final reloaded = await repo.getHistoricalTariffs();
      expect(reloaded.last.usdPerKwh, equals(0.25));
      expect(reloaded.last.pkrPerKwh, equals(75.0));
    });
  });
}
