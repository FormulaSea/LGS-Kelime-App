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
    return Container(
      decoration: BoxDecoration(
          color: C.bg, border: Border(top: BorderSide(color: C.line))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              for (var i = 0; i < 3; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: labels[i],
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icons[i],
                              size: 22, color: i == index ? C.crimson : C.sl),
                          SizedBox(height: 4),
                          ExcludeSemantics(
                            child: Text(labels[i],
                                style: T.sans(11.5,
                                    w: FontWeight.w500,
                                    color: i == index ? C.crimson : C.sl)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
