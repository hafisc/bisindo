import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_palette.dart';
import '../../../../core/router/app_router.dart';
import '../../domain/word_suggester.dart';
import '../controllers/scan_controller.dart';
import '../widgets/camera_switch_button.dart';
import '../widgets/connection_status_indicator.dart';
import '../widgets/detection_info_overlay.dart';
import '../widgets/hand_landmarks_painter.dart';
import '../widgets/scan_action_bar.dart';
import '../widgets/scan_camera_view.dart';
import '../widgets/scan_round_icon_button.dart';

/// Layar kamera penerjemah huruf BISINDO secara real-time.
class ScanPage extends ConsumerWidget {
  const ScanPage({super.key});

  static const _suggester = WordSuggester();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scanState = ref.watch(scanControllerProvider(ScanMode.translate));
    final scanController = ref.read(
      scanControllerProvider(ScanMode.translate).notifier,
    );

    return Scaffold(
      backgroundColor: AppPalette.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          ScanCameraView(
            controller: scanState.cameraController,
            errorMessage: scanState.cameraError,
            onRetry: scanController.initializeCamera,
          ),
          if (scanState.cameraError == null && scanState.showSkeleton)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: HandLandmarksPainter(
                    hands: scanState.detectedHands,
                    isFrontCamera: scanState.isFrontCamera,
                    imageSize: scanState.cameraController?.value.previewSize,
                  ),
                ),
              ),
            ),
          Column(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScanRoundIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Kembali',
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(AppRoutes.home);
                          }
                        },
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Column(
                            children: [
                              if (scanState.cameraError == null)
                                DetectionInfoOverlay(
                                  letter: scanState.detectedLetter,
                                  confidence: scanState.confidence,
                                ),
                              ConnectionStatusIndicator(
                                status: scanState.predictionStatus,
                                errorMessage: scanState.predictionError,
                                onRetry: scanController.refreshServer,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (scanState.cameraError == null)
                        _CameraControls(
                          state: scanState,
                          controller: scanController,
                        )
                      else
                        const SizedBox(width: 44),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              ScanActionBar(
                resultText: scanState.resultText,
                onSpacePressed: scanController.appendSpace,
                onBackspacePressed: scanController.removeLastCharacter,
                onResetPressed: scanController.resetResult,
                onSpeakPressed: scanController.speakSentence,
                suggestions: _suggester.suggest(scanState.resultText),
                onSuggestionSelected: scanController.applySuggestion,
                onCopyPressed: () {
                  Clipboard.setData(ClipboardData(text: scanState.resultText));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Teks disalin'),
                      duration: Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tombol kamera di kanan atas, disusun tegak seperti aplikasi kamera pada
/// umumnya: ganti kamera, titik tangan, lalu suara.
class _CameraControls extends StatelessWidget {
  final ScanState state;
  final ScanController controller;

  const _CameraControls({required this.state, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (state.hasMultipleCameras) ...[
          CameraSwitchButton(
            isFrontCamera: state.isFrontCamera,
            isSwitching: state.isSwitchingCamera,
            isEnabled: state.cameraController?.value.isInitialized == true,
            onPressed: controller.switchCamera,
          ),
          const SizedBox(height: 12),
        ],
        ScanRoundIconButton(
          icon: state.showSkeleton
              ? Icons.back_hand_outlined
              : Icons.do_not_touch_outlined,
          tooltip: state.showSkeleton
              ? 'Sembunyikan titik tangan'
              : 'Tampilkan titik tangan',
          onPressed: controller.toggleSkeleton,
        ),
        const SizedBox(height: 12),
        ScanRoundIconButton(
          icon: state.ttsEnabled
              ? Icons.volume_up_outlined
              : Icons.volume_off_outlined,
          tooltip: state.ttsEnabled ? 'Matikan suara' : 'Nyalakan suara',
          onPressed: controller.toggleTts,
        ),
      ],
    );
  }
}
