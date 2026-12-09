import 'package:flutter/material.dart';

import 'theme.dart';

/// Dolu ana düğme (46 px).
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color color;
  const PrimaryButton(this.label, {super.key, this.onTap, this.color = C.crimson});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled ? color : C.surface2,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label,
              style: T.sans(14,
                  w: FontWeight.w600, color: enabled ? Colors.white : C.muted)),
        ),
      ),
    );
  }
}

/// Çerçeveli ikincil düğme.
class GhostButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color color;
  const GhostButton(this.label, {super.key, this.onTap, this.color = C.ink});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            border: Border.all(color: C.line2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label, style: T.sans(13.5, w: FontWeight.w500, color: color)),
        ),
      ),
    );
  }
}

/// Sessiz metin bağlantısı.
class QuietLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color color;
  const QuietLink(this.label, {super.key, this.onTap, this.color = C.sl});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Text(label, style: T.sans(12.5, color: color)),
        ),
      ),
    );
  }
}

/// Renkli küçük etiket ("HANGİ ANLAMDA?").
class Kicker extends StatelessWidget {
  final String text;
  final Tone tone;
  const Kicker(this.text, {super.key, this.tone = toneCrimson});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: tone.soft, borderRadius: BorderRadius.circular(4)),
      child: Text(text,
          style: T.mono(11, color: tone.color, w: FontWeight.w600)
              .copyWith(letterSpacing: 0.6)),
    );
  }
}

/// Mürekkep çizgisi + başlık.
class SectionHead extends StatelessWidget {
  final String title;
  final String? trailing;
  const SectionHead(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration:
          const BoxDecoration(border: Border(top: BorderSide(color: C.ink))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(title, style: T.display(20))),
          if (trailing != null) Text(trailing!, style: T.sans(12, color: C.muted)),
        ],
      ),
    );
  }
}

class StatCell {
  final String value;
  final String label;
  final Color color;
  const StatCell(this.value, this.label, this.color);
}

/// Üç sayılık özet şeridi.
class StatRow extends StatelessWidget {
  final List<StatCell> cells;
  const StatRow(this.cells, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
          border: Border(
              top: BorderSide(color: C.line), bottom: BorderSide(color: C.line))),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < cells.length; i++)
              Expanded(
                child: Container(
                  padding: EdgeInsets.fromLTRB(i == 0 ? 0 : 14, 14, 0, 14),
                  decoration: BoxDecoration(
                      border: i == 0
                          ? null
                          : const Border(left: BorderSide(color: C.line))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cells[i].value, style: T.display(26, color: cells[i].color)),
                      const SizedBox(height: 2),
                      Text(cells[i].label, style: T.sans(12, color: C.muted)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Beyaz "sınav kâğıdı" yüzeyi; üstte renkli şerit.
class Sheet extends StatelessWidget {
  final Widget child;
  final Color? topColor;
  final EdgeInsets padding;
  const Sheet(
      {super.key,
      required this.child,
      this.topColor,
      this.padding = const EdgeInsets.all(18)});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: C.paper,
          border: Border.all(color: C.line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (topColor != null) Container(height: 3, color: topColor),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Parçalı seçim (koyu parça = seçili).
class Segmented<V> extends StatelessWidget {
  final List<V> values;
  final List<String> labels;
  final V selected;
  final ValueChanged<V> onChanged;
  final Color color;
  const Segmented(
      {super.key,
      required this.values,
      required this.labels,
      required this.selected,
      required this.onChanged,
      this.color = C.crimson});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
          color: C.surface2, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: values[i] == selected,
                child: GestureDetector(
                  onTap: () => onChanged(values[i]),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: values[i] == selected ? color : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(labels[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: T.sans(13,
                            w: FontWeight.w500,
                            color: values[i] == selected ? Colors.white : C.sl)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg, style: T.sans(13.5, color: Colors.white)),
      backgroundColor: C.ink,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(milliseconds: 1800),
    ));
}
