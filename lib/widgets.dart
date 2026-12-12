import 'package:flutter/material.dart';

import 'theme.dart';

/// Dolu ana düğme (46 px).
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color? color;
  const PrimaryButton(this.label, {super.key, this.onTap, this.color});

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
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled ? (color ?? C.crimson) : C.surface2,
            borderRadius: BorderRadius.circular(14),
            boxShadow: enabled
                ? [
                    BoxShadow(
                        color: Color.lerp(color ?? C.crimson, Colors.black, 0.25)!,
                        offset: Offset(0, 4))
                  ]
                : null,
          ),
          child: Text(label,
              style: T.sans(14,
                  w: FontWeight.w600, color: enabled ? C.onTone : C.muted)),
        ),
      ),
    );
  }
}

/// Çerçeveli ikincil düğme.
class GhostButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color? color;
  const GhostButton(this.label, {super.key, this.onTap, this.color});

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
          padding: EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            border: Border.all(color: C.line2),
            borderRadius: BorderRadius.circular(12),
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
  final Color? color;
  const QuietLink(this.label, {super.key, this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Text(label, style: T.sans(12.5, color: color ?? C.sl)),
        ),
      ),
    );
  }
}

/// Renkli küçük etiket ("HANGİ ANLAMDA?").
class Kicker extends StatelessWidget {
  final String text;
  final Tone? tone;
  const Kicker(this.text, {super.key, this.tone});

  @override
  Widget build(BuildContext context) {
    final tone = this.tone ?? toneCrimson;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: tone.soft, borderRadius: BorderRadius.circular(999)),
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
      padding: EdgeInsets.only(top: 12),
      decoration:
          BoxDecoration(border: Border(top: BorderSide(color: C.ink))),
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
      decoration: BoxDecoration(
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
                          : Border(left: BorderSide(color: C.line))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cells[i].value, style: T.display(26, color: cells[i].color)),
                      SizedBox(height: 2),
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
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          color: C.paper,
          borderRadius: BorderRadius.circular(18),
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
  final Color? color;
  const Segmented(
      {super.key,
      required this.values,
      required this.labels,
      required this.selected,
      required this.onChanged,
      this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(2),
      decoration: BoxDecoration(
          color: C.surface2, borderRadius: BorderRadius.circular(14)),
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
                      color: values[i] == selected ? (color ?? C.crimson) : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(labels[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: T.sans(13,
                            w: FontWeight.w500,
                            color: values[i] == selected ? C.onTone : C.sl)),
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
      content: Text(msg, style: T.sans(13.5, color: C.bg)),
      backgroundColor: C.ink,
      behavior: SnackBarBehavior.floating,
      duration: Duration(milliseconds: 1800),
    ));
}
