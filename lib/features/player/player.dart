import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_4_player/core/app_state.dart';
import 'package:flutter_application_4_player/data/database.dart';

enum RepeatMode { off, once, one, count }

class PlayerController extends ChangeNotifier {
  PlayerController._() {
    _player.onPlayerComplete.listen((_) => _onComplete());
    _player.onPlayerStateChanged.listen((s) {
      isPlaying = s == PlayerState.playing;
      notifyListeners();
    });
    _player.onPositionChanged.listen((p) => position.value = p);
    _player.onDurationChanged.listen((d) => duration.value = d);
  }
  static final PlayerController instance = PlayerController._();

  final AudioPlayer _player = AudioPlayer();
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> duration = ValueNotifier(Duration.zero);
  List<SongView> queue = [];
  int index = -1;
  bool isPlaying = false;
  bool _isChangingTrack = false;
  String? _lastPlaybackError;
  DateTime? _lastPlaybackErrorAt;

  RepeatMode repeatMode = RepeatMode.off;
  int repeatCount = 2;
  int _repeatsDone = 0;
  Timer? _sleepTimer;
  DateTime? sleepAt;

  SongView? get current =>
      (index >= 0 && index < queue.length) ? queue[index] : null;

  void setRepeat(RepeatMode mode, {int? count}) {
    repeatMode = mode;
    if (count != null) repeatCount = count.clamp(1, 99);
    _repeatsDone = 0;
    notifyListeners();
  }

  /// Короткое нажатие: без повтора -> один повтор -> эта песня.
  void cycleRepeat() => setRepeat(switch (repeatMode) {
    RepeatMode.off => RepeatMode.once,
    RepeatMode.once => RepeatMode.one,
    RepeatMode.one || RepeatMode.count => RepeatMode.off,
  });

  void setSleepTimer(Duration? after) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    sleepAt = null;
    if (after != null) {
      sleepAt = DateTime.now().add(after);
      _sleepTimer = Timer(after, () async {
        sleepAt = null;
        await _player.pause();
        notifyListeners();
      });
    }
    notifyListeners();
  }

  void _onManualSwitch() {
    _repeatsDone = 0;
    if (current == null) return;
    if (repeatMode == RepeatMode.once || repeatMode == RepeatMode.one) {
      repeatMode = RepeatMode.off;
    }
  }

  Future<void> _onComplete() async {
    final repeat = switch (repeatMode) {
      RepeatMode.off => false,
      RepeatMode.once => _repeatsDone < 1,
      RepeatMode.one => true,
      RepeatMode.count => _repeatsDone < repeatCount,
    };
    if (repeat) {
      _repeatsDone++;
      await _playAt(index);
      return;
    }
    if (repeatMode == RepeatMode.once) repeatMode = RepeatMode.off;
    _repeatsDone = 0;
    if (queue.isNotEmpty) await _playAt((index + 1) % queue.length);
  }

  Future<void> playQueue(List<SongView> songs, int start) async {
    _onManualSwitch();
    queue = List.of(songs);
    await _playAt(start);
  }

  Future<void> playShuffled(List<SongView> songs) async {
    if (songs.isEmpty) return;
    final shuffled = List.of(songs)..shuffle();
    await playQueue(shuffled, 0);
  }

  void moveInQueue(int oldIndex, int newIndex) {
    if (oldIndex == newIndex) return;

    final item = queue.removeAt(oldIndex);
    queue.insert(newIndex, item);

    if (index == oldIndex) {
      index = newIndex;
    } else if (oldIndex < index && newIndex >= index) {
      index--;
    } else if (oldIndex > index && newIndex <= index) {
      index++;
    }

    notifyListeners();
  }

  void shuffleQueue() {
    if (queue.length < 2) return;
    final playing = current;
    final remaining = List.of(queue);
    if (playing != null) remaining.removeAt(index);
    remaining.shuffle();
    queue = [?playing, ...remaining];
    index = playing == null ? -1 : 0;
    notifyListeners();
  }

  Future<void> onSongDeleted(int songId) async {
    final songIndex = queue.indexWhere((song) => song.id == songId);
    if (songIndex == -1) return;

    final wasCurrent = songIndex == index;
    if (wasCurrent) _onManualSwitch();
    queue = List.of(queue)..removeAt(songIndex);

    if (wasCurrent) {
      await _player.stop();
      if (queue.isEmpty) {
        index = -1;
        isPlaying = false;
        notifyListeners();
      } else {
        await _playAt(songIndex < queue.length ? songIndex : 0);
      }
    } else {
      if (songIndex < index) index--;
      notifyListeners();
    }
  }

  Future<void> seek(Duration to) => _player.seek(to);
  Future<void> pause() => _player.pause();
  Future<void> resume() => _player.resume();
  Future<Duration?> getCurrentPosition() => _player.getCurrentPosition();

  Future<void> _playAt(int i) async {
    if (i < 0 || i >= queue.length) return;
    if (_isChangingTrack) return;

    _isChangingTrack = true;
    index = i;
    position.value = Duration.zero;
    duration.value = Duration.zero;
    isPlaying = false;

    notifyListeners();
    final path = queue[i].audioPath;
    try {
      await _player.stop();
      if (path == null) {
        _showPlaybackError('У выбранной песни отсутствует аудиофайл');
      } else if (!await File(path).exists()) {
        _showPlaybackError('Аудиофайл не найден. Проверьте путь к файлу.');
      } else {
        await _player.play(DeviceFileSource(path));
      }
    } on Object catch (e) {
      _showPlaybackError('Не удалось воспроизвести песню', e);
    } finally {
      _isChangingTrack = false;
    }
  }

  void _showPlaybackError(String message, [Object? error]) {
    if (error != null) debugPrint('$message: $error');
    final now = DateTime.now();
    final isCooldownActive =
        _lastPlaybackError == message &&
        _lastPlaybackErrorAt != null &&
        now.difference(_lastPlaybackErrorAt!) < const Duration(seconds: 5);
    if (isCooldownActive) return;

    _lastPlaybackError = message;
    _lastPlaybackErrorAt = now;
    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(message)),
    );
    notifyListeners();
  }

  Future<void> toggle() async {
    if (current == null) {
      final all = await db.watchAllSongs().first;
      if (all.isNotEmpty) await playQueue(all, 0);
    } else if (isPlaying) {
      await _player.pause();
    } else {
      await _player.resume();
    }
  }

  Future<void> next() async {
    if (queue.isEmpty) return;
    _onManualSwitch();
    await _playAt(index + 1 < queue.length ? index + 1 : 0);
  }

  Future<void> prev() async {
    if (queue.isEmpty) return;
    _onManualSwitch();
    await _playAt(index - 1 >= 0 ? index - 1 : queue.length - 1);
  }
}
