import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/i18n/app_strings.dart';
import '../domain/barcode_prefill.dart';

/// Resolves a scanned [barcode] into form pre-fill data.
///
/// Implementations must never throw: local memory first, then the online
/// product database, then an "unknown" prefill carrying just the code.
typedef BarcodeResolver = Future<BarcodePrefill> Function(String barcode);

/// Full-screen barcode scanner.
///
/// Pops with a [BarcodePrefill] on the first successful scan (camera or
/// library photo), or with null when the user backs out. When camera
/// permission is denied, an explanation with a shortcut to system
/// settings and a manual-entry exit replaces the preview — scanning is
/// an accelerator, never a gate.
class BarcodeScanScreen extends StatefulWidget {
  const BarcodeScanScreen({
    super.key,
    required this.resolveBarcode,
    this.controller,
    this.imagePicker,
  });

  final BarcodeResolver resolveBarcode;

  /// Test seam; production creates its own controller.
  final MobileScannerController? controller;

  /// Test seam for the library-photo path.
  final ImagePicker? imagePicker;

  @override
  State<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends State<BarcodeScanScreen> {
  late final MobileScannerController _controller;
  bool _handled = false;
  bool _resolving = false;

  @override
  void initState() {
    super.initState();
    _controller =
        widget.controller ??
        MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates);
  }

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  Future<void> _onBarcode(String? rawValue) async {
    final code = rawValue?.trim() ?? '';
    if (code.isEmpty || _handled) {
      return;
    }
    _handled = true;
    setState(() => _resolving = true);
    await _controller.stop();
    final prefill = await widget.resolveBarcode(code);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(prefill);
  }

  Future<void> _pickFromLibrary() async {
    final strings = context.strings;
    final picker = widget.imagePicker ?? ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted || _handled) {
      return;
    }
    BarcodeCapture? capture;
    try {
      capture = await _controller.analyzeImage(picked.path);
    } catch (_) {
      capture = null;
    }
    if (!mounted) {
      return;
    }
    final code = capture?.barcodes.firstOrNull?.rawValue;
    if (code == null || code.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.t('scan_no_barcode_in_image'))));
      return;
    }
    await _onBarcode(code);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.t('scan_title')),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              if (state.torchState == TorchState.unavailable) {
                return const SizedBox.shrink();
              }
              return IconButton(
                key: const ValueKey('scan-flash-button'),
                tooltip: strings.t('scan_flash'),
                onPressed: () => unawaited(_controller.toggleTorch()),
                icon: Icon(
                  state.torchState == TorchState.on
                      ? Icons.flash_on_outlined
                      : Icons.flash_off_outlined,
                ),
              );
            },
          ),
          IconButton(
            key: const ValueKey('scan-gallery-button'),
            tooltip: strings.t('scan_gallery'),
            onPressed: _resolving ? null : () => unawaited(_pickFromLibrary()),
            icon: const Icon(Icons.photo_library_outlined),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              unawaited(_onBarcode(capture.barcodes.firstOrNull?.rawValue));
            },
            errorBuilder: (context, error) {
              if (error.errorCode == MobileScannerErrorCode.permissionDenied) {
                return BarcodePermissionDeniedView(
                  onOpenSettings: () =>
                      unawaited(AppSettings.openAppSettings()),
                  onEnterManually: () => Navigator.of(context).pop(),
                  onPickFromLibrary: () => unawaited(_pickFromLibrary()),
                );
              }
              return BarcodePermissionDeniedView(
                onOpenSettings: () =>
                    unawaited(AppSettings.openAppSettings()),
                onEnterManually: () => Navigator.of(context).pop(),
                onPickFromLibrary: () => unawaited(_pickFromLibrary()),
              );
            },
            overlayBuilder: (context, constraints) {
              final size = constraints.biggest;
              final frame = Size(size.width * 0.78, size.width * 0.5);
              return Stack(
                children: [
                  Center(
                    child: Container(
                      width: frame.width,
                      height: frame.height,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 3),
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 40,
                    child: Text(
                      strings.t('scan_hint'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        shadows: [Shadow(blurRadius: 6, color: Colors.black)],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          if (_resolving)
            ColoredBox(
              color: Colors.black54,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Colors.white),
                    const SizedBox(height: 16),
                    Text(
                      strings.t('scan_looking_up'),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Shown when the camera cannot be used (permission denied or no camera).
///
/// Explains why the camera is wanted, offers a shortcut to system
/// settings, the library-photo path, and a manual-entry exit. Pure
/// widget so both languages are widget-testable without a camera.
class BarcodePermissionDeniedView extends StatelessWidget {
  const BarcodePermissionDeniedView({
    super.key,
    required this.onOpenSettings,
    required this.onEnterManually,
    required this.onPickFromLibrary,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onEnterManually;
  final VoidCallback onPickFromLibrary;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.no_photography_outlined,
              size: 72,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              strings.t('scan_permission_title'),
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              strings.t('scan_permission_body'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const ValueKey('scan-open-settings-button'),
              onPressed: onOpenSettings,
              icon: const Icon(Icons.settings_outlined),
              label: Text(strings.t('scan_open_settings')),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const ValueKey('scan-gallery-button-denied'),
              onPressed: onPickFromLibrary,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(strings.t('scan_gallery')),
            ),
            const SizedBox(height: 12),
            TextButton(
              key: const ValueKey('scan-manual-button'),
              onPressed: onEnterManually,
              child: Text(strings.t('scan_enter_manually')),
            ),
          ],
        ),
      ),
    );
  }
}
