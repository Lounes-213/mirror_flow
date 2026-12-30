import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_localizations.dart';
import '../../models/adb_device.dart';
import '../../models/quality_preset.dart';
import '../../providers/scrcpy_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/wireless_connect_dialog.dart';

/// Calm, one-click mirroring workspace designed for zero confusion.
class SimpleHomeScreen extends StatelessWidget {
  const SimpleHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ScrcpyProvider>();
    final strings = AppStrings.of(context);
    final primary = Theme.of(context).colorScheme.primary;

    return Row(
      children: [
        // Start-side compact device rail (flips automatically in RTL)
        SizedBox(
          width: 280,
          child: Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppDimens.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HealthPill(provider: provider),
                const SizedBox(height: AppDimens.md),
                Row(
                  children: [
                    Text(
                      strings.devices,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: strings.refresh,
                      visualDensity: VisualDensity.compact,
                      onPressed: provider.isScanning
                          ? null
                          : provider.refreshDevices,
                      icon: provider.isScanning
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: primary,
                              ),
                            )
                          : const Icon(
                              Icons.refresh_rounded,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                    ),
                    IconButton(
                      tooltip: strings.addWifi,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => showWirelessConnectDialog(context),
                      icon: Icon(
                        Icons.wifi_find_rounded,
                        size: 18,
                        color: primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimens.xs),
                Expanded(
                  child: provider.devices.isEmpty
                      ? _RailEmptyDevices(strings: strings)
                      : ListView.separated(
                          itemCount: provider.devices.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 6),
                          itemBuilder: (_, i) => _DeviceRailTile(
                            device: provider.devices[i],
                            selected:
                                provider.selectedDevice?.serial ==
                                provider.devices[i].serial,
                            onTap: () =>
                                provider.selectDevice(provider.devices[i]),
                          ),
                        ),
                ),
                const SizedBox(height: AppDimens.sm),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: AppDimens.sm),
                const _CompactApkDropZone(),
              ],
            ),
          ),
        ),
        Container(width: 1, color: AppColors.border),

        // Main stage
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (provider.isWaylandSession) ...[
                      _InfoStrip(
                        icon: Icons.info_outline_rounded,
                        color: AppColors.warning,
                        message: strings.waylandNote,
                      ),
                      const SizedBox(height: AppDimens.md),
                    ],
                    if (!provider.isPathConfigured ||
                        !provider.isAdbAvailable) ...[
                      _ToolsSetupCard(provider: provider),
                      const SizedBox(height: AppDimens.lg),
                    ],
                    if (provider.lastErrorCode != null) ...[
                      _ErrorBanner(
                        message: strings.errorMessage(
                          provider.lastErrorCode!,
                          provider.lastErrorDetail,
                        ),
                        onDismiss: provider.clearError,
                      ),
                      const SizedBox(height: AppDimens.lg),
                    ],
                    if (provider.selectedDevice == null)
                      _EmptyHeroView(provider: provider)
                    else
                      _ReadyMirrorView(provider: provider),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HealthPill extends StatelessWidget {
  final ScrcpyProvider provider;
  const _HealthPill({required this.provider});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final ready = provider.isPathConfigured && provider.isAdbAvailable;
    final color = ready ? AppColors.success : AppColors.warning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Icon(
            ready ? Icons.verified_rounded : Icons.build_circle_outlined,
            size: 17,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ready ? strings.toolsReady : strings.toolsMissing,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                if (ready && provider.scrcpyVersion != null)
                  Text(
                    provider.scrcpyVersion!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RailEmptyDevices extends StatelessWidget {
  final AppStrings strings;
  const _RailEmptyDevices({required this.strings});

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.all(AppDimens.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.usb_off_rounded, size: 28, color: AppColors.textHint),
          const SizedBox(height: 8),
          Text(
            strings.noDevicesTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceRailTile extends StatelessWidget {
  final AdbDevice device;
  final bool selected;
  final VoidCallback onTap;

  const _DeviceRailTile({
    required this.device,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final statusColor = device.isOnline
        ? AppColors.success
        : device.isUnauthorized
        ? AppColors.warning
        : AppColors.error;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimens.radiusMd),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? primary.withValues(alpha: 0.12)
              : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(AppDimens.radiusMd),
          border: Border.all(
            color: selected
                ? primary.withValues(alpha: 0.45)
                : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              device.isWifi ? Icons.wifi_rounded : Icons.smartphone_rounded,
              size: 19,
              color: selected ? primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected ? primary : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    device.connectionType,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: statusColor,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolsSetupCard extends StatelessWidget {
  final ScrcpyProvider provider;
  const _ToolsSetupCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(AppDimens.lg),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.folder_special_rounded,
                color: AppColors.warning,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                strings.toolsMissing,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            strings.scrcpyMissingDesc,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: () async {
                  final dir = await FilePicker.getDirectoryPath(
                    dialogTitle: strings.locateScrcpy,
                  );
                  if (dir == null) return;
                  final res = await provider.setScrcpyPath(dir);
                  if (res.isSuccess && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(strings.scrcpyConfigured)),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  minimumSize: const Size(0, 40),
                ),
                icon: const Icon(Icons.folder_open_rounded, size: 17),
                label: Text(strings.locateScrcpy),
              ),
              OutlinedButton.icon(
                onPressed: provider.autoDetectTools,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                icon: const Icon(Icons.search_rounded, size: 17),
                label: Text(strings.redetect),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyHeroView extends StatelessWidget {
  final ScrcpyProvider provider;
  const _EmptyHeroView({required this.provider});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
            child: SvgPicture.asset(
              'assets/images/empty_device_hero.svg',
              height: 220,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            strings.noDevicesTitle,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Text(
              strings.noDevicesSubtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: () => showWirelessConnectDialog(context),
                icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                label: Text(strings.addWifi),
              ),
              OutlinedButton.icon(
                onPressed: provider.isScanning ? null : provider.refreshDevices,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(strings.refresh),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppDimens.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _StepRow(number: '1', text: strings.step1UsbDebug, color: primary),
                const SizedBox(height: 8),
                _StepRow(number: '2', text: strings.step2Connect, color: primary),
                const SizedBox(height: 8),
                _StepRow(number: '3', text: strings.step3Start, color: primary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final String number;
  final String text;
  final Color color;

  const _StepRow({
    required this.number,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReadyMirrorView extends StatelessWidget {
  final ScrcpyProvider provider;
  const _ReadyMirrorView({required this.provider});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final device = provider.selectedDevice!;
    final primary = Theme.of(context).colorScheme.primary;
    final activePreset = provider.activePreset;
    final config = provider.config;
    final isRunning = provider.isRunning;

    final statusColor = device.isOnline
        ? AppColors.success
        : device.isUnauthorized
        ? AppColors.warning
        : AppColors.error;
    final statusLabel = device.isOnline
        ? strings.online
        : device.isUnauthorized
        ? strings.unauthorized
        : strings.offline;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Selected device card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimens.radiusXl),
            border: Border.all(
              color: isRunning
                  ? AppColors.success.withValues(alpha: 0.45)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  device.isWifi
                      ? Icons.wifi_rounded
                      : Icons.phone_android_rounded,
                  size: 26,
                  color: primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.displayName,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${device.connectionType} · ${device.serial}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppDimens.radiusRound),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isRunning ? strings.mirroringActive : statusLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        if (device.isUnauthorized) ...[
          const SizedBox(height: AppDimens.md),
          _InfoStrip(
            icon: Icons.lock_open_rounded,
            color: AppColors.warning,
            message: strings.unauthorizedHelp,
          ),
        ] else if (device.isOffline) ...[
          const SizedBox(height: AppDimens.md),
          _InfoStrip(
            icon: Icons.usb_off_rounded,
            color: AppColors.error,
            message: strings.offlineHelp,
          ),
        ],

        const SizedBox(height: 22),
        Text(
          strings.qualityPreset,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 10),

        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 2.35,
          children: QualityPreset.all.map((preset) {
            final selected = activePreset?.id == preset.id;
            return _PresetCard(
              preset: preset,
              selected: selected,
              onTap: () => provider.applyPreset(preset),
            );
          }).toList(),
        ),

        const SizedBox(height: 22),
        Text(
          strings.quickOptions,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 10),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _QuickPill(
              icon: Icons.mobile_off_rounded,
              label: strings.screenOff,
              active: config.turnScreenOff,
              onTap: () => provider.updateConfig(
                (c) => c.copyWith(turnScreenOff: !c.turnScreenOff),
              ),
            ),
            _QuickPill(
              icon: Icons.volume_off_rounded,
              label: strings.muteAudio,
              active: !config.audioEnabled,
              onTap: () => provider.updateConfig(
                (c) => c.copyWith(audioEnabled: !c.audioEnabled),
              ),
            ),
            _QuickPill(
              icon: Icons.wb_sunny_outlined,
              label: strings.stayAwake,
              active: config.stayAwake,
              onTap: () => provider.updateConfig(
                (c) => c.copyWith(stayAwake: !c.stayAwake),
              ),
            ),
            _QuickPill(
              icon: Icons.fullscreen_rounded,
              label: strings.fullscreen,
              active: config.fullscreen,
              onTap: () => provider.updateConfig(
                (c) => c.copyWith(fullscreen: !c.fullscreen),
              ),
            ),
            _QuickPill(
              icon: Icons.fiber_manual_record_rounded,
              label: strings.recordScreen,
              active: config.recording,
              onTap: () => provider.updateConfig(
                (c) => c.copyWith(recording: !c.recording),
              ),
            ),
          ],
        ),

        const SizedBox(height: 28),
        SizedBox(
          height: 54,
          child: isRunning
              ? ElevatedButton.icon(
                  onPressed: provider.stopMirror,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: const Color(0xFF230A0A),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                    ),
                  ),
                  icon: const Icon(Icons.stop_rounded, size: 22),
                  label: Text(
                    strings.stopMirroring,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : ElevatedButton.icon(
                  onPressed:
                      provider.isPathConfigured && device.isOnline
                      ? () => provider.startMirror()
                      : null,
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radiusLg),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 24),
                  label: Text(
                    strings.startMirroring,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton.icon(
            onPressed: () =>
                context.read<SettingsProvider>().setSimpleMode(false),
            icon: const Icon(Icons.tune_rounded, size: 16),
            label: Text(strings.openAdvanced),
          ),
        ),
      ],
    );
  }
}

class _PresetCard extends StatefulWidget {
  final QualityPreset preset;
  final bool selected;
  final VoidCallback onTap;

  const _PresetCard({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_PresetCard> createState() => _PresetCardState();
}

class _PresetCardState extends State<_PresetCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    final selected = widget.selected;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? primary.withValues(alpha: 0.1)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimens.radiusLg),
            border: Border.all(
              color: selected ? primary : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Icon(
                    widget.preset.icon,
                    size: 19,
                    color: selected ? primary : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      strings.presetTitle(widget.preset.id),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: selected ? primary : AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle_rounded, size: 17, color: primary),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                strings.presetSubtitle(widget.preset.id),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.preset.specBadge,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textHint,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _QuickPill({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimens.radiusRound),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? primary.withValues(alpha: 0.14)
              : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(AppDimens.radiusRound),
          border: Border.all(
            color: active ? primary.withValues(alpha: 0.5) : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: active ? primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? primary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactApkDropZone extends StatefulWidget {
  const _CompactApkDropZone();

  @override
  State<_CompactApkDropZone> createState() => _CompactApkDropZoneState();
}

class _CompactApkDropZoneState extends State<_CompactApkDropZone> {
  bool _dragging = false;
  String? _status;
  bool _isError = false;

  Future<void> _install(String path) async {
    final strings = AppStrings.of(context);
    final provider = context.read<ScrcpyProvider>();
    setState(() => _status = null);
    final res = await provider.installApk(path);
    if (!mounted) return;
    setState(() {
      _isError = !res.isSuccess;
      _status = res.isSuccess
          ? strings.installed
          : strings.errorMessage(res.errorCode!, res.detail);
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final provider = context.watch<ScrcpyProvider>();

    return DropTarget(
      onDragEntered: (_) => setState(() => _dragging = true),
      onDragExited: (_) => setState(() => _dragging = false),
      onDragDone: (details) {
        setState(() => _dragging = false);
        if (details.files.isNotEmpty) _install(details.files.first.path);
      },
      child: InkWell(
        onTap: provider.isInstallingApk
            ? null
            : () async {
                final picked = await FilePicker.pickFiles(
                  dialogTitle: strings.browseApk,
                  type: FileType.custom,
                  allowedExtensions: ['apk'],
                );
                if (picked?.files.single.path != null) {
                  await _install(picked!.files.single.path!);
                }
              },
        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _dragging
                ? AppColors.success.withValues(alpha: 0.1)
                : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(AppDimens.radiusMd),
            border: Border.all(
              color: _dragging ? AppColors.success : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              provider.isInstallingApk
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _status == null
                          ? Icons.android_rounded
                          : _isError
                          ? Icons.error_outline_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 19,
                      color: _status == null
                          ? AppColors.success
                          : _isError
                          ? AppColors.error
                          : AppColors.success,
                    ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      provider.isInstallingApk
                          ? strings.installing
                          : strings.installApk,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      _status ?? strings.dragApkHint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: _status == null
                            ? AppColors.textHint
                            : _isError
                            ? AppColors.errorLight
                            : AppColors.successLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoStrip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;

  const _InfoStrip({
    required this.icon,
    required this.color,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _ErrorBanner({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.38)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AppColors.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.errorLight,
                height: 1.4,
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onDismiss,
            icon: const Icon(
              Icons.close_rounded,
              size: 16,
              color: AppColors.errorLight,
            ),
          ),
        ],
      ),
    );
  }
}
