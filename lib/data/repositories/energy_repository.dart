import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../../core/platform/matter_native_bridge.dart';
import '../../domain/entities/utility_bill_projection.dart';
import '../models/billing_tariff_model.dart';
import '../models/energy_telemetry_model.dart';

export '../../domain/entities/utility_bill_projection.dart'
    show EnergyHourlyDataPoint;

class PowerConsumerItem {
  final String name;
  final String room;
  final double currentWatts;
  final double monthlyKwh;
  final double monthlyCostUsd;
  final double monthlyCostPkr;

  const PowerConsumerItem({
    required this.name,
    required this.room,
    required this.currentWatts,
    required this.monthlyKwh,
    required this.monthlyCostUsd,
    required this.monthlyCostPkr,
  });
}

class EnergyRepository {
  final MatterNativeBridge matterBridge;
  final AppDatabase? appDatabase;

  EnergyRepository({required this.matterBridge, this.appDatabase});

  Stream<EnergyTelemetryModel> getTelemetryStream() {
    return matterBridge.getEnergyTelemetryStream().map((data) {
      return EnergyTelemetryModel.fromMap(data);
    });
  }

  List<EnergyHourlyDataPoint> get24HourEnergyProfile() {
    // Generate realistic 24-hour diurnal solar bell curve + dual peak consumption
    final points = <EnergyHourlyDataPoint>[];
    for (int h = 0; h < 24; h++) {
      double solar = 0.0;
      if (h >= 6 && h <= 18) {
        // Bell curve peaking at hour 12-13
        final angle = (h - 6) / 12 * pi;
        solar = 5.2 * sin(angle);
        if (solar < 0) solar = 0;
      }

      // Home load with morning peak (7-9am) and evening peak (18-22pm)
      double load = 1.2;
      if (h >= 7 && h <= 9) {
        load = 3.4 + 0.4 * sin((h - 7) / 2 * pi);
      } else if (h >= 17 && h <= 22) {
        load = 4.2 + 0.6 * sin((h - 17) / 5 * pi);
      } else if (h >= 10 && h <= 16) {
        load = 2.1;
      }

      points.add(
        EnergyHourlyDataPoint(
          hour: h,
          solarKwh: double.parse(solar.toStringAsFixed(2)),
          loadKwh: double.parse(load.toStringAsFixed(2)),
        ),
      );
    }
    return points;
  }

  static List<BillingTariffModel> defaultHistoricalTariffs() {
    final now = DateTime.now().millisecondsSinceEpoch;
    return [
      BillingTariffModel(
        id: 'tariff_2026_07',
        billingMonth: '2026-07',
        usdPerKwh: 0.15,
        pkrPerKwh: 45.0,
        peakUsdPerKwh: 0.44,
        offPeakUsdPerKwh: 0.08,
        feedInCreditUsdPerKwh: 0.06,
        billedKwh: 820.0,
        solarOffsetKwh: 1240.0,
        totalBillUsd: 142.80,
        totalBillPkr: 42840.0,
        updatedAt: now,
      ),
      BillingTariffModel(
        id: 'tariff_2026_08',
        billingMonth: '2026-08',
        usdPerKwh: 0.15,
        pkrPerKwh: 45.0,
        peakUsdPerKwh: 0.46,
        offPeakUsdPerKwh: 0.08,
        feedInCreditUsdPerKwh: 0.06,
        billedKwh: 790.0,
        solarOffsetKwh: 1190.0,
        totalBillUsd: 138.40,
        totalBillPkr: 41520.0,
        updatedAt: now,
      ),
      BillingTariffModel(
        id: 'tariff_2026_09',
        billingMonth: '2026-09',
        usdPerKwh: 0.16,
        pkrPerKwh: 48.0,
        peakUsdPerKwh: 0.46,
        offPeakUsdPerKwh: 0.08,
        feedInCreditUsdPerKwh: 0.06,
        billedKwh: 710.0,
        solarOffsetKwh: 1110.0,
        totalBillUsd: 128.50,
        totalBillPkr: 38550.0,
        updatedAt: now,
      ),
      BillingTariffModel(
        id: 'tariff_2026_10',
        billingMonth: '2026-10',
        usdPerKwh: 0.16,
        pkrPerKwh: 48.0,
        peakUsdPerKwh: 0.48,
        offPeakUsdPerKwh: 0.08,
        feedInCreditUsdPerKwh: 0.06,
        billedKwh: 665.0,
        solarOffsetKwh: 1020.0,
        totalBillUsd: 121.20,
        totalBillPkr: 36360.0,
        updatedAt: now,
      ),
      BillingTariffModel(
        id: 'tariff_2026_11',
        billingMonth: '2026-11',
        usdPerKwh: 0.16,
        pkrPerKwh: 48.0,
        peakUsdPerKwh: 0.48,
        offPeakUsdPerKwh: 0.08,
        feedInCreditUsdPerKwh: 0.06,
        billedKwh: 740.0,
        solarOffsetKwh: 940.0,
        totalBillUsd: 134.90,
        totalBillPkr: 40470.0,
        updatedAt: now,
      ),
      BillingTariffModel(
        id: 'tariff_2026_12',
        billingMonth: '2026-12',
        usdPerKwh: 0.16,
        pkrPerKwh: 48.0,
        peakUsdPerKwh: 0.48,
        offPeakUsdPerKwh: 0.08,
        feedInCreditUsdPerKwh: 0.06,
        billedKwh: 865.0,
        solarOffsetKwh: 1120.0,
        totalBillUsd: 159.40,
        totalBillPkr: 47820.0,
        updatedAt: now,
      ),
    ];
  }

  Future<List<BillingTariffModel>> getHistoricalTariffs() async {
    final dbProvider = appDatabase;
    if (dbProvider == null) return defaultHistoricalTariffs();

    try {
      final db = await dbProvider.database;
      final maps = await db.query(
        'billing_tariffs',
        orderBy: 'billing_month ASC',
      );
      if (maps.isEmpty) return defaultHistoricalTariffs();
      return maps.map((m) => BillingTariffModel.fromMap(m)).toList();
    } catch (_) {
      return defaultHistoricalTariffs();
    }
  }

  Future<void> upsertTariff(BillingTariffModel tariff) async {
    final dbProvider = appDatabase;
    if (dbProvider == null) return;

    final db = await dbProvider.database;
    await db.insert(
      'billing_tariffs',
      tariff.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  List<PowerConsumerItem> getTopConsumers({
    double usdPerKwh = 0.16,
    double pkrPerKwh = 48.0,
  }) {
    return [
      PowerConsumerItem(
        name: 'Living Climate Controller (HVAC)',
        room: 'Living Room',
        currentWatts: 840.0,
        monthlyKwh: 242.0,
        monthlyCostUsd: 242.0 * usdPerKwh,
        monthlyCostPkr: 242.0 * pkrPerKwh,
      ),
      PowerConsumerItem(
        name: 'Culinary Induction & Luminaire',
        room: 'Kitchen',
        currentWatts: 185.0,
        monthlyKwh: 58.0,
        monthlyCostUsd: 58.0 * usdPerKwh,
        monthlyCostPkr: 58.0 * pkrPerKwh,
      ),
      PowerConsumerItem(
        name: 'Solar Inverter Cooling & Logic',
        room: 'Solar Garage',
        currentWatts: 35.0,
        monthlyKwh: 25.2,
        monthlyCostUsd: 25.2 * usdPerKwh,
        monthlyCostPkr: 25.2 * pkrPerKwh,
      ),
      PowerConsumerItem(
        name: 'Studio Workstation & Spotlight',
        room: 'Home Office',
        currentWatts: 28.0,
        monthlyKwh: 20.1,
        monthlyCostUsd: 20.1 * usdPerKwh,
        monthlyCostPkr: 20.1 * pkrPerKwh,
      ),
      PowerConsumerItem(
        name: 'Nexus Border Router & Mesh Hub',
        room: 'Network Hub',
        currentWatts: 14.5,
        monthlyKwh: 10.4,
        monthlyCostUsd: 10.4 * usdPerKwh,
        monthlyCostPkr: 10.4 * pkrPerKwh,
      ),
    ];
  }
}
