import 'package:flutter/material.dart';
import 'package:flutter_application_4_player/data/database.dart';
import 'package:flutter_application_4_player/features/player/player.dart';
import 'package:flutter_application_4_player/features/songs/delete_song.dart';
import 'package:flutter_application_4_player/widgets/seek_bar.dart';
import 'package:flutter_application_4_player/widgets/song_cover.dart';
import 'package:flutter_application_4_player/widgets/repeat_button.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final Stream<List<SongView>> _allSongs;

  @override
  void initState() {
    super.initState();
    _allSongs = db.watchAllSongs();
  }

  @override
  Widget build(BuildContext context) {
    final c = PlayerController.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final song = c.current;
        return Column(
          children: [
            const SizedBox(height: 16),
            SongCover(
              path: song?.coverPath,
              size: (MediaQuery.sizeOf(context).height * 0.3)
                  .clamp(96.0, 240.0)
                  .toDouble(),
            ),
            const SizedBox(height: 12),
            Text(
              song?.songName ?? 'Ничего не играет',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (song != null) Text(song.authorName),
            const SizedBox(height: 8),
            const SeekBar(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.shuffle),
                  onPressed: c.queue.length < 2 ? null : c.shuffleQueue,
                ),
                IconButton(
                  iconSize: 36,
                  icon: const Icon(Icons.skip_previous),
                  onPressed: c.queue.isEmpty ? null : c.prev,
                ),
                IconButton.filled(
                  iconSize: 44,
                  icon: Icon(c.isPlaying ? Icons.pause : Icons.play_arrow),
                  onPressed: c.toggle,
                ),
                IconButton(
                  iconSize: 36,
                  icon: const Icon(Icons.skip_next),
                  onPressed: c.queue.isEmpty ? null : c.next,
                ),
                RepeatButton(),
              ],
            ),
            const Divider(),
            Expanded(
              child: c.queue.isNotEmpty
                  ? _queueList(context, c)
                  : StreamBuilder<List<SongView>>(
                      stream: _allSongs,
                      builder: (_, snap) {
                        final all = snap.data ?? [];
                        if (all.isEmpty) {
                          return const Center(child: Text('Песен пока нет'));
                        }
                        return _songList(context, c, all, highlight: false);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _queueList(BuildContext context, PlayerController c) {
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: c.queue.length,
      onReorderItem: c.moveInQueue,
      itemBuilder: (_, i) {
        final song = c.queue[i];
        return ListTile(
          key: ValueKey(song.id),
          selected: i == c.index,
          leading: SongCover(path: song.coverPath),
          title: Text(song.songName),
          subtitle: Text(song.authorName),
          trailing: ReorderableDragStartListener(
            index: i,
            child: const Icon(Icons.drag_handle),
          ),
          onTap: () => c.playQueue(c.queue, i),
          onLongPress: () => confirmDeleteSong(context, song),
        );
      },
    );
  }

  Widget _songList(
    BuildContext context,
    PlayerController c,
    List<SongView> songs, {
    required bool highlight,
  }) {
    return ListView.builder(
      itemCount: songs.length,
      itemBuilder: (_, i) => ListTile(
        selected: highlight && i == c.index,
        leading: SongCover(path: songs[i].coverPath),
        title: Text(songs[i].songName),
        subtitle: Text(songs[i].authorName),
        onTap: () => c.playQueue(songs, i),
        onLongPress: () => confirmDeleteSong(context, songs[i]),
      ),
    );
  }
}
