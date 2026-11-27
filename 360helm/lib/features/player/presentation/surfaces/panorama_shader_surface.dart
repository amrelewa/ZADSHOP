import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../catalog/domain/video.dart';
import '../../domain/player_view_controller.dart';

/// Pure-Flutter 360° renderer (GPU fragment shader) for equirectangular
/// images. Works on iOS, Android and web; supports drag, gyro and VR.
class PanoramaShaderSurface extends StatefulWidget {
  const PanoramaShaderSurface({super.key, required this.imageUrl, required this.stereo, required this.controller});

  /// `asset:` prefix for bundled assets, otherwise a network URL.
  final String imageUrl;
  final StereoMode stereo;
  final PlayerViewController controller;

  @override
  State<PanoramaShaderSurface> createState() => _PanoramaShaderSurfaceState();
}

class _PanoramaShaderSurfaceState extends State<PanoramaShaderSurface> {
  ui.FragmentProgram? _program;
  ui.FragmentShader? _left, _right;
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final program = await ui.FragmentProgram.fromAsset('shaders/equirect.frag');
      final image = await _loadImage();
      if (!mounted) return;
      setState(() {
        _program = program;
        _left = program.fragmentShader();
        _right = program.fragmentShader();
        _image = image;
      });
      widget.controller.reportStatus(PlayerStatus.ready, playing: true);
    } catch (e) {
      if (mounted) widget.controller.reportStatus(PlayerStatus.error, error: '$e');
    }
  }

  Future<ui.Image> _loadImage() {
    final url = widget.imageUrl;
    final ImageProvider provider = url.startsWith('asset:') ? AssetImage(url.substring(6)) : NetworkImage(url);
    final completer = Completer<ui.Image>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener((info, _) {
      completer.complete(info.image);
      stream.removeListener(listener);
    }, onError: (e, st) {
      completer.completeError(e, st);
      stream.removeListener(listener);
    });
    stream.addListener(listener);
    return completer.future;
  }

  @override
  void dispose() {
    _left?.dispose();
    _right?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_program == null || _image == null) return const ColoredBox(color: Colors.black);
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _PanoramaPainter(
          controller: widget.controller,
          image: _image!,
          left: _left!,
          right: _right!,
          stereo: widget.stereo,
        ),
      ),
    );
  }
}

class _PanoramaPainter extends CustomPainter {
  _PanoramaPainter({
    required this.controller,
    required this.image,
    required this.left,
    required this.right,
    required this.stereo,
  }) : super(repaint: controller);

  final PlayerViewController controller;
  final ui.Image image;
  final ui.FragmentShader left, right;
  final StereoMode stereo;

  List<double> _eyeRect(int eye) => switch (stereo) {
        StereoMode.topBottom => eye == 1 ? [0, 0.5, 1, 0.5] : [0, 0, 1, 0.5],
        StereoMode.leftRight => eye == 1 ? [0.5, 0, 0.5, 1] : [0, 0, 0.5, 1],
        StereoMode.mono => [0, 0, 1, 1],
      };

  @override
  void paint(Canvas canvas, Size size) {
    const deg = 3.14159265359 / 180;
    final vr = controller.vrEnabled;
    final eyes = vr ? 2 : 1;
    final eyeW = size.width / eyes;
    for (var e = 0; e < eyes; e++) {
      final shader = e == 0 ? left : right;
      final rect = Rect.fromLTWH(e * eyeW, 0, eyeW, size.height);
      final r = _eyeRect(vr ? e : 0);
      var i = 0;
      shader
        ..setFloat(i++, rect.left)
        ..setFloat(i++, rect.top)
        ..setFloat(i++, rect.width)
        ..setFloat(i++, rect.height)
        ..setFloat(i++, controller.yaw * deg)
        ..setFloat(i++, controller.pitch * deg)
        ..setFloat(i++, (vr ? 90.0 : controller.fov) * deg)
        ..setFloat(i++, r[0])
        ..setFloat(i++, r[1])
        ..setFloat(i++, r[2])
        ..setFloat(i++, r[3])
        ..setImageSampler(0, image);
      canvas.drawRect(rect, Paint()..shader = shader);
    }
  }

  @override
  bool shouldRepaint(_PanoramaPainter old) => old.image != image || old.stereo != stereo;
}
