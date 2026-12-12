import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../models.dart';
import '../text.dart';
import '../theme.dart';
import '../widgets.dart';

class DictionaryScreen extends StatefulWidget {
  const DictionaryScreen({super.key});

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  final TextEditingController search = TextEditingController();
  ItemType? type; // null = hepsi
  List<Item> list = [];
  String? openId;
  int itemsVersion = -1;

  @override
  void initState() {
    super.initState();
    _refilter();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void _refilter() {
    final q = norm(search.text);
    Iterable<Item> src = app.repo.items;
    if (type != null) src = src.where((i) => i.type == type);
    if (q.isEmpty) {
      final l = src.toList();
      l.sort((a, b) => a.tier.compareTo(b.tier));
      list = l;
    } else {
      final starts = <Item>[], inc = <Item>[];
      for (final i in src) {
        final t = norm(i.text);
        if (t.startsWith(q)) {
          starts.add(i);
        } else if (t.contains(q) ||
            (i.meaning.isNotEmpty && norm(i.meaning).contains(q))) {
          inc.add(i);
        }
      }
      starts.sort((a, b) => a.text.length.compareTo(b.text.length));
      list = [...starts, ...inc];
    }
    itemsVersion = app.repo.items.length;
  }

  Future<void> _toggle(Item it) async {
    if (openId == it.id) {
      setState(() => openId = null);
      return;
    }
    setState(() => openId = it.id);
    await app.repo.ensureTdk([it]);
    if (mounted) setState(() {});
  }

  Future<void> _openTdk(Item it) async {
    final uri = Uri.https('sozluk.gov.tr', '/', {'ara': trLower(it.core)});
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) toast(context, 'TDK sayfası açılamadı');
  }

  Future<void> _addWord() async {
    final added = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.bg,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AddSheet(),
    );
    if (added != null && mounted) {
      search.text = added;
      setState(() {
        _refilter();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (itemsVersion != app.repo.items.length) _refilter();
    final today = app.today;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Sözlük', style: T.display(28))),
                  Semantics(
                    button: true,
                    child: GestureDetector(
                      onTap: _addWord,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        height: 44,
                        alignment: Alignment.center,
                        padding: EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                            color: C.crimsonSoft,
                            borderRadius: BorderRadius.circular(12)),
                        child: Text('Kelime ekle',
                            style: T.sans(13.5,
                                w: FontWeight.w600, color: C.crimson)),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              TextField(
                controller: search,
                onChanged: (_) => setState(_refilter),
                style: T.sans(15),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Kelime veya anlam ara',
                  labelStyle: T.sans(13, color: C.muted),
                  floatingLabelStyle: T.sans(13, color: C.crimson),
                ),
              ),
              SizedBox(height: 12),
              Segmented<ItemType?>(
                values: [null, ItemType.kelime, ItemType.deyim, ItemType.ata],
                labels: ['Hepsi', 'Sözcük', 'Deyim', 'Atasözü'],
                selected: (type == ItemType.essesli || type == ItemType.yabanci)
                    ? null
                    : type,
                onChanged: (v) => setState(() {
                  type = v;
                  _refilter();
                }),
              ),
              SizedBox(height: 8),
              Text(
                  search.text.isEmpty
                      ? '${trNum(list.length)} madde'
                      : '${trNum(app.repo.items.length)} madde içinde ${trNum(list.length)} sonuç',
                  style: T.sans(12, color: C.muted)),
              SizedBox(height: 4),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 120),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final it = list[i];
              final st = app.progress.items[it.id];
              if (it.id == openId) {
                return _OpenEntry(
                  item: it,
                  box: st?.b,
                  due: st == null
                      ? null
                      : (st.d <= today ? 'bugün' : '${st.d - today} gün sonra'),
                  onClose: () => _toggle(it),
                  onTdk: it.type == ItemType.deyim ||
                          it.type == ItemType.ata ||
                          it.concept != null
                      ? null
                      : () => _openTdk(it),
                  onDelete: it.custom
                      ? () async {
                          await app.removeWord(it);
                          if (mounted) {
                            setState(() {
                              openId = null;
                              _refilter();
                            });
                            toast(this.context, 'Silindi');
                          }
                        }
                      : null,
                );
              }
              return _Row(item: it, box: st?.b, onTap: () => _toggle(it));
            },
          ),
        ),
      ],
    );
  }
}

String _tagOf(Item it) {
  final parts = <String>[typeLabel[it.type]!.toLowerCase()];
  if (it.lgs) {
    parts.add('LGS\'de soruldu');
  } else if (it.custom) {
    parts.add('eklenen');
  } else if (tierLabel[it.tier] != null) {
    parts.add(tierLabel[it.tier]!);
  }
  return parts.join('  ·  ');
}

class _Row extends StatelessWidget {
  final Item item;
  final int? box;
  final VoidCallback onTap;
  const _Row({required this.item, required this.box, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: BoxConstraints(minHeight: 52),
          padding: EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: C.line))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(item.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: T.serif(15.5, w: FontWeight.w600, h: 1.3)),
                  ),
                  SizedBox(width: 8),
                  Text(box == null ? _tagOf(item) : '$box / 5 kutu',
                      style: T.sans(12, color: box == null ? C.muted : C.warn)),
                ],
              ),
              Text(
                  item.lazy
                      ? 'TDK sözlüğünden; anlamı için dokun'
                      : item.shownMeaning,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: T.sans(12.5, color: C.sl)),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpenEntry extends StatelessWidget {
  final Item item;
  final int? box;
  final String? due;
  final VoidCallback onClose;
  final VoidCallback? onTdk;
  final VoidCallback? onDelete;
  const _OpenEntry(
      {required this.item,
      required this.box,
      required this.due,
      required this.onClose,
      this.onTdk,
      this.onDelete});

  @override
  Widget build(BuildContext context) {
    final senses = item.tdk;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Sheet(
        topColor: C.violet,
        padding: EdgeInsets.fromLTRB(18, 14, 18, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              button: true,
              label: 'Kapat',
              child: GestureDetector(
                onTap: onClose,
                behavior: HitTestBehavior.opaque,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                        child: Text(item.text,
                            style: T.serif(20, w: FontWeight.w600, h: 1.25))),
                    SizedBox(width: 8),
                    Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                          box == null ? _tagOf(item) : '${_tagOf(item)}  ·  $box / 5 kutu',
                          style: T.sans(12, color: C.muted)),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 10),
            if (item.concept != null) ...[
              Text(item.meaning, style: T.serif(15.5, h: 1.5)),
              if (item.concept!.tip.isNotEmpty) ...[
                SizedBox(height: 8),
                Text('Ayırt et: ${item.concept!.tip}',
                    style: T.sans(13, color: C.sl)),
              ],
              SizedBox(height: 12),
              Text('Örnekler',
                  style: T.sans(12, color: C.muted, w: FontWeight.w500)),
              SizedBox(height: 6),
              for (final e in item.concept!.examples)
                Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: Text(e.text, style: T.serif(15, h: 1.45))),
                      SizedBox(width: 8),
                      Text(e.fromNotebook ? 'defter' : 'ek',
                          style: T.sans(11.5,
                              color: e.fromNotebook ? C.violet : C.muted)),
                    ],
                  ),
                ),
            ] else if (senses == null || senses.isEmpty)
              Text(item.lazy ? 'Yükleniyor' : item.meaning,
                  style: T.serif(15.5, h: 1.5))
            else ...[
              if (item.tier <= 3 && item.meaning.isNotEmpty) ...[
                Text(item.meaning, style: T.serif(15.5, h: 1.5)),
                SizedBox(height: 10),
                Text('TDK Güncel Türkçe Sözlük',
                    style: T.sans(12, color: C.muted, w: FontWeight.w500)),
                SizedBox(height: 6),
              ],
              for (var i = 0; i < senses.length && i < 8; i++)
                Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 22,
                        child: Padding(
                          padding: EdgeInsets.only(top: 3),
                          child: Text('${i + 1}',
                              style: T.mono(12,
                                  color: C.violet, w: FontWeight.w600)),
                        ),
                      ),
                      Expanded(
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(text: senses[i].meaning),
                            if (senses[i].tags.isNotEmpty)
                              TextSpan(
                                  text: '  (${senses[i].tags})',
                                  style: T.sans(12, color: C.muted)),
                            if (senses[i].examples.isNotEmpty)
                              TextSpan(
                                  text: '\n${senses[i].examples.first}',
                                  style: T.serif(14.5,
                                          color: C.muted, h: 1.45)
                                      .copyWith(fontStyle: FontStyle.italic)),
                          ]),
                          style: T.serif(15.5, h: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
              if (senses.length > 8)
                Text('ve ${senses.length - 8} anlam daha',
                    style: T.sans(12, color: C.muted)),
            ],
            SizedBox(height: 4),
            Container(
              decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: C.line))),
              child: Row(
                children: [
                  if (onTdk != null)
                    QuietLink('TDK\'da aç', onTap: onTdk)
                  else
                    SizedBox(height: 40),
                  if (onDelete != null)
                    QuietLink('Sil', onTap: onDelete, color: C.bad),
                  Spacer(),
                  if (due != null)
                    Text('sonraki tekrar: $due',
                        style: T.sans(12, color: C.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddSheet extends StatefulWidget {
  const _AddSheet();

  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  ItemType type = ItemType.kelime;
  final TextEditingController text = TextEditingController();
  final TextEditingController meaning = TextEditingController();
  String? error;
  bool saving = false;

  @override
  void dispose() {
    text.dispose();
    meaning.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final t = text.text.trim(), m = meaning.text.trim();
    if (t.length < 2) {
      setState(() => error = 'Kelimeyi yaz.');
      return;
    }
    if (m.length < 2) {
      setState(() => error = 'Anlamını yaz.');
      return;
    }
    setState(() => saving = true);
    final isNew = await app.addWord(type, t, m);
    if (!mounted) return;
    toast(context, isNew ? 'Eklendi, ilk derste gelecek' : 'Zaten listede, öne alındı');
    Navigator.of(context).pop(t);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 20, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Yeni madde', style: T.display(22)),
          SizedBox(height: 6),
          Text(
              'Öğretmenin verdiği ya da sınavda çıkan kelimeleri ekle. Eklediklerin derslerde en öne alınır.',
              style: T.sans(13, color: C.sl)),
          SizedBox(height: 14),
          Segmented<ItemType>(
            values: [ItemType.kelime, ItemType.deyim, ItemType.ata],
            labels: ['Sözcük', 'Deyim', 'Atasözü'],
            selected: type,
            onChanged: (v) => setState(() => type = v),
          ),
          SizedBox(height: 12),
          TextField(
            controller: text,
            autofocus: true,
            style: T.sans(15),
            decoration: InputDecoration(
                labelText: 'Kelime, deyim ya da atasözü',
                labelStyle: T.sans(13, color: C.muted)),
          ),
          SizedBox(height: 10),
          TextField(
            controller: meaning,
            style: T.sans(15),
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
                labelText: 'Anlamı', labelStyle: T.sans(13, color: C.muted)),
          ),
          if (error != null) ...[
            SizedBox(height: 8),
            Text(error!, style: T.sans(12.5, color: C.bad)),
          ],
          SizedBox(height: 14),
          PrimaryButton(saving ? 'Ekleniyor' : 'Ekle', onTap: saving ? null : _save),
        ],
      ),
    );
  }
}
