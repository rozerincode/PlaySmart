import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/audio/audio_backend.dart';
import 'package:playsmart/audio/sounds.dart';
import 'package:playsmart/controllers/audio_controller.dart';
import 'package:playsmart/controllers/settings_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Çağrıları kaydeden sahte ses arka ucu.
class _RecordingBackend implements AudioBackend {
  final List<Sfx> effects = [];
  final List<String> music = [];
  bool disposed = false;

  @override
  Future<void> preload() async {}

  @override
  Future<void> playSfx(Sfx sfx) async => effects.add(sfx);

  @override
  Future<void> playMusic(MusicTrack track, {bool fromStart = false}) async =>
      music.add(fromStart ? '${track.name}@0' : track.name);

  @override
  Future<void> pauseMusic() async => music.add('pause');

  @override
  Future<void> dispose() async => disposed = true;
}

Future<(AudioController, _RecordingBackend, SettingsController)> _create([
  Map<String, Object> prefs = const {},
]) async {
  SharedPreferences.setMockInitialValues(prefs);
  final settings = SettingsController(await SharedPreferences.getInstance());
  final backend = _RecordingBackend();
  final audio = AudioController(backend: backend, settings: settings);
  addTearDown(audio.dispose);
  return (audio, backend, settings);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AudioController', () {
    test('efekt ayarı açıkken çalar, kapalıyken çalmaz', () async {
      final (audio, backend, settings) = await _create();
      audio.play(Sfx.correct);
      await settings.setSoundEnabled(enabled: false);
      audio.play(Sfx.wrong);
      expect(backend.effects, [Sfx.correct]);
    });

    test('en son istenen müzik çalar, bırakılınca öncekine döner', () async {
      final (audio, backend, _) = await _create();
      audio
        ..requestMusic(MusicTrack.menu)
        ..requestMusic(MusicTrack.game);
      expect(audio.currentTrack, MusicTrack.game);
      audio.releaseMusic(MusicTrack.game);
      expect(backend.music, ['menu@0', 'game@0', 'menu']);
      audio.releaseMusic(MusicTrack.menu);
      expect(backend.music.last, 'pause');
    });

    test(
      'her oyun açılışında ve yeniden başlatmada müzik baştan çalar',
      () async {
        final (audio, backend, _) = await _create();
        audio
          ..requestMusic(MusicTrack.menu)
          ..requestMusic(MusicTrack.game)
          ..restartMusic()
          ..releaseMusic(MusicTrack.game)
          ..requestMusic(MusicTrack.game);
        expect(backend.music, ['menu@0', 'game@0', 'game@0', 'menu', 'game@0']);
      },
    );

    test(
      'müzik kapalıyken istenen baştan başlatma açılınca uygulanır',
      () async {
        final (audio, backend, settings) = await _create();
        audio.requestMusic(MusicTrack.game);
        await settings.setMusicEnabled(enabled: false);
        audio.restartMusic();
        await settings.setMusicEnabled(enabled: true);
        expect(backend.music, ['game@0', 'pause', 'game@0']);
      },
    );

    test('müzik kapatılınca durur, açılınca devam eder', () async {
      final (audio, backend, settings) = await _create();
      audio.requestMusic(MusicTrack.menu);
      await settings.setMusicEnabled(enabled: false);
      await settings.setMusicEnabled(enabled: true);
      expect(backend.music, ['menu@0', 'pause', 'menu']);
    });

    test('müzik kayıtlı olarak kapalıysa hiç başlamaz', () async {
      final (audio, backend, _) = await _create({'settings.music': false});
      audio.requestMusic(MusicTrack.menu);
      expect(backend.music, isEmpty);
    });

    test('arka planda müzik duraklar ve efekt çalmaz (FG-5)', () async {
      final (audio, backend, _) = await _create();
      audio
        ..requestMusic(MusicTrack.game)
        ..didChangeAppLifecycleState(AppLifecycleState.paused);
      audio.play(Sfx.tap);
      audio.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(backend.music, ['game@0', 'pause', 'game']);
      expect(backend.effects, isEmpty);
    });

    test('dispose oynatıcıları serbest bırakır (FOG-3)', () async {
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsController(
        await SharedPreferences.getInstance(),
      );
      final backend = _RecordingBackend();
      AudioController(backend: backend, settings: settings).dispose();
      expect(backend.disposed, isTrue);
    });
  });

  group('BackgroundMusic', () {
    testWidgets('ekran açılınca parçayı ister, kapanınca bırakır', (
      tester,
    ) async {
      final (audio, backend, _) = await _create();
      final showGame = ValueNotifier(true);
      await tester.pumpWidget(
        Provider.value(
          value: audio,
          child: BackgroundMusic(
            track: MusicTrack.menu,
            child: ValueListenableBuilder(
              valueListenable: showGame,
              builder: (_, show, _) => show
                  ? const BackgroundMusic(
                      track: MusicTrack.game,
                      child: SizedBox(),
                    )
                  : const SizedBox(),
            ),
          ),
        ),
      );
      expect(audio.currentTrack, MusicTrack.game);

      showGame.value = false;
      await tester.pump();
      expect(audio.currentTrack, MusicTrack.menu);
      expect(backend.music, ['menu@0', 'game@0', 'menu']);
    });

    testWidgets('ağaçta ses denetleyicisi yoksa sessizce çalışır', (
      tester,
    ) async {
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            context.playSfx(Sfx.tap);
            return const BackgroundMusic(
              track: MusicTrack.menu,
              child: SizedBox(),
            );
          },
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
