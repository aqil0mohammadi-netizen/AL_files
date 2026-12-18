import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

// ---------- الإعدادات (اللغة والوضع) ----------
final appLang = ValueNotifier<String>('ar');
final appTheme = ValueNotifier<ThemeMode>(ThemeMode.system);

Future<File> _settingsFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/settings.txt');

Future<void> loadSettings() async {
  try {
    final f = await _settingsFile();
    if (await f.exists()) {
      final p = (await f.readAsString()).split(',');
      if (p.length == 2) {
        appLang.value = p[0];
        appTheme.value =
            ThemeMode.values.firstWhere((m) => m.name == p[1], orElse: () => ThemeMode.system);
      }
    }
  } catch (_) {}
}

Future<void> saveSettings() async {
  try {
    await (await _settingsFile()).writeAsString('${appLang.value},${appTheme.value.name}');
  } catch (_) {}
}

String tr(BuildContext c, String ar, String en) =>
    Localizations.localeOf(c).languageCode == 'ar' ? ar : en;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadSettings();
  runApp(const MyFilesApp());
}

ThemeData _theme(Brightness b) => ThemeData(
      useMaterial3: true,
      brightness: b,
      colorSchemeSeed: const Color(0xFF2563EB),
      scaffoldBackgroundColor:
          b == Brightness.dark ? const Color(0xFF111418) : const Color(0xFFF4F6F9),
    );

class MyFilesApp extends StatelessWidget {
  const MyFilesApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([appLang, appTheme]),
        builder: (context, _) => MaterialApp(
          title: 'My Files',
          debugShowCheckedModeBanner: false,
          locale: Locale(appLang.value),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: appTheme.value,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          home: const HomePage(),
        ),
      );
}

// ---------- أدوات الملفات ----------
const rootPath = '/storage/emulated/0';

enum Cat { images, video, audio, docs, downloads, apps }

class CatInfo {
  final String ar;
  final String en;
  final IconData icon;
  final Color color;
  final Color bg;
  final List<String> exts;
  const CatInfo(this.ar, this.en, this.icon, this.color, this.bg, this.exts);
  String name(BuildContext c) => tr(c, ar, en);
}

const catInfo = <Cat, CatInfo>{
  Cat.images: CatInfo('الصور', 'Images', Icons.image_outlined, Color(0xFF1D4ED8),
      Color(0xFFDBEAFE), ['jpg', 'jpeg', 'png', 'gif', 'webp', 'heic']),
  Cat.video: CatInfo('الفيديو', 'Videos', Icons.videocam_outlined, Color(0xFFB91C1C),
      Color(0xFFFEE2E2), ['mp4', 'mkv', 'avi', 'mov', '3gp']),
  Cat.audio: CatInfo('الصوتيات', 'Audio', Icons.music_note_outlined, Color(0xFF6D28D9),
      Color(0xFFEDE9FE), ['mp3', 'm4a', 'wav', 'aac', 'ogg', 'flac']),
  Cat.docs: CatInfo('المستندات', 'Documents', Icons.description_outlined, Color(0xFF047857),
      Color(0xFFD1FAE5), ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt']),
  Cat.downloads: CatInfo('التنزيلات', 'Downloads', Icons.download_outlined,
      Color(0xFFB45309), Color(0xFFFEF3C7), []),
  Cat.apps: CatInfo('التطبيقات', 'Apps', Icons.inventory_2_outlined, Color(0xFF0E7490),
      Color(0xFFCFFAFE), ['apk']),
};

String baseName(String p) => p.split(Platform.pathSeparator).last;

String extOf(String p) {
  final n = baseName(p);
  final i = n.lastIndexOf('.');
  return i < 0 ? '' : n.substring(i + 1).toLowerCase();
}

Cat? catOf(String path) {
  final e = extOf(path);
  for (final c in catInfo.entries) {
    if (c.value.exts.contains(e)) return c.key;
  }
  return null;
}

String fmtSize(BuildContext c, int b) {
  if (b < 1024) return '$b ${tr(c, 'بايت', 'B')}';
  if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(0)} ${tr(c, 'كيلوبايت', 'KB')}';
  if (b < 1024 * 1024 * 1024) {
    return '${(b / 1024 / 1024).toStringAsFixed(1)} ${tr(c, 'ميجابايت', 'MB')}';
  }
  return '${(b / 1024 / 1024 / 1024).toStringAsFixed(2)} ${tr(c, 'جيجابايت', 'GB')}';
}

String fmtDate(DateTime d) => '${d.year}/${d.month}/${d.day}';

Future<List<File>> scanAll(Directory root) async {
  final out = <File>[];
  Future<void> walk(Directory d) async {
    try {
      await for (final e in d.list(followLinks: false)) {
        final name = baseName(e.path);
        if (e is Directory) {
          if (!name.startsWith('.') && name != 'Android') await walk(e);
        } else if (e is File) {
          out.add(e);
        }
      }
    } catch (_) {}
  }

  await walk(root);
  return out;
}

// ---------- عناصر الواجهة ----------
Widget thumb(File f, double size, Widget fallback) => ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.file(
        f,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * 3).round(),
        errorBuilder: (c, e, s) => fallback,
      ),
    );

class FileTile extends StatelessWidget {
  final File file;
  final VoidCallback? onLongPress;
  const FileTile(this.file, {super.key, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cat = catOf(file.path);
    final info = cat == null ? null : catInfo[cat];
    final stat = file.statSync();
    final avatar = CircleAvatar(
      backgroundColor: info?.bg ?? const Color(0xFFE3E6EB),
      foregroundColor: info?.color ?? const Color(0xFF5B6270),
      child: Icon(info?.icon ?? Icons.insert_drive_file_outlined),
    );
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: cat == Cat.images
            ? SizedBox(width: 44, height: 44, child: thumb(file, 44, avatar))
            : avatar,
        title: Text(baseName(file.path), maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${fmtSize(context, stat.size)} · ${fmtDate(stat.modified)}',
            style: TextStyle(color: cs.onSurfaceVariant)),
        onTap: () => OpenFilex.open(file.path),
        onLongPress: onLongPress,
      ),
    );
  }
}

class FileListPage extends StatelessWidget {
  final String title;
  final List<File> files;
  final bool grid;
  const FileListPage(this.title, this.files, {super.key, this.grid = false});

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (files.isEmpty) {
      body = Center(child: Text(tr(context, 'لا توجد ملفات', 'No files')));
    } else if (grid) {
      body = GridView.builder(
        padding: const EdgeInsets.all(8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, mainAxisSpacing: 4, crossAxisSpacing: 4),
        itemCount: files.length,
        itemBuilder: (_, i) => InkWell(
          onTap: () => OpenFilex.open(files[i].path),
          child: Image.file(
            files[i],
            fit: BoxFit.cover,
            cacheWidth: 300,
            errorBuilder: (c, e, s) => const Icon(Icons.broken_image_outlined),
          ),
        ),
      );
    } else {
      body = ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: files.length,
        itemBuilder: (_, i) => FileTile(files[i]),
      );
    }
    return Scaffold(
        appBar: AppBar(title: Text(title), backgroundColor: Colors.transparent), body: body);
  }
}

// ---------- الرئيسية ----------
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<File> sorted = [];
  int total = 0;
  bool loading = true;
  bool denied = false;
  int tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    var ok = true;
    if (Platform.isAndroid) {
      ok = (await Permission.manageExternalStorage.request()).isGranted ||
          (await Permission.storage.request()).isGranted;
    }
    final all = ok ? await scanAll(Directory(rootPath)) : <File>[];
    final stats = <File, FileStat>{};
    for (final f in all) {
      try {
        stats[f] = f.statSync();
      } catch (_) {}
    }
    final list = stats.keys.toList()
      ..sort((a, b) => stats[b]!.modified.compareTo(stats[a]!.modified));
    final sum = stats.values.fold<int>(0, (s, e) => s + e.size);
    if (!mounted) return;
    setState(() {
      sorted = list;
      total = sum;
      denied = !ok;
      loading = false;
    });
  }

  List<File> _of(Cat c) {
    if (c == Cat.downloads) {
      return sorted.where((f) => f.path.startsWith('$rootPath/Download')).toList();
    }
    return sorted.where((f) => catOf(f.path) == c).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: tab == 0
            ? _home()
            : tab == 1
                ? BrowsePage(dir: Directory(rootPath), isRoot: true)
                : const SettingsPage(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: tr(context, 'الرئيسية', 'Home')),
          NavigationDestination(
              icon: const Icon(Icons.folder_outlined),
              selectedIcon: const Icon(Icons.folder),
              label: tr(context, 'تصفح', 'Browse')),
          NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings),
              label: tr(context, 'الإعدادات', 'Settings')),
        ],
      ),
    );
  }

  Widget _home() {
    final cs = Theme.of(context).colorScheme;
    if (loading) return const Center(child: CircularProgressIndicator());
    if (denied) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr(context, 'نحتاج إذن الوصول إلى الملفات', 'Storage permission is required')),
          const SizedBox(height: 12),
          FilledButton(
              onPressed: _load, child: Text(tr(context, 'منح الإذن', 'Grant permission'))),
        ]),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(20), children: [
        Text(tr(context, 'ملفاتي', 'My Files'),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ListTile(
            leading: const Icon(Icons.sd_storage_outlined),
            title: Text(tr(context, 'التخزين الداخلي', 'Internal storage')),
            subtitle: Text(
                '${sorted.length} ${tr(context, 'ملف', 'files')} · ${fmtSize(context, total)}',
                style: TextStyle(color: cs.onSurfaceVariant)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => setState(() => tab = 1),
          ),
        ),
        const SizedBox(height: 16),
        Text(tr(context, 'الفئات', 'Categories'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.95,
          children: [for (final c in Cat.values) _catCell(c)],
        ),
        const SizedBox(height: 16),
        Text(tr(context, 'الملفات الحديثة', 'Recent files'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        for (final f in sorted.take(5)) FileTile(f),
      ]),
    );
  }

  Widget _catCell(Cat c) {
    final cs = Theme.of(context).colorScheme;
    final info = catInfo[c]!;
    final list = _of(c);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) =>
                  FileListPage(info.name(context), list, grid: c == Cat.images))),
      child: Ink(
        decoration:
            BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          CircleAvatar(
              backgroundColor: info.bg, foregroundColor: info.color, child: Icon(info.icon)),
          const SizedBox(height: 6),
          Text(info.name(context),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          Text('${list.length} ${tr(context, 'ملف', 'files')}',
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
        ]),
      ),
    );
  }
}

// ---------- الإعدادات ----------
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: Listenable.merge([appLang, appTheme]),
      builder: (context, _) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr(context, 'الإعدادات', 'Settings'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          Text(tr(context, 'اللغة', 'Language'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'ar', label: Text('العربية')),
              ButtonSegment(value: 'en', label: Text('English')),
            ],
            selected: {appLang.value},
            onSelectionChanged: (s) {
              appLang.value = s.first;
              saveSettings();
            },
          ),
          const SizedBox(height: 24),
          Text(tr(context, 'المظهر', 'Appearance'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(
                  value: ThemeMode.light,
                  icon: const Icon(Icons.light_mode_outlined),
                  label: Text(tr(context, 'فاتح', 'Light'))),
              ButtonSegment(
                  value: ThemeMode.dark,
                  icon: const Icon(Icons.dark_mode_outlined),
                  label: Text(tr(context, 'ليلي', 'Dark'))),
              ButtonSegment(
                  value: ThemeMode.system,
                  icon: const Icon(Icons.phone_android),
                  label: Text(tr(context, 'النظام', 'System'))),
            ],
            selected: {appTheme.value},
            onSelectionChanged: (s) {
              appTheme.value = s.first;
              saveSettings();
            },
          ),
          const Spacer(),
          Center(
            child: Text(
              tr(context, 'صنع بواسطة Aqil mohammadi', 'Made by Aqil mohammadi'),
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
            ),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }
}

// ---------- التصفح ----------
class BrowsePage extends StatefulWidget {
  final Directory dir;
  final bool isRoot;
  const BrowsePage({super.key, required this.dir, this.isRoot = false});
  @override
  State<BrowsePage> createState() => _BrowsePageState();
}

class _BrowsePageState extends State<BrowsePage> {
  List<FileSystemEntity> items = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    try {
      final l = widget.dir.listSync().where((e) => !baseName(e.path).startsWith('.')).toList();
      l.sort((a, b) {
        if ((a is Directory) != (b is Directory)) return a is Directory ? -1 : 1;
        return baseName(a.path).toLowerCase().compareTo(baseName(b.path).toLowerCase());
      });
      setState(() => items = l);
    } catch (_) {
      setState(() => items = []);
    }
  }

  Future<void> _menu(FileSystemEntity e) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(tr(ctx, 'إعادة تسمية', 'Rename')),
              onTap: () => Navigator.pop(ctx, 'rename')),
          ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(tr(ctx, 'حذف', 'Delete')),
              onTap: () => Navigator.pop(ctx, 'delete')),
        ]),
      ),
    );
    if (action == 'delete') {
      await e.delete(recursive: true);
      _refresh();
    } else if (action == 'rename') {
      if (!mounted) return;
      final c = TextEditingController(text: baseName(e.path));
      final name = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr(ctx, 'إعادة تسمية', 'Rename')),
          content: TextField(controller: c, autofocus: true),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: Text(tr(ctx, 'إلغاء', 'Cancel'))),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, c.text.trim()),
                child: Text(tr(ctx, 'حفظ', 'Save'))),
          ],
        ),
      );
      if (name != null && name.isNotEmpty) {
        await e.rename('${widget.dir.path}/$name');
        _refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title =
        widget.isRoot ? tr(context, 'التخزين الداخلي', 'Internal storage') : baseName(widget.dir.path);
    final body = items.isEmpty
        ? Center(child: Text(tr(context, 'المجلد فارغ', 'Folder is empty')))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (_, i) {
              final e = items[i];
              if (e is File) return FileTile(e, onLongPress: () => _menu(e));
              return Card(
                elevation: 0,
                margin: const EdgeInsets.symmetric(vertical: 4),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  leading: const CircleAvatar(
                      backgroundColor: Color(0xFFFEF3C7),
                      foregroundColor: Color(0xFFB45309),
                      child: Icon(Icons.folder_outlined)),
                  title: Text(baseName(e.path)),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => BrowsePage(dir: Directory(e.path)))),
                  onLongPress: () => _menu(e),
                ),
              );
            },
          );
    if (widget.isRoot) {
      return Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(title,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
        ),
        Expanded(child: body),
      ]);
    }
    return Scaffold(
        appBar: AppBar(title: Text(title), backgroundColor: Colors.transparent), body: body);
  }
}
