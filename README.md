```mermaid
flowchart TD
    main["main.dart · runApp()"] --> app["MyApp"]
    main -->|"initAudioService()"| audioService["AudioService\nAndroid"]
    audioService --> audioHandler["AppAudioHandler"]
    themeNotifier["themeNotifier\nValueNotifier<ThemeMode>"] --> app
    app --> material["MaterialApp"]
    appTheme["AppTheme\nlightTheme / darkTheme"] --> material
    material --> home["MyHomePage"]
    preferences["SharedPreferences\nсвайпы, последний плейлист, тема"] --> appState["core/app_state.dart"]
    appState --> themeNotifier

    home --> tabState["currentTab\ncore/app_state.dart\nиндексы: 0 Playlists, 1 Player, 2 Settings"]
    tabState --> nav["BottomNavigationBar"]
    nav -->|"меняет выбранную вкладку"| tabState
    home --> screenList["_screen[currentTab]"]
    screenList --> playlists["PlayListScreen"]
    screenList --> playerScreen["PlayerScreen"]
    screenList --> settings["SettingsScreen"]
    settings -->|"читает и меняет"| themeNotifier

    playlists -->|"открывает"| playlistDetail["PlaylistDetailScreen"]
    playlists -->|"создаёт песню"| addSong["AddSongDialog"]
    playlistDetail -->|"добавляет песню в плейлист"| addSong
    playlistDetail -->|"импортирует новую песню"| addSong
    playlistDetail -->|"список песен и плейлистов"| db["db · AppDatabase"]
    addSong -->|"сохраняет песню"| db
    addSong -->|"выбор и копирование аудио/обложки"| fileStorage["FilePicker\nApplication Documents"]
    addSong -->|"читает название, автора и встроенную обложку"| metadata["metadata_reader.dart\nIsolate"]
    metadata -->|"SongMetadata"| addSong

    playerScreen -->|"список песен"| db
    playlistDetail -->|"playQueue()"| controller["PlayerController\nfeatures/player/player.dart\nSingleton"]
    playerScreen -->|"управление плеером"| controller
    controller -->|"play / pause / next / prev"| audioPlayer["AudioPlayer · audioplayers"]
    controller -->|"текущая песня и очередь"| playerScreen
    controller -->|"позиция и длительность"| seekBar["SeekBar"]
    seekBar -->|"seek()"| controller
    playerScreen --> repeatButton["RepeatButton"]
    repeatButton -->|"короткое нажатие: цикл режимов\nдолгое нажатие: настройки"| controller
    repeatButton --> repeatSheet["_RepeatSheet\nрежим повтора и таймер сна"]
    repeatSheet -->|"setRepeat() / setSleepTimer()"| controller
    controller -->|"RepeatMode: off, once, one, count\nrepeatCount"| repeatButton
    controller -->|"Timer: пауза по времени"| audioPlayer
    audioHandler -->|"читает состояние и управляет"| controller
    audioHandler -->|"состояние воспроизведения,\nметаданные и кнопка повтора"| audioService
    playerScreen --> songCover["SongCover"]
    playlistDetail --> songCover
    addSong --> songCover

    subgraph database["Схема Drift · data/database.dart"]
        authors["Authors\nid, name"]
        songs["Songs\nid, songName, authorId,\naudioPath, coverPath"]
        playlistsTable["Playlists\nid, name, coverPath, createdAt, position"]
        playlistSongs["PlaylistSongs\nplaylistId, songId, position\nPK: playlistId + songId"]
        authors -->|"1 : N · authorId"| songs
        playlistsTable -->|"1 : N · playlistId"| playlistSongs
        songs -->|"1 : N · songId"| playlistSongs
    end
    db --- database
```
