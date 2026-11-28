import 'package:material_ui/material_ui.dart';

import 'app/theme.dart';
import 'features/pet/screens/pet_home_screen.dart';
import 'features/room/controllers/room_controller.dart';
import 'features/room/repositories/firestore_room_repository.dart';
import 'features/room/repositories/local_room_repository.dart';
import 'features/room/repositories/room_repository.dart';
import 'features/room/screens/room_onboarding_screen.dart';
import 'features/room/services/firebase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseReady = await FirebaseBootstrap.initialize();

  final RoomRepository repository =
      firebaseReady ? FirestoreRoomRepository() : LocalRoomRepository();

  runApp(BarashikApp(repository: repository));
}

class BarashikApp extends StatefulWidget {
  const BarashikApp({
    super.key,
    this.repository,
    this.roomController,
  });

  final RoomRepository? repository;
  final RoomController? roomController;

  @override
  State<BarashikApp> createState() => _BarashikAppState();
}

class _BarashikAppState extends State<BarashikApp> {
  late final RoomController _roomController;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.roomController == null;
    _roomController = widget.roomController ??
        RoomController(
          repository: widget.repository ?? LocalRoomRepository(),
        );
    if (_ownsController) {
      _roomController.restoreSession();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _roomController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Барашик',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.15,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: ListenableBuilder(
        listenable: _roomController,
        builder: (context, _) {
          if (_roomController.isInitializing) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: AppColors.cocoa),
              ),
            );
          }

          if (!_roomController.hasSession) {
            return RoomOnboardingScreen(roomController: _roomController);
          }

          return PetHomeScreen(roomController: _roomController);
        },
      ),
    );
  }
}
