import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import 'core/app_colors.dart';
import 'core/app_dimens.dart';
import 'core/app_localizations.dart';
import 'core/app_theme.dart';
import 'providers/scrcpy_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/home/dialogs/app_settings_dialog.dart';
import 'screens/home/home_screen.dart';
import 'screens/simple/simple_home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      size: Size(1200, 740),
      minimumSize: Size(920, 620),
      center: true,
      title: 'MirrorFlow',
      backgroundColor: AppColors.background,
      titleBarStyle: TitleBarStyle.hidden,
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.setPreventClose(true);
      await windowManager.show();
      await windowManager.focus();
    });
  } catch (e) {
    debugPrint('WindowManager init warning: $e');
  }

  runApp(const MirrorFlowApp());
}

class MirrorFlowApp extends StatelessWidget {
  const MirrorFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProxyProvider<SettingsProvider, ScrcpyProvider>(
          create: (_) => ScrcpyProvider(),
          update: (_, settings, scrcpy) {
            scrcpy!.syncWithSettings(settings);
            return scrcpy;
          },
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return DynamicColorBuilder(
            builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
              ColorScheme? systemScheme;
              if (settings.useDynamicColor && darkDynamic != null) {
                final onPrimary = AppColors.readableOnColor(darkDynamic.primary);
                systemScheme = darkDynamic.copyWith(
                  surface: AppColors.surface,
                  onSurface: AppColors.textPrimary,
                  onPrimary: onPrimary,
                  error: AppColors.error,
                  onError: const Color(0xFF230A0A),
                );
              }

              return MaterialApp(
                title: 'MirrorFlow',
                debugShowCheckedModeBanner: false,
                locale: settings.locale,
                supportedLocales: AppStrings.supportedLocales,
                localizationsDelegates: const [
                  AppStrings.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                theme: AppTheme.darkTheme(
                  accent: settings.accentColor,
                  systemScheme: systemScheme,
                  localeCode: settings.localeCode,
                ),
                home: const _AppShell(),
              );
            },
          );
        },
      ),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell();

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> with WindowListener {
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  Future<void> onWindowClose() async {
    if (_isClosing) return;
    _isClosing = true;
    try {
      await context.read<ScrcpyProvider>().stopMirror();
    } catch (_) {}
    await windowManager.setPreventClose(false);
    await windowManager.close();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _TitleBar(onRequestClose: onWindowClose),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: settings.simpleMode
                  ? const SimpleHomeScreen(key: ValueKey('simple'))
                  : const HomeScreen(key: ValueKey('advanced')),
            ),
          ),
        ],
      ),
    );
  }
}

class _TitleBar extends StatelessWidget {
  final Future<void> Function() onRequestClose;

  const _TitleBar({required this.onRequestClose});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final settings = context.watch<SettingsProvider>();
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = AppColors.readableOnColor(primary);

    return GestureDetector(
      onPanStart: (_) {
        try {
          windowManager.startDragging();
        } catch (_) {}
      },
      child: Container(
        height: 44,
        color: AppColors.surface,
        padding: const EdgeInsetsDirectional.only(start: 14),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SvgPicture.asset(
                'assets/images/app_logo.svg',
                width: 22,
                height: 22,
              ),
            ),
            const SizedBox(width: 9),
            Text(
              strings.appName,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(width: 14),

            // Mode switcher pill
            Container(
              height: 28,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(AppDimens.radiusRound),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ModeSegment(
                    label: strings.simpleMode,
                    isSelected: settings.simpleMode,
                    primary: primary,
                    onPrimary: onPrimary,
                    onTap: () => settings.setSimpleMode(true),
                  ),
                  _ModeSegment(
                    label: strings.advancedMode,
                    isSelected: !settings.simpleMode,
                    primary: primary,
                    onPrimary: onPrimary,
                    onTap: () => settings.setSimpleMode(false),
                  ),
                ],
              ),
            ),

            const Spacer(),

            // Language toggle
            Tooltip(
              message: strings.languageTooltip,
              child: InkWell(
                onTap: settings.toggleLocale,
                borderRadius: BorderRadius.circular(AppDimens.radiusSm),
                child: Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(AppDimens.radiusSm),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.translate_rounded,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        strings.languageShort,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),

            // Settings button
            Tooltip(
              message: strings.settings,
              child: InkWell(
                onTap: () => showMirrorFlowSettingsDialog(context),
                borderRadius: BorderRadius.circular(AppDimens.radiusSm),
                child: Container(
                  width: 30,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(AppDimens.radiusSm),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.settings_rounded,
                    size: 15,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Window controls
            _WindowButton(
              icon: Icons.remove_rounded,
              tooltip: strings.collapse,
              onTap: () => windowManager.minimize(),
            ),
            _WindowButton(
              icon: Icons.crop_square_rounded,
              tooltip: 'Maximize',
              onTap: () async {
                if (await windowManager.isMaximized()) {
                  await windowManager.unmaximize();
                } else {
                  await windowManager.maximize();
                }
              },
            ),
            _WindowButton(
              icon: Icons.close_rounded,
              tooltip: strings.close,
              isClose: true,
              onTap: onRequestClose,
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeSegment extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color primary;
  final Color onPrimary;
  final VoidCallback onTap;

  const _ModeSegment({
    required this.label,
    required this.isSelected,
    required this.primary,
    required this.onPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppDimens.radiusRound),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: isSelected ? onPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _WindowButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isClose;

  const _WindowButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isClose = false,
  });

  @override
  State<_WindowButton> createState() => _WindowButtonState();
}

class _WindowButtonState extends State<_WindowButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          color: _hovered
              ? (widget.isClose
                    ? const Color(0xFFDC2626)
                    : AppColors.surfaceHighlight)
              : Colors.transparent,
          child: Icon(
            widget.icon,
            size: 16,
            color: _hovered && widget.isClose
                ? Colors.white
                : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
