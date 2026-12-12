import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/dictionary.dart';
import 'screens/parent.dart';
import 'screens/today.dart';
import 'screens/update.dart';
import 'theme.dart';

final AppState app = AppState();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  app.init();
  runApp(KelimeAviApp());
}

class KelimeAviApp extends StatefulWidget {
  const KelimeAviApp({super.key});

  @override
  State<KelimeAviApp> createState() => _KelimeAviAppState();
}

class _KelimeAviAppState extends State<KelimeAviApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final system =
            WidgetsBinding.instance.platformDispatcher.platformBrightness;
        final dark = app.themeMode == 'dark' ||
            (app.themeMode == 'system' && system == Brightness.dark);
        C.apply(dark: dark, accent: app.accent);
        return MaterialApp(
          title: 'Söz Kutusu',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: Shell(),
        );
      },
    );
  }
}

class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) {
    if (app.loadError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('İçerik yüklenemedi.\n${app.loadError}',
                textAlign: TextAlign.center, style: T.sans(14, color: C.sl)),
          ),
        ),
      );
    }
    if (!app.loaded) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Söz Kutusu', style: T.display(30)),
              SizedBox(height: 10),
              Text('Sözlük hazırlanıyor', style: T.sans(13.5, color: C.muted)),
              SizedBox(height: 18),
              SizedBox(
                width: 120,
                child: LinearProgressIndicator(
                    color: C.crimson, backgroundColor: C.line, minHeight: 3),
              ),
            ],
          ),
        ),
      );
    }
    if (app.update != null && !app.updateSnoozed) return UpdateScreen();
    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: app.tab,
          children: [
            TodayScreen(onOpenDictionary: () => app.setTab(1)),
            DictionaryScreen(),
            ParentScreen(),
          ],
        ),
      ),
      bottomNavigationBar: _TabBar(index: app.tab, onChanged: app.setTab),
    );
  }
}

class _TabBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  const _TabBar({required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const labels = ['Bugün', 'Sözlük', 'Veli'];
    const icons = [
      Icons.wb_sunny_outlined,
      Icons.menu_book_outlined,
      Icons.bar_chart_rounded
    ];
    // Yüzen hap biçimli menü: üç düğme hapı eşit parçalara bölerek tam doldurur.
    return SafeArea(
      top: false,
      minimum: EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 0, 18, 8),
        child: Container(
          height: 64,
          padding: EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: C.paper,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: C.line),
            boxShadow: [
              BoxShadow(
                  color: Color.fromRGBO(20, 20, 20, C.dark ? 0.4 : 0.12),
                  blurRadius: 30,
                  offset: Offset(0, 10)),
            ],
          ),
          child: Row(
            // Renkli parça hapın tam yüksekliğini alsın.
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) SizedBox(width: 4),
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: labels[i],
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(i),
                      child: AnimatedContainer(
                        duration: Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        decoration: BoxDecoration(
                          color: i == index ? C.crimson : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: ExcludeSemantics(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(icons[i],
                                  size: 20, color: i == index ? C.onTone : C.sl),
                              SizedBox(width: 7),
                              Flexible(
                                child: Text(labels[i],
                                    maxLines: 1,
                                    overflow: TextOverflow.fade,
                                    softWrap: false,
                                    style: T.sans(13.5,
                                        w: i == index ? FontWeight.w600 : FontWeight.w500,
                                        color: i == index ? C.onTone : C.sl)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
