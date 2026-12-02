import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../logic/bird_logic.dart';

/// Kuş Oyunu'nun elle çizilmiş görselleri, tuvale çizilmeye hazır hâlde.
///
/// Görseller yerel Stable Diffusion ile üretildi
/// (bkz. `tool/illustrations/README.md`). Sahne her karede yeniden
/// çizildiği için görseller `Image` widget'ı yerine [ui.Image] olarak bir kez
/// çözülür ve [BirdScenePainter] tarafından doğrudan tuvale basılır.
class BirdSprites {
  BirdSprites._(this._birds, this._foods);

  static const String _dir = 'assets/images/bird';

  /// Temaya göre gökyüzü arka planının asset yolu.
  static String backdrop({required bool dark}) =>
      '$_dir/${dark ? 'sky_night' : 'sky_day'}.webp';

  /// [mood] ifadesindeki kuşun asset yolu.
  static String birdAsset(BirdMood mood) => '$_dir/bird_${mood.name}.webp';

  /// [kind] nesnesinin asset yolu.
  static String foodAsset(FoodKind kind) => '$_dir/${kind.name}.webp';

  final Map<BirdMood, ui.Image> _birds;
  final Map<FoodKind, ui.Image> _foods;

  /// [mood] ifadesindeki kuş görseli.
  ui.Image bird(BirdMood mood) => _birds[mood]!;

  /// [kind] nesnesinin görseli.
  ui.Image food(FoodKind kind) => _foods[kind]!;

  /// Bütün görselleri [bundle] içinden çözer.
  static Future<BirdSprites> load(AssetBundle bundle) async {
    Future<ui.Image> decode(String path) async {
      final data = await bundle.load(path);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    }

    final birds = await Future.wait(
      BirdMood.values.map((m) => decode(birdAsset(m))),
    );
    final foods = await Future.wait(
      FoodKind.values.map((k) => decode(foodAsset(k))),
    );
    return BirdSprites._(
      Map.fromIterables(BirdMood.values, birds),
      Map.fromIterables(FoodKind.values, foods),
    );
  }

  /// Çözülmüş görsellerin belleğini serbest bırakır (FOG-3).
  void dispose() {
    for (final image in [..._birds.values, ..._foods.values]) {
      image.dispose();
    }
  }
}
