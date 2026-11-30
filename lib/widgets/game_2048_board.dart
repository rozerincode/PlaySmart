import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/game_2048_logic.dart';
import '../theme/app_theme.dart';
import '../theme/tile_palette.dart';

/// Parmak hareketinden kaydırma yönünü çıkarır.
///
/// Toplam yer değiştirme [delta] en az [threshold] mantıksal piksel değilse
/// null döner. Baskın eksen yönü belirler (çapraz hareketler en yakın yöne
/// yuvarlanır).
@visibleForTesting
MoveDirection? swipeDirection(Offset delta, {double threshold = 24}) {
  if (delta.distance < threshold) return null;
  if (delta.dx.abs() > delta.dy.abs()) {
    return delta.dx > 0 ? MoveDirection.right : MoveDirection.left;
  }
  return delta.dy > 0 ? MoveDirection.down : MoveDirection.up;
}

/// 2048 oyun tahtası: taşları çizer, kaydırmayı algılar ve canlandırır.
///
/// - Kaydırma [GestureDetector] ile, klavye ok tuşları [Focus] ile algılanır.
/// - Taşlar kalıcı kimlikleriyle eşleşir; hamlede yeni konumlarına kayar,
///   yeni taşlar büyüyerek belirir, birleşen taşlar kısa bir "pop" yapar.
/// - Boyutlar [LayoutBuilder] ile kullanılabilir alana oranlıdır (FOG-1).
///
/// Oyun kuralları [logic] içindedir; tahta yalnızca girdiyi iletir ve
/// durumu çizer. Geri sayım, duraklatma gibi durumlarda [enabled] false
/// verilerek girdi kapatılır.
class Game2048Board extends StatelessWidget {
  /// Yeni bir tahta oluşturur.
  const Game2048Board({
    super.key,
    required this.logic,
    this.enabled = true,
    this.onMoved,
    this.autofocus = true,
  });

  /// Çizilen ve hamlelerin iletildiği oyun mantığı.
  final Game2048Logic logic;

  /// false ise kaydırma ve tuş girdileri yok sayılır.
  final bool enabled;

  /// Geçerli bir hamleden sonra çağrılır; hamlede birleşme olduysa
  /// [merged] true'dur (ör. titreşim için).
  final void Function({required bool merged})? onMoved;

  /// Klavye girdisi için tahtanın odaklanıp odaklanmayacağı.
  final bool autofocus;

  /// Taş kayma animasyonunun süresi.
  static const Duration slideDuration = Duration(milliseconds: 110);

  void _move(MoveDirection direction) {
    if (!enabled) return;
    if (logic.move(direction)) {
      onMoved?.call(merged: logic.vanishedTiles.isNotEmpty);
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final direction = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => MoveDirection.up,
      LogicalKeyboardKey.arrowDown => MoveDirection.down,
      LogicalKeyboardKey.arrowLeft => MoveDirection.left,
      LogicalKeyboardKey.arrowRight => MoveDirection.right,
      _ => null,
    };
    if (direction == null) return KeyEventResult.ignored;
    _move(direction);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        final gap = side * 0.025;
        final cell =
            (side - gap * (Game2048Logic.size + 1)) / Game2048Logic.size;
        Offset offsetOf(int row, int col) =>
            Offset(gap + col * (cell + gap), gap + row * (cell + gap));

        return Center(
          child: Focus(
            autofocus: autofocus,
            onKeyEvent: _onKey,
            child: _SwipeDetector(
              onSwipe: _move,
              child: Semantics(
                container: true,
                label: '2048 tahtası',
                child: Container(
                  width: side,
                  height: side,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppTheme.radiusL),
                  ),
                  child: ListenableBuilder(
                    listenable: logic,
                    builder: (context, _) => Stack(
                      children: [
                        for (var r = 0; r < Game2048Logic.size; r++)
                          for (var c = 0; c < Game2048Logic.size; c++)
                            Positioned(
                              left: offsetOf(r, c).dx,
                              top: offsetOf(r, c).dy,
                              width: cell,
                              height: cell,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: scheme.surface.withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(
                                    cell * 0.14,
                                  ),
                                ),
                              ),
                            ),
                        // Birleşip yok olan taşlar altta kalır, üstteki
                        // birleşik taşın altına kayar.
                        for (final tile in [
                          ...logic.vanishedTiles,
                          ...logic.tiles,
                        ])
                          AnimatedPositioned(
                            key: ValueKey(tile.id),
                            duration: slideDuration,
                            curve: Curves.easeOutCubic,
                            left: offsetOf(tile.row, tile.col).dx,
                            top: offsetOf(tile.row, tile.col).dy,
                            width: cell,
                            height: cell,
                            child: _TileView(tile: tile, size: cell),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Bir parmak hareketinde en fazla bir hamle üreten kaydırma algılayıcı.
class _SwipeDetector extends StatefulWidget {
  const _SwipeDetector({required this.onSwipe, required this.child});

  final ValueChanged<MoveDirection> onSwipe;
  final Widget child;

  @override
  State<_SwipeDetector> createState() => _SwipeDetectorState();
}

class _SwipeDetectorState extends State<_SwipeDetector> {
  Offset _delta = Offset.zero;
  bool _fired = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanStart: (_) {
      _delta = Offset.zero;
      _fired = false;
    },
    onPanUpdate: (details) {
      if (_fired) return;
      _delta += details.delta;
      // Eşik oranlı: küçük ekranda da büyük ekranda da aynı his.
      final threshold = MediaQuery.sizeOf(context).shortestSide * 0.06;
      final direction = swipeDirection(_delta, threshold: threshold);
      if (direction != null) {
        _fired = true;
        widget.onSwipe(direction);
      }
    },
    child: widget.child,
  );
}

/// Tek bir taşın görünümü; belirme ve birleşme animasyonlarını yönetir.
class _TileView extends StatefulWidget {
  const _TileView({required this.tile, required this.size});

  final Tile tile;
  final double size;

  @override
  State<_TileView> createState() => _TileViewState();
}

class _TileViewState extends State<_TileView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  late Animation<double> _scale = _appear;

  /// Yeni taş: kayma bittikten sonra 0'dan büyüyerek belirir.
  Animation<double> get _appear => CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.4, 1, curve: Curves.easeOutBack),
  );

  /// Birleşen taş: kayma bittikten sonra kısa bir büyüyüp küçülme.
  Animation<double> get _pop => TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(1), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1, end: 1.18), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 1.18, end: 1), weight: 30),
  ]).animate(_controller);

  @override
  void initState() {
    super.initState();
    if (widget.tile.isNew) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(_TileView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tile.isMerged && widget.tile.value != oldWidget.tile.value) {
      _scale = _pop;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.tile.value;
    final size = widget.size;
    final digits = value.toString().length;
    final glow = TilePalette.glow(value);
    return ScaleTransition(
      scale: _scale,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: TilePalette.background(value),
          borderRadius: BorderRadius.circular(size * 0.14),
          boxShadow: [
            if (glow != null) BoxShadow(color: glow, blurRadius: size * 0.25),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(size * 0.08),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$value',
              style: TextStyle(
                fontSize: size * (digits <= 2 ? 0.46 : 0.36),
                fontWeight: FontWeight.w900,
                color: TilePalette.foreground(value),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
