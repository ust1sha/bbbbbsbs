import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../pet/controllers/calf_controller.dart';
import '../../pet/painters/calf_painter.dart';
import '../controllers/room_controller.dart';
import '../services/firebase_bootstrap.dart';

/// Simple no-registration entry screen: enter name, create a 6-digit room, or
/// join a partner's room by code.
class RoomOnboardingScreen extends StatefulWidget {
  const RoomOnboardingScreen({
    super.key,
    required this.roomController,
  });

  final RoomController roomController;

  @override
  State<RoomOnboardingScreen> createState() => _RoomOnboardingScreenState();
}

class _RoomOnboardingScreenState extends State<RoomOnboardingScreen> {
  late final TextEditingController _nameController;
  final TextEditingController _codeController = TextEditingController();
  late final CalfController _previewCalf;
  bool _isJoinMode = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.roomController.savedName ?? '',
    );
    _previewCalf = CalfController()..updateViewport(const Size(180, 155));
    _previewCalf.calf
      ..centerX = 90
      ..groundY = 128
      ..x = 90
      ..y = 128
      ..calfScale = 0.62;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _previewCalf.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final name = _nameController.text;
    if (_isJoinMode) {
      await widget.roomController.joinRoom(
        name: name,
        code: _codeController.text,
      );
    } else {
      await widget.roomController.createRoom(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.0, -0.15),
            radius: 1.1,
            colors: [
              AppColors.bgCenter,
              AppColors.bgCream,
              AppColors.bgOuter,
            ],
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: ListenableBuilder(
                  listenable: widget.roomController,
                  builder: (context, _) {
                    final busy = widget.roomController.isBusy;
                    final error = widget.roomController.errorMessage;

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Mini cozy calf illustration
                        SizedBox(
                          width: 180,
                          height: 155,
                          child: CustomPaint(
                            painter: CalfPainter(controller: _previewCalf),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Наш пушистый телёнок',
                          textAlign: TextAlign.center,
                          style: cozyTextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                            color: AppColors.cocoa,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Общая комната для двоих — без регистрации и паролей',
                          textAlign: TextAlign.center,
                          style: cozyTextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.cocoaSoft,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Firebase readiness badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.pillBackground,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.pillBorder),
                          ),
                          child: Text(
                            FirebaseBootstrap.isFirebaseReady
                                ? '☁️ Firebase синк и пуши активны'
                                : '🏡 Локальный режим (без Firebase-конфига)',
                            style: cozyTextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.cocoaSoft,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Main form card
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: const Color(0xF0FFFDF9),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: AppColors.cocoa.withValues(alpha: 0.12),
                              width: 1.8,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x144A352A),
                                blurRadius: 24,
                                offset: Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Segmented Create / Join switch
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppColors.meterTrack,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  children: [
                                    _TabButton(
                                      key: const Key('tab_create_room'),
                                      label: 'Создать комнату',
                                      selected: !_isJoinMode,
                                      onTap: () {
                                        widget.roomController.clearError();
                                        setState(() => _isJoinMode = false);
                                      },
                                    ),
                                    _TabButton(
                                      key: const Key('tab_join_room'),
                                      label: 'Войти по коду',
                                      selected: _isJoinMode,
                                      onTap: () {
                                        widget.roomController.clearError();
                                        setState(() => _isJoinMode = true);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),

                              Text(
                                'Твоё имя',
                                style: cozyTextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.cocoaSoft,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                key: const Key('input_name'),
                                controller: _nameController,
                                textCapitalization: TextCapitalization.words,
                                maxLength: 20,
                                onChanged: (_) =>
                                    widget.roomController.clearError(),
                                decoration: _inputDecoration(
                                  hint: 'Например, Саша или Маша',
                                ),
                              ),

                              if (_isJoinMode) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'Код комнаты от партнёра (6 цифр)',
                                  style: cozyTextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.cocoaSoft,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  key: const Key('input_room_code'),
                                  controller: _codeController,
                                  keyboardType: TextInputType.number,
                                  maxLength: 6,
                                  textAlign: TextAlign.center,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  onChanged: (_) =>
                                      widget.roomController.clearError(),
                                  style: cozyTextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 6,
                                  ),
                                  decoration: _inputDecoration(
                                    hint: '000000',
                                  ),
                                ),
                              ],

                              if (error != null) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0x26F27B6D),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    error,
                                    textAlign: TextAlign.center,
                                    style: cozyTextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFFB33E30),
                                    ),
                                  ),
                                ),
                              ],

                              const SizedBox(height: 18),
                              ElevatedButton(
                                key: const Key('btn_submit_room'),
                                onPressed: busy ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.cocoa,
                                  foregroundColor: AppColors.bgCenter,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  elevation: 4,
                                  shadowColor: const Color(0x3D4A352A),
                                ),
                                child: busy
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: AppColors.bgCenter,
                                        ),
                                      )
                                    : Text(
                                        _isJoinMode
                                            ? 'Войти к партнёру'
                                            : 'Создать комнату',
                                        style: cozyTextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.bgCenter,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({required String hint}) {
    return InputDecoration(
      hintText: hint,
      counterText: '',
      filled: true,
      fillColor: AppColors.bgCream,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      hintStyle: cozyTextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.cocoaSoft.withValues(alpha: 0.55),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: AppColors.cocoa.withValues(alpha: 0.14)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: AppColors.cocoa.withValues(alpha: 0.14)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.cocoa, width: 1.8),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.bgCenter : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x144A352A),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: cozyTextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.cocoa : AppColors.cocoaSoft,
            ),
          ),
        ),
      ),
    );
  }
}
