import 'dart:math';

import 'package:flutter/material.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_localizations.dart';
import '../models/service_result.dart';
import '../providers/scrcpy_provider.dart';
import '../services/scrcpy_service.dart';

Future<void> showWirelessConnectDialog(BuildContext context) {
  return showDialog(
    context: context,
    builder: (ctx) => const _WirelessConnectDialog(),
  );
}

enum _WirelessTab { manual, qr }

class _WirelessConnectDialog extends StatefulWidget {
  const _WirelessConnectDialog();

  @override
  State<_WirelessConnectDialog> createState() => _WirelessConnectDialogState();
}

class _WirelessConnectDialogState extends State<_WirelessConnectDialog> {
  final _ipController = TextEditingController();
  final _portController = TextEditingController(text: '5555');
  _WirelessTab _tab = _WirelessTab.manual;
  bool _isConnecting = false;
  bool _isQrListening = false;
  String? _qrPayload;
  String? _qrCode;
  String? _feedback;
  bool _feedbackIsError = false;

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  Future<void> _connectManual() async {
    final strings = AppStrings.of(context);
    final provider = context.read<ScrcpyProvider>();
    final ip = _ipController.text.trim();
    final port = int.tryParse(_portController.text.trim());

    if (!ScrcpyService.isValidIpv4(ip)) {
      setState(() {
        _feedback = strings.errorMessage(ServiceErrorCode.invalidIp);
        _feedbackIsError = true;
      });
      return;
    }
    if (!ScrcpyService.isValidPort(port)) {
      setState(() {
        _feedback = strings.errorMessage(ServiceErrorCode.invalidPort);
        _feedbackIsError = true;
      });
      return;
    }

    setState(() {
      _isConnecting = true;
      _feedback = null;
    });

    final res = await provider.connectWifi(ip, port: port!);
    if (!mounted) return;
    setState(() {
      _isConnecting = false;
      if (res.isSuccess) {
        _feedback = strings.wifiConnected;
        _feedbackIsError = false;
      } else {
        _feedback = strings.errorMessage(res.errorCode!, res.detail);
        _feedbackIsError = true;
      }
    });
    if (res.isSuccess && mounted) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _startQr() async {
    final strings = AppStrings.of(context);
    final provider = context.read<ScrcpyProvider>();
    final code = (Random.secure().nextInt(900000) + 100000).toString();
    final payload = provider.buildWirelessDebugQrPayload(pairingCode: code);

    setState(() {
      _qrCode = code;
      _qrPayload = payload;
      _isQrListening = true;
      _feedback = null;
    });

    final ok = await provider.connectWithQrCode(pairingCode: code);
    if (!mounted) return;
    setState(() {
      _isQrListening = false;
      _feedback = ok ? strings.qrSuccess : strings.qrFailed;
      _feedbackIsError = !ok;
    });
    if (ok && mounted) {
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = AppColors.readableOnColor(primary);

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
        side: const BorderSide(color: AppColors.border),
      ),
      child: SizedBox(
        width: 430,
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                    ),
                    child: Icon(Icons.wifi_rounded, size: 18, color: primary),
                  ),
                  const SizedBox(width: AppDimens.sm),
                  Expanded(
                    child: Text(
                      strings.addWifi,
                      style: const TextStyle(
                        fontSize: AppDimens.fontLg,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimens.md),

              // Mode toggle
              Container(
                height: 36,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    _TabChip(
                      label: strings.manual,
                      icon: Icons.lan_rounded,
                      selected: _tab == _WirelessTab.manual,
                      primary: primary,
                      onPrimary: onPrimary,
                      onTap: () => setState(() {
                        _tab = _WirelessTab.manual;
                        _feedback = null;
                      }),
                    ),
                    _TabChip(
                      label: strings.qrCode,
                      icon: Icons.qr_code_2_rounded,
                      selected: _tab == _WirelessTab.qr,
                      primary: primary,
                      onPrimary: onPrimary,
                      onTap: () {
                        setState(() {
                          _tab = _WirelessTab.qr;
                          _feedback = null;
                        });
                        if (!_isQrListening && _qrPayload == null) _startQr();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimens.lg),

              if (_tab == _WirelessTab.manual) ...[
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _ipController,
                        style: const TextStyle(
                          fontSize: AppDimens.fontSm,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          labelText: strings.ipAddress,
                          hintText: '192.168.1.24',
                        ),
                        onSubmitted: (_) => _connectManual(),
                      ),
                    ),
                    const SizedBox(width: AppDimens.sm),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: _portController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                          fontSize: AppDimens.fontSm,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          labelText: strings.port,
                          hintText: '5555',
                        ),
                        onSubmitted: (_) => _connectManual(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimens.md),
                ElevatedButton.icon(
                  onPressed: _isConnecting ? null : _connectManual,
                  icon: _isConnecting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.link_rounded, size: 18),
                  label: Text(strings.connect),
                ),
              ] else ...[
                Text(
                  strings.qrInstructions,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppDimens.md),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                    ),
                    child: _qrPayload != null
                        ? Column(
                            children: [
                              SizedBox(
                                width: 176,
                                height: 176,
                                child: PrettyQrView.data(
                                  data: _qrPayload!,
                                  decoration: const PrettyQrDecoration(
                                    shape: PrettyQrSquaresSymbol(
                                      color: Color(0xFF0B0F12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${strings.pairingCode}: $_qrCode',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0B0F12),
                                ),
                              ),
                            ],
                          )
                        : const SizedBox(width: 176, height: 176),
                  ),
                ),
                const SizedBox(height: AppDimens.md),
                if (_isQrListening)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        strings.waitingForQr,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  )
                else
                  OutlinedButton.icon(
                    onPressed: _startQr,
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                    label: Text(strings.generateQr),
                  ),
              ],

              if (_feedback != null) ...[
                const SizedBox(height: AppDimens.md),
                Container(
                  padding: const EdgeInsets.all(AppDimens.sm),
                  decoration: BoxDecoration(
                    color:
                        (_feedbackIsError ? AppColors.error : AppColors.success)
                            .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                    border: Border.all(
                      color:
                          (_feedbackIsError
                                  ? AppColors.error
                                  : AppColors.success)
                              .withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    _feedback!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: _feedbackIsError
                          ? AppColors.errorLight
                          : AppColors.successLight,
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

class _TabChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color primary;
  final Color onPrimary;
  final VoidCallback onTap;

  const _TabChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.primary,
    required this.onPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: selected ? primary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppDimens.radiusSm + 2),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? onPrimary : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? onPrimary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
