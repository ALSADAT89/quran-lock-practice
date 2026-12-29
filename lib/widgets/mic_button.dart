// Keep compatibility with Flutter versions before the material_ui package.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

enum MicState { idle, listening, processing, success, failure }

class MicButton extends StatefulWidget {
  final MicState state;
  final VoidCallback onTapDown;
  final VoidCallback onTapUp;

  const MicButton({
    super.key,
    required this.state,
    required this.onTapDown,
    required this.onTapUp,
  });

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Color get _buttonColor {
    switch (widget.state) {
      case MicState.listening:
        return AppTheme.goldAccent;
      case MicState.success:
        return AppTheme.successGreen;
      case MicState.failure:
        return Colors.redAccent;
      case MicState.processing:
        return AppTheme.emeraldAccent;
      case MicState.idle:
        return AppTheme.navyDeep;
    }
  }

  IconData get _icon {
    switch (widget.state) {
      case MicState.listening:
        return Icons.mic;
      case MicState.success:
        return Icons.check_rounded;
      case MicState.failure:
        return Icons.refresh_rounded;
      case MicState.processing:
        return Icons.hourglass_top_rounded;
      case MicState.idle:
        return Icons.mic_none_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => widget.onTapDown(),
      onTapUp: (_) => widget.onTapUp(),
      onTapCancel: () => widget.onTapUp(),
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          final isListening = widget.state == MicState.listening;
          final pulseScale =
              isListening ? 1.0 + (_pulseController.value * 0.12) : 1.0;
          final pulseOpacity =
              isListening ? 0.3 + (_pulseController.value * 0.4) : 0.0;

          return Stack(
            alignment: Alignment.center,
            children: [
              // Outer pulse ring
              Transform.scale(
                scale: pulseScale * 1.6,
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.goldAccent.withValues(
                        alpha: pulseOpacity,
                      ),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              // Middle pulse ring
              Transform.scale(
                scale: pulseScale * 1.3,
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.goldAccent.withValues(
                      alpha: pulseOpacity * 0.15,
                    ),
                  ),
                ),
              ),
              // Main button
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _buttonColor,
                  boxShadow: [
                    BoxShadow(
                      color: _buttonColor.withValues(alpha: 0.5),
                      blurRadius: isListening ? 30 : 15,
                      spreadRadius: isListening ? 5 : 0,
                    ),
                  ],
                  border: Border.all(
                    color: AppTheme.goldAccent.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                ),
                child: Icon(_icon, color: Colors.white, size: 36),
              ),
            ],
          );
        },
      ),
    );
  }
}
