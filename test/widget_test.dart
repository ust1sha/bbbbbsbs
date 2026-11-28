import 'package:barashik/features/pet/screens/pet_home_screen.dart';
import 'package:barashik/features/room/controllers/room_controller.dart';
import 'package:barashik/features/room/repositories/local_room_repository.dart';
import 'package:barashik/features/widget/services/calf_home_widget_service.dart';
import 'package:barashik/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    CalfHomeWidgetService.disableSnapshotRenderingForTests = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/sensors/method'),
      (_) async => null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
      'dev.fluttercommunity.plus/sensors/accelerometer',
      (message) async => const StandardMethodCodec().encodeSuccessEnvelope(null),
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('home_widget'),
      (_) async => true,
    );
  });

  tearDownAll(() {
    CalfHomeWidgetService.disableSnapshotRenderingForTests = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('onboarding creates a 6-digit room and opens main care screen', (
    WidgetTester tester,
  ) async {
    final repo = LocalRoomRepository();
    addTearDown(repo.dispose);

    await tester.pumpWidget(BarashikApp(repository: repo));
    await tester.pumpAndSettle();

    expect(find.text('Наш пушистый телёнок'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('input_name')), 'Саша');
    await tester.tap(find.byKey(const Key('btn_submit_room')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byKey(const Key('pill_partner_status')), findsOneWidget);
    expect(find.byKey(const Key('pill_streak')), findsOneWidget);
    expect(find.byKey(const Key('meter_satiety')), findsOneWidget);
    expect(find.byKey(const Key('meter_tygidyk')), findsOneWidget);
    expect(find.byKey(const Key('btn_feed')), findsOneWidget);
    expect(find.byKey(const Key('btn_note')), findsOneWidget);
    expect(find.text('Сидит'), findsOneWidget);
    expect(find.text('Бежит!'), findsOneWidget);

    // Feed the calf
    await tester.tap(find.byKey(const Key('btn_feed')));
    await tester.pump(const Duration(milliseconds: 30));
    expect(find.text('100%'), findsOneWidget);

    // Open courier sheet and send quick note
    await tester.tap(find.byKey(const Key('btn_note')));
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(find.text('Теленок-курьер 💌'), findsOneWidget);

    await tester.tap(find.text('Скучаю 🩷'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }

    // Note bubble appears above the calf and can be dismissed
    expect(find.text('Скучаю 🩷'), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_dismiss_note')));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(find.text('Скучаю 🩷'), findsNothing);
  });

  testWidgets('PetHomeScreen switches Sit/Run, pets, and drags head', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = LocalRoomRepository();
    final rc = RoomController(repository: repo);
    addTearDown(() {
      rc.dispose();
      repo.dispose();
    });
    await rc.createRoom('Маша');

    await tester.pumpWidget(
      MaterialApp(
        home: PetHomeScreen(roomController: rc),
      ),
    );
    await tester.pump();

    // Switch to Run mode -> "Тыгыдык" rises above 0%
    await tester.tap(find.byKey(const Key('mode_run')));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('0%'), findsNothing);

    // Switch back to Sit mode and pet head
    await tester.tap(find.byKey(const Key('mode_sit')));
    await tester.pump(const Duration(milliseconds: 16));

    // Ground is 800 * 0.62 = 496, head center ~ 380
    await tester.tapAt(const Offset(200, 380));
    await tester.pump(const Duration(milliseconds: 30));
    expect(find.text('🩷'), findsOneWidget);

    // Drag head vertically
    final gesture = await tester.startGesture(const Offset(200, 380));
    for (var i = 0; i < 6; i++) {
      await gesture.moveBy(Offset(0, i.isEven ? -70 : 70));
      await tester.pump(const Duration(milliseconds: 24));
    }
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 16));
  });
}
