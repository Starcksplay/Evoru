import 'dart:ui';

abstract class PencilShader {
  static FragmentProgram? _program;

  static Future<void> init() async {
    _program ??= await FragmentProgram.fromAsset('shaders/pencil.frag');
  }

  static FragmentShader create() {
    final program = _program;
    if (program == null) {
      throw StateError('PencilShader.init() must be called before create()');
    }
    return program.fragmentShader();
  }
}
