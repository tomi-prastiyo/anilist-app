import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../notifications/presentation/notification_settings_provider.dart';

/// Settings card controlling airing reminders and background AniList inbox alerts.
class NotificationsSettingsCard extends ConsumerWidget {
  final Color cardBg;
  final Color cardBorder;
  final Color textSecondary;
  final bool isDark;
  final bool isAuthenticated;
  final NotificationSettings notifSettings;

  const NotificationsSettingsCard({
    super.key,
    required this.cardBg,
    required this.cardBorder,
    required this.textSecondary,
    required this.isDark,
    required this.isAuthenticated,
    required this.notifSettings,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(notificationSettingsProvider.notifier);
    final accent = context.appAccent;
    final buttonFg = AppColors.foregroundOn(accent);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Enable Notifications',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notifSettings.statusSummary(isAuthenticated: isAuthenticated),
                      style: TextStyle(fontSize: 11.5, color: textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch.adaptive(
                key: const ValueKey('notifications_master_switch'),
                value: notifSettings.enabled,
                activeTrackColor: accent,
                onChanged: (next) async {
                  HapticFeedback.selectionClick();
                  final messenger = ScaffoldMessenger.of(context);
                  final res = await notifier.setMasterEnabled(next);
                  if (!context.mounted) return;
                  if (res == NotificationToggleResult.permissionDenied) {
                    messenger
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          content: const Text(
                            'Notification permission denied. Enable it in system settings.',
                          ),
                          backgroundColor: AppColors.statusDropped,
                          action: SnackBarAction(
                            label: 'Open Settings',
                            textColor: Colors.white,
                            onPressed: () => notifier.openSystemSettings(),
                          ),
                        ),
                      );
                  } else if (res == NotificationToggleResult.disabled) {
                    messenger
                      ..clearSnackBars()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text(
                            'All notifications and background checks disabled',
                          ),
                          duration: Duration(seconds: 2),
                        ),
                      );
                  }
                },
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: notifSettings.enabled
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 14),
                      Divider(color: cardBorder, height: 1),
                      const SizedBox(height: 12),

                      // Sub-setting 1: Airing Reminders
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Episode Airing Reminders',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Local schedule for anime in Watching list',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Switch.adaptive(
                            key: const ValueKey('notif_airing_switch'),
                            value: notifSettings.airingReminders,
                            activeTrackColor: accent,
                            onChanged: (val) {
                              HapticFeedback.selectionClick();
                              notifier.setAiringReminders(val);
                            },
                          ),
                        ],
                      ),
                      if (notifSettings.airingReminders) ...[
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Reminder timing',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: textSecondary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: context.appInputSurface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: cardBorder),
                              ),
                              child: DropdownButton<int>(
                                value: [0, 15, 30, 60]
                                        .contains(notifSettings.airingLeadMinutes)
                                    ? notifSettings.airingLeadMinutes
                                    : 0,
                                dropdownColor: context.appSurface,
                                underline: const SizedBox.shrink(),
                                icon: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 0,
                                    child: Text('At air time',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                  DropdownMenuItem(
                                    value: 15,
                                    child: Text('15 min before',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                  DropdownMenuItem(
                                    value: 30,
                                    child: Text('30 min before',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                  DropdownMenuItem(
                                    value: 60,
                                    child: Text('1 hour before',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val == null) return;
                                  HapticFeedback.selectionClick();
                                  notifier.setAiringLeadMinutes(val);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      Divider(color: cardBorder, height: 1),
                      const SizedBox(height: 12),

                      // Sub-setting 2: AniList Background Inbox Alerts
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'AniList Inbox Alerts',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isAuthenticated
                                      ? 'Periodic background check via WorkManager'
                                      : 'Sign in with AniList to enable inbox polling',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Switch.adaptive(
                            key: const ValueKey('notif_inbox_switch'),
                            value: notifSettings.anilistInbox && isAuthenticated,
                            activeTrackColor: accent,
                            onChanged: isAuthenticated
                                ? (val) {
                                    HapticFeedback.selectionClick();
                                    notifier.setAnilistInbox(val);
                                  }
                                : null,
                          ),
                        ],
                      ),
                      if (notifSettings.anilistInbox && isAuthenticated) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _NotifFilterChip(
                              label: 'Replies & Mentions',
                              selected: notifSettings.inboxReplies,
                              accent: accent,
                              onTap: (v) => notifier.setInboxReplies(v),
                            ),
                            _NotifFilterChip(
                              label: 'Likes & Follows',
                              selected: notifSettings.inboxSocial,
                              accent: accent,
                              onTap: (v) => notifier.setInboxSocial(v),
                            ),
                            _NotifFilterChip(
                              label: 'Airing & Media',
                              selected: notifSettings.inboxAiring,
                              accent: accent,
                              onTap: (v) => notifier.setInboxAiring(v),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Check interval',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: textSecondary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: context.appInputSurface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: cardBorder),
                              ),
                              child: DropdownButton<int>(
                                value: [15, 30, 60, 180]
                                        .contains(notifSettings.checkIntervalMinutes)
                                    ? notifSettings.checkIntervalMinutes
                                    : 30,
                                dropdownColor: context.appSurface,
                                underline: const SizedBox.shrink(),
                                icon: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 15,
                                    child: Text('Every 15 min',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                  DropdownMenuItem(
                                    value: 30,
                                    child: Text('Every 30 min',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                  DropdownMenuItem(
                                    value: 60,
                                    child: Text('Every 1 hour',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                  DropdownMenuItem(
                                    value: 180,
                                    child: Text('Every 3 hours',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val == null) return;
                                  HapticFeedback.selectionClick();
                                  notifier.setCheckIntervalMinutes(val);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      Divider(color: cardBorder, height: 1),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () async {
                              HapticFeedback.lightImpact();
                              final messenger = ScaffoldMessenger.of(context);
                              final sent = await notifier.sendTestNotification();
                              if (!context.mounted) return;
                              messenger
                                ..clearSnackBars()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      sent
                                          ? 'Test notification sent!'
                                          : 'Notification permission missing on this device',
                                    ),
                                    backgroundColor: sent
                                        ? AppColors.scoreHigh
                                        : AppColors.statusDropped,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: buttonFg,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            icon: const Icon(
                              Icons.notifications_active_rounded,
                              size: 16,
                            ),
                            label: const Text(
                              'Send Test',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              notifier.openSystemSettings();
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: textSecondary,
                              side: BorderSide(color: cardBorder),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            icon: const Icon(Icons.settings_outlined, size: 16),
                            label: const Text(
                              'System Settings',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _NotifFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final ValueChanged<bool> onTap;

  const _NotifFilterChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? accent : context.appTextSecondary,
        ),
      ),
      selected: selected,
      onSelected: (next) {
        HapticFeedback.selectionClick();
        onTap(next);
      },
      selectedColor: accent.withValues(alpha: 0.16),
      backgroundColor: context.appInputSurface,
      checkmarkColor: accent,
      side: BorderSide(color: selected ? accent : context.appBorder),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
