import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_application_4_player/features/player/player.dart';

const _repeatAction = 'repeat';

class AppAudioHandler extends BaseAudioHandler with SeekHandler {
  final PlayerController _c;
  int? _lastSongId;
  Duration _lastDuration = Duration.zero;

  AppAudioHandler(this._c) {
    _c.addListener(_sync);
    _c.duration.addListener(_sync);
  }

  MediaControl get _repeatControl {
    final label = switch (_c.repeatMode) {
      RepeatMode.off => 'Без повтора',
      RepeatMode.once => 'Один повтор',
      RepeatMode.one => 'Повтор песни',
      RepeatMode.count => 'Повторов: ${_c.repeatCount}',
    };
    return MediaControl.custom(
      androidIcon: 'drawable/ic_repeat',
      label: label,
      name: _repeatAction,
    );
  }

  void _sync() {
    final song = _c.current;
    if (song == null) {
      mediaItem.add(null);
      playbackState.add(
        PlaybackState(processingState: AudioProcessingState.idle),
      );
      return;
    }

    final duration = _c.duration.value;
    final songChanged = song.id != _lastSongId;
    if (songChanged || duration != _lastDuration) {
      _lastSongId = song.id;
      _lastDuration = duration;
      mediaItem.add(
        MediaItem(
          id: '${song.id}',
          title: song.songName,
          artist: song.authorName,
          duration: duration == Duration.zero ? null : duration,
          artUri: song.coverPath == null ? null : Uri.file(song.coverPath!),
        ),
      );
    }

    final pos = songChanged ? Duration.zero : _c.position.value;

    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          _c.isPlaying ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
          _repeatControl,
        ],
        systemActions: const {MediaAction.seek},
        androidCompactActionIndices: const [0, 1, 2],
        processingState: AudioProcessingState.ready,
        playing: _c.isPlaying,
        updatePosition: pos,
      ),
    );
  }

  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async {
    if (name == _repeatAction) _c.cycleRepeat();
  }

  @override
  Future<void> play() => _c.current == null ? _c.toggle() : _c.resume();

  @override
  Future<void> pause() => _c.pause();

  @override
  Future<void> skipToNext() => _c.next();

  @override
  Future<void> skipToPrevious() => _c.prev();

  @override
  Future<void> seek(Duration position) => _c.seek(position);

  @override
  Future<void> stop() => _c.pause();
}

Future<void> initAudioService() async {
  if (!Platform.isAndroid) return;
  await AudioService.init(
    builder: () => AppAudioHandler(PlayerController.instance),
    config: const AudioServiceConfig(
      androidNotificationChannelId:
          'com.example.flutter_application_4_player.audio',
      androidNotificationChannelName: 'Воспроизведение',
      androidNotificationOngoing: true,
    ),
  );
  AudioService.asyncError.listen(
    (error) => debugPrint('Audio service state update failed: $error'),
  );
}
