import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../data/market/market_feed.dart';

Future<void> showTickSettings(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const _TickSettings(),
    );

class _TickSettings extends StatelessWidget {
  const _TickSettings();

  @override
  Widget build(BuildContext context) {
    final rate = AppScope.of(context).feed.tickRate;
    final stockCount = AppScope.of(context).feed.symbols.length;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: ValueListenableBuilder<double>(
          valueListenable: rate,
          builder: (context, value, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tick rate', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text('${value.round()} ticks/s per stock  ·  ${(value * stockCount).round()} ticks/s overall'),
              Slider(
                value: value,
                min: MarketFeed.minRate,
                max: MarketFeed.maxRate,
                divisions: 99,
                label: value.toStringAsFixed(1),
                onChanged: (v) => rate.value = v,
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final (label, r) in const [('Calm 1/s', 1.0), ('Normal 2/s', 2.0), ('Busy 5/s', 5.0), ('Stress 20/s', 20.0), ('Max 50/s', 50.0)])
                    ActionChip(label: Text(label), onPressed: () => rate.value = r),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
