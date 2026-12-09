import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/dictionary.dart';
import 'screens/parent.dart';
import 'screens/today.dart';
import 'theme.dart';

final AppState app = AppState();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  app.init();
  runApp(const KelimeAviApp());
}

class KelimeAviApp extends StatelessWidget {
  const KelimeAviApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kelime Avı',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        if (app.loadError != null) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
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
                  Text('Kelime Avı', style: T.display(30)),
                  const SizedBox(height: 10),
                  Text('Sözlük hazırlanıyor', style: T.sans(13.5, color: C.muted)),
                  const SizedBox(height: 18),
                  const SizedBox(
                    width: 120,
                    child: LinearProgressIndicator(
                        color: C.crimson, backgroundColor: C.line, minHeight: 3),
                  ),
                ],
              ),
            ),
          );
        }
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: IndexedStack(
              index: tab,
              children: [
                TodayScreen(onOpenDictionary: () => setState(() => tab = 1)),
                DictionaryScreen(),
                ParentScreen(),
              ],
            ),
          ),
          bottomNavigationBar: _TabBar(
            index: tab,
            onChanged: (i) => setState(() => tab = i),
          ),
        );
      },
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
      decoration: const BoxDecoration(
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
                          const SizedBox(height: 4),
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
