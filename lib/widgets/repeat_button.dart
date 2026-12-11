import 'package:flutter_application_4_player/features/player/player.dart';
import 'package:flutter/material.dart' hide RepeatMode;

class RepeatButton extends StatelessWidget {
  const RepeatButton({super.key});

  @override
  Widget build(BuildContext context) {
    final c = PlayerController.instance;
    final repeating = c.repeatMode != RepeatMode.off;
    final active = repeating || c.sleepAt != null;
    final scheme = Theme.of(context).colorScheme;

    final icon = Icon(switch (c.repeatMode) {
      RepeatMode.off => c.sleepAt != null ? Icons.bedtime : Icons.repeat,
      RepeatMode.once => Icons.repeat_one,
      RepeatMode.one || RepeatMode.count => Icons.repeat,
    });

    return IconButton(
      style: IconButton.styleFrom(
        foregroundColor: active
            ? scheme.onPrimaryContainer
            : scheme.onSurface.withValues(alpha: 0.5),
        backgroundColor: active ? scheme.primaryContainer : Colors.transparent,
      ),
      icon: c.repeatMode == RepeatMode.count
          ? Badge(label: Text('${c.repeatCount}'), child: icon)
          : icon,
      onPressed: c.cycleRepeat,
      onLongPress: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => const _RepeatSheet(),
      ),
    );
  }
}

class _RepeatSheet extends StatelessWidget {
  const _RepeatSheet();

  @override
  Widget build(BuildContext context) {
    final c = PlayerController.instance;
    final titles = Theme.of(context).textTheme.titleMedium;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) {
            final at = c.sleepAt;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Режим повтора', style: titles),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final (mode, label) in const [
                      (RepeatMode.off, 'Без повтора'),
                      (RepeatMode.once, 'Один повтор'),
                      (RepeatMode.one, 'Эта песня'),
                      (RepeatMode.count, 'N раз каждый трек'),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: c.repeatMode == mode,
                        onSelected: (_) => c.setRepeat(mode),
                      ),
                  ],
                ),
                if (c.repeatMode == RepeatMode.count)
                  Row(
                    children: [
                      const Expanded(child: Text('Повторов каждого трека')),
                      IconButton(
                        tooltip: 'Меньше',
                        icon: const Icon(Icons.remove),
                        onPressed: c.repeatCount > 1
                            ? () => c.setRepeat(
                                RepeatMode.count,
                                count: c.repeatCount - 1,
                              )
                            : null,
                      ),
                      Text('${c.repeatCount}'),
                      IconButton(
                        tooltip: 'Больше',
                        icon: const Icon(Icons.add),
                        onPressed: c.repeatCount < 99
                            ? () => c.setRepeat(
                                RepeatMode.count,
                                count: c.repeatCount + 1,
                              )
                            : null,
                      ),
                    ],
                  ),
                const Divider(),
                Text('Таймер автовыключения', style: titles),
                Text(
                  at == null
                      ? 'Выключен'
                      : 'Пауза в ${TimeOfDay.fromDateTime(at).format(context)}',
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final minutes in const [1, 5, 15, 30, 60])
                      ActionChip(
                        label: Text('$minutes мин'),
                        onPressed: () =>
                            c.setSleepTimer(Duration(minutes: minutes)),
                      ),
                    if (at != null)
                      ActionChip(
                        label: const Text('Отключить'),
                        onPressed: () => c.setSleepTimer(null),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
