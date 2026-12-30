import 'dart:math';

import 'energy_telemetry_entity.dart';

class EnergyHourlyDataPoint {
  final int hour;
  final double solarKwh;
  final double loadKwh;

  const EnergyHourlyDataPoint({
    required this.hour,
    required this.solarKwh,
    required this.loadKwh,
  });
}

class BillingTariffRecord {
  final String id;
  final String billingMonth;
  final double usdPerKwh;
  final double pkrPerKwh;
  final double peakUsdPerKwh;
  final double offPeakUsdPerKwh;
  final double feedInCreditUsdPerKwh;
  final double billedKwh;
  final double solarOffsetKwh;
  final double totalBillUsd;
  final double totalBillPkr;
  final int updatedAt;

  const BillingTariffRecord({
    required this.id,
    required this.billingMonth,
    required this.usdPerKwh,
    required this.pkrPerKwh,
    required this.peakUsdPerKwh,
    required this.offPeakUsdPerKwh,
    required this.feedInCreditUsdPerKwh,
    required this.billedKwh,
    required this.solarOffsetKwh,
    required this.totalBillUsd,
    required this.totalBillPkr,
    required this.updatedAt,
  });

  double get pkrPerUsdRatio => usdPerKwh > 0 ? pkrPerKwh / usdPerKwh : 300.0;

  double get peakPkrPerKwh => peakUsdPerKwh * pkrPerUsdRatio;
  double get offPeakPkrPerKwh => offPeakUsdPerKwh * pkrPerUsdRatio;
  double get feedInCreditPkrPerKwh => feedInCreditUsdPerKwh * pkrPerUsdRatio;

  BillingTariffRecord copyWith({
    String? id,
    String? billingMonth,
    double? usdPerKwh,
    double? pkrPerKwh,
    double? peakUsdPerKwh,
    double? offPeakUsdPerKwh,
    double? feedInCreditUsdPerKwh,
    double? billedKwh,
    double? solarOffsetKwh,
    double? totalBillUsd,
    double? totalBillPkr,
    int? updatedAt,
  }) {
    return BillingTariffRecord(
      id: id ?? this.id,
      billingMonth: billingMonth ?? this.billingMonth,
      usdPerKwh: usdPerKwh ?? this.usdPerKwh,
      pkrPerKwh: pkrPerKwh ?? this.pkrPerKwh,
      peakUsdPerKwh: peakUsdPerKwh ?? this.peakUsdPerKwh,
      offPeakUsdPerKwh: offPeakUsdPerKwh ?? this.offPeakUsdPerKwh,
      feedInCreditUsdPerKwh:
          feedInCreditUsdPerKwh ?? this.feedInCreditUsdPerKwh,
      billedKwh: billedKwh ?? this.billedKwh,
      solarOffsetKwh: solarOffsetKwh ?? this.solarOffsetKwh,
      totalBillUsd: totalBillUsd ?? this.totalBillUsd,
      totalBillPkr: totalBillPkr ?? this.totalBillPkr,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class LinearRegressionResult {
  final double slope;
  final double intercept;
  final double rSquared;

  const LinearRegressionResult({
    required this.slope,
    required this.intercept,
    required this.rSquared,
  });

  double predict(double x) => (slope * x) + intercept;
}

class UtilityBillProjection {
  static const double epaLbsCo2PerKwh = 0.85;
  static const double kgPerPound = 0.45359237;
  static const double epaKgCo2PerKwh = epaLbsCo2PerKwh * kgPerPound;
  static const double matureTreeKgCo2PerMonth = 21.77 / 12.0;

  final double dailyLoadKwh;
  final double dailySolarKwh;
  final double dailyGridImportKwh;
  final double dailyGridExportKwh;
  final LinearRegressionResult loadRegression;
  final LinearRegressionResult billingTrendRegression;
  final List<double> regressionLinePoints;
  final double projectedMonthlyLoadKwh;
  final double projectedMonthlySolarKwh;
  final double projectedMonthlyGridImportKwh;
  final double projectedMonthlyGridExportKwh;
  final double estimatedMonthlyCostUsd;
  final double estimatedMonthlyCostPkr;
  final double grossMonthlyCostWithoutSolarUsd;
  final double grossMonthlyCostWithoutSolarPkr;
  final double netSolarSavingsUsd;
  final double netSolarSavingsPkr;
  final double netExportCreditUsd;
  final double netExportCreditPkr;
  final double blendedUsdPerKwh;
  final double blendedPkrPerKwh;
  final int cycleDay;
  final int daysInCycle;
  final double cumulativeSolarKwhThisCycle;
  final double cumulativeLbsCo2Saved;
  final double cumulativeKgCo2Saved;
  final double projectedMonthlyKgCo2Saved;
  final double projectedMonthlyTreesEquivalent;
  final bool peakTariffSpikeActive;
  final BillingTariffRecord activeTariff;
  final List<BillingTariffRecord> historicalTariffs;

  const UtilityBillProjection({
    required this.dailyLoadKwh,
    required this.dailySolarKwh,
    required this.dailyGridImportKwh,
    required this.dailyGridExportKwh,
    required this.loadRegression,
    required this.billingTrendRegression,
    required this.regressionLinePoints,
    required this.projectedMonthlyLoadKwh,
    required this.projectedMonthlySolarKwh,
    required this.projectedMonthlyGridImportKwh,
    required this.projectedMonthlyGridExportKwh,
    required this.estimatedMonthlyCostUsd,
    required this.estimatedMonthlyCostPkr,
    required this.grossMonthlyCostWithoutSolarUsd,
    required this.grossMonthlyCostWithoutSolarPkr,
    required this.netSolarSavingsUsd,
    required this.netSolarSavingsPkr,
    required this.netExportCreditUsd,
    required this.netExportCreditPkr,
    required this.blendedUsdPerKwh,
    required this.blendedPkrPerKwh,
    required this.cycleDay,
    required this.daysInCycle,
    required this.cumulativeSolarKwhThisCycle,
    required this.cumulativeLbsCo2Saved,
    required this.cumulativeKgCo2Saved,
    required this.projectedMonthlyKgCo2Saved,
    required this.projectedMonthlyTreesEquivalent,
    required this.peakTariffSpikeActive,
    required this.activeTariff,
    required this.historicalTariffs,
  });

  double get cycleProgress =>
      daysInCycle > 0 ? (cycleDay / daysInCycle).clamp(0.0, 1.0) : 0.0;

  double get solarSelfSufficiencyPercent {
    if (projectedMonthlyLoadKwh <= 0) return 0.0;
    final selfConsumed = max(
      0.0,
      projectedMonthlyLoadKwh - projectedMonthlyGridImportKwh,
    );
    return ((selfConsumed / projectedMonthlyLoadKwh) * 100.0).clamp(0.0, 100.0);
  }

  String get loadTrendLabel {
    if (loadRegression.slope > 0.03) return 'Rising';
    if (loadRegression.slope < -0.03) return 'Easing';
    return 'Stable';
  }
}

class UtilityBillPredictor {
  UtilityBillPredictor._();

  static LinearRegressionResult computeLinearRegression(
    List<double> xs,
    List<double> ys,
  ) {
    final n = min(xs.length, ys.length);
    if (n == 0) {
      return const LinearRegressionResult(
        slope: 0.0,
        intercept: 0.0,
        rSquared: 0.0,
      );
    }
    if (n == 1) {
      return LinearRegressionResult(
        slope: 0.0,
        intercept: ys.first,
        rSquared: 1.0,
      );
    }

    double sumX = 0.0;
    double sumY = 0.0;
    for (int i = 0; i < n; i++) {
      sumX += xs[i];
      sumY += ys[i];
    }

    final meanX = sumX / n;
    final meanY = sumY / n;

    double sxx = 0.0;
    double sxy = 0.0;
    double syy = 0.0;
    for (int i = 0; i < n; i++) {
      final dx = xs[i] - meanX;
      final dy = ys[i] - meanY;
      sxx += dx * dx;
      sxy += dx * dy;
      syy += dy * dy;
    }

    if (sxx == 0.0) {
      return LinearRegressionResult(
        slope: 0.0,
        intercept: meanY,
        rSquared: syy == 0.0 ? 1.0 : 0.0,
      );
    }

    final slope = sxy / sxx;
    final intercept = meanY - (slope * meanX);

    double sse = 0.0;
    for (int i = 0; i < n; i++) {
      final predicted = slope * xs[i] + intercept;
      final residual = ys[i] - predicted;
      sse += residual * residual;
    }

    final rSquared = syy == 0.0 ? 1.0 : (1.0 - (sse / syy)).clamp(0.0, 1.0);

    return LinearRegressionResult(
      slope: slope,
      intercept: intercept,
      rSquared: rSquared,
    );
  }

  static double lbsToKgCo2(double lbs) =>
      lbs * UtilityBillProjection.kgPerPound;

  static double solarKwhToKgCo2(double kwh) =>
      max(0.0, kwh) * UtilityBillProjection.epaKgCo2PerKwh;

  static double solarKwhToLbsCo2(double kwh) =>
      max(0.0, kwh) * UtilityBillProjection.epaLbsCo2PerKwh;

  static int daysInMonth(int year, int month) {
    final nextMonth = month == 12
        ? DateTime(year + 1, 1, 1)
        : DateTime(year, month + 1, 1);
    return nextMonth.subtract(const Duration(days: 1)).day;
  }

  static double _hourlyTariffRateUsd(
    int hour,
    BillingTariffRecord tariff,
    bool peakTariffSpikeActive,
  ) {
    double rate;
    if (hour >= 17 && hour <= 21) {
      rate = tariff.peakUsdPerKwh;
    } else if (hour >= 23 || hour <= 5) {
      rate = tariff.offPeakUsdPerKwh;
    } else {
      rate = tariff.usdPerKwh;
    }

    if (peakTariffSpikeActive) {
      final spikeFloor = tariff.peakUsdPerKwh;
      rate = max(rate * 1.25, spikeFloor);
    }
    return rate;
  }

  static UtilityBillProjection calculateProjection({
    required List<EnergyHourlyDataPoint> hourlyProfile,
    required List<BillingTariffRecord> historicalTariffs,
    EnergyTelemetryEntity? liveTelemetry,
    DateTime? referenceDate,
    bool peakTariffSpikeActive = false,
  }) {
    final now = referenceDate ?? DateTime.now();
    final totalDays = daysInMonth(now.year, now.month);
    final currentDay = now.day.clamp(1, totalDays);

    final activeTariff = historicalTariffs.isNotEmpty
        ? historicalTariffs.last
        : BillingTariffRecord(
            id: 'tariff_default',
            billingMonth: '${now.year}-${now.month.toString().padLeft(2, '0')}',
            usdPerKwh: 0.16,
            pkrPerKwh: 48.0,
            peakUsdPerKwh: 0.48,
            offPeakUsdPerKwh: 0.08,
            feedInCreditUsdPerKwh: 0.06,
            billedKwh: 680.0,
            solarOffsetKwh: 980.0,
            totalBillUsd: 108.80,
            totalBillPkr: 32640.0,
            updatedAt: now.millisecondsSinceEpoch,
          );

    final pkrRatio = activeTariff.pkrPerUsdRatio;

    // 1. OLS Linear Regression over the 24-hour home load telemetry profile
    final xs = hourlyProfile.map((p) => p.hour.toDouble()).toList();
    final loadYs = hourlyProfile.map((p) => p.loadKwh).toList();
    final loadRegression = computeLinearRegression(xs, loadYs);
    final regressionLinePoints = xs
        .map((x) => max(0.0, loadRegression.predict(x)))
        .toList();

    // 2. OLS Linear Regression over historical billing tariffs (cost vs billed kWh)
    final billXs = historicalTariffs.map((t) => t.billedKwh).toList();
    final billYs = historicalTariffs.map((t) => t.totalBillUsd).toList();
    final billingTrendRegression = computeLinearRegression(billXs, billYs);

    // 3. Integrate daily solar, load, import, export, and Time-of-Use tariff costs
    double rawDailyLoad = 0.0;
    double rawDailySolar = 0.0;
    double rawDailyImport = 0.0;
    double rawDailyExport = 0.0;
    double rawGrossCostUsd = 0.0;
    double rawImportCostUsd = 0.0;
    double rawExportCreditUsd = 0.0;

    final currentHour = now.hour;
    EnergyHourlyDataPoint? currentHourPoint;

    for (final point in hourlyProfile) {
      if (point.hour == currentHour) {
        currentHourPoint = point;
      }
      final load = max(0.0, point.loadKwh);
      final solar = max(0.0, point.solarKwh);
      final imported = max(0.0, load - solar);
      final exported = max(0.0, solar - load);
      final rateUsd = _hourlyTariffRateUsd(
        point.hour,
        activeTariff,
        peakTariffSpikeActive,
      );

      rawDailyLoad += load;
      rawDailySolar += solar;
      rawDailyImport += imported;
      rawDailyExport += exported;
      rawGrossCostUsd += load * rateUsd;
      rawImportCostUsd += imported * rateUsd;
      rawExportCreditUsd += exported * activeTariff.feedInCreditUsdPerKwh;
    }

    // 4. Gently blend real-time 2-second smart-meter pulse with the 24h baseline
    double liveLoadDelta = 0.0;
    double liveSolarDelta = 0.0;
    if (liveTelemetry != null && currentHourPoint != null) {
      liveLoadDelta =
          (liveTelemetry.homeLoadKw - currentHourPoint.loadKwh) * 0.15;
      liveSolarDelta =
          (liveTelemetry.solarGenerationKw - currentHourPoint.solarKwh) * 0.15;
    }

    final dailyLoadKwh = max(0.0, rawDailyLoad + liveLoadDelta);
    final dailySolarKwh = max(0.0, rawDailySolar + liveSolarDelta);

    final loadScale = rawDailyLoad > 0 ? dailyLoadKwh / rawDailyLoad : 1.0;
    final solarScale = rawDailySolar > 0 ? dailySolarKwh / rawDailySolar : 1.0;

    final dailyGridImportKwh = max(
      0.0,
      rawDailyImport + max(0.0, liveLoadDelta - liveSolarDelta),
    );
    final dailyGridExportKwh = max(
      0.0,
      rawDailyExport + max(0.0, liveSolarDelta - liveLoadDelta),
    );

    // Regression drift factor subtly reflects intra-day trend while clamped for stability
    final midDayFit = loadRegression.predict(12.0);
    final endDayFit = loadRegression.predict(23.0);
    final rawDriftRatio = midDayFit > 0.1
        ? 1.0 + ((endDayFit - midDayFit) / (midDayFit * 24.0))
        : 1.0;
    final driftFactor = rawDriftRatio.clamp(0.92, 1.12);

    // 5. Project 30-day / billing-month totals
    final cycleDaysDouble = totalDays.toDouble();
    final projectedMonthlyLoadKwh =
        dailyLoadKwh * cycleDaysDouble * driftFactor;
    final projectedMonthlySolarKwh = dailySolarKwh * cycleDaysDouble;
    final projectedMonthlyGridImportKwh =
        dailyGridImportKwh * cycleDaysDouble * driftFactor;
    final projectedMonthlyGridExportKwh = dailyGridExportKwh * cycleDaysDouble;

    final grossMonthlyCostWithoutSolarUsd =
        rawGrossCostUsd * loadScale * cycleDaysDouble * driftFactor;
    final grossMonthlyCostWithoutSolarPkr =
        grossMonthlyCostWithoutSolarUsd * pkrRatio;

    final importMonthlyCostUsd =
        rawImportCostUsd *
        (rawDailyImport > 0 ? dailyGridImportKwh / rawDailyImport : loadScale) *
        cycleDaysDouble *
        driftFactor;
    final netExportCreditUsd =
        rawExportCreditUsd * solarScale * cycleDaysDouble;
    final netExportCreditPkr = netExportCreditUsd * pkrRatio;

    // Incorporate subtle historical billing regression reconciliation when available
    final regressionBaselineUsd = historicalTariffs.length >= 2
        ? max(
            0.0,
            billingTrendRegression.predict(projectedMonthlyGridImportKwh),
          )
        : importMonthlyCostUsd;
    final blendedImportCostUsd =
        historicalTariffs.length >= 2 && !peakTariffSpikeActive
        ? (importMonthlyCostUsd * 0.85) + (regressionBaselineUsd * 0.15)
        : importMonthlyCostUsd;

    final estimatedMonthlyCostUsd = max(
      0.0,
      blendedImportCostUsd - netExportCreditUsd,
    );
    final estimatedMonthlyCostPkr = estimatedMonthlyCostUsd * pkrRatio;

    final netSolarSavingsUsd = max(
      0.0,
      grossMonthlyCostWithoutSolarUsd - estimatedMonthlyCostUsd,
    );
    final netSolarSavingsPkr = netSolarSavingsUsd * pkrRatio;

    final blendedUsdPerKwh = projectedMonthlyGridImportKwh > 0
        ? (importMonthlyCostUsd / projectedMonthlyGridImportKwh)
        : activeTariff.usdPerKwh;
    final blendedPkrPerKwh = blendedUsdPerKwh * pkrRatio;

    // 6. EPA Carbon Offset Calculation (0.85 lbs CO2 / kWh)
    final fractionOfToday = ((now.hour * 60 + now.minute) / 1440.0).clamp(
      0.05,
      1.0,
    );
    final effectiveElapsedDays = (currentDay - 1) + fractionOfToday;
    final cumulativeSolarKwhThisCycle = dailySolarKwh * effectiveElapsedDays;
    final cumulativeLbsCo2Saved = solarKwhToLbsCo2(cumulativeSolarKwhThisCycle);
    final cumulativeKgCo2Saved = lbsToKgCo2(cumulativeLbsCo2Saved);
    final projectedMonthlyKgCo2Saved = solarKwhToKgCo2(
      projectedMonthlySolarKwh,
    );
    final projectedMonthlyTreesEquivalent =
        projectedMonthlyKgCo2Saved /
        UtilityBillProjection.matureTreeKgCo2PerMonth;

    return UtilityBillProjection(
      dailyLoadKwh: dailyLoadKwh,
      dailySolarKwh: dailySolarKwh,
      dailyGridImportKwh: dailyGridImportKwh,
      dailyGridExportKwh: dailyGridExportKwh,
      loadRegression: loadRegression,
      billingTrendRegression: billingTrendRegression,
      regressionLinePoints: regressionLinePoints,
      projectedMonthlyLoadKwh: projectedMonthlyLoadKwh,
      projectedMonthlySolarKwh: projectedMonthlySolarKwh,
      projectedMonthlyGridImportKwh: projectedMonthlyGridImportKwh,
      projectedMonthlyGridExportKwh: projectedMonthlyGridExportKwh,
      estimatedMonthlyCostUsd: estimatedMonthlyCostUsd,
      estimatedMonthlyCostPkr: estimatedMonthlyCostPkr,
      grossMonthlyCostWithoutSolarUsd: grossMonthlyCostWithoutSolarUsd,
      grossMonthlyCostWithoutSolarPkr: grossMonthlyCostWithoutSolarPkr,
      netSolarSavingsUsd: netSolarSavingsUsd,
      netSolarSavingsPkr: netSolarSavingsPkr,
      netExportCreditUsd: netExportCreditUsd,
      netExportCreditPkr: netExportCreditPkr,
      blendedUsdPerKwh: blendedUsdPerKwh,
      blendedPkrPerKwh: blendedPkrPerKwh,
      cycleDay: currentDay,
      daysInCycle: totalDays,
      cumulativeSolarKwhThisCycle: cumulativeSolarKwhThisCycle,
      cumulativeLbsCo2Saved: cumulativeLbsCo2Saved,
      cumulativeKgCo2Saved: cumulativeKgCo2Saved,
      projectedMonthlyKgCo2Saved: projectedMonthlyKgCo2Saved,
      projectedMonthlyTreesEquivalent: projectedMonthlyTreesEquivalent,
      peakTariffSpikeActive: peakTariffSpikeActive,
      activeTariff: activeTariff,
      historicalTariffs: List.unmodifiable(historicalTariffs),
    );
  }
}
