import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

const appVersion = '2.5';

// ---------- الإعدادات ----------
final appLang = ValueNotifier<String>('ar');
final appTheme = ValueNotifier<ThemeMode>(ThemeMode.system);
final trashEnabled = ValueNotifier<bool>(true);
final showHidden = ValueNotifier<bool>(false);
final favorites = ValueNotifier<Set<String>>(<String>{});

Future<File> _settingsFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/settings.txt');
Future<File> _favFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/favorites.txt');

Future<void> loadSettings() async {
  try {
    final f = await _settingsFile();
    if (await f.exists()) {
      final p = (await f.readAsString()).split(',');
      if (p.length >= 2) {
        appLang.value = const ['ar', 'en', 'fa'].contains(p[0]) ? p[0] : 'ar';
        appTheme.value =
            ThemeMode.values.firstWhere((m) => m.name == p[1], orElse: () => ThemeMode.system);
      }
      if (p.length >= 3) trashEnabled.value = p[2] == '1';
      if (p.length >= 4) showHidden.value = p[3] == '1';
    }
  } catch (_) {}
  try {
    final f = await _favFile();
    if (await f.exists()) {
      favorites.value = (await f.readAsLines()).where((l) => l.isNotEmpty).toSet();
    }
  } catch (_) {}
}

Future<void> saveSettings() async {
  try {
    await (await _settingsFile()).writeAsString(
        '${appLang.value},${appTheme.value.name},${trashEnabled.value ? 1 : 0},${showHidden.value ? 1 : 0}');
  } catch (_) {}
}

Future<void> saveFavorites() async {
  try {
    await (await _favFile()).writeAsString(favorites.value.join('\n'));
  } catch (_) {}
}

void toggleFavorite(String path) {
  final s = {...favorites.value};
  if (!s.remove(path)) s.add(path);
  favorites.value = s;
  saveFavorites();
}

String tr(BuildContext c, String ar, String en) {
  final l = Localizations.localeOf(c).languageCode;
  if (l == 'ar') return ar;
  if (l == 'fa') return faMap[ar] ?? en;
  return en;
}

// ترجمة الفارسية: المفتاح هو النص العربي
const faMap = <String, String>{
  'تثبيت': 'نصب',
  'عرض كأرشيف': 'نمایش به صورت آرشیو',
  'لم يتم العثور على ملفات APK بداخل الحزمة': 'هیچ فایل APK در بسته پیدا نشد',
  'اختر الملفات المراد تثبيتها. التحديد الافتراضي مناسب لجهازك.': 'فایل‌های مورد نظر برای نصب را انتخاب کنید. انتخاب پیش‌فرض مناسب دستگاه شماست.',
  'ملفات OBB داخل الحزمة لن تُنسخ': 'فایل‌های OBB داخل بسته کپی نمی‌شوند',
  'حدد ملفا واحدا على الأقل': 'حداقل یک فایل را انتخاب کنید',
  'فشل التثبيت': 'نصب ناموفق بود',
  'بدأ التثبيت، اتبع نافذة النظام': 'نصب شروع شد، پنجره سیستم را دنبال کنید',
  'تم تثبيت التطبيق بنجاح': 'برنامه با موفقیت نصب شد',
  'التطبيقات المثبتة': 'برنامه‌های نصب‌شده',
  'فتح وحذف ونسخ احتياطي': 'باز کردن، حذف و پشتیبان‌گیری',
  'المجلد الآمن': 'پوشه امن',
  'محمي برمز سري': 'محافظت‌شده با رمز',
  'عرض الكل': 'نمایش همه',
  'ملفات غير مستخدمة منذ 6 أشهر': 'فایل‌های استفاده‌نشده در 6 ماه گذشته',
  'تم النقل إلى المجلد الآمن': 'به پوشه امن منتقل شد',
  'تصفية': 'فیلتر',
  'الكل': 'همه',
  'المجلدات': 'پوشه‌ها',
  'طريقة العرض': 'نحوه نمایش',
  'نقل إلى المجلد الآمن': 'انتقال به پوشه امن',
  'السرعة': 'سرعت',
  'آخر 7 أيام': '7 روز گذشته',
  'تطبيقات النظام': 'برنامه‌های سیستمی',
  'ابحث عن تطبيق...': 'جستجوی برنامه...',
  'تم الحفظ في': 'ذخیره شد در',
  'تعذر حفظ نسخة APK': 'ذخیره نسخه APK ممکن نشد',
  'فتح التطبيق': 'باز کردن برنامه',
  'معلومات التطبيق': 'اطلاعات برنامه',
  'حفظ نسخة APK': 'ذخیره نسخه APK',
  'إلغاء التثبيت': 'حذف نصب',
  'شريحة': 'اسلاید',
  'ورقة': 'برگه',
  'تعذر قراءة المستند': 'خواندن سند ممکن نشد',
  'عرض النص فقط، بدون التنسيق والصور': 'فقط متن نمایش داده می‌شود، بدون قالب‌بندی و تصاویر',
  'الرمز 4 أرقام على الأقل': 'رمز باید حداقل 4 رقم باشد',
  'الرمزان غير متطابقين': 'دو رمز یکسان نیستند',
  'الرمز غير صحيح': 'رمز اشتباه است',
  'أنشئ رمزا سريا لحماية ملفاتك': 'برای محافظت از فایل‌هایتان یک رمز بسازید',
  'أدخل الرمز السري': 'رمز را وارد کنید',
  'الرمز': 'رمز',
  'تأكيد الرمز': 'تأیید رمز',
  'متابعة': 'ادامه',
  'تنبيه: الحماية بالرمز فقط وليست تشفيرا، ولا يمكن استعادة الرمز إذا نسيته.': 'توجه: این فقط محافظت با رمز است و رمزگذاری نیست؛ اگر رمز را فراموش کنید بازیابی نمی‌شود.',
  '... تم عرض أول 3 ميجابايت فقط': '... فقط 3 مگابایت اول نمایش داده شد',
  'آخر تعديل': 'آخرین تغییر',
  'أخرى': 'سایر',
  'إجمالي الملفات': 'مجموع فایل‌ها',
  'إظهار الملفات المخفية': 'نمایش فایل‌های پنهان',
  'إعادة تسمية': 'تغییر نام',
  'إغلاق': 'بستن',
  'إفراغ السلة': 'خالی کردن سطل',
  'إلغاء': 'لغو',
  'إنشاء': 'ساخت',
  'ابحث عن ملف...': 'جستجوی فایل...',
  'اختر المجلد': 'پوشه را انتخاب کنید',
  'اختيار التخزين الداخلي': 'انتخاب حافظه داخلی',
  'اختيار هذا المجلد': 'انتخاب این پوشه',
  'استخراج إلى...': 'استخراج به...',
  'استخراج هنا': 'استخراج در اینجا',
  'استعادة': 'بازیابی',
  'اسمح للتطبيق بتثبيت التطبيقات من الإعدادات': 'در تنظیمات اجازه نصب برنامه را به این برنامه بدهید',
  'اسمح لهذا التطبيق باستخدام Shizuku ليصل إلى مجلدات Android/data و Android/obb.': 'به این برنامه اجازه دهید از Shizuku استفاده کند تا به پوشه‌های Android/data و Android/obb دسترسی پیدا کند.',
  'اضغط المجلدات أولا (ZIP) ثم شاركها': 'ابتدا پوشه‌ها را فشرده (ZIP) و سپس به اشتراک بگذارید',
  'الإصدار': 'نسخه',
  'الإعدادات': 'تنظیمات',
  'الاسم': 'نام',
  'التاريخ': 'تاریخ',
  'التخزين الخارجي': 'حافظه خارجی',
  'التخزين الداخلي': 'حافظه داخلی',
  'التطبيقات': 'برنامه‌ها',
  'التفاصيل': 'جزئیات',
  'التنزيلات': 'دانلودها',
  'الحجم': 'اندازه',
  'الحذف نهائي ومباشر': 'حذف دائمی و فوری است',
  'الرئيسية': 'خانه',
  'السلة فارغة': 'سطل بازیافت خالی است',
  'الصوتيات': 'صوتی',
  'الصور': 'تصاویر',
  'الفئات': 'دسته‌ها',
  'الفيديو': 'ویدیوها',
  'اللغة': 'زبان',
  'المجلد فارغ': 'پوشه خالی است',
  'المسار': 'مسیر',
  'المستندات': 'اسناد',
  'المظهر': 'ظاهر',
  'المفضلة': 'علاقه‌مندی‌ها',
  'الملف فارغ': 'فایل خالی است',
  'الملف كبير جدا للتعديل': 'فایل برای ویرایش بسیار بزرگ است',
  'الملفات الحديثة': 'فایل‌های اخیر',
  'الملفات المحذوفة تبقى 30 يوما': 'فایل‌های حذف‌شده 30 روز نگه داشته می‌شوند',
  'النظام': 'سیستم',
  'النوع': 'نوع',
  'بايت': 'بایت',
  'بحث': 'جستجو',
  'تأكيد': 'تأیید',
  'تثبيت التطبيق': 'نصب برنامه',
  'تجاهل التعديلات غير المحفوظة؟': 'تغییرات ذخیره‌نشده نادیده گرفته شوند؟',
  'تحديد الكل': 'انتخاب همه',
  'تحليل التخزين': 'تحلیل حافظه',
  'ترتيب تصاعدي': 'ترتیب صعودی',
  'ترتيب تنازلي': 'ترتیب نزولی',
  'تصفح': 'مرور',
  'تعديل': 'ویرایش',
  'تعذر إعادة التسمية': 'تغییر نام ممکن نشد',
  'تعذر إكمال العملية': 'انجام عملیات ممکن نشد',
  'تعذر إكمال بعض العناصر': 'برخی موارد کامل نشدند',
  'تعذر إنشاء ملف ZIP': 'ساخت فایل ZIP ممکن نشد',
  'تعذر استخراج الملف': 'استخراج فایل ممکن نشد',
  'تعذر الإنشاء هنا': 'ساخت در اینجا ممکن نشد',
  'تعذر الحفظ': 'ذخیره ممکن نشد',
  'تعذر تشغيل هذا الملف': 'پخش این فایل ممکن نشد',
  'تعذر عرض الصورة': 'نمایش تصویر ممکن نشد',
  'تعذر فتح الملف': 'باز کردن فایل ممکن نشد',
  'تعذر قراءة الملف المضغوط': 'خواندن فایل فشرده ممکن نشد',
  'تعذر قراءة ملف PDF': 'خواندن فایل PDF ممکن نشد',
  'تم إنشاء': 'ساخته شد',
  'تم الحفظ': 'ذخیره شد',
  'تم النسخ': 'کپی شد',
  'تم النقل': 'منتقل شد',
  'تم النقل إلى سلة المحذوفات': 'به سطل بازیافت منتقل شد',
  'تم تحديث المفضلة': 'علاقه‌مندی‌ها به‌روز شد',
  'تمت العملية': 'انجام شد',
  'تنظيف الهاتف': 'پاکسازی گوشی',
  'جيجابايت': 'گیگابایت',
  'حدد الملفات بالضغط المطوّل ثم اختر ضغط (ZIP)': 'فایل‌ها را با نگه داشتن انتخاب کنید و سپس فشرده‌سازی (ZIP) را بزنید',
  'حذف': 'حذف',
  'حذف المحدد': 'حذف موارد انتخاب‌شده',
  'حذف كل العناصر نهائيا؟': 'همه موارد برای همیشه حذف شوند؟',
  'حذف نهائي': 'حذف دائمی',
  'حذف هذا العنصر نهائيا؟': 'این مورد برای همیشه حذف شود؟',
  'حفظ': 'ذخیره',
  'خدمة Shizuku غير مشغّلة. ثبّت تطبيق Shizuku وشغّله (عبر التصحيح اللاسلكي أو ADB) ثم ارجع إلى هنا.': 'سرویس Shizuku فعال نیست. برنامه Shizuku را نصب و اجرا کنید (با اشکال‌زدایی بی‌سیم یا ADB) و سپس برگردید.',
  'سلة المحذوفات': 'سطل بازیافت',
  'سيتم الحذف نهائيا. متابعة؟': 'حذف دائمی انجام می‌شود. ادامه می‌دهید؟',
  'صنع بواسطة Aqil mohammadi': 'ساخته‌شده توسط Aqil mohammadi',
  'ضغط': 'فشرده‌سازی',
  'عرض كنص': 'نمایش به صورت متن',
  'عنصر': 'مورد',
  'غير مشغّل': 'غیرفعال',
  'فاتح': 'روشن',
  'فارغة': 'خالی',
  'فتح': 'باز کردن',
  'فتح Shizuku': 'باز کردن Shizuku',
  'فتح بتطبيق آخر': 'باز کردن با برنامه دیگر',
  'فرز': 'مرتب‌سازی',
  'كيلوبايت': 'کیلوبایت',
  'لا توجد بطاقة SD': 'کارت SD پیدا نشد',
  'لا توجد عناصر مفضلة': 'هنوز موردی در علاقه‌مندی‌ها نیست',
  'لا توجد ملفات': 'فایلی وجود ندارد',
  'لا توجد نتائج': 'نتیجه‌ای یافت نشد',
  'لا يوجد شيء للتنظيف': 'چیزی برای پاکسازی نیست',
  'ليلي': 'شب',
  'ما الذي يستهلك المساحة؟': 'چه چیزی فضا را اشغال کرده است؟',
  'متصل: يمكن فتح Android/data و obb': 'متصل: Android/data و obb در دسترس است',
  'مجلد': 'پوشه',
  'مجلد جديد': 'پوشه جدید',
  'محاولة عادية': 'تلاش عادی',
  'مشاركة': 'اشتراک‌گذاری',
  'ملف': 'فایل',
  'ملف YAML (yml)': 'فایل YAML (yml)',
  'ملف YAML جديد': 'فایل YAML جدید',
  'ملف ZIP': 'فایل ZIP',
  'ملف بصيغة أخرى': 'فایل با پسوند دیگر',
  'ملف جديد': 'فایل جدید',
  'ملف نصي TXT': 'فایل متنی TXT',
  'ملف نصي جديد': 'فایل متنی جدید',
  'ملفات التثبيت APK': 'فایل‌های نصب APK',
  'ملفات كبيرة (+50 ميجابايت)': 'فایل‌های بزرگ (بیش از 50 مگابایت)',
  'ملفات كبيرة وملفات تثبيت': 'فایل‌های بزرگ و فایل‌های نصب',
  'ملفات مكررة': 'فایل‌های تکراری',
  'منح الإذن': 'اعطای مجوز',
  'ميجابايت': 'مگابایت',
  'نحتاج إذن الوصول إلى الملفات': 'برای دسترسی به فایل‌ها مجوز لازم است',
  'نسخ': 'کپی',
  'نسخ إلى...': 'کپی به...',
  'نسخة مكررة': 'نسخه',
  'نقل': 'انتقال',
  'نقل إلى...': 'انتقال به...',
  'يعمل، ويحتاج إلى إذن': 'فعال است و به مجوز نیاز دارد',
  'يوم متبقي': 'روز باقی مانده',
};

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadSettings();
  runApp(const MyFilesApp());
}

ThemeData _theme(Brightness b) {
  final dark = b == Brightness.dark;
  final base = ColorScheme.fromSeed(seedColor: const Color(0xFF1068FF), brightness: b);
  final cs = base.copyWith(
    primary: dark ? const Color(0xFF4DA3FF) : const Color(0xFF0B5CFF),
    onPrimary: Colors.white,
    primaryContainer: dark ? const Color(0xFF0A57D6) : const Color(0xFFCFE2FF),
    onPrimaryContainer: dark ? Colors.white : const Color(0xFF06214F),
    surface: dark ? const Color(0xFF031A4D) : const Color(0xFFEAF3FF),
    onSurface: dark ? Colors.white : const Color(0xFF06214F),
    onSurfaceVariant: dark ? const Color(0xFFBBD3FF) : const Color(0xFF3C5A8C),
    surfaceContainerLow: dark ? const Color(0xFF062867) : const Color(0xFFDCEAFF),
    surfaceContainer: dark ? const Color(0xFF072B73) : const Color(0xFFD3E4FF),
    surfaceContainerHigh: dark ? const Color(0xFF0A3185) : const Color(0xFFC9DEFF),
    outline: dark ? const Color(0xFF5AA0FF) : const Color(0xFF7DAEFF),
  );
  final txt = dark ? Colors.white : const Color(0xFF06214F);
  return ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xE6031A52) : const Color(0xE6EAF3FF),
      surfaceTintColor: Colors.transparent,
      indicatorColor: const Color(0xFF1677FF),
      iconTheme: WidgetStateProperty.resolveWith((s) =>
          IconThemeData(color: s.contains(WidgetState.selected) ? Colors.white : txt)),
      labelTextStyle: WidgetStateProperty.all(
          TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: txt)),
    ),
    listTileTheme: ListTileThemeData(iconColor: txt),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected)
            ? const Color(0xFF0E6BFF)
            : (dark ? const Color(0x66052A78) : const Color(0x55FFFFFF))),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : txt),
        side: WidgetStateProperty.all(const BorderSide(color: Color(0xFF2F8CFF))),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? const Color(0xFF0B5CFF) : const Color(0xFF9DB7E8)),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? const Color(0xFFD7EBFF) : const Color(0x330A2E80)),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? const Color(0xFF63B4FF) : const Color(0xFF3C6FD0)),
    ),
  );
}

class MyFilesApp extends StatelessWidget {
  const MyFilesApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([appLang, appTheme]),
        builder: (context, _) => MaterialApp(
          title: 'Files',
          debugShowCheckedModeBanner: false,
          locale: Locale(appLang.value),
          supportedLocales: const [Locale('ar'), Locale('en'), Locale('fa')],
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
  Cat.images: CatInfo('الصور', 'Images', Icons.image, Color(0xFF1565D8),
      Color(0xFF8CCBFF), ['jpg', 'jpeg', 'png', 'gif', 'webp', 'heic', 'bmp']),
  Cat.video: CatInfo('الفيديو', 'Videos', Icons.videocam, Color(0xFFE0121F),
      Color(0xFFFF7A82), ['mp4', 'mkv', 'avi', 'mov', '3gp', 'webm', 'm4v']),
  Cat.audio: CatInfo('الصوتيات', 'Audio', Icons.music_note, Color(0xFF7B2FF2),
      Color(0xFFBFA0FF), ['mp3', 'm4a', 'wav', 'aac', 'ogg', 'flac', 'opus']),
  Cat.docs: CatInfo('المستندات', 'Documents', Icons.description, Color(0xFF0A6B22),
      Color(0xFF6FDD55), ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt']),
  Cat.downloads: CatInfo('التنزيلات', 'Downloads', Icons.download,
      Color(0xFFE0680C), Color(0xFFFFCF33), []),
  Cat.apps: CatInfo('التطبيقات', 'Apps', Icons.apps, Color(0xFF0A7FC4),
      Color(0xFF7DE8F8), ['apk', 'apks', 'xapk', 'apkm']),
};

class FolderStyle {
  final IconData icon;
  final Color color;
  final Color? bg;
  const FolderStyle(this.icon, this.color, [this.bg]);
}

// مجلدات مهمة لها علامات خاصة (مثل My Files)
const specialFolders = <String, FolderStyle>{
  'android': FolderStyle(Icons.android, Color(0xFF3DDC84), Color(0xFF0B6B3A)),
  'dcim': FolderStyle(Icons.photo_camera_outlined, Color(0xFF1D4ED8)),
  'camera': FolderStyle(Icons.photo_camera_outlined, Color(0xFF1D4ED8)),
  'pictures': FolderStyle(Icons.photo_library_outlined, Color(0xFF1D4ED8)),
  'screenshots': FolderStyle(Icons.screenshot_outlined, Color(0xFF1D4ED8)),
  'download': FolderStyle(Icons.download_outlined, Color(0xFFF59E0B)),
  'downloads': FolderStyle(Icons.download_outlined, Color(0xFFF59E0B)),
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

const textExts = {
  'txt', 'log', 'md', 'json', 'csv', 'xml', 'ini', 'conf', 'srt', 'yml', 'yaml', 'toml',
  'properties', 'gradle', 'sh', 'html', 'css', 'js', 'dart', 'kt', 'java', 'py', 'sql', 'cfg'
};

String shq(String s) => "'${s.replaceAll("'", r"'\''")}'";

FileSystemEntity entityOf(String p) =>
    FileSystemEntity.isDirectorySync(p) ? Directory(p) : File(p);

/// يفتح أي ملف داخل التطبيق نفسه. ما لا يمكن عرضه تظهر له صفحة تفاصيل.
void openFile(BuildContext context, File f) {
  final e = extOf(f.path);
  final cat = catOf(f.path);
  Widget page;
  if (textExts.contains(e)) {
    page = TextViewerPage(file: f);
  } else if (e == 'zip' || e == 'jar') {
    page = ZipPage(file: f);
  } else if (cat == Cat.images) {
    page = ImageViewerPage(file: f);
  } else if (cat == Cat.video || cat == Cat.audio) {
    page = MediaPlayerPage(file: f);
  } else if (e == 'pdf') {
    page = PdfViewerPage(file: f);
  } else if (e == 'docx' || e == 'xlsx' || e == 'pptx') {
    page = OfficeViewerPage(file: f);
  } else if (e == 'apks' || e == 'xapk' || e == 'apkm') {
    page = SplitApkPage(file: f);
  } else if (e == 'apk') {
    page = ApkPage(file: f);
  } else {
    page = FileInfoPage(file: f);
  }
  Navigator.push(context, MaterialPageRoute(builder: (_) => page));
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
  // مثل My Files: السعة المعروضة (64) ناقص المساحة الفارغة محسوبة بالجيجابايت الثنائي (1024^3)
  final used = (shown - s[1] / 1073741824).clamp(0.0, shown);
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
  final VoidCallback? onTap;
  final bool selected;
  final bool selectMode;
  const FileTile(this.file,
      {super.key, this.onLongPress, this.onTap, this.selected = false, this.selectMode = false});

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
    final lead = leadingFor(file, avatar);
    return GCard(
      elevation: 0,
      color: selected ? cs.primaryContainer : null,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ListTile(
          leading: selectMode
              ? Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(selected ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: selected ? cs.primary : cs.onSurfaceVariant),
                  const SizedBox(width: 8),
                  lead,
                ])
              : lead,
          title: Text(baseName(file.path), maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(fmtDateTime(stat.modified),
              style: TextStyle(color: cs.onSurfaceVariant)),
          trailing: Text(fmtSize(context, stat.size),
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
          onTap: onTap ?? () => openFile(context, file),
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
    return GScaffold(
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
  Map<String, int> mods = {};
  List<String> dirs = [];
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
    try {
      final t = Directory('$rootPath/.AL_tmp');
      if (t.existsSync()) t.deleteSync(recursive: true);
    } catch (_) {}
    final r = ok
        ? await Isolate.run(() => scanIndexSync(rootPath))
        : ScanResult([], [], [], []);
    final order = List<int>.generate(r.files.length, (i) => i)
      ..sort((x, y) => r.mods[y].compareTo(r.mods[x]));
    final list = [for (final i in order) File(r.files[i])];
    final sum = r.sizes.fold<int>(0, (s, e) => s + e);
    final trashItems = ok ? await readTrash() : <TrashItem>[];
    final st = ok ? await storageInfo() : null;
    final ex = ok ? await externalStorage() : null;
    if (!mounted) return;
    setState(() {
      sorted = list;
      sizes = {for (var i = 0; i < r.files.length; i++) r.files[i]: r.sizes[i]};
      mods = {for (var i = 0; i < r.files.length; i++) r.files[i]: r.mods[i]};
      dirs = r.dirs;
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
    return GScaffold(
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
    return GCard(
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
    return GCard(
      strong: true,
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
          value: n[0] / n[1],
          minHeight: 8,
          color: const Color(0xFF7FDCFF),
          backgroundColor: const Color(0xFF0F6BFF),
          borderRadius: BorderRadius.circular(4)),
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
        Row(children: [
          const Expanded(
              child: Text('Files', style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold))),
          IconButton(
              tooltip: tr(context, 'بحث', 'Search'),
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => SearchPage(files: sorted, dirs: dirs)))),
        ]),
        const SizedBox(height: 8),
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
        GCard(
      strong: true,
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
                  context, MaterialPageRoute(builder: (_) => CleanPage(sizes: sizes, mods: mods)))
              .then((_) => _load()),
        ),
        _actionCard(
          Icons.star_outline,
          tr(context, 'المفضلة', 'Favorites'),
          '${favorites.value.length} ${tr(context, 'عنصر', 'items')}',
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoritesPage()))
              .then((_) => setState(() {})),
        ),
        _actionCard(
          Icons.apps,
          tr(context, 'التطبيقات المثبتة', 'Installed apps'),
          tr(context, 'فتح وحذف ونسخ احتياطي', 'Open, uninstall and back up'),
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AppsPage())),
        ),
        _actionCard(
          Icons.lock_outline,
          tr(context, 'المجلد الآمن', 'Safe folder'),
          tr(context, 'محمي برمز سري', 'Protected with a PIN'),
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SafeGatePage())),
        ),
        _actionCard(
          Icons.pie_chart_outline,
          tr(context, 'تحليل التخزين', 'Analyze storage'),
          tr(context, 'ما الذي يستهلك المساحة؟', 'What is using your space?'),
          () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => AnalyzePage(sizes: sizes))),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: Text(tr(context, 'الملفات الحديثة', 'Recent files'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => FileListPage(tr(context, 'الملفات الحديثة', 'Recent files'),
                        sorted.take(300).toList()))),
            child: Text(tr(context, 'عرض الكل', 'View all')),
          ),
        ]),
        const SizedBox(height: 6),
        for (final f in sorted.take(5)) FileTile(f),
      ]),
    );
  }

  Widget _catCell(Cat c) {
    final cs = Theme.of(context).colorScheme;
    final info = catInfo[c]!;
    final list = _of(c);
    return GCard(
      margin: EdgeInsets.zero,
      radius: 26,
      glow: true,
      child: InkWell(
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => FileListPage(info.name(context), list,
                    grid: c == Cat.images || c == Cat.video))),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          GlossIcon(info: info, size: 56),
          const SizedBox(height: 8),
          Text(info.name(context), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 2),
          Text('${list.length} ${tr(context, 'ملف', 'files')}',
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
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
    return GScaffold(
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
                    return GCard(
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
Future<List<List<String>>> findDuplicates(Map<String, int> sizes) async {
  final bySize = <int, List<String>>{};
  sizes.forEach((p, s) {
    if (s >= 100 * 1024) (bySize[s] ??= []).add(p);
  });
  final out = <List<String>>[];
  var processed = 0;
  for (final e in bySize.entries) {
    if (e.value.length < 2) continue;
    if (++processed > 400) break;
    final bySig = <String, List<String>>{};
    for (final p in e.value) {
      try {
        final raf = await File(p).open();
        final len = await raf.length();
        final head = await raf.read(65536);
        var tail = <int>[];
        if (len > 131072) {
          await raf.setPosition(len - 65536);
          tail = await raf.read(65536);
        }
        await raf.close();
        var h = 1469598103934665603;
        for (final b in head) {
          h = (h ^ b) * 1099511628211;
        }
        for (final b in tail) {
          h = (h ^ b) * 1099511628211;
        }
        (bySig['$h'] ??= []).add(p);
      } catch (_) {}
    }
    for (final g in bySig.values) {
      if (g.length > 1) out.add(g);
    }
  }
  return out;
}

class CleanPage extends StatefulWidget {
  final Map<String, int> sizes;
  final Map<String, int> mods;
  const CleanPage({super.key, required this.sizes, required this.mods});
  @override
  State<CleanPage> createState() => _CleanPageState();
}

class _CleanPageState extends State<CleanPage> {
  static const bigLimit = 50 * 1024 * 1024;
  late List<String> large;
  late List<String> apks;
  late List<String> unused;
  List<List<String>>? dups;
  final sel = <String>{};

  @override
  void initState() {
    super.initState();
    final paths = widget.sizes.keys.toList();
    large = paths.where((p) => widget.sizes[p]! >= bigLimit && !const {'apk', 'apks', 'xapk', 'apkm'}.contains(extOf(p))).toList()
      ..sort((a, b) => widget.sizes[b]!.compareTo(widget.sizes[a]!));
    apks = paths.where((p) => const {'apk', 'apks', 'xapk', 'apkm'}.contains(extOf(p))).toList()
      ..sort((a, b) => widget.sizes[b]!.compareTo(widget.sizes[a]!));
    final limit = DateTime.now().subtract(const Duration(days: 180)).millisecondsSinceEpoch;
    final bigSet = large.toSet();
    unused = paths
        .where((p) =>
            (widget.mods[p] ?? limit) < limit &&
            widget.sizes[p]! >= 5 * 1024 * 1024 &&
            !const {'apk', 'apks', 'xapk', 'apkm'}.contains(extOf(p)) &&
            !bigSet.contains(p))
        .toList()
      ..sort((a, b) => widget.sizes[b]!.compareTo(widget.sizes[a]!));
    if (unused.length > 100) unused = unused.sublist(0, 100);
    findDuplicates(widget.sizes).then((g) {
      if (mounted) setState(() => dups = g);
    });
  }

  int get selSize => sel.fold<int>(0, (s, p) => s + (widget.sizes[p] ?? 0));

  Future<void> _deleteSel() async {
    final useTrash = trashEnabled.value;
    if (!useTrash) {
      final ok = await confirmDialog(
          context,
          tr(context, 'سيتم الحذف نهائيا. متابعة؟', 'Files will be deleted permanently. Continue?'));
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
      unused.removeWhere(sel.contains);
      final d = dups;
      if (d != null) {
        for (final g in d) {
          g.removeWhere(sel.contains);
        }
        d.removeWhere((g) => g.length < 2);
      }
      sel.clear();
    });
  }

  Widget _tile(String p) {
    final cs = Theme.of(context).colorScheme;
    return CheckboxListTile(
      value: sel.contains(p),
      onChanged: (v) => setState(() => v == true ? sel.add(p) : sel.remove(p)),
      title: Text(baseName(p), maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(fmtSize(context, widget.sizes[p] ?? 0),
          style: TextStyle(color: cs.onSurfaceVariant)),
    );
  }

  Widget _head(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      );

  Widget _empty() {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(tr(context, 'لا يوجد شيء للتنظيف', 'Nothing to clean'),
          style: TextStyle(color: cs.onSurfaceVariant)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = dups;
    return GScaffold(
      appBar: AppBar(
          title: Text(tr(context, 'تنظيف الهاتف', 'Clean phone')),
          backgroundColor: Colors.transparent),
      body: ListView(children: [
        _head(tr(context, 'ملفات كبيرة (+50 ميجابايت)', 'Large files (50 MB+)')),
        if (large.isEmpty) _empty(),
        for (final p in large) _tile(p),
        _head(tr(context, 'ملفات التثبيت APK', 'Installer files (APK)')),
        if (apks.isEmpty) _empty(),
        for (final p in apks) _tile(p),
        _head(tr(context, 'ملفات غير مستخدمة منذ 6 أشهر', 'Unused for 6 months')),
        if (unused.isEmpty) _empty(),
        for (final p in unused) _tile(p),
        _head(tr(context, 'ملفات مكررة', 'Duplicate files')),
        if (d == null)
          const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator())
        else if (d.isEmpty)
          _empty()
        else
          for (final g in d) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text('${g.length} ${tr(context, 'نسخة مكررة', 'copies')}',
                  style: TextStyle(color: cs.primary, fontSize: 12)),
            ),
            for (final p in g) _tile(p),
          ],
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
      listenable: Listenable.merge([appLang, appTheme, trashEnabled, showHidden]),
      builder: (context, _) => Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.all(20), children: [
            Text(tr(context, 'الإعدادات', 'Settings'),
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            Text(tr(context, 'اللغة', 'Language'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              expandedInsets: EdgeInsets.zero,
              segments: const [
                ButtonSegment(value: 'ar', label: Text('العربية')),
                ButtonSegment(value: 'en', label: Text('English')),
                ButtonSegment(value: 'fa', label: Text('فارسی')),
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
              expandedInsets: EdgeInsets.zero,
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
            GSwitchTile(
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
            GSwitchTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr(context, 'إظهار الملفات المخفية', 'Show hidden files'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              value: showHidden.value,
              onChanged: (v) {
                showHidden.value = v;
                saveSettings();
              },
            ),
            const ShizukuTile(),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12, top: 4),
          child: Column(children: [
            Text(
              tr(context, 'صنع بواسطة Aqil mohammadi', 'Made by Aqil mohammadi'),
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              '${tr(context, 'الإصدار', 'Version')} $appVersion',
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ---------- التصفح ----------
enum SortBy { name, date, size, type }

bool isRestricted(String p) {
  const a = '$rootPath/Android/data';
  const b = '$rootPath/Android/obb';
  return p == a || p == b || p.startsWith('$a/') || p.startsWith('$b/');
}

Future<int> shizukuStatus() async {
  try {
    return (await _nativeCh.invokeMethod<int>('shizukuStatus')) ?? 0;
  } catch (_) {
    return 0;
  }
}

/// يفتح مجلدات Android/data و Android/obb عبر Shizuku، أو يشرح كيف يُفعّل.
Future<void> openRestricted(BuildContext context, String path) async {
  final st = await shizukuStatus();
  if (!context.mounted) return;
  if (st == 2) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ShizukuBrowsePage(path: path)));
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Shizuku'),
      content: Text(st == 0
          ? tr(ctx, 'خدمة Shizuku غير مشغّلة. ثبّت تطبيق Shizuku وشغّله (عبر التصحيح اللاسلكي أو ADB) ثم ارجع إلى هنا.',
              'Shizuku is not running. Install the Shizuku app and start it (wireless debugging or ADB), then come back.')
          : tr(ctx, 'اسمح لهذا التطبيق باستخدام Shizuku ليصل إلى مجلدات Android/data و Android/obb.',
              'Allow this app to use Shizuku so it can reach Android/data and Android/obb.')),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(ctx);
            Navigator.push(context, MaterialPageRoute(builder: (_) => BrowsePage(dir: Directory(path))));
          },
          child: Text(tr(ctx, 'محاولة عادية', 'Try normally')),
        ),
        TextButton(
          onPressed: () => _nativeCh.invokeMethod('openShizuku'),
          child: Text(tr(ctx, 'فتح Shizuku', 'Open Shizuku')),
        ),
        if (st == 1)
          FilledButton(
            onPressed: () {
              _nativeCh.invokeMethod('shizukuRequest');
              Navigator.pop(ctx);
            },
            child: Text(tr(ctx, 'منح الإذن', 'Grant permission')),
          ),
      ],
    ),
  );
}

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
  final selected = <String>{};
  SortBy sortBy = SortBy.name;
  bool asc = true;
  String filter = 'all';
  bool gridView = false;
  int _countGen = 0;

  bool get selecting => selected.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  bool _visible(FileSystemEntity e) {
    final n = baseName(e.path);
    if (n.startsWith('.AL_')) return false;
    if (!showHidden.value && n.startsWith('.')) return false;
    return true;
  }

  void _refresh() {
    try {
      final l = widget.dir.listSync().where(_visible).where(_passFilter).toList();
      final st = <String, FileStat>{};
      for (final e in l) {
        try {
          st[e.path] = e.statSync();
        } catch (_) {}
      }
      int cmp(FileSystemEntity a, FileSystemEntity b) {
        var r = 0;
        switch (sortBy) {
          case SortBy.name:
            r = baseName(a.path).toLowerCase().compareTo(baseName(b.path).toLowerCase());
          case SortBy.date:
            r = (st[a.path]?.modified ?? DateTime(0)).compareTo(st[b.path]?.modified ?? DateTime(0));
          case SortBy.size:
            r = (st[a.path]?.size ?? 0).compareTo(st[b.path]?.size ?? 0);
          case SortBy.type:
            r = extOf(a.path).compareTo(extOf(b.path));
            if (r == 0) r = baseName(a.path).toLowerCase().compareTo(baseName(b.path).toLowerCase());
        }
        return asc ? r : -r;
      }

      l.sort((a, b) {
        if ((a is Directory) != (b is Directory)) return a is Directory ? -1 : 1;
        return cmp(a, b);
      });
      setState(() {
        items = l;
        counts = {};
      });
      _loadCounts(l);
    } catch (_) {
      setState(() {
        items = [];
        counts = {};
      });
    }
  }

  bool _passFilter(FileSystemEntity e) {
    if (filter == 'all') return true;
    if (filter == 'folders') return e is Directory;
    if (e is! File) return false;
    final c = catOf(e.path);
    switch (filter) {
      case 'images':
        return c == Cat.images;
      case 'video':
        return c == Cat.video;
      case 'audio':
        return c == Cat.audio;
      case 'docs':
        return c == Cat.docs;
      case 'apps':
        return c == Cat.apps;
    }
    return true;
  }

  Future<void> _loadCounts(List<FileSystemEntity> l) async {
    final gen = ++_countGen;
    var n = 0;
    for (final e in l) {
      if (e is! Directory) continue;
      var c = 0;
      try {
        c = await e.list().where(_visible).length;
      } catch (_) {}
      if (!mounted || gen != _countGen) return;
      counts[e.path] = c;
      if (++n % 8 == 0) setState(() {});
    }
    if (mounted && gen == _countGen) setState(() {});
  }

  Future<void> _moveToSafe() async {
    await ensureSafeDir();
    var failed = 0;
    for (final p in selected.toList()) {
      try {
        await transfer(entityOf(p), safeDir.path, move: true);
      } catch (_) {
        failed++;
      }
    }
    if (!mounted) return;
    setState(selected.clear);
    _snack(failed > 0
        ? tr(context, 'تعذر إكمال بعض العناصر', 'Some items could not be completed')
        : tr(context, 'تم النقل إلى المجلد الآمن', 'Moved to the safe folder'));
    _refresh();
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  void _toggle(String p) => setState(() => selected.contains(p) ? selected.remove(p) : selected.add(p));

  Future<void> _openDir(Directory d) async {
    if (isRestricted(d.path)) {
      await openRestricted(context, d.path);
    } else {
      await Navigator.push(
          context, MaterialPageRoute(builder: (_) => BrowsePage(dir: d)));
    }
    if (mounted) _refresh();
  }

  Future<void> _deleteSelected() async {
    final list = selected.map(entityOf).toList();
    if (!trashEnabled.value) {
      final ok = await confirmDialog(context,
          tr(context, 'سيتم الحذف نهائيا. متابعة؟', 'This will be deleted permanently. Continue?'));
      if (!ok) return;
    }
    for (final e in list) {
      try {
        if (trashEnabled.value) {
          await moveToTrash(e);
        } else {
          await e.delete(recursive: true);
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(selected.clear);
    if (trashEnabled.value) {
      _snack(tr(context, 'تم النقل إلى سلة المحذوفات', 'Moved to recycle bin'));
    }
    _refresh();
  }

  Future<void> _transferSelected(bool move) async {
    final target = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => const FolderPickerPage()));
    if (target == null || !mounted) return;
    var failed = 0;
    for (final p in selected.toList()) {
      final e = entityOf(p);
      if (move && e.parent.path == target) continue;
      try {
        await transfer(e, target, move: move);
      } catch (_) {
        failed++;
      }
    }
    if (!mounted) return;
    setState(selected.clear);
    _snack(failed > 0
        ? tr(context, 'تعذر إكمال بعض العناصر', 'Some items could not be completed')
        : (move ? tr(context, 'تم النقل', 'Moved') : tr(context, 'تم النسخ', 'Copied')));
    _refresh();
  }

  Future<void> _zipSelected() async {
    final list = selected.toList();
    String base = 'Archive';
    if (list.length == 1) {
      base = baseName(list.first);
      if (!FileSystemEntity.isDirectorySync(list.first)) {
        base = base.replaceAll(RegExp(r'\.[^.]*$'), '');
      }
    }
    final dest = uniqueDest(widget.dir.path, '$base.zip');
    var ok = false;
    try {
      ok = (await _nativeCh.invokeMethod<bool>('zipCreate', {'paths': list, 'dest': dest})) ?? false;
    } catch (_) {}
    if (!mounted) return;
    setState(selected.clear);
    _snack(ok
        ? '${tr(context, 'تم إنشاء', 'Created')} ${baseName(dest)}'
        : tr(context, 'تعذر إنشاء ملف ZIP', 'Could not create the ZIP file'));
    _refresh();
  }

  Future<void> _shareSelected() async {
    final files = selected.where((p) => !FileSystemEntity.isDirectorySync(p)).toList();
    if (files.isEmpty) {
      _snack(tr(context, 'اضغط المجلدات أولا (ZIP) ثم شاركها', 'Compress folders (ZIP) first, then share'));
      return;
    }
    await Share.shareXFiles(files.map((p) => XFile(p)).toList());
  }

  Future<void> _rename(FileSystemEntity e) async {
    final c = TextEditingController(text: baseName(e.path));
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(ctx, 'إعادة تسمية', 'Rename')),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr(ctx, 'إلغاء', 'Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()), child: Text(tr(ctx, 'حفظ', 'Save'))),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      try {
        await e.rename('${e.parent.path}/$name');
      } catch (_) {
        if (mounted) _snack(tr(context, 'تعذر إعادة التسمية', 'Could not rename'));
      }
      if (mounted) setState(selected.clear);
      _refresh();
    }
  }

  Future<void> _details(FileSystemEntity e) async {
    final st = e.statSync();
    final isDir = e is Directory;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(baseName(e.path), maxLines: 2, overflow: TextOverflow.ellipsis),
        content: FutureBuilder<int>(
          future: isDir ? dirSize(e) : Future.value(st.size),
          builder: (c, s) => SelectableText(
              '${tr(ctx, 'المسار', 'Path')}: ${e.path}\n'
              '${tr(ctx, 'النوع', 'Type')}: ${isDir ? tr(ctx, 'مجلد', 'Folder') : (extOf(e.path).isEmpty ? '-' : extOf(e.path).toUpperCase())}\n'
              '${tr(ctx, 'الحجم', 'Size')}: ${s.hasData ? fmtSize(ctx, s.data!) : '...'}\n'
              '${tr(ctx, 'آخر تعديل', 'Modified')}: ${fmtDateTime(st.modified)}'),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr(ctx, 'إغلاق', 'Close')))],
      ),
    );
  }

  Future<void> _create(String kind) async {
    if (kind == 'zip') {
      _snack(tr(context, 'حدد الملفات بالضغط المطوّل ثم اختر ضغط (ZIP)',
          'Long-press to select files, then choose Zip'));
      return;
    }
    final defaults = {
      'folder': tr(context, 'مجلد جديد', 'New folder'),
      'txt': 'new.txt',
      'yml': 'config.yml',
      'file': 'file.txt',
    };
    final titles = {
      'folder': tr(context, 'مجلد جديد', 'New folder'),
      'txt': tr(context, 'ملف نصي جديد', 'New text file'),
      'yml': tr(context, 'ملف YAML جديد', 'New YAML file'),
      'file': tr(context, 'ملف جديد', 'New file'),
    };
    final c = TextEditingController(text: defaults[kind]);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titles[kind]!),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr(ctx, 'إلغاء', 'Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: Text(tr(ctx, 'إنشاء', 'Create'))),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    try {
      if (kind == 'folder') {
        await Directory(uniqueDest(widget.dir.path, name)).create();
      } else {
        final f = File(uniqueDest(widget.dir.path, name));
        await f.create();
        if (!mounted) return;
        await Navigator.push(context, MaterialPageRoute(builder: (_) => TextEditorPage(file: f)));
      }
    } catch (_) {
      if (mounted) _snack(tr(context, 'تعذر الإنشاء هنا', 'Could not create here'));
    }
    if (mounted) _refresh();
  }

  Future<void> _more(String a) async {
    if (selected.isEmpty) return;
    final first = entityOf(selected.first);
    if (a == 'all') {
      setState(() => selected.addAll(items.map((e) => e.path)));
    } else if (a == 'rename') {
      await _rename(first);
    } else if (a == 'details') {
      await _details(first);
    } else if (a == 'safe') {
      await _moveToSafe();
    } else if (a == 'fav') {
      toggleFavorite(first.path);
      setState(selected.clear);
      _snack(tr(context, 'تم تحديث المفضلة', 'Favorites updated'));
    }
  }

  List<Widget> _actions() {
    if (selecting) {
      return [
        IconButton(
            tooltip: tr(context, 'تحديد الكل', 'Select all'),
            icon: const Icon(Icons.select_all),
            onPressed: () => _more('all')),
      ];
    }
    return [
      PopupMenuButton<String>(
        tooltip: tr(context, 'تصفية', 'Filter'),
        icon: Icon(filter == 'all' ? Icons.filter_list : Icons.filter_alt),
        onSelected: (v) {
          filter = v;
          _refresh();
        },
        itemBuilder: (_) => [
          for (final e in {
            'all': tr(context, 'الكل', 'All'),
            'folders': tr(context, 'المجلدات', 'Folders'),
            'images': tr(context, 'الصور', 'Images'),
            'video': tr(context, 'الفيديو', 'Videos'),
            'audio': tr(context, 'الصوتيات', 'Audio'),
            'docs': tr(context, 'المستندات', 'Documents'),
            'apps': tr(context, 'التطبيقات', 'Apps'),
          }.entries)
            CheckedPopupMenuItem(value: e.key, checked: filter == e.key, child: Text(e.value)),
        ],
      ),
      IconButton(
        tooltip: tr(context, 'طريقة العرض', 'View'),
        icon: Icon(gridView ? Icons.view_list : Icons.grid_view),
        onPressed: () => setState(() => gridView = !gridView),
      ),
      PopupMenuButton<String>(
        tooltip: tr(context, 'فرز', 'Sort'),
        icon: const Icon(Icons.sort),
        onSelected: (v) {
          if (v == 'order') {
            asc = !asc;
          } else {
            sortBy = SortBy.values.firstWhere((s) => s.name == v);
          }
          _refresh();
        },
        itemBuilder: (_) => [
          CheckedPopupMenuItem(
              value: 'name', checked: sortBy == SortBy.name, child: Text(tr(context, 'الاسم', 'Name'))),
          CheckedPopupMenuItem(
              value: 'date', checked: sortBy == SortBy.date, child: Text(tr(context, 'التاريخ', 'Date'))),
          CheckedPopupMenuItem(
              value: 'size', checked: sortBy == SortBy.size, child: Text(tr(context, 'الحجم', 'Size'))),
          CheckedPopupMenuItem(
              value: 'type', checked: sortBy == SortBy.type, child: Text(tr(context, 'النوع', 'Type'))),
          const PopupMenuDivider(),
          PopupMenuItem(
              value: 'order',
              child: Text(asc
                  ? tr(context, 'ترتيب تنازلي', 'Descending')
                  : tr(context, 'ترتيب تصاعدي', 'Ascending'))),
        ],
      ),
      PopupMenuButton<String>(
        tooltip: tr(context, 'إنشاء', 'Create'),
        icon: const Icon(Icons.add),
        onSelected: _create,
        itemBuilder: (_) => [
          PopupMenuItem(value: 'folder', child: Text(tr(context, 'مجلد جديد', 'New folder'))),
          PopupMenuItem(value: 'txt', child: Text(tr(context, 'ملف نصي TXT', 'Text file (TXT)'))),
          PopupMenuItem(value: 'yml', child: Text(tr(context, 'ملف YAML (yml)', 'YAML file (yml)'))),
          PopupMenuItem(value: 'file', child: Text(tr(context, 'ملف بصيغة أخرى', 'File (any extension)'))),
          PopupMenuItem(value: 'zip', child: Text(tr(context, 'ملف ZIP', 'ZIP file'))),
        ],
      ),
    ];
  }

  Widget _bar() {
    final cs = Theme.of(context).colorScheme;
    final single = selected.length == 1;
    Widget act(IconData i, String label, VoidCallback f) => Expanded(
          child: InkWell(
            onTap: f,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(i),
                const SizedBox(height: 2),
                Text(label, style: const TextStyle(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ),
        );
    return Material(
      elevation: 8,
      color: cs.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Row(children: [
          act(Icons.drive_file_move_outlined, tr(context, 'نقل', 'Move'), () => _transferSelected(true)),
          act(Icons.copy_outlined, tr(context, 'نسخ', 'Copy'), () => _transferSelected(false)),
          act(Icons.folder_zip_outlined, tr(context, 'ضغط', 'Zip'), _zipSelected),
          act(Icons.share_outlined, tr(context, 'مشاركة', 'Share'), _shareSelected),
          act(Icons.delete_outline, tr(context, 'حذف', 'Delete'), _deleteSelected),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: _more,
            itemBuilder: (_) => [
              PopupMenuItem(value: 'all', child: Text(tr(context, 'تحديد الكل', 'Select all'))),
              if (single) PopupMenuItem(value: 'rename', child: Text(tr(context, 'إعادة تسمية', 'Rename'))),
              if (single) PopupMenuItem(value: 'details', child: Text(tr(context, 'التفاصيل', 'Details'))),
              if (single) PopupMenuItem(value: 'fav', child: Text(tr(context, 'المفضلة', 'Favorite'))),
              PopupMenuItem(value: 'safe', child: Text(tr(context, 'نقل إلى المجلد الآمن', 'Move to safe folder'))),
            ],
          ),
        ]),
      ),
    );
  }

  Widget _gridBody(ColorScheme cs) => GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 0.78),
        itemCount: items.length,
        itemBuilder: (_, i) {
          final e = items[i];
          final isSel = selected.contains(e.path);
          Widget visual;
          if (e is Directory) {
            final st = specialFolders[baseName(e.path).toLowerCase()];
            visual = Center(
                child: Icon(st?.icon ?? Icons.folder, size: 52, color: st?.color ?? const Color(0xFFF59E0B)));
          } else {
            final f = e as File;
            final cat = catOf(f.path);
            final info = cat == null ? null : catInfo[cat];
            final fallback = Center(
                child: Icon(info?.icon ?? Icons.insert_drive_file_outlined,
                    size: 40, color: info?.color ?? cs.onSurfaceVariant));
            if (cat == Cat.images) {
              visual = ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(f,
                    fit: BoxFit.cover, cacheWidth: 300, errorBuilder: (c, er, s) => fallback),
              );
            } else if (cat == Cat.video) {
              visual = NativeThumb(
                  key: ValueKey('gv${f.path}'), kind: 'videoThumb', path: f.path, fallback: fallback);
            } else if (extOf(f.path) == 'apk') {
              visual = NativeThumb(
                  key: ValueKey('ga${f.path}'),
                  kind: 'apkIcon',
                  path: f.path,
                  fit: BoxFit.contain,
                  fallback: fallback);
            } else {
              visual = fallback;
            }
          }
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: selecting
                ? () => _toggle(e.path)
                : () => e is Directory ? _openDir(e) : openFile(context, e as File),
            onLongPress: () => selecting ? _toggle(e.path) : setState(() => selected.add(e.path)),
            child: Container(
              decoration: BoxDecoration(
                color: isSel ? cs.primaryContainer : null,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(4),
              child: Column(children: [
                Expanded(
                  child: Stack(fit: StackFit.expand, children: [
                    visual,
                    if (selecting)
                      Positioned(
                        top: 2,
                        left: 2,
                        child: Icon(isSel ? Icons.check_circle : Icons.radio_button_unchecked,
                            color: isSel ? cs.primary : Colors.white70, size: 22),
                      ),
                  ]),
                ),
                const SizedBox(height: 4),
                Text(baseName(e.path),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12)),
              ]),
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final title = widget.title ??
        (widget.isRoot ? tr(context, 'التخزين الداخلي', 'Internal storage') : baseName(widget.dir.path));
    final dirs = items.whereType<Directory>().length;
    final files = items.length - dirs;
    final listBody = items.isEmpty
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
              final isSel = selected.contains(e.path);
              void onLong() => selecting ? _toggle(e.path) : setState(() => selected.add(e.path));
              if (e is File) {
                return FileTile(e,
                    selected: isSel,
                    selectMode: selecting,
                    onTap: selecting ? () => _toggle(e.path) : null,
                    onLongPress: onLong);
              }
              final st = specialFolders[baseName(e.path).toLowerCase()];
              final lead = CircleAvatar(
                  backgroundColor: st != null ? (st.bg ?? st.color.withAlpha(45)) : const Color(0xFFFEF2B4),
                  foregroundColor: st?.color ?? const Color(0xFFF59E0B),
                  child: Icon(st?.icon ?? Icons.folder_outlined));
              return GCard(
                elevation: 0,
                color: isSel ? cs.primaryContainer : null,
                margin: const EdgeInsets.symmetric(vertical: 4),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: ListTile(
                    leading: selecting
                        ? Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(isSel ? Icons.check_circle : Icons.radio_button_unchecked,
                                color: isSel ? cs.primary : cs.onSurfaceVariant),
                            const SizedBox(width: 8),
                            lead,
                          ])
                        : lead,
                    title: Text(baseName(e.path), maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(fmtDateTime(e.statSync().modified),
                        style: TextStyle(color: cs.onSurfaceVariant)),
                    trailing: counts.containsKey(e.path)
                        ? Text('${counts[e.path]} ${tr(context, 'عنصر', 'items')}',
                            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13))
                        : null,
                    onTap: selecting ? () => _toggle(e.path) : () => _openDir(Directory(e.path)),
                    onLongPress: onLong,
                  ),
                ),
              );
            },
          );
    final body = (gridView && items.isNotEmpty) ? _gridBody(cs) : listBody;
    Widget content;
    if (widget.isRoot) {
      content = Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
          child: Row(children: [
            if (selecting)
              IconButton(icon: const Icon(Icons.close), onPressed: () => setState(selected.clear)),
            Expanded(
              child: Text(selecting ? '${selected.length}' : title,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ),
            ..._actions(),
          ]),
        ),
        Expanded(child: body),
        if (selecting) _bar(),
      ]);
    } else {
      content = GScaffold(
        appBar: AppBar(
          title: Text(selecting ? '${selected.length}' : title),
          backgroundColor: Colors.transparent,
          leading: selecting
              ? IconButton(icon: const Icon(Icons.close), onPressed: () => setState(selected.clear))
              : null,
          actions: _actions(),
        ),
        body: body,
        bottomNavigationBar: selecting ? _bar() : null,
      );
    }
    return PopScope(
      canPop: !selecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) setState(selected.clear);
      },
      child: content,
    );
  }
}

Future<int> dirSize(Directory d) async {
  var t = 0;
  try {
    await for (final e in d.list(recursive: true, followLinks: false)) {
      if (e is File) {
        try {
          t += e.lengthSync();
        } catch (_) {}
      }
    }
  } catch (_) {}
  return t;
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
    return GScaffold(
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
    return GScaffold(
      appBar: AppBar(
        title: Text(baseName(widget.file.path), overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
              tooltip: tr(context, 'تعديل', 'Edit'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                await Navigator.push(
                    context, MaterialPageRoute(builder: (_) => TextEditorPage(file: widget.file)));
                _load();
              }),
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
    return GScaffold(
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

// ---------- عارض الصور ----------
class ImageViewerPage extends StatefulWidget {
  final File file;
  const ImageViewerPage({super.key, required this.file});
  @override
  State<ImageViewerPage> createState() => _ImageViewerPageState();
}

class _ImageViewerPageState extends State<ImageViewerPage> {
  late List<File> imgs;
  late PageController pc;
  int cur = 0;

  @override
  void initState() {
    super.initState();
    try {
      imgs = widget.file.parent
          .listSync()
          .whereType<File>()
          .where((f) => catOf(f.path) == Cat.images)
          .toList()
        ..sort((a, b) => baseName(a.path).toLowerCase().compareTo(baseName(b.path).toLowerCase()));
    } catch (_) {
      imgs = [widget.file];
    }
    cur = imgs.indexWhere((f) => f.path == widget.file.path);
    if (cur < 0) {
      imgs = [widget.file];
      cur = 0;
    }
    pc = PageController(initialPage: cur);
  }

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GScaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${baseName(imgs[cur].path)}  (${cur + 1}/${imgs.length})',
            style: const TextStyle(fontSize: 15), overflow: TextOverflow.ellipsis),
      ),
      body: PageView.builder(
        controller: pc,
        itemCount: imgs.length,
        onPageChanged: (i) => setState(() => cur = i),
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 6,
          child: Center(
            child: Image.file(
              imgs[i],
              fit: BoxFit.contain,
              errorBuilder: (c, e, s) => Text(tr(context, 'تعذر عرض الصورة', 'Cannot display this image'),
                  style: const TextStyle(color: Colors.white)),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- مشغّل الفيديو والصوت ----------
String fmtDur(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  return h > 0 ? '$h:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}' : '${two(d.inMinutes)}:${two(d.inSeconds % 60)}';
}

class MediaPlayerPage extends StatefulWidget {
  final File file;
  const MediaPlayerPage({super.key, required this.file});
  @override
  State<MediaPlayerPage> createState() => _MediaPlayerPageState();
}

class _MediaPlayerPageState extends State<MediaPlayerPage> {
  late final VideoPlayerController ctrl;
  bool failed = false;
  bool full = false;

  bool get isVideo => catOf(widget.file.path) == Cat.video;

  @override
  void initState() {
    super.initState();
    ctrl = VideoPlayerController.file(widget.file);
    ctrl.addListener(() {
      if (mounted) setState(() {});
    });
    ctrl.initialize().then((_) {
      if (mounted) {
        setState(() {});
        ctrl.play();
      }
    }).catchError((_) {
      if (mounted) setState(() => failed = true);
    });
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    ctrl.dispose();
    super.dispose();
  }

  Future<void> _toggleFull() async {
    final next = !full;
    if (next) {
      await SystemChrome.setPreferredOrientations(
          [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await SystemChrome.setPreferredOrientations([]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    if (mounted) setState(() => full = next);
  }

  Widget _controls(bool dark) {
    final v = ctrl.value;
    final col = dark ? Colors.white : null;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        VideoProgressIndicator(ctrl, allowScrubbing: true),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(fmtDur(v.position), style: TextStyle(color: col)),
          Row(children: [
            IconButton(
                color: col,
                icon: const Icon(Icons.replay_10),
                onPressed: () => ctrl.seekTo(v.position - const Duration(seconds: 10))),
            IconButton(
                color: col,
                iconSize: 44,
                icon: Icon(v.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill),
                onPressed: () => v.isPlaying ? ctrl.pause() : ctrl.play()),
            IconButton(
                color: col,
                icon: const Icon(Icons.forward_10),
                onPressed: () => ctrl.seekTo(v.position + const Duration(seconds: 10))),
          ]),
          Text(fmtDur(v.duration), style: TextStyle(color: col)),
        ]),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          PopupMenuButton<double>(
            icon: Icon(Icons.speed, color: col),
            tooltip: tr(context, 'السرعة', 'Speed'),
            onSelected: ctrl.setPlaybackSpeed,
            itemBuilder: (_) => [
              for (final s in const [0.5, 1.0, 1.5, 2.0]) PopupMenuItem(value: s, child: Text('${s}x')),
            ],
          ),
          if (isVideo)
            IconButton(
                icon: Icon(full ? Icons.fullscreen_exit : Icons.fullscreen, color: col),
                onPressed: _toggleFull),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final v = ctrl.value;
    Widget stage;
    if (failed) {
      stage = Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline, size: 48),
          const SizedBox(height: 12),
          Text(tr(context, 'تعذر تشغيل هذا الملف', 'This file cannot be played')),
          const SizedBox(height: 12),
          OutlinedButton(
              onPressed: () => OpenFilex.open(widget.file.path),
              child: Text(tr(context, 'فتح بتطبيق آخر', 'Open with another app'))),
        ]),
      );
    } else if (!v.isInitialized) {
      stage = const Center(child: CircularProgressIndicator());
    } else if (isVideo) {
      stage = Center(child: AspectRatio(aspectRatio: v.aspectRatio, child: VideoPlayer(ctrl)));
    } else {
      stage = Center(child: Icon(Icons.music_note, size: 120, color: cs.primary));
    }
    final dark = isVideo;
    final Widget body;
    if (full) {
      body = Stack(children: [
        stage,
        if (v.isInitialized)
          Positioned(
              left: 16,
              right: 16,
              bottom: 8,
              child: Container(color: Colors.black45, padding: const EdgeInsets.all(8), child: _controls(true))),
      ]);
    } else {
      body = Column(children: [
        Expanded(child: stage),
        if (v.isInitialized)
          Container(
            color: dark ? Colors.black : null,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SafeArea(top: false, child: _controls(dark)),
          ),
      ]);
    }
    return PopScope(
      canPop: !full,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _toggleFull();
      },
      child: GScaffold(
        backgroundColor: dark ? Colors.black : null,
        appBar: full
            ? null
            : AppBar(
                title: Text(baseName(widget.file.path), overflow: TextOverflow.ellipsis),
                backgroundColor: dark ? Colors.black : Colors.transparent,
                foregroundColor: dark ? Colors.white : null,
              ),
        body: body,
      ),
    );
  }
}

// ---------- عارض PDF ----------
final _pdfCache = <String, Uint8List>{};

class PdfViewerPage extends StatefulWidget {
  final File file;
  const PdfViewerPage({super.key, required this.file});
  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  int? pages;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final n = await _nativeCh.invokeMethod<int>('pdfInfo', {'path': widget.file.path});
      if (!mounted) return;
      setState(() {
        pages = n;
        failed = n == null || n < 0;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = pages;
    Widget body;
    if (failed) {
      body = Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr(context, 'تعذر قراءة ملف PDF', 'Could not read this PDF')),
          const SizedBox(height: 12),
          OutlinedButton(
              onPressed: () => OpenFilex.open(widget.file.path),
              child: Text(tr(context, 'فتح بتطبيق آخر', 'Open with another app'))),
        ]),
      );
    } else if (n == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = ListView.builder(
        cacheExtent: 1500,
        padding: const EdgeInsets.all(8),
        itemCount: n,
        itemBuilder: (_, i) => _PdfPage(path: widget.file.path, index: i),
      );
    }
    return GScaffold(
      appBar: AppBar(
        title: Text(n == null ? baseName(widget.file.path) : '${baseName(widget.file.path)} · $n',
            overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.transparent,
      ),
      body: body,
    );
  }
}

class _PdfPage extends StatefulWidget {
  final String path;
  final int index;
  const _PdfPage({required this.path, required this.index});
  @override
  State<_PdfPage> createState() => _PdfPageState();
}

class _PdfPageState extends State<_PdfPage> {
  late Future<Uint8List?> f;

  @override
  void initState() {
    super.initState();
    f = _render();
  }

  Future<Uint8List?> _render() async {
    final key = '${widget.path}#${widget.index}';
    final c = _pdfCache[key];
    if (c != null) return c;
    try {
      final b = await _nativeCh.invokeMethod<Uint8List>(
          'pdfPage', {'path': widget.path, 'index': widget.index, 'width': 1080});
      if (b != null) {
        if (_pdfCache.length > 14) _pdfCache.remove(_pdfCache.keys.first);
        _pdfCache[key] = b;
      }
      return b;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: FutureBuilder<Uint8List?>(
          future: f,
          builder: (c, s) {
            final d = s.data;
            if (d != null) return Image.memory(d, fit: BoxFit.fitWidth, gaplessPlayback: true);
            if (s.connectionState == ConnectionState.done) {
              return const AspectRatio(aspectRatio: 0.7, child: Center(child: Icon(Icons.broken_image_outlined)));
            }
            return const AspectRatio(aspectRatio: 0.7, child: Center(child: CircularProgressIndicator()));
          },
        ),
      );
}

// ---------- صفحة التطبيق (APK) ----------
class ApkPage extends StatefulWidget {
  final File file;
  const ApkPage({super.key, required this.file});
  @override
  State<ApkPage> createState() => _ApkPageState();
}

class _ApkPageState extends State<ApkPage> {
  Map<dynamic, dynamic>? info;

  @override
  void initState() {
    super.initState();
    _nativeCh.invokeMethod<Map>('apkInfo', {'path': widget.file.path}).then((m) {
      if (mounted) setState(() => info = m);
    }).catchError((_) {});
  }

  Future<void> _install() async {
    final st = await Permission.requestInstallPackages.request();
    if (!mounted) return;
    if (!st.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(context, 'اسمح للتطبيق بتثبيت التطبيقات من الإعدادات',
              'Allow this app to install apps in Settings'))));
      await openAppSettings();
      return;
    }
    await OpenFilex.open(widget.file.path, type: 'application/vnd.android.package-archive');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final i = info;
    final size = widget.file.lengthSync();
    return GScaffold(
      appBar: AppBar(title: Text(baseName(widget.file.path)), backgroundColor: Colors.transparent),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              width: 96,
              height: 96,
              child: NativeThumb(
                  kind: 'apkIcon',
                  path: widget.file.path,
                  size: 96,
                  fit: BoxFit.contain,
                  fallback: const Icon(Icons.android, size: 80)),
            ),
            const SizedBox(height: 16),
            Text(i?['label']?.toString() ?? baseName(widget.file.path),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center),
            const SizedBox(height: 4),
            if (i != null)
              Text('${i['pkg']}  ·  v${i['ver']}', style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 4),
            Text(fmtSize(context, size), style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _install,
              icon: const Icon(Icons.install_mobile),
              label: Text(tr(context, 'تثبيت التطبيق', 'Install app')),
            ),
          ]),
        ),
      ),
    );
  }
}

// ---------- صفحة تفاصيل لأي ملف آخر ----------
class FileInfoPage extends StatelessWidget {
  final File file;
  const FileInfoPage({super.key, required this.file});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final st = file.statSync();
    final e = extOf(file.path);
    return GScaffold(
      appBar: AppBar(title: Text(baseName(file.path)), backgroundColor: Colors.transparent),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Icon(Icons.insert_drive_file_outlined, size: 72),
        const SizedBox(height: 16),
        Text(baseName(file.path),
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        SelectableText(
            '${tr(context, 'المسار', 'Path')}: ${file.path}\n'
            '${tr(context, 'النوع', 'Type')}: ${e.isEmpty ? '-' : e.toUpperCase()}\n'
            '${tr(context, 'الحجم', 'Size')}: ${fmtSize(context, st.size)}\n'
            '${tr(context, 'آخر تعديل', 'Modified')}: ${fmtDateTime(st.modified)}',
            style: TextStyle(color: cs.onSurfaceVariant, height: 1.6)),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => TextViewerPage(file: file))),
          icon: const Icon(Icons.article_outlined),
          label: Text(tr(context, 'عرض كنص', 'View as text')),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => OpenFilex.open(file.path),
          icon: const Icon(Icons.open_in_new),
          label: Text(tr(context, 'فتح بتطبيق آخر', 'Open with another app')),
        ),
      ]),
    );
  }
}

// ---------- محرر النصوص ----------
class TextEditorPage extends StatefulWidget {
  final File file;
  const TextEditorPage({super.key, required this.file});
  @override
  State<TextEditorPage> createState() => _TextEditorPageState();
}

class _TextEditorPageState extends State<TextEditorPage> {
  static const limit = 3 * 1024 * 1024;
  final ctrl = TextEditingController();
  bool loading = true;
  bool tooBig = false;
  bool dirty = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final len = await widget.file.length();
      if (len > limit) {
        if (mounted) setState(() => tooBig = true);
      } else {
        ctrl.text = utf8.decode(await widget.file.readAsBytes(), allowMalformed: true);
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> _save() async {
    try {
      await widget.file.writeAsString(ctrl.text);
      if (!mounted) return;
      setState(() => dirty = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr(context, 'تم الحفظ', 'Saved'))));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr(context, 'تعذر الحفظ', 'Could not save'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final ok = await confirmDialog(
            context, tr(context, 'تجاهل التعديلات غير المحفوظة؟', 'Discard unsaved changes?'));
        if (ok && context.mounted) Navigator.pop(context);
      },
      child: GScaffold(
        appBar: AppBar(
          title: Text(baseName(widget.file.path), overflow: TextOverflow.ellipsis),
          backgroundColor: Colors.transparent,
          actions: [
            IconButton(
                tooltip: tr(context, 'حفظ', 'Save'),
                icon: const Icon(Icons.save_outlined),
                onPressed: dirty ? _save : null),
          ],
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : tooBig
                ? Center(child: Text(tr(context, 'الملف كبير جدا للتعديل', 'File is too large to edit')))
                : Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      controller: ctrl,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      keyboardType: TextInputType.multiline,
                      style: const TextStyle(fontSize: 15, fontFamily: 'monospace', height: 1.4),
                      decoration: const InputDecoration(border: InputBorder.none),
                      onChanged: (_) {
                        if (!dirty) setState(() => dirty = true);
                      },
                    ),
                  ),
      ),
    );
  }
}

// ---------- البحث ----------
class SearchPage extends StatefulWidget {
  final List<File> files;
  final List<String> dirs;
  const SearchPage({super.key, required this.files, required this.dirs});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  List<FileSystemEntity> results = [];
  String q = '';
  String chip = 'all';

  void _run() {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) {
      setState(() => results = []);
      return;
    }
    final out = <FileSystemEntity>[];
    if (chip == 'all' || chip == 'folders') {
      for (final d in widget.dirs) {
        if (baseName(d).toLowerCase().contains(s)) {
          out.add(Directory(d));
          if (out.length >= 100) break;
        }
      }
    }
    if (chip != 'folders') {
      final now = DateTime.now();
      for (final f in widget.files) {
        if (!baseName(f.path).toLowerCase().contains(s)) continue;
        final c = catOf(f.path);
        final ok = switch (chip) {
          'images' => c == Cat.images,
          'video' => c == Cat.video,
          'audio' => c == Cat.audio,
          'docs' => c == Cat.docs,
          'apps' => c == Cat.apps,
          'last7' => now.difference(f.lastModifiedSync()).inDays < 7,
          _ => true,
        };
        if (ok) out.add(f);
        if (out.length >= 300) break;
      }
    }
    setState(() => results = out);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final chips = <String, String>{
      'all': tr(context, 'الكل', 'All'),
      'images': tr(context, 'الصور', 'Images'),
      'video': tr(context, 'الفيديو', 'Videos'),
      'audio': tr(context, 'الصوتيات', 'Audio'),
      'docs': tr(context, 'المستندات', 'Documents'),
      'apps': tr(context, 'التطبيقات', 'Apps'),
      'folders': tr(context, 'المجلدات', 'Folders'),
      'last7': tr(context, 'آخر 7 أيام', 'Last 7 days'),
    };
    return GScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: TextField(
          autofocus: true,
          onChanged: (v) {
            q = v;
            _run();
          },
          decoration: InputDecoration(
              border: InputBorder.none, hintText: tr(context, 'ابحث عن ملف...', 'Search files...')),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final e in chips.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: chip == e.key,
                      onSelected: (_) {
                        chip = e.key;
                        _run();
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      body: q.trim().isEmpty
          ? Center(child: Icon(Icons.search, size: 64, color: cs.onSurfaceVariant))
          : results.isEmpty
              ? Center(child: Text(tr(context, 'لا توجد نتائج', 'No results')))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: results.length,
                  itemBuilder: (_, i) {
                    final e = results[i];
                    if (e is File) return FileTile(e);
                    return GCard(
                      elevation: 0,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: ListTile(
                          leading: const CircleAvatar(
                              backgroundColor: Color(0xFFFEF2B4),
                              foregroundColor: Color(0xFFF59E0B),
                              child: Icon(Icons.folder_outlined)),
                          title: Text(baseName(e.path), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(e.path,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                          onTap: () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => BrowsePage(dir: Directory(e.path)))),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

// ---------- المفضلة ----------
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GScaffold(
      appBar: AppBar(
          title: Text(tr(context, 'المفضلة', 'Favorites')), backgroundColor: Colors.transparent),
      body: ValueListenableBuilder<Set<String>>(
        valueListenable: favorites,
        builder: (context, set, _) {
          final list = set.where((p) => FileSystemEntity.typeSync(p) != FileSystemEntityType.notFound).toList();
          if (list.isEmpty) {
            return Center(child: Text(tr(context, 'لا توجد عناصر مفضلة', 'No favorites yet')));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final p = list[i];
              final isDir = FileSystemEntity.isDirectorySync(p);
              return GCard(
                elevation: 0,
                margin: const EdgeInsets.symmetric(vertical: 4),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  leading: Icon(isDir ? Icons.folder_outlined : Icons.insert_drive_file_outlined),
                  title: Text(baseName(p), maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(p, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(
                      icon: const Icon(Icons.star), onPressed: () => toggleFavorite(p)),
                  onTap: () => isDir
                      ? Navigator.push(
                          context, MaterialPageRoute(builder: (_) => BrowsePage(dir: Directory(p))))
                      : openFile(context, File(p)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ---------- تحليل التخزين ----------
class AnalyzePage extends StatelessWidget {
  final Map<String, int> sizes;
  const AnalyzePage({super.key, required this.sizes});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final totals = <Cat?, int>{};
    final lists = <Cat?, List<File>>{};
    sizes.forEach((p, s) {
      final c = catOf(p);
      totals[c] = (totals[c] ?? 0) + s;
      (lists[c] ??= []).add(File(p));
    });
    final all = totals.values.fold<int>(0, (a, b) => a + b);
    final keys = totals.keys.toList()..sort((a, b) => totals[b]!.compareTo(totals[a]!));
    return GScaffold(
      appBar: AppBar(
          title: Text(tr(context, 'تحليل التخزين', 'Analyze storage')),
          backgroundColor: Colors.transparent),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('${tr(context, 'إجمالي الملفات', 'Total files')}: ${fmtSize(context, all)}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        for (final k in keys)
          Builder(builder: (context) {
            final info = k == null ? null : catInfo[k];
            final frac = all == 0 ? 0.0 : totals[k]! / all;
            return GCard(
              elevation: 0,
              margin: const EdgeInsets.symmetric(vertical: 4),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: CircleAvatar(
                    backgroundColor: info?.bg ?? const Color(0xFFE3E6EB),
                    foregroundColor: info?.color ?? const Color(0xFF5B6270),
                    child: Icon(info?.icon ?? Icons.insert_drive_file_outlined)),
                title: Text(info?.name(context) ?? tr(context, 'أخرى', 'Other')),
                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${fmtSize(context, totals[k]!)} · ${(frac * 100).toStringAsFixed(1)}%',
                      style: TextStyle(color: cs.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(value: frac, minHeight: 6, borderRadius: BorderRadius.circular(3)),
                ]),
                onTap: () {
                  final l = [...lists[k]!]..sort((a, b) => (sizes[b.path] ?? 0).compareTo(sizes[a.path] ?? 0));
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => FileListPage(info?.name(context) ?? tr(context, 'أخرى', 'Other'), l)));
                },
              ),
            );
          }),
      ]),
    );
  }
}

// ---------- Shizuku ----------
Future<Map<String, dynamic>> shExec(String cmd) async {
  try {
    final r = await _nativeCh.invokeMethod<Map>('shizukuExec', {'cmd': cmd});
    return {'code': r?['code'] ?? -1, 'out': (r?['out'] ?? '').toString()};
  } catch (e) {
    return {'code': -1, 'out': '$e'};
  }
}

class ShEntry {
  final String name;
  final bool isDir;
  final int size;
  final DateTime mod;
  ShEntry(this.name, this.isDir, this.size, this.mod);
}

class ShizukuTile extends StatefulWidget {
  const ShizukuTile({super.key});
  @override
  State<ShizukuTile> createState() => _ShizukuTileState();
}

class _ShizukuTileState extends State<ShizukuTile> {
  int st = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final s = await shizukuStatus();
    if (mounted) setState(() => st = s);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = st == 0
        ? tr(context, 'غير مشغّل', 'Not running')
        : st == 1
            ? tr(context, 'يعمل، ويحتاج إلى إذن', 'Running, permission needed')
            : tr(context, 'متصل: يمكن فتح Android/data و obb', 'Connected: Android/data and obb available');
    return GCard(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
      leading: const Icon(Icons.security),
      title: const Text('Shizuku', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      subtitle: Text(text, style: TextStyle(color: cs.onSurfaceVariant)),
      trailing: st == 2
          ? IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh)
          : TextButton(
              onPressed: () async {
                if (st == 1) {
                  await _nativeCh.invokeMethod('shizukuRequest');
                } else {
                  await _nativeCh.invokeMethod('openShizuku');
                }
                await Future<void>.delayed(const Duration(seconds: 2));
                _refresh();
              },
              child: Text(st == 1 ? tr(context, 'منح الإذن', 'Grant') : tr(context, 'فتح', 'Open'))),
    ));
  }
}

class ShizukuBrowsePage extends StatefulWidget {
  final String path;
  const ShizukuBrowsePage({super.key, required this.path});
  @override
  State<ShizukuBrowsePage> createState() => _ShizukuBrowsePageState();
}

class _ShizukuBrowsePageState extends State<ShizukuBrowsePage> {
  List<ShEntry>? entries;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await shExec('cd ${shq(widget.path)} && ' +
        r'''for f in ./* ./.[!.]*; do [ -e "$f" ] && stat -c '%F|%s|%Y|%n' "$f"; done''');
    if (!mounted) return;
    final out = r['out'] as String;
    final list = <ShEntry>[];
    for (final line in out.split('\n')) {
      final p = line.split('|');
      if (p.length < 4) continue;
      var name = p.sublist(3).join('|');
      if (name.startsWith('./')) name = name.substring(2);
      list.add(ShEntry(name, p[0].startsWith('directory'), int.tryParse(p[1]) ?? 0,
          DateTime.fromMillisecondsSinceEpoch((int.tryParse(p[2]) ?? 0) * 1000)));
    }
    list.sort((a, b) {
      if (a.isDir != b.isDir) return a.isDir ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    setState(() {
      entries = list;
      error = (r['code'] != 0 && list.isEmpty) ? out : null;
    });
  }

  String _full(ShEntry e) => '${widget.path}/${e.name}';

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _openEntry(ShEntry e) async {
    if (e.isDir) {
      await Navigator.push(
          context, MaterialPageRoute(builder: (_) => ShizukuBrowsePage(path: _full(e))));
      return;
    }
    final tmp = '$rootPath/.AL_tmp';
    final r = await shExec('mkdir -p ${shq(tmp)} && cp -f ${shq(_full(e))} ${shq('$tmp/${e.name}')}');
    if (!mounted) return;
    if (r['code'] != 0) {
      _snack(tr(context, 'تعذر فتح الملف', 'Could not open the file'));
      return;
    }
    openFile(context, File('$tmp/${e.name}'));
  }

  Future<void> _menu(ShEntry e) async {
    final a = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: Text(tr(ctx, 'نسخ إلى...', 'Copy to...')),
              onTap: () => Navigator.pop(ctx, 'copy')),
          ListTile(
              leading: const Icon(Icons.drive_file_move_outlined),
              title: Text(tr(ctx, 'نقل إلى...', 'Move to...')),
              onTap: () => Navigator.pop(ctx, 'move')),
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
    if (a == null || !mounted) return;
    Map<String, dynamic>? r;
    if (a == 'copy' || a == 'move') {
      final target = await Navigator.push<String>(
          context, MaterialPageRoute(builder: (_) => const FolderPickerPage()));
      if (target == null) return;
      final dest = uniqueDest(target, e.name);
      r = await shExec(a == 'copy'
          ? 'cp -r ${shq(_full(e))} ${shq(dest)}'
          : 'cp -r ${shq(_full(e))} ${shq(dest)} && rm -rf ${shq(_full(e))}');
    } else if (a == 'delete') {
      final ok = await confirmDialog(
          context, tr(context, 'سيتم الحذف نهائيا. متابعة؟', 'This will be deleted permanently. Continue?'));
      if (!ok) return;
      r = await shExec('rm -rf ${shq(_full(e))}');
    } else if (a == 'rename') {
      final c = TextEditingController(text: e.name);
      if (!mounted) return;
      final name = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr(ctx, 'إعادة تسمية', 'Rename')),
          content: TextField(controller: c, autofocus: true),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr(ctx, 'إلغاء', 'Cancel'))),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, c.text.trim()), child: Text(tr(ctx, 'حفظ', 'Save'))),
          ],
        ),
      );
      if (name == null || name.isEmpty) return;
      r = await shExec('mv ${shq(_full(e))} ${shq('${widget.path}/$name')}');
    }
    if (!mounted) return;
    _snack(r != null && r['code'] == 0
        ? tr(context, 'تمت العملية', 'Done')
        : tr(context, 'تعذر إكمال العملية', 'Could not complete the operation'));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final list = entries;
    Widget body;
    if (list == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (error != null) {
      body = Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(error!)));
    } else if (list.isEmpty) {
      body = Center(child: Text(tr(context, 'المجلد فارغ', 'Folder is empty')));
    } else {
      body = ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        itemBuilder: (_, i) {
          final e = list[i];
          return GCard(
            elevation: 0,
            margin: const EdgeInsets.symmetric(vertical: 4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ListTile(
                leading: CircleAvatar(
                    backgroundColor: e.isDir ? const Color(0xFFFEF2B4) : const Color(0xFFE3E6EB),
                    foregroundColor: e.isDir ? const Color(0xFFF59E0B) : const Color(0xFF5B6270),
                    child: Icon(e.isDir ? Icons.folder_outlined : Icons.insert_drive_file_outlined)),
                title: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(fmtDateTime(e.mod), style: TextStyle(color: cs.onSurfaceVariant)),
                trailing: e.isDir
                    ? null
                    : Text(fmtSize(context, e.size),
                        style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
                onTap: () => _openEntry(e),
                onLongPress: () => _menu(e),
              ),
            ),
          );
        },
      );
    }
    return GScaffold(
      appBar: AppBar(
        title: Text(baseName(widget.path)),
        backgroundColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(20),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('Shizuku · ${widget.path}',
                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
        ),
      ),
      body: body,
    );
  }
}

// ---------- فهرسة سريعة (تعمل في خيط منفصل) ----------
class ScanResult {
  final List<String> files;
  final List<String> dirs;
  final List<int> sizes;
  final List<int> mods;
  ScanResult(this.files, this.dirs, this.sizes, this.mods);
}

ScanResult scanIndexSync(String root) {
  final files = <String>[];
  final dirs = <String>[];
  final sizes = <int>[];
  final mods = <int>[];
  void walk(Directory d) {
    try {
      for (final e in d.listSync(followLinks: false)) {
        final name = baseName(e.path);
        if (e is Directory) {
          if (!name.startsWith('.') && name != 'Android') {
            dirs.add(e.path);
            walk(e);
          }
        } else if (e is File) {
          try {
            final st = e.statSync();
            files.add(e.path);
            sizes.add(st.size);
            mods.add(st.modified.millisecondsSinceEpoch);
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  walk(Directory(root));
  return ScanResult(files, dirs, sizes, mods);
}

// ---------- التطبيقات المثبتة ----------
class AppInfo {
  final String label;
  final String pkg;
  final String apk;
  final int size;
  final bool sys;
  AppInfo(this.label, this.pkg, this.apk, this.size, this.sys);
}

class AppsPage extends StatefulWidget {
  const AppsPage({super.key});
  @override
  State<AppsPage> createState() => _AppsPageState();
}

class _AppsPageState extends State<AppsPage> {
  List<AppInfo>? apps;
  bool showSystem = false;
  String q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _nativeCh.invokeMethod<List<dynamic>>('installedApps');
      final l = (r ?? []).map((e) {
        final m = e as Map;
        return AppInfo('${m['label']}', '${m['pkg']}', '${m['apk']}',
            (m['size'] as num?)?.toInt() ?? 0, m['sys'] == true);
      }).toList()
        ..sort((a, b) => b.size.compareTo(a.size));
      if (mounted) setState(() => apps = l);
    } catch (_) {
      if (mounted) setState(() => apps = []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final list = apps
        ?.where((a) =>
            (showSystem || !a.sys) &&
            (q.isEmpty || a.label.toLowerCase().contains(q) || a.pkg.toLowerCase().contains(q)))
        .toList();
    return GScaffold(
      appBar: AppBar(
        title: Text(
            '${tr(context, 'التطبيقات المثبتة', 'Installed apps')}${list == null ? '' : ' · ${list.length}'}'),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
              tooltip: tr(context, 'تطبيقات النظام', 'System apps'),
              icon: Icon(showSystem ? Icons.visibility : Icons.visibility_off_outlined),
              onPressed: () => setState(() => showSystem = !showSystem)),
        ],
      ),
      body: list == null
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: tr(context, 'ابحث عن تطبيق...', 'Search apps...'),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                    isDense: true,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final a = list[i];
                    return GCard(
                      elevation: 0,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: ListTile(
                          leading: SizedBox(
                            width: 44,
                            height: 44,
                            child: NativeThumb(
                                key: ValueKey('app${a.pkg}'),
                                kind: 'appIcon',
                                path: a.pkg,
                                size: 44,
                                fit: BoxFit.contain,
                                fallback: const Icon(Icons.android, size: 36)),
                          ),
                          title: Text(a.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(a.pkg,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                          trailing: Text(fmtSize(context, a.size),
                              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => AppDetailsPage(app: a))),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ]),
    );
  }
}

class AppDetailsPage extends StatelessWidget {
  final AppInfo app;
  const AppDetailsPage({super.key, required this.app});

  Future<void> _backup(BuildContext context) async {
    final dir = Directory('$rootPath/Download/AL_apps');
    var ok = false;
    try {
      await dir.create(recursive: true);
      final safe = app.label.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      await File(app.apk).copy(uniqueDest(dir.path, '${safe}_${app.pkg}.apk'));
      ok = true;
    } catch (_) {}
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? '${tr(context, 'تم الحفظ في', 'Saved to')} ${dir.path}'
            : tr(context, 'تعذر حفظ نسخة APK', 'Could not back up the APK'))));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GScaffold(
      appBar: AppBar(title: Text(app.label), backgroundColor: Colors.transparent),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        Center(
          child: SizedBox(
            width: 96,
            height: 96,
            child: NativeThumb(
                kind: 'appIcon',
                path: app.pkg,
                size: 96,
                fit: BoxFit.contain,
                fallback: const Icon(Icons.android, size: 80)),
          ),
        ),
        const SizedBox(height: 12),
        Text(app.label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(app.pkg, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
        Text(fmtSize(context, app.size),
            textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () => _nativeCh.invokeMethod('launchApp', {'path': app.pkg}),
          icon: const Icon(Icons.open_in_new),
          label: Text(tr(context, 'فتح التطبيق', 'Open app')),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _nativeCh.invokeMethod('appSettings', {'path': app.pkg}),
          icon: const Icon(Icons.info_outline),
          label: Text(tr(context, 'معلومات التطبيق', 'App info')),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _backup(context),
          icon: const Icon(Icons.save_alt),
          label: Text(tr(context, 'حفظ نسخة APK', 'Back up APK')),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _nativeCh.invokeMethod('uninstallApp', {'path': app.pkg}),
          icon: const Icon(Icons.delete_outline),
          label: Text(tr(context, 'إلغاء التثبيت', 'Uninstall')),
        ),
      ]),
    );
  }
}

// ---------- عارض مستندات Office (نص فقط) ----------
final _rtlChars = RegExp(r'[\u0590-\u08FF]');

Future<String?> zipText(String path, String name) async {
  try {
    final b = await _nativeCh.invokeMethod<Uint8List>('zipEntry', {'path': path, 'name': name});
    return b == null ? null : utf8.decode(b, allowMalformed: true);
  } catch (_) {
    return null;
  }
}

String xmlText(String s) => s
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&amp;', '&');

class OfficeViewerPage extends StatefulWidget {
  final File file;
  const OfficeViewerPage({super.key, required this.file});
  @override
  State<OfficeViewerPage> createState() => _OfficeViewerPageState();
}

class _OfficeViewerPageState extends State<OfficeViewerPage> {
  List<String>? lines;

  @override
  void initState() {
    super.initState();
    _load();
  }

  int _num(String n) => int.tryParse(RegExp(r'(\d+)\.xml$').firstMatch(n)?.group(1) ?? '') ?? 0;

  Future<List<String>> _entries() async {
    final r = await _nativeCh.invokeMethod<List<dynamic>>('zipList', {'path': widget.file.path});
    return (r ?? []).map((e) => '${(e as Map)['name']}').toList();
  }

  Future<List<String>> _docx() async {
    final x = await zipText(widget.file.path, 'word/document.xml');
    if (x == null) return [];
    final t = x
        .replaceAll(RegExp(r'<w:tab\s*/>'), '\t')
        .replaceAll(RegExp(r'<w:br\s*/>'), '\n')
        .replaceAll('</w:p>', '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '');
    return xmlText(t).split('\n');
  }

  Future<List<String>> _pptx() async {
    final names = (await _entries())
        .where((n) => RegExp(r'^ppt/slides/slide\d+\.xml$').hasMatch(n))
        .toList()
      ..sort((a, b) => _num(a).compareTo(_num(b)));
    final out = <String>[];
    var i = 0;
    for (final n in names) {
      final x = await zipText(widget.file.path, n);
      if (x == null) continue;
      out.add('— ${tr(context, 'شريحة', 'Slide')} ${++i} —');
      for (final p in RegExp(r'<a:p[ >](.*?)</a:p>', dotAll: true).allMatches(x)) {
        final t = RegExp(r'<a:t[^>]*>(.*?)</a:t>', dotAll: true)
            .allMatches(p.group(1)!)
            .map((m) => m.group(1)!)
            .join();
        if (t.trim().isNotEmpty) out.add(xmlText(t));
      }
      out.add('');
    }
    return out;
  }

  Future<List<String>> _xlsx() async {
    final shared = <String>[];
    final ss = await zipText(widget.file.path, 'xl/sharedStrings.xml');
    if (ss != null) {
      for (final m in RegExp(r'<si>(.*?)</si>', dotAll: true).allMatches(ss)) {
        final t = RegExp(r'<t[^>]*>(.*?)</t>', dotAll: true)
            .allMatches(m.group(1)!)
            .map((x) => x.group(1)!)
            .join();
        shared.add(xmlText(t));
      }
    }
    final sheets = (await _entries())
        .where((n) => RegExp(r'^xl/worksheets/sheet\d+\.xml$').hasMatch(n))
        .toList()
      ..sort((a, b) => _num(a).compareTo(_num(b)));
    final out = <String>[];
    for (var si = 0; si < sheets.length && si < 5; si++) {
      final xml = await zipText(widget.file.path, sheets[si]);
      if (xml == null) continue;
      out.add('— ${tr(context, 'ورقة', 'Sheet')} ${si + 1} —');
      var rows = 0;
      for (final r in RegExp(r'<row[^>]*>(.*?)</row>', dotAll: true).allMatches(xml)) {
        if (++rows > 2000) break;
        final cells = <int, String>{};
        for (final c in RegExp(r'<c\s([^>]*?)(?:/>|>(.*?)</c>)', dotAll: true).allMatches(r.group(1)!)) {
          final attrs = c.group(1)!;
          final body = c.group(2) ?? '';
          final ref = RegExp(r'r="([A-Z]+)\d+"').firstMatch(attrs)?.group(1) ?? 'A';
          var col = 0;
          for (final ch in ref.codeUnits) {
            col = col * 26 + (ch - 64);
          }
          var val = '';
          if (attrs.contains('t="inlineStr"')) {
            val = xmlText(RegExp(r'<t[^>]*>(.*?)</t>', dotAll: true)
                .allMatches(body)
                .map((x) => x.group(1)!)
                .join());
          } else {
            final v = RegExp(r'<v>(.*?)</v>', dotAll: true).firstMatch(body)?.group(1) ?? '';
            val = attrs.contains('t="s"')
                ? (shared.elementAtOrNull(int.tryParse(v) ?? -1) ?? '')
                : xmlText(v);
          }
          cells[col] = val;
        }
        if (cells.isEmpty) continue;
        final maxCol = cells.keys.reduce((a, b) => a > b ? a : b);
        out.add([for (var i = 1; i <= maxCol; i++) cells[i] ?? ''].join(' | '));
      }
      out.add('');
    }
    return out;
  }

  Future<void> _load() async {
    List<String> l = [];
    try {
      final e = extOf(widget.file.path);
      l = e == 'docx' ? await _docx() : (e == 'pptx' ? await _pptx() : await _xlsx());
    } catch (_) {}
    if (mounted) setState(() => lines = l);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = lines;
    return GScaffold(
      appBar: AppBar(
        title: Text(baseName(widget.file.path), overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.transparent,
      ),
      body: l == null
          ? const Center(child: CircularProgressIndicator())
          : l.isEmpty
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(tr(context, 'تعذر قراءة المستند', 'Could not read the document')),
                  const SizedBox(height: 12),
                  OutlinedButton(
                      onPressed: () => OpenFilex.open(widget.file.path),
                      child: Text(tr(context, 'فتح بتطبيق آخر', 'Open with another app'))),
                ]))
              : Column(children: [
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(tr(context, 'عرض النص فقط، بدون التنسيق والصور', 'Text only, without formatting and images'),
                        style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                  ),
                  Expanded(
                    child: SelectionArea(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: l.length,
                        itemBuilder: (_, i) => Text(
                          l[i].isEmpty ? ' ' : l[i],
                          textDirection: _rtlChars.hasMatch(l[i]) ? TextDirection.rtl : TextDirection.ltr,
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        ),
                      ),
                    ),
                  ),
                ]),
    );
  }
}

// ---------- المجلد الآمن (رمز PIN) ----------
final safeDir = Directory('$rootPath/.AL_safe');

String hashPin(String pin, String salt) {
  var h = 1469598103934665603;
  for (var r = 0; r < 2000; r++) {
    for (final b in utf8.encode('$salt$pin$r')) {
      h = (h ^ b) * 1099511628211;
    }
  }
  return h.toRadixString(16);
}

Future<void> ensureSafeDir() async {
  try {
    await safeDir.create(recursive: true);
    await File('${safeDir.path}/.nomedia').create();
  } catch (_) {}
}

class SafeGatePage extends StatefulWidget {
  const SafeGatePage({super.key});
  @override
  State<SafeGatePage> createState() => _SafeGatePageState();
}

class _SafeGatePageState extends State<SafeGatePage> {
  final pin1 = TextEditingController();
  final pin2 = TextEditingController();
  String? record;
  bool loading = true;
  String? error;

  Future<File> _f() async => File('${(await getApplicationSupportDirectory()).path}/safe.txt');

  @override
  void initState() {
    super.initState();
    _f().then((f) async {
      if (await f.exists()) {
        final t = (await f.readAsString()).trim();
        if (t.contains(':')) record = t;
      }
      if (mounted) setState(() => loading = false);
    });
  }

  @override
  void dispose() {
    pin1.dispose();
    pin2.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final p = pin1.text.trim();
    final rec = record;
    if (rec == null) {
      if (p.length < 4) {
        setState(() => error = tr(context, 'الرمز 4 أرقام على الأقل', 'PIN must be at least 4 digits'));
        return;
      }
      if (p != pin2.text.trim()) {
        setState(() => error = tr(context, 'الرمزان غير متطابقين', 'PINs do not match'));
        return;
      }
      final salt = DateTime.now().microsecondsSinceEpoch.toString();
      await (await _f()).writeAsString('$salt:${hashPin(p, salt)}');
    } else {
      final parts = rec.split(':');
      if (hashPin(p, parts[0]) != parts[1]) {
        setState(() => error = tr(context, 'الرمز غير صحيح', 'Wrong PIN'));
        return;
      }
    }
    await ensureSafeDir();
    if (!mounted) return;
    Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => BrowsePage(dir: safeDir, title: tr(context, 'المجلد الآمن', 'Safe folder'))));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GScaffold(
      appBar: AppBar(
          title: Text(tr(context, 'المجلد الآمن', 'Safe folder')), backgroundColor: Colors.transparent),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(24), children: [
              const Icon(Icons.lock_outline, size: 64),
              const SizedBox(height: 16),
              Text(
                  record == null
                      ? tr(context, 'أنشئ رمزا سريا لحماية ملفاتك', 'Create a PIN to protect your files')
                      : tr(context, 'أدخل الرمز السري', 'Enter your PIN'),
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              TextField(
                controller: pin1,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 8,
                decoration: InputDecoration(
                    border: const OutlineInputBorder(), labelText: tr(context, 'الرمز', 'PIN')),
              ),
              if (record == null)
                TextField(
                  controller: pin2,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 8,
                  decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      labelText: tr(context, 'تأكيد الرمز', 'Confirm PIN')),
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error!, style: TextStyle(color: cs.error)),
                ),
              const SizedBox(height: 16),
              FilledButton(onPressed: _submit, child: Text(tr(context, 'متابعة', 'Continue'))),
              const SizedBox(height: 16),
              Text(
                  tr(context, 'تنبيه: الحماية بالرمز فقط وليست تشفيرا، ولا يمكن استعادة الرمز إذا نسيته.',
                      'Note: this is PIN protection only, not encryption, and a forgotten PIN cannot be recovered.'),
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                  textAlign: TextAlign.center),
            ]),
    );
  }
}

// ---------- التصميم الزجاجي الأزرق ----------
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(child: CustomPaint(painter: _BgPainter(dark), size: Size.infinite));
  }
}

class _BgPainter extends CustomPainter {
  final bool dark;
  _BgPainter(this.dark);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final rect = Offset.zero & s;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF0058D2), Color(0xFF00389C), Color(0xFF001B52), Color(0xFF00122F)]
              : const [Color(0xFFDCEBFF), Color(0xFFEAF3FF), Color(0xFFF3F8FF), Color(0xFFF7FAFF)],
          stops: const [0, .22, .5, 1],
        ).createShader(rect),
    );
    final p1 = Path()
      ..moveTo(0, 0)
      ..lineTo(w * .62, 0)
      ..cubicTo(w * .46, h * .07, w * .22, h * .12, 0, h * .15)
      ..close();
    canvas.drawPath(
      p1,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF00B3FF), Color(0xFF0064E0)]
              : const [Color(0xFF9CD2FF), Color(0xFFCFE5FF)],
        ).createShader(rect),
    );
    final p2 = Path()
      ..moveTo(0, h * .15)
      ..cubicTo(w * .22, h * .12, w * .46, h * .07, w * .62, 0)
      ..lineTo(w * .86, 0)
      ..cubicTo(w * .62, h * .10, w * .30, h * .19, 0, h * .24)
      ..close();
    canvas.drawPath(p2, Paint()..color = dark ? const Color(0x2200A6FF) : const Color(0x33FFFFFF));
    final p3 = Path()
      ..moveTo(w, h * .74)
      ..cubicTo(w * .86, h * .80, w * .72, h * .85, w * .52, h * .91)
      ..lineTo(w, h * .91)
      ..close();
    canvas.drawPath(
      p3,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomRight,
          end: Alignment.topLeft,
          colors: dark
              ? const [Color(0xCC00A8FF), Color(0x0000A8FF)]
              : const [Color(0x889CD2FF), Color(0x009CD2FF)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _BgPainter old) => old.dark != dark;
}

class GScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget? body;
  final Widget? bottomNavigationBar;
  final Color? backgroundColor;
  const GScaffold({super.key, this.appBar, this.body, this.bottomNavigationBar, this.backgroundColor});

  @override
  Widget build(BuildContext context) {
    final inner = Scaffold(
      backgroundColor: backgroundColor ?? Colors.transparent,
      appBar: appBar,
      body: body,
      bottomNavigationBar: bottomNavigationBar,
    );
    if (backgroundColor != null) return inner;
    return Stack(fit: StackFit.expand, children: [const GlassBackground(), inner]);
  }
}

class GCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final ShapeBorder? shape;
  final double? radius;
  final bool strong;
  final bool glow;
  const GCard({
    super.key,
    required this.child,
    this.margin,
    this.color,
    this.shape,
    this.radius,
    this.strong = false,
    this.glow = false,
    double? elevation,
    Clip? clipBehavior,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    var r = radius ?? 18.0;
    final sh = shape;
    if (radius == null && sh is RoundedRectangleBorder) {
      final b = sh.borderRadius;
      if (b is BorderRadius) r = b.topLeft.x;
    }
    final br = BorderRadius.circular(r);
    final List<Color> colors = dark
        ? (glow
            ? const [Color(0xFF0B74F5), Color(0xFF03307F), Color(0xFF012063)]
            : strong
                ? const [Color(0xFF0165ED), Color(0xFF022D74), Color(0xFF012A6D)]
                : const [Color(0xFF004FC3), Color(0xFF012B6E), Color(0xFF003385)])
        : (strong
            ? const [Color(0xFFB9D6FF), Color(0xFFDDEAFF), Color(0xFFEAF3FF)]
            : const [Color(0xFFCFE2FF), Color(0xFFE3EEFF), Color(0xFFEDF4FF)]);
    return Container(
      margin: margin ?? const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: br,
        color: color,
        gradient: color == null
            ? LinearGradient(
                begin: glow ? Alignment.topLeft : Alignment.centerLeft,
                end: glow ? Alignment.bottomRight : Alignment.centerRight,
                colors: colors)
            : null,
        border: Border.all(
            color: dark ? const Color(0x663B8CFF) : const Color(0x884D8DFF), width: 1),
      ),
      child: ClipRRect(
        borderRadius: br,
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }
}

class GSwitchTile extends StatelessWidget {
  final Widget title;
  final Widget? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final EdgeInsetsGeometry? contentPadding;
  const GSwitchTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    this.onChanged,
    this.contentPadding,
  });

  @override
  Widget build(BuildContext context) => GCard(
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          title: title,
          subtitle: subtitle,
          value: value,
          onChanged: onChanged,
        ),
      );
}

class GlossIcon extends StatelessWidget {
  final CatInfo info;
  final double size;
  const GlossIcon({super.key, required this.info, this.size = 56});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(info.bg, Colors.white, .65)!, info.bg],
          ),
          boxShadow: [BoxShadow(color: info.bg.withAlpha(90), blurRadius: 10)],
        ),
        child: Icon(info.icon, color: info.color, size: size * .52),
      );
}

// ---------- تثبيت حزم APKS / XAPK / APKM ----------
class SplitApkPage extends StatefulWidget {
  final File file;
  const SplitApkPage({super.key, required this.file});
  @override
  State<SplitApkPage> createState() => _SplitApkPageState();
}

class _SplitApkPageState extends State<SplitApkPage> {
  List<String>? apks;
  final sizes = <String, int>{};
  final sel = <String>{};
  bool hasObb = false;
  bool busy = false;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _cfg(String n) {
    var s = baseName(n).toLowerCase();
    if (s.endsWith('.apk')) s = s.substring(0, s.length - 4);
    return s.split(RegExp(r'[.\-]')).last;
  }

  Set<String> _defaults(List<String> list, List<String> abis, int dpi, String lang) {
    const dpis = {'ldpi': 120, 'mdpi': 160, 'tvdpi': 213, 'hdpi': 240, 'xhdpi': 320, 'xxhdpi': 480, 'xxxhdpi': 640};
    const abiNames = {'arm64_v8a', 'armeabi_v7a', 'armeabi', 'x86_64', 'x86', 'mips', 'mips64'};
    final out = <String>{};
    final standalone = list.where((n) {
      final l = n.toLowerCase();
      return l.contains('standalone') || l.contains('universal');
    }).toSet();
    final splits = list.where((n) => !standalone.contains(n)).toList();
    if (splits.isEmpty) {
      if (list.isNotEmpty) out.add(list.first);
      return out;
    }
    final present = splits.map(_cfg).toSet();
    String? abi;
    for (final a in abis) {
      if (present.contains(a)) {
        abi = a;
        break;
      }
    }
    String? bestDpi;
    var bestDiff = 1 << 30;
    for (final d in present.where(dpis.containsKey)) {
      final diff = (dpis[d]! - dpi).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        bestDpi = d;
      }
    }
    final langRe = RegExp(r'^[a-z]{2,3}(_[a-z0-9]{2,4})?$');
    for (final n in splits) {
      final c = _cfg(n).replaceAll('-', '_');
      bool ok;
      if (abiNames.contains(c)) {
        ok = c == abi;
      } else if (dpis.containsKey(c)) {
        ok = c == bestDpi;
      } else if (langRe.hasMatch(c)) {
        ok = c == lang || c.startsWith('${lang}_');
      } else {
        ok = true;
      }
      if (ok) out.add(n);
    }
    return out;
  }

  Future<void> _load() async {
    try {
      final r = await _nativeCh.invokeMethod<List<dynamic>>('zipList', {'path': widget.file.path});
      final names = <String>[];
      for (final e in r ?? []) {
        final m = e as Map;
        final n = '${m['name']}';
        names.add(n);
        sizes[n] = (m['size'] as num?)?.toInt() ?? 0;
      }
      final list = names.where((n) => n.toLowerCase().endsWith('.apk')).toList()..sort();
      final dm = await _nativeCh.invokeMethod<Map>('deviceInfo');
      final abis = ((dm?['abis'] as List?) ?? [])
          .map((e) => '$e'.toLowerCase().replaceAll('-', '_'))
          .toList();
      final dpi = (dm?['dpi'] as num?)?.toInt() ?? 480;
      final lang = '${dm?['lang'] ?? 'en'}'.toLowerCase();
      sel.addAll(_defaults(list, abis, dpi, lang));
      if (!mounted) return;
      setState(() {
        apks = list;
        hasObb = names.any((n) => n.toLowerCase().endsWith('.obb'));
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _install() async {
    if (sel.isEmpty) {
      _snack(tr(context, 'حدد ملفا واحدا على الأقل', 'Select at least one file'));
      return;
    }
    final st = await Permission.requestInstallPackages.request();
    if (!mounted) return;
    if (!st.isGranted) {
      _snack(tr(context, 'اسمح للتطبيق بتثبيت التطبيقات من الإعدادات',
          'Allow this app to install apps in Settings'));
      await openAppSettings();
      return;
    }
    setState(() => busy = true);
    String? err;
    try {
      err = await _nativeCh
          .invokeMethod<String>('installSplits', {'path': widget.file.path, 'entries': sel.toList()});
    } catch (e) {
      err = '$e';
    }
    if (!mounted) return;
    setState(() => busy = false);
    if (err != null) {
      _snack('${tr(context, 'فشل التثبيت', 'Installation failed')}: $err');
      return;
    }
    _snack(tr(context, 'بدأ التثبيت، اتبع نافذة النظام', 'Installation started, follow the system dialog'));
    for (var i = 0; i < 120; i++) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      String? r;
      try {
        r = await _nativeCh.invokeMethod<String>('installResult');
      } catch (_) {}
      if (r != null) {
        if (!mounted) return;
        _snack(r == 'ok'
            ? tr(context, 'تم تثبيت التطبيق بنجاح', 'App installed successfully')
            : '${tr(context, 'فشل التثبيت', 'Installation failed')}: ${r.replaceFirst('fail:', '')}');
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final list = apks;
    Widget body;
    if (failed) {
      body = Center(child: Text(tr(context, 'تعذر قراءة الملف المضغوط', 'Could not read the archive')));
    } else if (list == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (list.isEmpty) {
      body = Center(
          child: Text(tr(context, 'لم يتم العثور على ملفات APK بداخل الحزمة',
              'No APK files found inside the bundle')));
    } else {
      body = ListView(padding: const EdgeInsets.all(16), children: [
        Text(
            tr(context, 'اختر الملفات المراد تثبيتها. التحديد الافتراضي مناسب لجهازك.',
                'Choose the files to install. The default selection matches your device.'),
            style: TextStyle(color: cs.onSurfaceVariant)),
        if (hasObb)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(tr(context, 'ملفات OBB داخل الحزمة لن تُنسخ', 'OBB files in the bundle will not be copied'),
                style: TextStyle(color: cs.error, fontSize: 12)),
          ),
        const SizedBox(height: 8),
        for (final n in list)
          GCard(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: CheckboxListTile(
                value: sel.contains(n),
                onChanged: (v) => setState(() => v == true ? sel.add(n) : sel.remove(n)),
                title: Text(baseName(n), maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(fmtSize(context, sizes[n] ?? 0),
                    style: TextStyle(color: cs.onSurfaceVariant)),
              ),
            ),
          ),
      ]);
    }
    return GScaffold(
      appBar: AppBar(
        title: Text(baseName(widget.file.path), overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
              tooltip: tr(context, 'عرض كأرشيف', 'View as archive'),
              icon: const Icon(Icons.folder_zip_outlined),
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => ZipPage(file: widget.file)))),
        ],
      ),
      body: busy ? const Center(child: CircularProgressIndicator()) : body,
      bottomNavigationBar: (list == null || list.isEmpty || busy)
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: _install,
                  icon: const Icon(Icons.install_mobile),
                  label: Text('${tr(context, 'تثبيت', 'Install')} (${sel.length})'),
                ),
              ),
            ),
    );
  }
}
