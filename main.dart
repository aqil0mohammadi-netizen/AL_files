// ملفاتي: تطبيق إدارة ملفات بواجهة عربية (ملف واحد).
// ضعه في lib/main.dart وأضف الحزم: flutter_localizations (sdk), path_provider, permission_handler, open_filex
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:open_filex/open_filex.dart';
import 'package:permission_handler/permission_handler.dart';


void main() => runApp(const MyFilesApp());

class MyFilesApp extends StatelessWidget {
  const MyFilesApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'ملفاتي',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF2563EB),
          scaffoldBackgroundColor: const Color(0xFFF4F6F9),
        ),
        home: const HomePage(),
      );
}


const rootPath = '/storage/emulated/0';

enum Cat { images, video, audio, docs, downloads, apps }

class CatInfo {
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
  final List<String> exts;
  const CatInfo(this.label, this.icon, this.color, this.bg, this.exts);
}

const catInfo = <Cat, CatInfo>{
  Cat.images: CatInfo('الصور', Icons.image_outlined, Color(0xFF1D4ED8), Color(0xFFDBEAFE),
      ['jpg', 'jpeg', 'png', 'gif', 'webp', 'heic']),
  Cat.video: CatInfo('الفيديو', Icons.videocam_outlined, Color(0xFFB91C1C), Color(0xFFFEE2E2),
      ['mp4', 'mkv', 'avi', 'mov', '3gp']),
  Cat.audio: CatInfo('الصوتيات', Icons.music_note_outlined, Color(0xFF6D28D9), Color(0xFFEDE9FE),
      ['mp3', 'm4a', 'wav', 'aac', 'ogg', 'flac']),
  Cat.docs: CatInfo('المستندات', Icons.description_outlined, Color(0xFF047857), Color(0xFFD1FAE5),
      ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt']),
  Cat.downloads: CatInfo('التنزيلات', Icons.download_outlined, Color(0xFFB45309), Color(0xFFFEF3C7), []),
  Cat.apps: CatInfo('التطبيقات', Icons.inventory_2_outlined, Color(0xFF0E7490), Color(0xFFCFFAFE), ['apk']),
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

String fmtSize(int b) {
  if (b < 1024) return '$b بايت';
  if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(0)} كيلوبايت';
  if (b < 1024 * 1024 * 1024) return '${(b / 1024 / 1024).toStringAsFixed(1)} ميجابايت';
  return '${(b / 1024 / 1024 / 1024).toStringAsFixed(2)} جيجابايت';
}

String fmtDate(DateTime d) => '${d.year}/${d.month}/${d.day}';

/// يمسح كل الملفات تحت [root] ويتجاهل المجلدات المخفية ومجلد Android.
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


class FileTile extends StatelessWidget {
  final File file;
  final VoidCallback? onLongPress;
  const FileTile(this.file, {super.key, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final cat = catOf(file.path);
    final info = cat == null ? null : catInfo[cat];
    final stat = file.statSync();
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: info?.bg ?? const Color(0xFFE3E6EB),
          foregroundColor: info?.color ?? const Color(0xFF5B6270),
          child: Icon(info?.icon ?? Icons.insert_drive_file_outlined),
        ),
        title: Text(baseName(file.path), maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${fmtSize(stat.size)} · ${fmtDate(stat.modified)}'),
        onTap: () => OpenFilex.open(file.path),
        onLongPress: onLongPress,
      ),
    );
  }
}

class FileListPage extends StatelessWidget {
  final String title;
  final List<File> files;
  const FileListPage(this.title, this.files, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title), backgroundColor: Colors.transparent),
        body: files.isEmpty
            ? const Center(child: Text('لا توجد ملفات'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: files.length,
                itemBuilder: (_, i) => FileTile(files[i]),
              ),
      );
}


class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<File> files = [];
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
    if (!mounted) return;
    setState(() {
      files = all;
      denied = !ok;
      loading = false;
    });
  }

  List<File> _of(Cat c) {
    if (c == Cat.downloads) return files.where((f) => f.path.startsWith('$rootPath/Download')).toList();
    return files.where((f) => catOf(f.path) == c).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: tab == 0 ? _home() : BrowsePage(dir: Directory(rootPath), isRoot: true)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder), label: 'تصفح'),
        ],
      ),
    );
  }

  Widget _home() {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (denied) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('نحتاج إذن الوصول إلى الملفات'),
          const SizedBox(height: 12),
          FilledButton(onPressed: _load, child: const Text('منح الإذن')),
        ]),
      );
    }
    final total = files.fold<int>(0, (s, f) => s + f.statSync().size);
    final recent = [...files]..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('ملفاتي', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ListTile(
            title: const Text('التخزين الداخلي'),
            subtitle: Text('${files.length} ملف · ${fmtSize(total)}'),
            leading: const Icon(Icons.sd_storage_outlined),
          ),
        ),
        const SizedBox(height: 16),
        const Text('الفئات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
        const Text('الملفات الحديثة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        for (final f in recent.take(5)) FileTile(f),
      ]),
    );
  }

  Widget _catCell(Cat c) {
    final info = catInfo[c]!;
    final list = _of(c);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => FileListPage(info.label, list))),
      child: Ink(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          CircleAvatar(backgroundColor: info.bg, foregroundColor: info.color, child: Icon(info.icon)),
          const SizedBox(height: 6),
          Text(info.label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          Text('${list.length} ملف', style: const TextStyle(fontSize: 11, color: Color(0xFF5B6270))),
        ]),
      ),
    );
  }
}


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
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('إعادة تسمية'), onTap: () => Navigator.pop(context, 'rename')),
          ListTile(leading: const Icon(Icons.delete_outline), title: const Text('حذف'), onTap: () => Navigator.pop(context, 'delete')),
        ]),
      ),
    );
    if (action == 'delete') {
      await e.delete(recursive: true);
      _refresh();
    } else if (action == 'rename') {
      final c = TextEditingController(text: baseName(e.path));
      final name = await showDialog<String>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('إعادة تسمية'),
          content: TextField(controller: c, autofocus: true),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: const Text('حفظ')),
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
    final title = widget.isRoot ? 'التخزين الداخلي' : baseName(widget.dir.path);
    final body = items.isEmpty
        ? const Center(child: Text('المجلد فارغ'))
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
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => BrowsePage(dir: Directory(e.path)))),
                  onLongPress: () => _menu(e),
                ),
              );
            },
          );
    if (widget.isRoot) {
      return Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Align(alignment: AlignmentDirectional.centerStart,
              child: Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
        ),
        Expanded(child: body),
      ]);
    }
    return Scaffold(appBar: AppBar(title: Text(title), backgroundColor: Colors.transparent), body: body);
  }
}

