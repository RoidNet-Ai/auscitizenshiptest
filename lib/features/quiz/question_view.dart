import 'package:material_ui/material_ui.dart';

import '../../core/data/models.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';

/// One question with lettered options. When [reveal] is true the correct and
/// chosen options are coloured; otherwise only the selection is highlighted.
class QuestionView extends StatelessWidget {
  const QuestionView({
    super.key,
    required this.item,
    required this.selected,
    required this.reveal,
    required this.onSelect,
  });

  final QuizItem item;
  final int? selected;
  final bool reveal;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Theme.of(context).textTheme;
    const letters = ['A', 'B', 'C', 'D'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.question.isValues) ...[
          Tag(l('values_tag')),
          const SizedBox(height: 10),
        ],
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(item.question.text, style: t.titleLarge?.copyWith(height: 1.3)),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < item.options.length; i++) ...[
          _Option(
            letter: letters[i],
            text: item.options[i],
            state: _state(i),
            onTap: reveal ? null : () => onSelect(i),
          ),
          const SizedBox(height: 10),
        ],
        if (reveal) ...[
          const SizedBox(height: 4),
          _Explain(item: item, right: selected == item.correctIndex),
        ],
      ],
    );
  }

  _OptState _state(int i) {
    if (reveal) {
      if (i == item.correctIndex) return _OptState.right;
      if (i == selected) return _OptState.wrong;
      return _OptState.idle;
    }
    return i == selected ? _OptState.picked : _OptState.idle;
  }
}

enum _OptState { idle, picked, right, wrong }

class _Option extends StatelessWidget {
  const _Option({required this.letter, required this.text, required this.state, required this.onTap});

  final String letter;
  final String text;
  final _OptState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final good = AppColors.good(context);
    final bad = AppColors.bad(context);
    final (border, fill, icon) = switch (state) {
      _OptState.idle => (cs.outlineVariant, cs.surfaceContainerLow, null),
      _OptState.picked => (cs.primary, cs.primaryContainer, null),
      _OptState.right => (good, good.withValues(alpha: 0.14), Icons.check_circle),
      _OptState.wrong => (bad, bad.withValues(alpha: 0.14), Icons.cancel),
    };
    final iconColor = state == _OptState.right ? good : bad;
    return Semantics(
      button: true,
      selected: state == _OptState.picked,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border, width: state == _OptState.idle ? 1 : 2),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: cs.surfaceContainerHigh,
                  child: Text(letter, style: TextStyle(fontWeight: FontWeight.w800, color: cs.onSurface)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
                  ),
                ),
                if (icon != null) Icon(icon, color: iconColor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Explain extends StatelessWidget {
  const _Explain({required this.item, required this.right});

  final QuizItem item;
  final bool right;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final c = right ? AppColors.good(context) : AppColors.bad(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: c, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(right ? l('correct') : l('incorrect'), style: t.titleSmall?.copyWith(color: c, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Directionality(textDirection: TextDirection.ltr, child: Text(item.question.why, style: t.bodyMedium)),
          const SizedBox(height: 6),
          Text(l('source', {'n': item.question.page}), style: t.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}
