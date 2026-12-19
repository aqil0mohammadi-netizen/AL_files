import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

const appVersion = '2.0';

// ---------- الإعدادات ----------
final appLang = ValueNotifier<String>('ar');
final appTheme = ValueNotifier<ThemeMode>(ThemeMode.system);
final trashEnabled = ValueNotifier<bool>(true);

Future<File> _settingsFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/settings.txt');

Future<void> loadSettings() async {
  try {
    final f = await _settingsFile();
    if (await f.exists()) {
      final p = (await f.readAsString()).split(',');
      if (p.length >= 2) {
        appLang.value = p[0];
        appTheme.value =
            ThemeMode.values.firstWhere((m) => m.name == p[1], orElse: () => ThemeMode.system);
      }
      if (p.length >= 3) trashEnabled.value = p[2] == '1';
    }
  } catch (_) {}
}

Future<void> saveSettings() async {
  try {
    await (await _settingsFile())
        .writeAsString('${appLang.value},${appTheme.value.name},${trashEnabled.value ? 1 : 0}');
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
          title: 'AL files',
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

class FolderStyle {
  final IconData icon;
  final Color color;
  const FolderStyle(this.icon, this.color);
}

// مجلدات مهمة لها علامات خاصة (مثل My Files)
const specialFolders = <String, FolderStyle>{
  'android': FolderStyle(Icons.android, Color(0xFF1F9D55)),
  'dcim': FolderStyle(Icons.photo_camera_outlined, Color(0xFF1D4ED8)),
  'camera': FolderStyle(Icons.photo_camera_outlined, Color(0xFF1D4ED8)),
  'pictures': FolderStyle(Icons.photo_library_outlined, Color(0xFF1D4ED8)),
  'screenshots': FolderStyle(Icons.screenshot_outlined, Color(0xFF1D4ED8)),
  'download': FolderStyle(Icons.download_outlined, Color(0xFFB45309)),
  'downloads': FolderStyle(Icons.download_outlined, Color(0xFFB45309)),
  'music': FolderStyle(Icons.library_music_outlined, Color(0xFF6D28D9)),
  'movies': FolderStyle(Icons.movie_outlined, Color(0xFFB91C1C)),
  'documents': FolderStyle(Icons.description_outlined, Color(0xFF047857)),
  'alarms': FolderStyle(Icons.alarm, Color(0xFF0E7490)),
  'notifications': FolderStyle(Icons.notifications_outlined, Color(0xFF0E7490)),
  'ringtones': FolderStyle(Icons.ring_volume_outlined, Color(0xFF0E7490)),
  'podcasts': FolderStyle(Icons.podcasts, Color(0xFF6D28D9)),
  'recordings': FolderStyle(Icons.mic_none, Color(0xFFB91C1C)),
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

String fmtDateTime(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}/${d.month}/${d.day} ${two(d.hour)}:${two(d.minute)}';
}

const textExts = {'txt', 'log', 'md', 'json', 'csv', 'xml', 'ini', 'conf', 'srt'};

/// يفتح الملف داخل التطبيق (نصوص وzip) أو بتطبيق النظام لبقية الأنواع.
void openFile(BuildContext context, File f) {
  final e = extOf(f.path);
  if (textExts.contains(e)) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => TextViewerPage(file: f)));
  } else if (e == 'zip') {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ZipPage(file: f)));
  } else {
    OpenFilex.open(f.path);
  }
}

String uniqueDest(String dir, String name) {
  var p = '$dir/$name';
  if (FileSystemEntity.typeSync(p) == FileSystemEntityType.notFound) return p;
  final dot = name.lastIndexOf('.');
  final base = dot > 0 ? name.substring(0, dot) : name;
  final ext = dot > 0 ? name.substring(dot) : '';
  var i = 1;
  while (true) {
    p = '$dir/${base}_$i$ext';
    if (FileSystemEntity.typeSync(p) == FileSystemEntityType.notFound) return p;
    i++;
  }
}

Future<void> copyEntity(FileSystemEntity e, String dest) async {
  if (e is File) {
    await e.copy(dest);
  } else if (e is Directory) {
    await Directory(dest).create(recursive: true);
    await for (final c in e.list(followLinks: false)) {
      await copyEntity(c, '$dest/${baseName(c.path)}');
    }
  }
}

/// نقل أو نسخ ملف/مجلد إلى مجلد آخر (يعمل بين الداخلي والخارجي).
Future<void> transfer(FileSystemEntity e, String destDir, {required bool move}) async {
  if (e is Directory && (destDir == e.path || destDir.startsWith('${e.path}/'))) {
    throw Exception('into itself');
  }
  final dest = uniqueDest(destDir, baseName(e.path));
  if (move) {
    try {
      await e.rename(dest);
      return;
    } on FileSystemException {
      // مثلا النقل بين وحدتي تخزين: ننسخ ثم نحذف الأصل
    }
  }
  await copyEntity(e, dest);
  if (move) await e.delete(recursive: true);
}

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

Future<bool> confirmDialog(BuildContext c, String msg) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      content: Text(msg),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false), child: Text(tr(ctx, 'إلغاء', 'Cancel'))),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true), child: Text(tr(ctx, 'تأكيد', 'Confirm'))),
      ],
    ),
  );
  return r ?? false;
}

// ---------- سلة المحذوفات ----------
Directory trashDir() => Directory('$rootPath/.AL_trash');
File _idxFile() => File('${trashDir().path}/index.json');

class TrashItem {
  final String id;
  final String orig;
  final DateTime at;
  final bool isDir;
  TrashItem(this.id, this.orig, this.at, this.isDir);
  String get path => '${trashDir().path}/$id';
}

Future<Map<String, dynamic>> _readIdx() async {
  try {
    if (await _idxFile().exists()) {
      return jsonDecode(await _idxFile().readAsString()) as Map<String, dynamic>;
    }
  } catch (_) {}
  return <String, dynamic>{};
}

Future<void> _writeIdx(Map<String, dynamic> m) async {
  await trashDir().create(recursive: true);
  await _idxFile().writeAsString(jsonEncode(m));
}

Future<void> _deletePath(String p, bool isDir) async {
  try {
    if (isDir) {
      await Directory(p).delete(recursive: true);
    } else {
      await File(p).delete();
    }
  } catch (_) {}
}

Future<void> moveToTrash(FileSystemEntity e) async {
  await trashDir().create(recursive: true);
  final id = '${DateTime.now().millisecondsSinceEpoch}_${baseName(e.path)}';
  final dest = '${trashDir().path}/$id';
  try {
    await e.rename(dest);
  } on FileSystemException {
    if (e is File) {
      await e.copy(dest);
      await e.delete();
    } else {
      rethrow;
    }
  }
  final m = await _readIdx();
  m[id] = {
    'orig': e.path,
    'at': DateTime.now().millisecondsSinceEpoch,
    'dir': e is Directory,
  };
  await _writeIdx(m);
}

/// يقرأ عناصر السلة ويحذف تلقائيا ما مر عليه 30 يوما.
Future<List<TrashItem>> readTrash() async {
  final m = await _readIdx();
  final out = <TrashItem>[];
  var changed = false;
  final now = DateTime.now();
  for (final k in m.keys.toList()) {
    final v = m[k] as Map<String, dynamic>;
    final item = TrashItem(k, v['orig'] as String,
        DateTime.fromMillisecondsSinceEpoch(v['at'] as int), v['dir'] == true);
    final exists = item.isDir ? Directory(item.path).existsSync() : File(item.path).existsSync();
    if (!exists) {
      m.remove(k);
      changed = true;
    } else if (now.difference(item.at).inDays >= 30) {
      await _deletePath(item.path, item.isDir);
      m.remove(k);
      changed = true;
    } else {
      out.add(item);
    }
  }
  if (changed) await _writeIdx(m);
  out.sort((a, b) => b.at.compareTo(a.at));
  return out;
}

Future<void> restoreItem(TrashItem t) async {
  var dest = t.orig;
  if (FileSystemEntity.typeSync(dest) != FileSystemEntityType.notFound) {
    dest = '${dest}_${DateTime.now().millisecondsSinceEpoch}';
  }
  await Directory(File(dest).parent.path).create(recursive: true);
  final FileSystemEntity src = t.isDir ? Directory(t.path) : File(t.path);
  try {
    await src.rename(dest);
  } on FileSystemException {
    if (src is File) {
      await src.copy(dest);
      await src.delete();
    } else {
      rethrow;
    }
  }
  final m = await _readIdx();
  m.remove(t.id);
  await _writeIdx(m);
}

Future<void> deleteForever(TrashItem t) async {
  await _deletePath(t.path, t.isDir);
  final m = await _readIdx();
  m.remove(t.id);
  await _writeIdx(m);
}

// ---------- صور مصغرة (صور، فيديو، أيقونات التطبيقات) ----------
const _nativeCh = MethodChannel('al_files/native');
final _thumbCache = <String, Uint8List?>{};

Future<Uint8List?> nativeThumb(String kind, String path) async {
  final key = '$kind|$path';
  if (_thumbCache.containsKey(key)) return _thumbCache[key];
  try {
    final b = await _nativeCh.invokeMethod<Uint8List>(kind, {'path': path});
    _thumbCache[key] = b;
    return b;
  } catch (_) {
    _thumbCache[key] = null;
    return null;
  }
}

Future<List<int>?> storageInfo() async {
  try {
    final r = await _nativeCh.invokeMethod<List<dynamic>>('storageInfo');
    if (r == null) return null;
    return [(r[0] as num).toInt(), (r[1] as num).toInt()];
  } catch (_) {
    return null;
  }
}

/// يحسب السعة المعروضة مثل إعدادات أندرويد: 8 / 16 / 32 / 64 / 128 ... جيجابايت.
List<double> storageNumbers(List<int> s) {
  final realGb = s[0] / 1e9;
  var shown = 8.0;
  while (shown < realGb) {
    shown *= 2;
  }
  final used = (shown - s[1] / 1e9).clamp(0.0, shown);
  return [used, shown];
}

class ExtStorage {
  final String path;
  final int total;
  final int free;
  ExtStorage(this.path, this.total, this.free);
}

Future<ExtStorage?> externalStorage() async {
  try {
    final r = await _nativeCh.invokeMethod<List<dynamic>>('externalStorage');
    if (r == null || r.length < 3) return null;
    return ExtStorage(r[0] as String, (r[1] as num).toInt(), (r[2] as num).toInt());
  } catch (_) {
    return null;
  }
}

class NativeThumb extends StatefulWidget {
  final String kind;
  final String path;
  final double? size;
  final BoxFit fit;
  final Widget fallback;
  const NativeThumb(
      {super.key,
      required this.kind,
      required this.path,
      required this.fallback,
      this.size,
      this.fit = BoxFit.cover});
  @override
  State<NativeThumb> createState() => _NativeThumbState();
}

class _NativeThumbState extends State<NativeThumb> {
  late Future<Uint8List?> f;

  @override
  void initState() {
    super.initState();
    f = nativeThumb(widget.kind, widget.path);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
        future: f,
        builder: (c, s) {
          final d = s.data;
          if (d == null) return widget.fallback;
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.memory(d,
                width: widget.size, height: widget.size, fit: widget.fit, gaplessPlayback: true),
          );
        },
      );
}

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

Widget leadingFor(File f, Widget avatar) {
  final cat = catOf(f.path);
  if (cat == Cat.images) return SizedBox(width: 44, height: 44, child: thumb(f, 44, avatar));
  if (cat == Cat.video) {
    return SizedBox(
        width: 44,
        height: 44,
        child: NativeThumb(
            key: ValueKey('v${f.path}'), kind: 'videoThumb', path: f.path, size: 44, fallback: avatar));
  }
  if (extOf(f.path) == 'apk') {
    return SizedBox(
        width: 44,
        height: 44,
        child: NativeThumb(
            key: ValueKey('a${f.path}'),
            kind: 'apkIcon',
            path: f.path,
            size: 44,
            fit: BoxFit.contain,
            fallback: avatar));
  }
  return avatar;
}

// ---------- عناصر الواجهة ----------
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
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ListTile(
          leading: leadingFor(file, avatar),
          title: Text(baseName(file.path), maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(fmtDateTime(stat.modified),
              style: TextStyle(color: cs.onSurfaceVariant)),
          trailing: Text(fmtSize(context, stat.size),
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
          onTap: () => openFile(context, file),
          onLongPress: onLongPress,
        ),
      ),
    );
  }
}

class FileListPage extends StatelessWidget {
  final String title;
  final List<File> files;
  final bool grid;
  const FileListPage(this.title, this.files, {super.key, this.grid = false});

  Widget _cell(BuildContext context, File f) {
    final isVideo = catOf(f.path) == Cat.video;
    final broken = const Icon(Icons.broken_image_outlined);
    return InkWell(
      onTap: () => openFile(context, f),
      child: Stack(fit: StackFit.expand, children: [
        isVideo
            ? NativeThumb(
                key: ValueKey('g${f.path}'), kind: 'videoThumb', path: f.path, fallback: broken)
            : Image.file(f,
                fit: BoxFit.cover, cacheWidth: 300, errorBuilder: (c, e, s) => broken),
        if (isVideo)
          const Center(child: Icon(Icons.play_circle_outline, color: Colors.white, size: 32)),
      ]),
    );
  }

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
        itemBuilder: (ctx, i) => _cell(ctx, files[i]),
      );
    } else {
      body = ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: files.length,
        itemBuilder: (_, i) => FileTile(files[i]),
      );
    }
    return Scaffold(
        appBar: AppBar(
            title: Text('$title · ${files.length}'), backgroundColor: Colors.transparent),
        body: body);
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
  Map<String, int> sizes = {};
  int total = 0;
  int trashCount = 0;
  List<int>? storage;
  ExtStorage? ext;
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
    final trashItems = ok ? await readTrash() : <TrashItem>[];
    final st = ok ? await storageInfo() : null;
    final ex = ok ? await externalStorage() : null;
    if (!mounted) return;
    setState(() {
      sorted = list;
      sizes = {for (final e in stats.entries) e.key.path: e.value.size};
      total = sum;
      trashCount = trashItems.length;
      storage = st;
      ext = ex;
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

  Widget _actionCard(IconData icon, String title, String sub, VoidCallback onTap) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(sub, style: TextStyle(color: cs.onSurfaceVariant)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Widget _externalCard(ColorScheme cs) {
    final e = ext;
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ListTile(
        leading: const Icon(Icons.sd_card_outlined),
        title: Text(tr(context, 'التخزين الخارجي', 'External storage')),
        subtitle: e == null
            ? Text(tr(context, 'لا توجد بطاقة SD', 'No SD card detected'),
                style: TextStyle(color: cs.onSurfaceVariant))
            : _storageSub(cs, [e.total, e.free]),
        trailing: e == null ? null : const Icon(Icons.chevron_right),
        onTap: e == null
            ? null
            : () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => BrowsePage(
                        dir: Directory(e.path),
                        title: tr(context, 'التخزين الخارجي', 'External storage')))),
      ),
    );
  }

  Widget _storageSub(ColorScheme cs, [List<int>? s0]) {
    final s = s0 ?? storage;
    if (s == null) {
      return Text(
          '${sorted.length} ${tr(context, 'ملف', 'files')} · ${fmtSize(context, total)}',
          style: TextStyle(color: cs.onSurfaceVariant));
    }
    final n = storageNumbers(s);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Directionality(
        textDirection: TextDirection.ltr,
        child: Text('${n[0].toStringAsFixed(2)} GB / ${n[1].toStringAsFixed(2)} GB',
            style: TextStyle(color: cs.onSurfaceVariant)),
      ),
      const SizedBox(height: 6),
      LinearProgressIndicator(
          value: n[0] / n[1], minHeight: 6, borderRadius: BorderRadius.circular(3)),
    ]);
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
        const Text('AL files', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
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
        Card(
          elevation: 0,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ListTile(
            leading: const Icon(Icons.sd_storage_outlined),
            title: Text(tr(context, 'التخزين الداخلي', 'Internal storage')),
            subtitle: _storageSub(cs),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => setState(() => tab = 1),
          ),
        ),
        const SizedBox(height: 8),
        _externalCard(cs),
        const SizedBox(height: 12),
        if (trashEnabled.value)
          _actionCard(
            Icons.delete_outline,
            tr(context, 'سلة المحذوفات', 'Recycle bin'),
            trashCount == 0
                ? tr(context, 'فارغة', 'Empty')
                : '$trashCount ${tr(context, 'عنصر', 'items')}',
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TrashPage()))
                .then((_) => _load()),
          ),
        _actionCard(
          Icons.cleaning_services_outlined,
          tr(context, 'تنظيف الهاتف', 'Clean phone'),
          tr(context, 'ملفات كبيرة وملفات تثبيت', 'Large files and installers'),
          () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => CleanPage(sizes: sizes)))
              .then((_) => _load()),
        ),
        const SizedBox(height: 8),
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
              builder: (_) => FileListPage(info.name(context), list,
                  grid: c == Cat.images || c == Cat.video))),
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

// ---------- صفحة سلة المحذوفات ----------
class TrashPage extends StatefulWidget {
  const TrashPage({super.key});
  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  List<TrashItem> items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final l = await readTrash();
    if (!mounted) return;
    setState(() {
      items = l;
      loading = false;
    });
  }

  Future<void> _emptyAll() async {
    if (items.isEmpty) return;
    final ok = await confirmDialog(
        context, tr(context, 'حذف كل العناصر نهائيا؟', 'Delete all items permanently?'));
    if (!ok) return;
    for (final t in items) {
      await deleteForever(t);
    }
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'سلة المحذوفات', 'Recycle bin')),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
              tooltip: tr(context, 'إفراغ السلة', 'Empty bin'),
              onPressed: _emptyAll,
              icon: const Icon(Icons.delete_sweep_outlined)),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? Center(child: Text(tr(context, 'السلة فارغة', 'The bin is empty')))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final t = items[i];
                    final left = 30 - DateTime.now().difference(t.at).inDays;
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: ListTile(
                        leading: Icon(t.isDir ? Icons.folder_outlined : Icons.insert_drive_file_outlined),
                        title: Text(baseName(t.orig), maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('$left ${tr(context, 'يوم متبقي', 'days left')}',
                            style: TextStyle(color: cs.onSurfaceVariant)),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                              tooltip: tr(context, 'استعادة', 'Restore'),
                              icon: const Icon(Icons.restore),
                              onPressed: () async {
                                await restoreItem(t);
                                await _reload();
                              }),
                          IconButton(
                              tooltip: tr(context, 'حذف نهائي', 'Delete forever'),
                              icon: const Icon(Icons.delete_forever_outlined),
                              onPressed: () async {
                                final ok = await confirmDialog(
                                    context,
                                    tr(context, 'حذف هذا العنصر نهائيا؟',
                                        'Delete this item permanently?'));
                                if (!ok) return;
                                await deleteForever(t);
                                await _reload();
                              }),
                        ]),
                      ),
                    );
                  },
                ),
    );
  }
}

// ---------- صفحة تنظيف الهاتف ----------
class CleanPage extends StatefulWidget {
  final Map<String, int> sizes;
  const CleanPage({super.key, required this.sizes});
  @override
  State<CleanPage> createState() => _CleanPageState();
}

class _CleanPageState extends State<CleanPage> {
  static const bigLimit = 50 * 1024 * 1024;
  late List<String> large;
  late List<String> apks;
  final sel = <String>{};

  @override
  void initState() {
    super.initState();
    final paths = widget.sizes.keys.toList();
    large = paths.where((p) => widget.sizes[p]! >= bigLimit && extOf(p) != 'apk').toList()
      ..sort((a, b) => widget.sizes[b]!.compareTo(widget.sizes[a]!));
    apks = paths.where((p) => extOf(p) == 'apk').toList()
      ..sort((a, b) => widget.sizes[b]!.compareTo(widget.sizes[a]!));
  }

  int get selSize => sel.fold<int>(0, (s, p) => s + (widget.sizes[p] ?? 0));

  Future<void> _deleteSel() async {
    final useTrash = trashEnabled.value;
    if (!useTrash) {
      final ok = await confirmDialog(
          context, tr(context, 'سيتم الحذف نهائيا. متابعة؟', 'Files will be deleted permanently. Continue?'));
      if (!ok) return;
    }
    for (final p in sel.toList()) {
      try {
        if (useTrash) {
          await moveToTrash(File(p));
        } else {
          await File(p).delete();
        }
      } catch (_) {}
    }
    setState(() {
      large.removeWhere(sel.contains);
      apks.removeWhere(sel.contains);
      sel.clear();
    });
  }

  Widget _section(String title, List<String> list) {
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      if (list.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(tr(context, 'لا يوجد شيء للتنظيف', 'Nothing to clean'),
              style: TextStyle(color: cs.onSurfaceVariant)),
        ),
      for (final p in list)
        CheckboxListTile(
          value: sel.contains(p),
          onChanged: (v) => setState(() => v == true ? sel.add(p) : sel.remove(p)),
          title: Text(baseName(p), maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(fmtSize(context, widget.sizes[p] ?? 0),
              style: TextStyle(color: cs.onSurfaceVariant)),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(tr(context, 'تنظيف الهاتف', 'Clean phone')),
          backgroundColor: Colors.transparent),
      body: ListView(children: [
        _section(tr(context, 'ملفات كبيرة (+50 ميجابايت)', 'Large files (50 MB+)'), large),
        _section(tr(context, 'ملفات التثبيت APK', 'Installer files (APK)'), apks),
        const SizedBox(height: 80),
      ]),
      bottomNavigationBar: sel.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: _deleteSel,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(
                      '${tr(context, 'حذف المحدد', 'Delete selected')} (${sel.length}) · ${fmtSize(context, selSize)}'),
                ),
              ),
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
      listenable: Listenable.merge([appLang, appTheme, trashEnabled]),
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
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr(context, 'سلة المحذوفات', 'Recycle bin'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            subtitle: Text(
                trashEnabled.value
                    ? tr(context, 'الملفات المحذوفة تبقى 30 يوما', 'Deleted files are kept for 30 days')
                    : tr(context, 'الحذف نهائي ومباشر', 'Files are deleted permanently'),
                style: TextStyle(color: cs.onSurfaceVariant)),
            value: trashEnabled.value,
            onChanged: (v) {
              trashEnabled.value = v;
              saveSettings();
            },
          ),
          const Spacer(),
          Center(
            child: Column(children: [
              Text(
                tr(context, 'صنع بواسطة Aqil mohammadi', 'Made by Aqil mohammadi'),
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                tr(context, 'الإصدار $appVersion', 'Version $appVersion'),
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
              ),
            ]),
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
  final String? title;
  const BrowsePage({super.key, required this.dir, this.isRoot = false, this.title});
  @override
  State<BrowsePage> createState() => _BrowsePageState();
}

class _BrowsePageState extends State<BrowsePage> {
  List<FileSystemEntity> items = [];
  Map<String, int> counts = {};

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
      final c = <String, int>{};
      for (final e in l) {
        if (e is Directory) {
          try {
            c[e.path] = e.listSync().where((x) => !baseName(x.path).startsWith('.')).length;
          } catch (_) {
            c[e.path] = 0;
          }
        }
      }
      setState(() {
        items = l;
        counts = c;
      });
    } catch (_) {
      setState(() {
        items = [];
        counts = {};
      });
    }
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _delete(FileSystemEntity e) async {
    if (trashEnabled.value) {
      await moveToTrash(e);
      if (!mounted) return;
      _snack(tr(context, 'تم النقل إلى سلة المحذوفات', 'Moved to recycle bin'));
    } else {
      final ok = await confirmDialog(
          context, tr(context, 'سيتم الحذف نهائيا. متابعة؟', 'This will be deleted permanently. Continue?'));
      if (!ok) return;
      await e.delete(recursive: true);
    }
    _refresh();
  }

  Future<void> _transfer(FileSystemEntity e, bool move) async {
    final target = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => const FolderPickerPage()));
    if (target == null || !mounted) return;
    if (move && e.parent.path == target) {
      _snack(tr(context, 'الملف موجود في هذا المجلد أصلا', 'Already in this folder'));
      return;
    }
    try {
      await transfer(e, target, move: move);
      if (!mounted) return;
      _snack(move ? tr(context, 'تم النقل', 'Moved') : tr(context, 'تم النسخ', 'Copied'));
    } catch (_) {
      if (!mounted) return;
      _snack(tr(context, 'تعذر إكمال العملية', 'Could not complete the operation'));
    }
    _refresh();
  }

  Future<void> _menu(FileSystemEntity e) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.drive_file_move_outlined),
              title: Text(tr(ctx, 'نقل إلى...', 'Move to...')),
              onTap: () => Navigator.pop(ctx, 'move')),
          ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: Text(tr(ctx, 'نسخ إلى...', 'Copy to...')),
              onTap: () => Navigator.pop(ctx, 'copy')),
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
    if (!mounted) return;
    if (action == 'delete') {
      await _delete(e);
    } else if (action == 'move') {
      await _transfer(e, true);
    } else if (action == 'copy') {
      await _transfer(e, false);
    } else if (action == 'rename') {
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
    final cs = Theme.of(context).colorScheme;
    final title = widget.title ??
        (widget.isRoot ? tr(context, 'التخزين الداخلي', 'Internal storage') : baseName(widget.dir.path));
    final dirs = items.whereType<Directory>().length;
    final files = items.length - dirs;
    final body = items.isEmpty
        ? Center(child: Text(tr(context, 'المجلد فارغ', 'Folder is empty')))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length + 1,
            itemBuilder: (_, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                      '$dirs ${tr(context, 'مجلد', 'folders')} · $files ${tr(context, 'ملف', 'files')}',
                      style: TextStyle(color: cs.onSurfaceVariant)),
                );
              }
              final e = items[i - 1];
              if (e is File) return FileTile(e, onLongPress: () => _menu(e));
              final st = specialFolders[baseName(e.path).toLowerCase()];
              return Card(
                elevation: 0,
                margin: const EdgeInsets.symmetric(vertical: 4),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: ListTile(
                    leading: CircleAvatar(
                        backgroundColor:
                            st != null ? st.color.withAlpha(45) : const Color(0xFFFEF3C7),
                        foregroundColor: st?.color ?? const Color(0xFFB45309),
                        child: Icon(st?.icon ?? Icons.folder_outlined)),
                    title: Text(baseName(e.path), maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(fmtDateTime(e.statSync().modified),
                        style: TextStyle(color: cs.onSurfaceVariant)),
                    trailing: Text('${counts[e.path] ?? 0} ${tr(context, 'عنصر', 'items')}',
                        style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => BrowsePage(dir: Directory(e.path)))),
                    onLongPress: () => _menu(e),
                  ),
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

// ---------- اختيار مجلد (للنقل والنسخ) ----------
class FolderPickerPage extends StatefulWidget {
  final Directory? start;
  const FolderPickerPage({super.key, this.start});
  @override
  State<FolderPickerPage> createState() => _FolderPickerPageState();
}

class _FolderPickerPageState extends State<FolderPickerPage> {
  late Directory dir;
  List<Directory> subs = [];
  ExtStorage? ext;
  bool get isTop => widget.start == null;

  @override
  void initState() {
    super.initState();
    dir = widget.start ?? Directory(rootPath);
    try {
      subs = dir.listSync().whereType<Directory>().where((d) => !baseName(d.path).startsWith('.')).toList()
        ..sort((a, b) => baseName(a.path).toLowerCase().compareTo(baseName(b.path).toLowerCase()));
    } catch (_) {
      subs = [];
    }
    if (isTop) {
      externalStorage().then((x) {
        if (mounted) setState(() => ext = x);
      });
    }
  }

  Future<void> _open(Directory d) async {
    final r = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => FolderPickerPage(start: d)));
    if (r != null && mounted) Navigator.pop(context, r);
  }

  @override
  Widget build(BuildContext context) {
    final x = ext;
    return Scaffold(
      appBar: AppBar(
        title: Text(isTop ? tr(context, 'اختر المجلد', 'Choose a folder') : baseName(dir.path)),
        backgroundColor: Colors.transparent,
      ),
      body: ListView(children: [
        if (x != null)
          ListTile(
            leading: const Icon(Icons.sd_card_outlined),
            title: Text(tr(context, 'التخزين الخارجي', 'External storage')),
            onTap: () => _open(Directory(x.path)),
          ),
        for (final d in subs)
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: Text(baseName(d.path)),
            onTap: () => _open(d),
          ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: () => Navigator.pop(context, dir.path),
            icon: const Icon(Icons.check),
            label: Text(isTop
                ? tr(context, 'اختيار التخزين الداخلي', 'Select internal storage')
                : tr(context, 'اختيار هذا المجلد', 'Select this folder')),
          ),
        ),
      ),
    );
  }
}

// ---------- قارئ النصوص ----------
class TextViewerPage extends StatefulWidget {
  final File file;
  const TextViewerPage({super.key, required this.file});
  @override
  State<TextViewerPage> createState() => _TextViewerPageState();
}

class _TextViewerPageState extends State<TextViewerPage> {
  static const limit = 3 * 1024 * 1024;
  List<String>? lines;
  bool truncated = false;
  double fontSize = 16;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final len = await widget.file.length();
      final raf = await widget.file.open();
      final bytes = await raf.read(len > limit ? limit : len);
      await raf.close();
      final text = utf8.decode(bytes, allowMalformed: true);
      if (!mounted) return;
      setState(() {
        lines = text.split('\n');
        truncated = len > limit;
      });
    } catch (_) {
      if (mounted) setState(() => lines = []);
    }
  }

  static final _rtl = RegExp(r'[\u0590-\u08FF]');

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = lines;
    return Scaffold(
      appBar: AppBar(
        title: Text(baseName(widget.file.path), overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
              icon: const Icon(Icons.text_decrease),
              onPressed: () => setState(() => fontSize = (fontSize - 2).clamp(10, 40))),
          IconButton(
              icon: const Icon(Icons.text_increase),
              onPressed: () => setState(() => fontSize = (fontSize + 2).clamp(10, 40))),
        ],
      ),
      body: l == null
          ? const Center(child: CircularProgressIndicator())
          : l.isEmpty
              ? Center(child: Text(tr(context, 'الملف فارغ', 'The file is empty')))
              : SelectionArea(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: l.length + (truncated ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i == l.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                              tr(context, '... تم عرض أول 3 ميجابايت فقط', '... showing the first 3 MB only'),
                              style: TextStyle(color: cs.onSurfaceVariant)),
                        );
                      }
                      final line = l[i];
                      return Text(
                        line.isEmpty ? ' ' : line,
                        textDirection: _rtl.hasMatch(line) ? TextDirection.rtl : TextDirection.ltr,
                        style: TextStyle(fontSize: fontSize, height: 1.5),
                      );
                    },
                  ),
                ),
    );
  }
}

// ---------- عارض ومستخرج ملفات ZIP ----------
class ZipPage extends StatefulWidget {
  final File file;
  const ZipPage({super.key, required this.file});
  @override
  State<ZipPage> createState() => _ZipPageState();
}

class _ZipPageState extends State<ZipPage> {
  List<Map<dynamic, dynamic>>? entries;
  bool failed = false;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _nativeCh.invokeMethod<List<dynamic>>('zipList', {'path': widget.file.path});
      if (!mounted) return;
      setState(() {
        entries = r?.map((e) => Map<dynamic, dynamic>.from(e as Map)).toList();
        failed = r == null;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> _extractTo(String parentDir) async {
    final name = baseName(widget.file.path);
    final dot = name.lastIndexOf('.');
    final stem = dot > 0 ? name.substring(0, dot) : name;
    final dest = uniqueDest(parentDir, stem);
    setState(() => busy = true);
    var n = -1;
    try {
      n = (await _nativeCh.invokeMethod<int>('zipExtract', {'path': widget.file.path, 'dest': dest})) ?? -1;
    } catch (_) {}
    if (!mounted) return;
    setState(() => busy = false);
    if (n < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr(context, 'تعذر استخراج الملف', 'Could not extract the file'))));
      return;
    }
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => BrowsePage(dir: Directory(dest), title: stem)));
  }

  Future<void> _extractElsewhere() async {
    final target = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => const FolderPickerPage()));
    if (target != null) await _extractTo(target);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final list = entries;
    Widget body;
    if (failed) {
      body = Center(child: Text(tr(context, 'تعذر قراءة الملف المضغوط', 'Could not read the archive')));
    } else if (list == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = ListView.builder(
        itemCount: list.length,
        itemBuilder: (_, i) {
          final e = list[i];
          final isDir = e['dir'] == true;
          final size = (e['size'] as num?)?.toInt() ?? -1;
          return Directionality(
            textDirection: TextDirection.ltr,
            child: ListTile(
              dense: true,
              leading: Icon(isDir ? Icons.folder_outlined : Icons.insert_drive_file_outlined),
              title: Text('${e['name']}', maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: (isDir || size < 0)
                  ? null
                  : Text(fmtSize(context, size),
                      style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
            ),
          );
        },
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
            list == null
                ? baseName(widget.file.path)
                : '${baseName(widget.file.path)} · ${list.length}',
            overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.transparent,
      ),
      body: busy ? const Center(child: CircularProgressIndicator()) : body,
      bottomNavigationBar: (failed || list == null || busy)
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _extractTo(widget.file.parent.path),
                      icon: const Icon(Icons.unarchive_outlined),
                      label: Text(tr(context, 'استخراج هنا', 'Extract here')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _extractElsewhere,
                      icon: const Icon(Icons.drive_file_move_outlined),
                      label: Text(tr(context, 'استخراج إلى...', 'Extract to...')),
                    ),
                  ),
                ]),
              ),
            ),
    );
  }
}

