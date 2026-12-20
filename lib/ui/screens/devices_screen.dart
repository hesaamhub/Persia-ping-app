import 'package:flutter/material.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../widgets/liquid_glass.dart';

class DevicesScreen extends StatefulWidget {
  final AppController controller;
  const DevicesScreen({super.key, required this.controller});

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.controller.isAuthenticated) {
        widget.controller.loadDevices();
      }
    });
  }

  Future<void> _confirmRemove(BuildContext context, DeviceInfo device) async {
    final s = AppStrings(widget.controller.isPersian);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('remove_device_confirm_dialog'),
        title: Text(s.removeDeviceDialogTitle),
        content: Text('${device.deviceLabel}\n\n${s.removeDeviceDialogBody}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.cancelBtn),
          ),
          FilledButton(
            key: const Key('confirm_remove_device_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: PersiaColors.dangerRed,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.removeDeviceBtn),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.controller.removeDevice(device.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final s = AppStrings(c.isPersian);
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

        return Directionality(
          textDirection: c.isPersian ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            extendBodyBehindAppBar: true,
            appBar: AppBar(
              title: Text(s.devicesTitle),
              actions: [
                IconButton(
                  tooltip: s.refreshServers,
                  onPressed: c.loadingDevices ? null : c.loadDevices,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            body: AmbientBackdrop(
              child: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    LiquidGlassCard(
                      key: const Key('devices_cooldown_notice'),
                      borderRadius: 22,
                      padding: const EdgeInsets.all(14),
                      overrideBorder:
                          PersiaColors.skyAccent.withValues(alpha: 0.4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SquircleIconWell(
                            icon: Icons.schedule_rounded,
                            tone: SquircleTone.blue,
                            size: 36,
                            iconSize: 18,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.cooldownNoticeTitle,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  s.cooldownNoticeBody,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: muted,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (c.errorMessage != null) ...[
                      const SizedBox(height: 12),
                      LiquidGlassCard(
                        key: const Key('devices_error_banner'),
                        danger: true,
                        borderRadius: 18,
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          c.errorMessage!,
                          style: const TextStyle(
                            color: PersiaColors.dangerRed,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    if (c.infoMessage != null) ...[
                      const SizedBox(height: 12),
                      LiquidGlassCard(
                        borderRadius: 18,
                        padding: const EdgeInsets.all(12),
                        overrideBorder:
                            PersiaColors.mintSuccess.withValues(alpha: 0.5),
                        child: Text(
                          c.infoMessage!,
                          style: const TextStyle(
                            color: PersiaColors.mintSuccess,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (c.loadingDevices && c.devices.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (c.devices.isEmpty)
                      LiquidGlassCard(
                        borderRadius: 24,
                        padding: const EdgeInsets.all(28),
                        child: Center(
                          child: Text(
                            s.noDevicesFound,
                            style: TextStyle(color: muted),
                          ),
                        ),
                      )
                    else
                      ...c.devices.map(
                        (device) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: LiquidGlassCard(
                            key: Key('device_tile_${device.id}'),
                            borderRadius: 22,
                            highlighted: device.isCurrent,
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                SquircleIconWell(
                                  icon: Icons.smartphone_rounded,
                                  tone: device.isCurrent
                                      ? SquircleTone.activeBlue
                                      : SquircleTone.slate,
                                  size: 38,
                                  iconSize: 19,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              device.deviceLabel,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          if (device.isCurrent) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: PersiaColors.primaryBlue
                                                    .withValues(alpha: 0.14),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                s.currentDeviceBadge,
                                                style: const TextStyle(
                                                  color:
                                                      PersiaColors.primaryBlue,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        device.slotIndex != null
                                            ? '${device.platform} · ${s.slotLabel(device.slotIndex!)}'
                                            : '${device.platform} · ${s.unassignedSlot}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: muted,
                                        ),
                                      ),
                                      if (device.isCurrent) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          s.currentDeviceNonRemovable,
                                          key: const Key(
                                            'current_device_non_removable',
                                          ),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: PersiaColors.primaryBlue,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (device.canRemove)
                                  TextButton.icon(
                                    key: Key('remove_device_${device.id}'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: PersiaColors.dangerRed,
                                    ),
                                    onPressed: c.busy
                                        ? null
                                        : () => _confirmRemove(context, device),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                    ),
                                    label: Text(s.removeDeviceBtn),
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
          ),
        );
      },
    );
  }
}
