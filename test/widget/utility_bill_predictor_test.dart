import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_home_app/core/di/injection.dart';
import 'package:nexus_home_app/core/theme/app_theme.dart';
import 'package:nexus_home_app/data/repositories/automation_repository.dart';
import 'package:nexus_home_app/data/repositories/device_repository.dart';
import 'package:nexus_home_app/data/repositories/emergency_repository.dart';
import 'package:nexus_home_app/data/repositories/energy_repository.dart';
import 'package:nexus_home_app/data/repositories/media_player_repository.dart';
import 'package:nexus_home_app/data/repositories/mesh_repository.dart';
import 'package:nexus_home_app/presentation/energy/energy_view.dart';
import 'package:nexus_home_app/presentation/energy/widgets/configure_tariff_sheet.dart';
import 'package:nexus_home_app/presentation/energy/widgets/utility_bill_predictor_card.dart';
import 'package:nexus_home_app/presentation/providers/energy_provider.dart';

import '../helpers/mock_repositories.dart';

void main() {
  late FakeEnergyRepository energyRepo;

  setUp(() {
    getIt.reset();
    energyRepo = FakeEnergyRepository();
    getIt.registerSingleton<DeviceRepository>(FakeDeviceRepository());
    getIt.registerSingleton<MeshRepository>(FakeMeshRepository());
    getIt.registerSingleton<AutomationRepository>(FakeAutomationRepository());
    getIt.registerSingleton<EmergencyRepository>(FakeEmergencyRepository());
    getIt.registerSingleton<EnergyRepository>(energyRepo);
    getIt.registerSingleton<MediaPlayerRepository>(FakeMediaPlayerRepository());
    setupDependencyInjection();
  });

  testWidgets(
    'EnergyView renders UtilityBillPredictorCard with USD/PKR toggle and kg CO2 offset',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [energyRepositoryProvider.overrideWithValue(energyRepo)],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(body: EnergyView()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(UtilityBillPredictorCard), findsOneWidget);
      expect(find.text('Monthly Utility Bill & Carbon Offset'), findsOneWidget);
      expect(find.text('Est. Monthly Bill (USD)'), findsOneWidget);
      expect(find.text('Cycle CO2 Saved'), findsOneWidget);
      expect(find.textContaining('kg CO2'), findsWidgets);
      expect(find.textContaining('0.85 lbs CO2/kWh'), findsOneWidget);
      expect(find.text('Trend'), findsOneWidget);

      // Toggle currency from USD to PKR in PowerConsumersList segmented button
      final pkrBtn = find.text('PKR');
      await tester.ensureVisible(pkrBtn);
      await tester.tap(pkrBtn);
      await tester.pumpAndSettle();

      expect(find.text('Est. Monthly Bill (PKR)'), findsOneWidget);
      expect(find.textContaining('PKR '), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ConfigureTariffSheet validates invalid input and saves valid rates',
    (tester) async {
      final activeTariff = EnergyRepository.defaultHistoricalTariffs().last;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [energyRepositoryProvider.overrideWithValue(energyRepo)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: ConfigureTariffSheet(activeTariff: activeTariff),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Clear USD rate and verify inline error
      final usdField = find.byKey(const Key('field_tariff_usd'));
      await tester.enterText(usdField, 'abc');
      final saveBtn = find.byKey(const Key('btn_save_tariff_rates'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid numeric rate.'), findsOneWidget);

      // Enter valid rates and save
      await tester.enterText(usdField, '0.20');
      await tester.enterText(find.byKey(const Key('field_tariff_pkr')), '60.0');
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(energyRepo.tariffs.last.usdPerKwh, equals(0.20));
      expect(energyRepo.tariffs.last.pkrPerKwh, equals(60.0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'EnergyView with UtilityBillPredictorCard renders without overflow on 800x360 landscape',
    (tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [energyRepositoryProvider.overrideWithValue(energyRepo)],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(body: EnergyView()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(UtilityBillPredictorCard), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [energyRepositoryProvider.overrideWithValue(energyRepo)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: EnergyView()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(UtilityBillPredictorCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
