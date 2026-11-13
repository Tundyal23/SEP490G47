import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../data/face_camera_session.dart';

class FaceCaptureDialog extends StatefulWidget {
  const FaceCaptureDialog({super.key, this.cameraFactory});
  final FaceCameraSession Function()? cameraFactory;

  @override
  State<FaceCaptureDialog> createState() => _FaceCaptureDialogState();
}

class _FaceCaptureDialogState extends State<FaceCaptureDialog>
    with WidgetsBindingObserver {
  FaceCameraSession? _camera;
  ApiFile? _photo;
  String? _error;
  bool _starting = false;
  bool _ready = false;
  bool _taking = false;
  bool _active = true;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_start());
  }

  Future<void> _release() async {
    _generation++;
    _ready = false;
    final camera = _camera;
    _camera = null;
    try {
      await camera?.dispose();
    } catch (_) {
      /* No image or device details are logged. */
    }
  }

  Future<void> _start() async {
    if (_starting || !_active || !mounted) return;
    _starting = true;
    await _release();
    if (!mounted || !_active) {
      _starting = false;
      return;
    }
    final generation = _generation;
    final camera = widget.cameraFactory?.call() ?? DeviceFaceCameraSession();
    _camera = camera;
    setState(() {
      _photo = null;
      _error = null;
    });
    try {
      await camera.initialize();
      if (!mounted || generation != _generation) return;
      if (!_active) {
        await _release();
        return;
      }
      setState(() => _ready = true);
    } catch (e) {
      if (mounted && generation == _generation) {
        await _release();
        if (mounted) setState(() => _error = faceCameraErrorMessage(e));
      }
    } finally {
      _starting = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _takePhoto() async {
    final camera = _camera;
    if (_taking || !_ready || camera == null) return;
    final generation = _generation;
    setState(() {
      _taking = true;
      _error = null;
    });
    try {
      final photo = await camera.takePhoto();
      if (!mounted || generation != _generation) return;
      await _release(); // Stop the camera while the user reviews the still image.
      if (mounted) setState(() => _photo = photo);
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(() => _error = faceCameraErrorMessage(e));
      }
    } finally {
      if (mounted) setState(() => _taking = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (!_active) {
      // A native permission prompt may make the app temporarily inactive.
      if (!_starting) {
        unawaited(_release());
        if (mounted) setState(() {});
      }
    } else if (_photo == null && !_starting && _camera == null) {
      unawaited(_start());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_release());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_taking,
    child: Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Chụp ảnh khuôn mặt',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: CareNestColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _taking
                        ? null
                        : () => Navigator.of(context).pop(),
                    tooltip: 'Đóng camera',
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Nhìn thẳng vào camera và giữ khuôn mặt rõ nét, đủ ánh sáng.',
                style: TextStyle(fontSize: 13, color: CareNestColors.muted),
              ),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: ColoredBox(
                    color: CareNestColors.mist,
                    child: _photo != null
                        ? Image.memory(
                            Uint8List.fromList(_photo!.bytes),
                            fit: BoxFit.contain,
                            semanticLabel: 'Ảnh khuôn mặt vừa chụp',
                          )
                        : _ready && _camera != null
                        ? Center(child: _camera!.buildPreview())
                        : Center(
                            child: _starting
                                ? const CircularProgressIndicator()
                                : const Icon(
                                    Icons.no_photography_outlined,
                                    color: CareNestColors.muted,
                                    size: 44,
                                  ),
                          ),
                  ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: CareNestColors.danger,
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (_photo != null) ...[
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        textStyle: Theme.of(context).textTheme.labelLarge,
                      ),
                      onPressed: _start,
                      child: const Text('Chụp lại'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(_photo),
                      child: const Text('Dùng ảnh này'),
                    ),
                  ] else if (!_starting && !_ready)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        textStyle: Theme.of(context).textTheme.labelLarge,
                      ),
                      onPressed: _start,
                      child: const Text('Thử lại'),
                    )
                  else
                    FilledButton.icon(
                      key: const ValueKey('face-take-photo'),
                      onPressed: !_ready || _taking ? null : _takePhoto,
                      icon: _taking
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.camera_alt_outlined, size: 18),
                      label: Text(_taking ? 'Đang chụp…' : 'Chụp ảnh'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
