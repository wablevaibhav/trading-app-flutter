import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/money.dart';
import '../core/theme.dart';
import '../domain/quote.dart';

/// Right-hand side of a price row: LTP, change and change %.
///
/// It listens to exactly one symbol's quote, so a tick rebuilds only this cell
/// (never the list or sibling rows), and flashes green/red for ~600 ms.
class LiveQuoteCell extends StatefulWidget {
  const LiveQuoteCell({super.key, required this.quote, this.large = false});

  final ValueListenable<Quote> quote;
  final bool large;

  @override
  State<LiveQuoteCell> createState() => _LiveQuoteCellState();
}

class _LiveQuoteCellState extends State<LiveQuoteCell> with SingleTickerProviderStateMixin {
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
    value: 1,
  );
  int _lastLtp = 0;
  int _flashDir = 0;

  @override
  void initState() {
    super.initState();
    _lastLtp = widget.quote.value.ltpPaise;
    widget.quote.addListener(_onTick);
  }

  @override
  void didUpdateWidget(LiveQuoteCell old) {
    super.didUpdateWidget(old);
    if (old.quote != widget.quote) {
      old.quote.removeListener(_onTick);
      widget.quote.addListener(_onTick);
      _lastLtp = widget.quote.value.ltpPaise;
      _flash.value = 1; // never carry a flash over to a different symbol
    }
  }

  void _onTick() {
    final ltp = widget.quote.value.ltpPaise;
    if (ltp == _lastLtp) return;
    _flashDir = ltp > _lastLtp ? 1 : -1;
    _lastLtp = ltp;
    _flash.forward(from: 0);
    setState(() {});
  }

  @override
  void dispose() {
    widget.quote.removeListener(_onTick);
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.quote.value;
    final color = signColor(context, q.changePaise);
    final base = Theme.of(context).textTheme;
    final ltpStyle = (widget.large ? base.headlineSmall : base.titleMedium)!
        .copyWith(fontWeight: FontWeight.w600, fontFeatures: kTabular);
    final flashColor = _flashDir > 0 ? kUp : kDown;

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _flash,
            builder: (context, child) => DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: flashColor.withValues(alpha: 0.28 * (1 - _flash.value)),
              ),
              child: child,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(Money.format(q.ltpPaise), style: ltpStyle),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Text(
              '${Money.format(q.changePaise, signed: true, symbol: false)}  '
              '${Money.formatBps(q.changeBps)}',
              style: base.bodySmall!.copyWith(color: color, fontFeatures: kTabular),
            ),
          ),
        ],
      ),
    );
  }
}
