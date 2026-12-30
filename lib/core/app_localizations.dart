import 'package:flutter/widgets.dart';
import '../models/quality_preset.dart';
import '../models/service_result.dart';

/// Lightweight, zero-codegen bilingual localizations (English LTR / Arabic RTL).
class AppStrings {
  final Locale locale;

  const AppStrings(this.locale);

  bool get isArabic => locale.languageCode == 'ar';
  TextDirection get direction =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  static AppStrings of(BuildContext context) {
    return Localizations.of<AppStrings>(context, AppStrings) ??
        const AppStrings(Locale('en'));
  }

  static const LocalizationsDelegate<AppStrings> delegate =
      _AppStringsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('ar'),
  ];

  String _t(String en, String ar) => isArabic ? ar : en;

  // Brand & shell
  String get appName => 'MirrorFlow';
  String get appTagline => _t(
    'Simple, safe Android mirroring for desktop',
    'عرض والتحكم بهاتف أندرويد ببساطة وأمان',
  );
  String get simpleMode => _t('Simple', 'بسيط');
  String get advancedMode => _t('Advanced', 'متقدم');
  String get languageShort => _t('عربي', 'EN');
  String get languageTooltip => _t('Switch to Arabic', 'التحويل للإنجليزية');
  String get settings => _t('Settings', 'الإعدادات');
  String get collapse => _t('Collapse', 'طي');
  String get expand => _t('Expand', 'توسيع');
  String get cancel => _t('Cancel', 'إلغاء');
  String get save => _t('Save', 'حفظ');
  String get close => _t('Close', 'إغلاق');
  String get copy => _t('Copy', 'نسخ');
  String get copied => _t('Copied', 'تم النسخ');
  String get retry => _t('Try again', 'حاول مجدداً');
  String get dismiss => _t('Dismiss', 'إغلاق');
  String get reset => _t('Reset', 'إعادة ضبط');
  String get browse => _t('Browse', 'استعراض');
  String get ok => _t('Done', 'تم');

  // Environment / tools health
  String get toolsReady => _t('Ready to mirror', 'الأدوات جاهزة');
  String get toolsMissing => _t('Setup needed', 'يتطلب إعداداً');
  String get scrcpyMissingDesc => _t(
    'scrcpy or adb was not found on your computer. Select your scrcpy folder to get started.',
    'لم يتم العثور على scrcpy أو adb على جهازك. اختر مجلد scrcpy للبدء.',
  );
  String get locateScrcpy => _t('Locate scrcpy', 'تحديد مجلد scrcpy');
  String get redetect => _t('Auto-detect', 'كشف تلقائي');
  String get scrcpyConfigured =>
      _t('scrcpy configured', 'تم إعداد scrcpy بنجاح');
  String get waylandNote => _t(
    'Linux Wayland session detected. If window focus or input behaves oddly, try running with XWayland.',
    'تم رصد جلسة Wayland على لينكس. إذا لاحظت خللاً في النافذة أو الإدخال جرّب التشغيل عبر XWayland.',
  );

  // Devices
  String get devices => _t('Devices', 'الأجهزة');
  String get refresh => _t('Refresh devices', 'تحديث الأجهزة');
  String get addWifi => _t('Connect via Wi-Fi', 'اتصال عبر Wi-Fi');
  String get scanning => _t('Scanning for devices…', 'جاري البحث عن الأجهزة…');
  String get noDevicesTitle => _t('No device connected', 'لا يوجد جهاز متصل');
  String get noDevicesSubtitle => _t(
    'Plug in your Android phone with USB debugging enabled, or pair wirelessly with Wi-Fi QR.',
    'وصّل هاتفك بكابل USB مع تفعيل تصحيح أخطاء USB، أو اربطه لاسلكياً عبر QR.',
  );
  String get step1UsbDebug => _t(
    'Enable Developer Options and USB Debugging on your phone',
    'فعّل خيارات المطور وتصحيح أخطاء USB على هاتفك',
  );
  String get step2Connect => _t(
    'Connect a data USB cable or open Wireless debugging',
    'وصّل كابل USB لنقل البيانات أو افتح التصحيح اللاسلكي',
  );
  String get step3Start => _t(
    'Pick a quality preset and press Start Mirroring',
    'اختر جودة العرض واضغط بدء العرض',
  );
  String get online => _t('Connected', 'متصل');
  String get unauthorized => _t('Needs approval', 'بانتظار الموافقة');
  String get offline => _t('Offline', 'غير متصل');
  String get unauthorizedHelp => _t(
    'Unlock your phone and tap "Allow" on the USB debugging prompt.',
    'افتح قفل الهاتف واضغط «سماح» في نافذة تصحيح أخطاء USB.',
  );
  String get offlineHelp => _t(
    'Unplug and reconnect the USB cable, or refresh the device list.',
    'افصل كابل USB وأعد توصيله، أو حدّث قائمة الأجهزة.',
  );
  String get noDeviceSelected => _t('No device selected', 'لم يتم اختيار جهاز');

  // Wireless connect
  String get manual => _t('Manual', 'يدوي');
  String get qrCode => _t('QR Code', 'رمز QR');
  String get ipAddress => _t('IP address', 'عنوان IP');
  String get port => _t('Port', 'المنفذ');
  String get connect => _t('Connect', 'اتصال');
  String get wifiConnected =>
      _t('Connected over Wi-Fi', 'تم الاتصال عبر Wi-Fi');
  String get qrInstructions => _t(
    'On Android 11+: Developer Options → Wireless debugging → Pair device with QR code.',
    'في أندرويد 11+: خيارات المطور ← التصحيح اللاسلكي ← إقران الجهاز برمز QR.',
  );
  String get generateQr => _t('Generate QR code', 'توليد رمز QR');
  String get waitingForQr =>
      _t('Waiting for phone scan and pairing…', 'بانتظار مسح الرمز والإقران…');
  String get pairingCode => _t('Pairing code', 'رمز الإقران');
  String get qrSuccess => _t('Paired and connected', 'تم الإقران والاتصال');
  String get qrFailed => _t(
    'Pairing timed out. Ensure phone and PC share the same Wi-Fi network.',
    'انتهت مهلة الإقران. تأكد أن الهاتف والحاسوب على نفس شبكة Wi-Fi.',
  );

  // Quality presets
  String get qualityPreset => _t('Quality preset', 'جودة العرض');
  String presetTitle(QualityPresetId id) => switch (id) {
    QualityPresetId.fast => _t('Fast', 'سريع'),
    QualityPresetId.balanced => _t('Balanced', 'متوازن'),
    QualityPresetId.ultra => _t('Ultra', 'فائق'),
    QualityPresetId.gaming => _t('Gaming', 'ألعاب'),
  };
  String presetSubtitle(QualityPresetId id) => switch (id) {
    QualityPresetId.fast => _t('Low bandwidth & Wi-Fi', 'مناسب لـ Wi-Fi الضعيف'),
    QualityPresetId.balanced => _t('Crisp everyday use', 'مناسب للاستخدام اليومي'),
    QualityPresetId.ultra => _t('High detail HEVC', 'دقة عالية HEVC'),
    QualityPresetId.gaming => _t('Low latency 120fps', 'استجابة سريعة 120fps'),
  };

  // Mirroring actions & quick toggles
  String get mirror => _t('Mirror', 'العرض');
  String get ready => _t('Ready', 'جاهز');
  String get mirroringActive => _t('Mirroring active', 'العرض نشط');
  String get startMirroring => _t('Start mirroring', 'بدء العرض');
  String get stopMirroring => _t('Stop mirroring', 'إيقاف العرض');
  String get quickOptions => _t('Quick options', 'خيارات سريعة');
  String get screenOff => _t('Screen off', 'إطفاء الشاشة');
  String get muteAudio => _t('Mute audio', 'كتم الصوت');
  String get stayAwake => _t('Stay awake', 'إبقاء شغالاً');
  String get fullscreen => _t('Fullscreen', 'ملء الشاشة');
  String get recordScreen => _t('Record', 'تسجيل');
  String get onTop => _t('On top', 'في المقدمة');
  String get borderless => _t('Borderless', 'بلا إطار');
  String get landscape => _t('Landscape', 'أفقي');
  String get newDisplay => _t('New display', 'شاشة افتراضية');
  String get bitrate8m => _t('Bitrate 8M', 'جودة 8M');
  String get openAdvanced => _t('Advanced controls', 'إعدادات متقدمة');
  String get defaultConfig => _t('Default configuration', 'إعدادات افتراضية');
  String customOptionsCount(int n) =>
      _t('$n custom options applied', '$n خيارات مخصصة مفعّلة');
  String get commandPreview => _t('Command preview', 'معاينة الأمر');
  String get resetConfigTitle =>
      _t('Reset all options?', 'إعادة ضبط كل الخيارات؟');
  String get resetConfigBody => _t(
    'This returns all scrcpy options in the current profile to their default values.',
    'سيؤدي هذا إلى إرجاع جميع خيارات scrcpy في البروفايل الحالي للقيم الافتراضية.',
  );

  // Console
  String get console => _t('Console', 'سجل الأوامر');
  String get noLogsYet => _t('No logs yet', 'لا توجد سجلات بعد');
  String get logsCopied =>
      _t('Logs copied to clipboard', 'تم نسخ السجلات إلى الحافظة');
  String get clearLogs => _t('Clear logs', 'مسح السجل');
  String get autoScroll => _t('Auto-scroll', 'تمرير تلقائي');

  // APK installer
  String get installApk => _t('Install APK', 'تثبيت APK');
  String get browseApk => _t('Choose APK file', 'اختيار ملف APK');
  String get dropApkHere => _t('Drop APK here', 'أفلت ملف APK هنا');
  String get dragApkHint => _t('Drag .apk or click browse', 'اسحب ملف apk أو اختر يدوياً');
  String get installing => _t('Installing…', 'جاري التثبيت…');
  String get installed => _t('APK installed', 'تم تثبيت التطبيق');
  String get installFailedShort => _t('Install failed', 'فشل التثبيت');
  String get tapToDismiss => _t('Click to dismiss', 'اضغط للإغلاق');

  // Advanced config tiles
  String get configuration => _t('Configuration', 'الإعدادات التفصيلية');
  String get tileLibrary => _t('scrcpy Library', 'مكتبة scrcpy');
  String get tileVideo => _t('Video', 'الفيديو');
  String get tileAudio => _t('Audio', 'الصوت');
  String get tileRecording => _t('Recording', 'التسجيل');
  String get tileWindow => _t('Window', 'النافذة');
  String get tileControl => _t('Control & Input', 'التحكم والإدخال');
  String get tileHid => _t('HID & OTG', 'أوضاع HID و OTG');
  String get tileDevice => _t('Device Behavior', 'سلوك الجهاز');
  String get tileCamera => _t('Camera', 'الكاميرا');
  String get tileDisplay => _t('Display', 'الشاشة الافتراضية');
  String get tileMisc => _t('Connection & Misc', 'الاتصال والمتقدم');
  String get notConfigured => _t('Not configured', 'غير مُعد');
  String get disabled => _t('Disabled', 'معطّل');
  String get enabled => _t('Enabled', 'مفعّل');
  String get defaultLabel => _t('Default', 'افتراضي');

  // Settings dialog
  String get settingsTitle => _t('MirrorFlow Settings', 'إعدادات MirrorFlow');
  String get settingsSubtitle => _t(
    'Language, appearance, profiles & updates',
    'اللغة، المظهر، البروفايلات والتحديثات',
  );
  String get tabAppearance => _t('Appearance', 'المظهر');
  String get tabProfiles => _t('Profiles', 'البروفايلات');
  String get tabUpdate => _t('Updates', 'التحديثات');
  String get tabAbout => _t('About', 'حول');
  String get language => _t('Language', 'اللغة');
  String get languageHint => _t(
    'Switch interface language and layout direction (LTR / RTL).',
    'تبديل لغة الواجهة واتجاه العرض (يسار / يمين).',
  );
  String get defaultViewMode => _t('Interface mode', 'وضع الواجهة');
  String get defaultViewModeHint => _t(
    'Simple mode focuses on one-click presets; Advanced shows all scrcpy flags.',
    'الوضع البسيط يركز على الجودة بنقرة واحدة؛ المتقدم يعرض كل خيارات scrcpy.',
  );
  String get dynamicColor => _t('Dynamic color', 'لون ديناميكي');
  String get accentColor => _t('Accent color', 'اللون المميز');
  String get activeBadge => _t('Active', 'نشط');
  String get newProfile => _t('New', 'جديد');
  String get importLabel => _t('Import', 'استيراد');
  String get exportLabel => _t('Export', 'تصدير');
  String get checkUpdates => _t('Check for updates', 'فحص التحديثات');
  String get safetyNoteTitle => _t('Built for PC safety', 'مصمم لأمان حاسوبك');
  String get safetyNoteBody => _t(
    'MirrorFlow runs scrcpy and adb directly without shell injection, enforces timeouts, and only stops its own session on exit.',
    'يشغّل MirrorFlow أدوات scrcpy وadb مباشرة بدون أوامر shell خطيرة، ويطبق مهلة زمنية، ويوقف جلسته فقط عند الإغلاق.',
  );
  String get creditsLabel => _t(
    'Based on open-source Super Scrcpy (GPL-3.0) and powered by Genymobile scrcpy.',
    'مبني على مشروع Super Scrcpy مفتوح المصدر (GPL-3.0) ويعمل بمحرك Genymobile scrcpy.',
  );

  // Error messages (actionable, calm, bilingual)
  String errorMessage(ServiceErrorCode code, [String? detail]) {
    final base = switch (code) {
      ServiceErrorCode.scrcpyNotFound => _t(
        'scrcpy executable was not found. Select the folder containing scrcpy in settings.',
        'لم يتم العثور على ملف scrcpy. اختر المجلد الذي يحتوي على scrcpy من الإعدادات.',
      ),
      ServiceErrorCode.adbNotFound => _t(
        'adb executable was not found. Install Android Platform Tools or select your scrcpy folder.',
        'لم يتم العثور على أداة adb. ثبّت Android Platform Tools أو اختر مجلد scrcpy.',
      ),
      ServiceErrorCode.invalidPath => _t(
        'The selected path does not contain a valid scrcpy executable.',
        'المسار المحدد لا يحتوي على ملف scrcpy صالح.',
      ),
      ServiceErrorCode.invalidIp => _t(
        'Enter a valid IPv4 address such as 192.168.1.24.',
        'أدخل عنوان IPv4 صالح مثل 192.168.1.24.',
      ),
      ServiceErrorCode.invalidPort => _t(
        'Enter a port number between 1 and 65535.',
        'أدخل رقم منفذ بين 1 و 65535.',
      ),
      ServiceErrorCode.invalidPairingCode => _t(
        'Pairing code must be 6 digits.',
        'رمز الإقران يجب أن يتكون من 6 أرقام.',
      ),
      ServiceErrorCode.invalidApk => _t(
        'Select an existing .apk file to install.',
        'اختر ملف .apk موجوداً وصالحاً للتثبيت.',
      ),
      ServiceErrorCode.noDeviceSelected => _t(
        'Select a connected Android device first.',
        'اختر جهاز أندرويد متصلاً أولاً.',
      ),
      ServiceErrorCode.deviceUnauthorized => _t(
        'Device is unauthorized. Unlock your phone and allow USB debugging.',
        'الجهاز غير مصرح به. افتح قفل الهاتف ووافق على تصحيح أخطاء USB.',
      ),
      ServiceErrorCode.deviceOffline => _t(
        'Device appears offline. Reconnect the cable and refresh devices.',
        'الجهاز يظهر غير متصل. أعد توصيل الكابل وحدّث القائمة.',
      ),
      ServiceErrorCode.timeout => _t(
        'The command timed out. Check the cable, network, and try again.',
        'انتهت مهلة تنفيذ الأمر. تأكد من الكابل أو الشبكة وحاول مجدداً.',
      ),
      ServiceErrorCode.pairingFailed => _t(
        'Wireless pairing failed. Regenerate the QR code and verify Wi-Fi.',
        'فشل الإقران اللاسلكي. أعد توليد رمز QR وتأكد من شبكة Wi-Fi.',
      ),
      ServiceErrorCode.connectFailed => _t(
        'Unable to connect to the device over Wi-Fi. Confirm IP and port.',
        'تعذّر الاتصال بالجهاز عبر Wi-Fi. تأكد من عنوان IP والمنفذ.',
      ),
      ServiceErrorCode.installFailed => _t(
        'APK installation failed. Check console logs for the exact adb reason.',
        'فشل تثبيت التطبيق. راجع سجل الأوامر لمعرفة السبب الدقيق.',
      ),
      ServiceErrorCode.processFailed => _t(
        'Unable to start mirroring. Check console logs and scrcpy compatibility.',
        'تعذّر بدء العرض. راجع سجل الأوامر وتوافق نسخة scrcpy.',
      ),
      ServiceErrorCode.cancelled => _t('Action cancelled.', 'تم إلغاء العملية.'),
    };
    if (detail != null && detail.trim().isNotEmpty) {
      return '$base\n($detail)';
    }
    return base;
  }
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'ar';

  @override
  Future<AppStrings> load(Locale locale) async => AppStrings(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppStrings> old) => false;
}
