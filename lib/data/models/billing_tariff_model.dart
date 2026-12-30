import '../../domain/entities/utility_bill_projection.dart';

class BillingTariffModel extends BillingTariffRecord {
  const BillingTariffModel({
    required super.id,
    required super.billingMonth,
    required super.usdPerKwh,
    required super.pkrPerKwh,
    required super.peakUsdPerKwh,
    required super.offPeakUsdPerKwh,
    required super.feedInCreditUsdPerKwh,
    required super.billedKwh,
    required super.solarOffsetKwh,
    required super.totalBillUsd,
    required super.totalBillPkr,
    required super.updatedAt,
  });

  factory BillingTariffModel.fromMap(Map<String, dynamic> map) {
    return BillingTariffModel(
      id: map['id'] as String,
      billingMonth: map['billing_month'] as String,
      usdPerKwh: (map['usd_per_kwh'] as num).toDouble(),
      pkrPerKwh: (map['pkr_per_kwh'] as num).toDouble(),
      peakUsdPerKwh: (map['peak_usd_per_kwh'] as num).toDouble(),
      offPeakUsdPerKwh: (map['off_peak_usd_per_kwh'] as num).toDouble(),
      feedInCreditUsdPerKwh: (map['feed_in_credit_usd_per_kwh'] as num)
          .toDouble(),
      billedKwh: (map['billed_kwh'] as num).toDouble(),
      solarOffsetKwh: (map['solar_offset_kwh'] as num).toDouble(),
      totalBillUsd: (map['total_bill_usd'] as num).toDouble(),
      totalBillPkr: (map['total_bill_pkr'] as num).toDouble(),
      updatedAt:
          map['updated_at'] as int? ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'billing_month': billingMonth,
      'usd_per_kwh': usdPerKwh,
      'pkr_per_kwh': pkrPerKwh,
      'peak_usd_per_kwh': peakUsdPerKwh,
      'off_peak_usd_per_kwh': offPeakUsdPerKwh,
      'feed_in_credit_usd_per_kwh': feedInCreditUsdPerKwh,
      'billed_kwh': billedKwh,
      'solar_offset_kwh': solarOffsetKwh,
      'total_bill_usd': totalBillUsd,
      'total_bill_pkr': totalBillPkr,
      'updated_at': updatedAt,
    };
  }

  factory BillingTariffModel.fromEntity(BillingTariffRecord entity) {
    return BillingTariffModel(
      id: entity.id,
      billingMonth: entity.billingMonth,
      usdPerKwh: entity.usdPerKwh,
      pkrPerKwh: entity.pkrPerKwh,
      peakUsdPerKwh: entity.peakUsdPerKwh,
      offPeakUsdPerKwh: entity.offPeakUsdPerKwh,
      feedInCreditUsdPerKwh: entity.feedInCreditUsdPerKwh,
      billedKwh: entity.billedKwh,
      solarOffsetKwh: entity.solarOffsetKwh,
      totalBillUsd: entity.totalBillUsd,
      totalBillPkr: entity.totalBillPkr,
      updatedAt: entity.updatedAt,
    );
  }
}
