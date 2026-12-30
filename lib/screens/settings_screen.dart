import 'dart:async';
import 'dart:convert';
import 'dart:io' if (dart.library.html) 'package:positive_phill/io_stub.dart'
    as io;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:positive_phill/nav.dart';
import 'package:positive_phill/models/background_gradient_preset.dart';
import 'package:positive_phill/models/board_video_preset.dart';
import 'package:positive_phill/models/card_look.dart';
import 'package:positive_phill/platform/background_image.dart';
import 'package:positive_phill/providers/quest_provider.dart';
import 'package:positive_phill/providers/theme_provider.dart';
import 'package:positive_phill/providers/sanctuary_audio_provider.dart';
import 'package:positive_phill/providers/tts_provider.dart';
import 'package:positive_phill/providers/user_provider.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/services/kokoro_voice.dart';
import 'package:positive_phill/services/local_media_store.dart';
import 'package:positive_phill/services/notifications_service.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/accent_preset_sheet.dart';
import 'package:positive_phill/widgets/background_style_sheet.dart';
import 'package:positive_phill/widgets/board_room_background.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';
import 'package:positive_phill/widgets/home_panel.dart';
import 'package:positive_phill/widgets/sanctuary_sounds_sheet.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final StorageService _storage = StorageService();
  bool _notificationsEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 9, minute: 0);
  String _versionLabel = 'Version';
  String? _customBgPath;
  String? _customBgWeb;
  bool _textBacklightEnabled = true;
  bool _zenModeEnabled = false;
  BackgroundGradientPreset _bgPreset = BackgroundGradientPreset.none;
  BoardVideoPreset _boardVideoPreset = BoardVideoPreset.none;

  @override
  void initState() {
    super.initState();
    _loadNotificationSettings();
    _loadVersion();
    _loadCustomBackground();
    _loadTextBacklight();
    _loadZenMode();
    unawaited(_loadBackgroundPreset());
    unawaited(_loadBoardVideoPreset());
  }

  Future<void> _loadBackgroundPreset() async {
    final p = await _storage.getBackgroundGradientPreset();
    if (mounted) setState(() => _bgPreset = p);
  }

  Future<void> _loadBoardVideoPreset() async {
    final v = await _storage.getBoardVideoPreset();
    if (mounted) setState(() => _boardVideoPreset = v);
  }

  Future<void> _loadTextBacklight() async {
    final enabled = await _storage.getTextBacklightEnabled();
    if (mounted) {
      setState(() => _textBacklightEnabled = enabled);
    }
  }

  Future<void> _loadZenMode() async {
    final enabled = await _storage.getZenModeEnabled();
    if (mounted) {
      setState(() => _zenModeEnabled = enabled);
    }
  }

  Future<void> _loadCustomBackground() async {
    final bgPath = await _storage.getCustomBackgroundPath();
    final bgWeb = await _storage.getCustomBackgroundWeb();
    if (mounted) {
      setState(() {
        _customBgPath = bgPath;
        _customBgWeb = bgWeb;
      });
    }
  }

  Future<void> _pickBackgroundImage() async {
    HapticsService.feedback(FeedbackType.selection);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 70,
      );
      if (picked == null || !mounted) return;
      if (kIsWeb) {
        final bytes = await picked.readAsBytes();
        final b64 = base64Encode(bytes);
        if (b64.length > 4 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showMotionAwareSnackBar(
              const SnackBar(content: Text('Image too large')),
            );
          }
          return;
        }
        await _storage.setCustomBackgroundPath(null);
        await _storage.setCustomBackgroundWeb(b64);
        if (mounted) {
          setState(() {
            _customBgPath = null;
            _customBgWeb = b64;
          });
          ScaffoldMessenger.of(context).showMotionAwareSnackBar(
            const SnackBar(content: Text('Background updated')),
          );
        }
      } else {
        final dir = await getApplicationDocumentsDirectory();
        final ext = picked.path.contains('.')
            ? '.${picked.path.split('.').last}'
            : '.jpg';
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final newPath = path.join(dir.path, 'bg_$timestamp$ext');
        await io.File(picked.path).copy(newPath);
        await _storage.setCustomBackgroundWeb(null);
        await _storage.setCustomBackgroundPath(newPath);
        if (mounted) {
          setState(() {
            _customBgPath = newPath;
            _customBgWeb = null;
          });
          ScaffoldMessenger.of(context).showMotionAwareSnackBar(
            const SnackBar(content: Text('Background updated')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showMotionAwareSnackBar(
          SnackBar(content: Text('Could not set background: $e')),
        );
      }
    }
  }

  Future<void> _openRepositionDialog() async {
    HapticsService.feedback(FeedbackType.selection);
    final align = await _storage.getCustomBackgroundAlignment();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      animationStyle: ReduceMotion.animationStyleOf(context),
      builder: (context) => RepositionDialog(
        bgPath: _customBgPath,
        bgWeb: _customBgWeb,
        initialAlignment: align,
        onSave: (a) async {
          await _storage.setCustomBackgroundAlignment(a);
        },
      ),
    );
  }

  Future<void> _editHomeTitle() async {
    final controller = TextEditingController(
      text: StorageService.homeTitle.value,
    );
    final next = await showDialog<String>(
      context: context,
      animationStyle: ReduceMotion.animationStyleOf(context),
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Home title'),
          content: TextField(
            controller: controller,
            maxLength: 28,
            decoration: const InputDecoration(
              hintText: 'Positive Phill',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, controller.text),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (next == null) return;
    await _storage.setHomeTitle(next);
  }

  Future<void> _pickBackgroundVideo() async {
    HapticsService.feedback(FeedbackType.selection);
    try {
      final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 12 * 1024 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showMotionAwareSnackBar(
          const SnackBar(
              content: Text('Video is too large. Try a shorter clip.')),
        );
        return;
      }
      if (kIsWeb) {
        final previous = StorageService.customVideoWebUrl.value;
        await saveLocalMediaBytes(
          kind: 'video',
          bytes: bytes,
          mime: 'video/mp4',
        );
        final next = await localMediaUrl('video');
        StorageService.customVideoWebUrl.value = next;
        if (previous != null && previous != next) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            revokeLocalMediaUrl(previous);
          });
        }
      } else {
        final ext = picked.path.contains('.')
            ? '.${picked.path.split('.').last}'
            : '.mp4';
        final saved = await saveLocalMedia(
          kind: 'video',
          sourcePath: picked.path,
          extension: ext,
        );
        await _storage.setCustomVideoPath(saved);
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showMotionAwareSnackBar(
          const SnackBar(content: Text('Board video updated')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showMotionAwareSnackBar(
          SnackBar(content: Text('Could not set video: $e')),
        );
      }
    }
  }

  Future<void> _clearCustomVideo() async {
    final previous = StorageService.customVideoWebUrl.value;
    await _storage.setCustomVideoPath(null);
    StorageService.customVideoWebUrl.value = null;
    await clearLocalMedia('video');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      revokeLocalMediaUrl(previous);
    });
    if (mounted) setState(() {});
  }

  Future<void> _toggleKokoro(bool enabled) async {
    HapticsService.feedback(FeedbackType.selection);
    if (!enabled) {
      KokoroVoice.stop();
      await _storage.setKokoroEnabled(false);
      if (mounted) setState(() {});
      return;
    }
    final ok = await KokoroVoice.prepare();
    if (!mounted) return;
    if (ok) {
      await _storage.setKokoroEnabled(true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showMotionAwareSnackBar(
        const SnackBar(content: Text('Kokoro voice is ready')),
      );
    } else {
      await _storage.setKokoroEnabled(false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showMotionAwareSnackBar(
        const SnackBar(content: Text('Could not start the Kokoro voice')),
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _clearBackground() async {
    HapticsService.feedback(FeedbackType.selection);
    try {
      await _storage.clearCustomBackground();
      if (mounted) {
        setState(() {
          _customBgPath = null;
          _customBgWeb = null;
        });
        ScaffoldMessenger.of(context).showMotionAwareSnackBar(
          const SnackBar(content: Text('Background cleared')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showMotionAwareSnackBar(
          SnackBar(content: Text('Could not clear background: $e')),
        );
      }
    }
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(
        () => _versionLabel = 'Version ${info.version} (${info.buildNumber})');
  }

  Future<void> _openExternalUrl(String url) async {
    try {
      final ok =
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showMotionAwareSnackBar(
          const SnackBar(content: Text('Could not open link')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showMotionAwareSnackBar(
          const SnackBar(content: Text('Could not open link')),
        );
      }
    }
  }

  Future<void> _contactSupport() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final subject = Uri.encodeComponent('Positive Phill Support');
      final body = Uri.encodeComponent(
        'Please describe your issue above this line.\n\n---\n'
        'App: Positive Phill\n'
        'Version: ${info.version} (${info.buildNumber})\n'
        'Platform: ${defaultTargetPlatform.name}\n',
      );
      final uri = Uri.parse(
          'mailto:possummattern@gmail.com?subject=$subject&body=$body');
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showMotionAwareSnackBar(
          const SnackBar(content: Text('Could not open email client')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showMotionAwareSnackBar(
          const SnackBar(content: Text('Could not open email client')),
        );
      }
    }
  }

  Future<void> _loadNotificationSettings() async {
    final enabled = await _storage.getNotificationsEnabled();
    final hour = await _storage.getReminderHour();
    final minute = await _storage.getReminderMinute();
    if (mounted) {
      setState(() {
        _notificationsEnabled = enabled;
        _reminderTime = TimeOfDay(hour: hour, minute: minute);
      });
    }
  }

  Future<void> _onNotificationsToggle(bool value) async {
    HapticsService.feedback(FeedbackType.selection);
    try {
      if (value) {
        await NotificationsService.instance.init();
        await _storage.setNotificationsEnabled(true);
        await NotificationsService.instance
            .scheduleDailyAffirmation(time: _reminderTime);
        if (mounted) {
          setState(() => _notificationsEnabled = true);
          ScaffoldMessenger.of(context).showMotionAwareSnackBar(
            const SnackBar(content: Text('Daily reminders enabled')),
          );
        }
      } else {
        await NotificationsService.instance.cancelDailyAffirmation();
        await _storage.setNotificationsEnabled(false);
        if (mounted) {
          setState(() => _notificationsEnabled = false);
          ScaffoldMessenger.of(context).showMotionAwareSnackBar(
            const SnackBar(content: Text('Daily reminders disabled')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showMotionAwareSnackBar(
          SnackBar(content: Text('Could not update reminders: $e')),
        );
      }
    }
  }

  Future<void> _onReminderTimeTap() async {
    HapticsService.feedback(FeedbackType.selection);
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (picked != null && mounted) {
      setState(() => _reminderTime = picked);
      await _storage.setReminderTime(picked.hour, picked.minute);
      if (_notificationsEnabled) {
        await NotificationsService.instance
            .scheduleDailyAffirmation(time: picked);
      }
    }
  }

  void _showResetDialog(BuildContext context) {
    showDialog(
      context: context,
      animationStyle: ReduceMotion.animationStyleOf(context),
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Reset Progress'),
          content: const Text(
            'Are you sure you want to reset all your progress? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                final user = context.read<UserProvider>();
                final quest = context.read<QuestProvider>();
                final messenger = ScaffoldMessenger.of(context);
                await user.resetProgress();
                await quest.reset();
                if (!context.mounted) return;
                messenger.showMotionAwareSnackBar(
                  const SnackBar(content: Text('Progress reset successfully')),
                );
              },
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
  }

  void _showVoicePickerSheet(BuildContext context, TtsProvider tts) {
    if (tts.availableVoices.isEmpty) {
      ScaffoldMessenger.of(context).showMotionAwareSnackBar(
        const SnackBar(content: Text('No voices available on this device')),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: ReduceMotion.animationStyleOf(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final colorScheme = Theme.of(ctx).colorScheme;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.5,
          maxChildSize: 0.85,
          builder: (_, scrollCtrl) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Choose Voice',
                    style: Theme.of(ctx).textTheme.titleMedium),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  controller: scrollCtrl,
                  itemCount: tts.availableVoices.length,
                  itemBuilder: (_, i) {
                    final v = tts.availableVoices[i];
                    final name = v['name'] ?? '';
                    final locale = v['locale'] ?? '';
                    final isSelected = tts.selectedVoiceName == name;
                    return ListTile(
                      title: Text(name),
                      subtitle: locale.isNotEmpty ? Text(locale) : null,
                      trailing: isSelected
                          ? Icon(Icons.check, color: colorScheme.primary)
                          : null,
                      onTap: () async {
                        await tts.setVoice(name, locale);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  String _appearanceBackgroundSubtitle() {
    if (_boardVideoPreset != BoardVideoPreset.none) {
      return '${_boardVideoPreset.displayName} · ${_bgPreset.displayName}';
    }
    return _bgPreset.displayName;
  }

  Widget _sectionHeader(BuildContext context, String title) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Text(
        title,
        style: textTheme.titleSmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _group(BuildContext context, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: ValueListenableBuilder<double>(
        valueListenable: StorageService.panelOpacity,
        builder: (context, _, __) {
          return Material(
            color: glassFill(context, boost: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final themeProvider = context.watch<ThemeProvider>();
    final tts = context.watch<TtsProvider>();
    final sanctuary = context.watch<SanctuaryAudioProvider>();

    return BoardRoomBackground(
      builder: (context, busyBackdrop) {
        final foreground = boardRoomForeground(context, busyBackdrop);
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text('Settings', style: TextStyle(color: foreground)),
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: foreground),
              onPressed: () => context.pop(),
            ),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView(
                children: [
                  // ─────────────────────────────────────────────────────────────
                  // APPEARANCE
                  // ─────────────────────────────────────────────────────────────
                  const SizedBox(height: AppSpacing.md),
                  _group(context, [
                    _sectionHeader(context, 'Appearance'),
                    ValueListenableBuilder<double>(
                      valueListenable: StorageService.panelOpacity,
                      builder: (context, opacity, _) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ListTile(
                              leading: Icon(Icons.opacity,
                                  color: colorScheme.primary),
                              title: const Text('See-through panels'),
                              subtitle: Text(
                                opacity >= 0.98
                                    ? 'Solid'
                                    : 'Let the background show through',
                              ),
                            ),
                            Padding(
                              padding: AppSpacing.horizontalLg,
                              child: Slider(
                                value: opacity,
                                min: 0.22,
                                max: 1.0,
                                onChanged: (value) {
                                  StorageService().setPanelOpacity(value);
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    ListTile(
                      leading:
                          Icon(Icons.format_size, color: colorScheme.primary),
                      title: const Text('Card text'),
                      subtitle: ValueListenableBuilder<CardTextSize>(
                        valueListenable: StorageService.cardTextSize,
                        builder: (context, size, _) => Text(size.displayName),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: ValueListenableBuilder<CardTextSize>(
                        valueListenable: StorageService.cardTextSize,
                        builder: (context, selected, _) {
                          return Wrap(
                            spacing: 8,
                            children: [
                              for (final size in CardTextSize.values)
                                ChoiceChip(
                                  label: Text(size.displayName),
                                  selected: selected == size,
                                  onSelected: (_) {
                                    HapticsService.feedback(
                                        FeedbackType.selection);
                                    _storage.setCardTextSize(size);
                                  },
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    ListTile(
                      leading: Icon(Icons.style_outlined,
                          color: colorScheme.primary),
                      title: const Text('Card tint'),
                      subtitle: ValueListenableBuilder<CardTint>(
                        valueListenable: StorageService.cardTint,
                        builder: (context, tint, _) => Text(tint.displayName),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: ValueListenableBuilder<CardTint>(
                        valueListenable: StorageService.cardTint,
                        builder: (context, selected, _) {
                          return Wrap(
                            spacing: 8,
                            children: [
                              for (final tint in CardTint.values)
                                Semantics(
                                  button: true,
                                  selected: selected == tint,
                                  label: '${tint.displayName} card tint',
                                  child: Tooltip(
                                    message: tint.displayName,
                                    child: GestureDetector(
                                      onTap: () {
                                        HapticsService.feedback(
                                            FeedbackType.selection);
                                        _storage.setCardTint(tint);
                                      },
                                      child: CircleAvatar(
                                        radius: 16,
                                        backgroundColor:
                                            tint.swatch(colorScheme),
                                        child: selected == tint
                                            ? Icon(
                                                Icons.check,
                                                size: 16,
                                                color: tint
                                                            .swatch(colorScheme)
                                                            .computeLuminance() >
                                                        0.55
                                                    ? Colors.black
                                                    : Colors.white,
                                              )
                                            : null,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    ListTile(
                      leading: Icon(Icons.wb_sunny_outlined,
                          color: colorScheme.primary),
                      title: const Text("Today's glance"),
                      subtitle: const Text(
                          'See today\'s line on its own, ready for a home-screen or lock-screen widget'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(AppRoutes.glance),
                    ),
                    ListTile(
                      leading: Icon(Icons.nightlight_round,
                          color: colorScheme.primary),
                      title: const Text('Stay'),
                      subtitle: const Text(
                          'Keep a chosen line on a black screen, with calm music if you want it'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(AppRoutes.stay),
                    ),
                    ListTile(
                      leading: Icon(Icons.title, color: colorScheme.primary),
                      title: const Text('Home title'),
                      subtitle: ValueListenableBuilder<String>(
                        valueListenable: StorageService.homeTitle,
                        builder: (context, title, _) => Text(title),
                      ),
                      trailing: const Icon(Icons.edit, size: 20),
                      onTap: _editHomeTitle,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: ValueListenableBuilder<int?>(
                        valueListenable: StorageService.homeTitleColor,
                        builder: (context, selected, _) {
                          const colors = <int?>[
                            null,
                            0xFFFFFFFF,
                            0xFFFFF8F1,
                            0xFF6F5CFF,
                            0xFF1FB8AE,
                            0xFFFF9F6B,
                            0xFF1A1730,
                          ];
                          return Wrap(
                            spacing: 8,
                            children: [
                              for (final value in colors)
                                GestureDetector(
                                  onTap: () =>
                                      _storage.setHomeTitleColor(value),
                                  child: CircleAvatar(
                                    radius: 14,
                                    backgroundColor: value == null
                                        ? colorScheme.surfaceContainerHighest
                                        : Color(value),
                                    child: selected == value
                                        ? Icon(
                                            Icons.check,
                                            size: 16,
                                            color: value == 0xFFFFFFFF ||
                                                    value == 0xFFFFF8F1
                                                ? Colors.black
                                                : Colors.white,
                                          )
                                        : null,
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    SwitchListTile(
                      title: const Text('Text Backlight'),
                      subtitle: const Text(
                          'Adds a subtle shadow behind text for readability'),
                      value: _textBacklightEnabled,
                      onChanged: (value) async {
                        HapticsService.feedback(FeedbackType.selection);
                        await _storage.setTextBacklightEnabled(value);
                        if (mounted) {
                          setState(() => _textBacklightEnabled = value);
                        }
                      },
                      secondary: Icon(Icons.text_fields,
                          color: colorScheme.primary, size: 24),
                    ),
                    SwitchListTile(
                      title: const Text('Dark Mode'),
                      subtitle: const Text('Toggle dark theme'),
                      value: themeProvider.themeMode == ThemeMode.dark,
                      onChanged: (value) {
                        HapticsService.feedback(FeedbackType.selection);
                        themeProvider.setThemeMode(
                          value ? ThemeMode.dark : ThemeMode.light,
                        );
                      },
                      secondary: Icon(
                        themeProvider.themeMode == ThemeMode.dark
                            ? Icons.dark_mode
                            : Icons.light_mode,
                        color: colorScheme.primary,
                        size: 24,
                      ),
                    ),
                    ListTile(
                      leading: Icon(Icons.palette_outlined,
                          color: colorScheme.primary),
                      title: const Text('Accent Color'),
                      subtitle: Text(themeProvider.accentPreset.displayName),
                      trailing: const Icon(Icons.chevron_right, size: 20),
                      onTap: () async {
                        HapticsService.feedback(FeedbackType.selection);
                        await showAccentPresetSheet(context);
                      },
                    ),
                    SwitchListTile(
                      title: const Text('Focus Mode'),
                      subtitle: const Text(
                          'Hide XP, streak, and buttons for a calmer experience'),
                      value: _zenModeEnabled,
                      onChanged: (value) async {
                        HapticsService.feedback(FeedbackType.selection);
                        await _storage.setZenModeEnabled(value);
                        if (mounted) setState(() => _zenModeEnabled = value);
                      },
                      secondary: Icon(Icons.self_improvement,
                          color: colorScheme.primary, size: 24),
                    ),
                    ValueListenableBuilder<bool>(
                      valueListenable: StorageService.reduceMotion,
                      builder: (context, reduceMotion, _) {
                        final systemReduces =
                            ReduceMotion.systemRequestOf(context);
                        return SwitchListTile(
                          title: const Text('Reduce Motion'),
                          subtitle: Text(
                            systemReduces && !reduceMotion
                                ? 'Already on from your device accessibility '
                                    'settings: posters replace video and glow, '
                                    'light, and animations are minimized'
                                : 'Show still posters instead of video and minimize '
                                    'glow, light, and animations',
                          ),
                          value: reduceMotion,
                          onChanged: (value) async {
                            HapticsService.feedback(FeedbackType.selection);
                            await _storage.setReduceMotion(value);
                          },
                          secondary: Icon(Icons.motion_photos_off,
                              color: colorScheme.primary, size: 24),
                        );
                      },
                    ),
                    ListTile(
                      leading: Icon(Icons.gradient, color: colorScheme.primary),
                      title: const Text('Background Style'),
                      subtitle: Text(_appearanceBackgroundSubtitle()),
                      trailing: const Icon(Icons.chevron_right, size: 20),
                      onTap: () async {
                        HapticsService.feedback(FeedbackType.selection);
                        await showBackgroundStyleSheet(
                          context,
                          initial: _bgPreset,
                          onPickImage: _pickBackgroundImage,
                        );
                        final p = await _storage.getBackgroundGradientPreset();
                        final vid = await _storage.getBoardVideoPreset();
                        if (mounted) {
                          setState(() {
                            _bgPreset = p;
                            _boardVideoPreset = vid;
                          });
                        }
                      },
                    ),
                    ListTile(
                      leading:
                          Icon(Icons.wallpaper, color: colorScheme.primary),
                      title: const Text('Inspirational Board'),
                      subtitle: Text(
                        _boardVideoPreset == BoardVideoPreset.none
                            ? 'Choose an inspirational photo'
                            : 'Photo shows beneath video until it loads, or clear video',
                      ),
                      trailing: (_customBgPath != null || _customBgWeb != null)
                          ? IconButton(
                              icon:
                                  Icon(Icons.close, color: colorScheme.primary),
                              onPressed: _clearBackground,
                            )
                          : null,
                      onTap: _pickBackgroundImage,
                    ),
                    ListTile(
                      leading: Icon(Icons.video_library_outlined,
                          color: colorScheme.primary),
                      title: const Text('Board video'),
                      subtitle:
                          const Text('A new upload replaces the current video'),
                      trailing: (StorageService.customVideoPath.value != null ||
                              StorageService.customVideoWebUrl.value != null)
                          ? IconButton(
                              icon:
                                  Icon(Icons.close, color: colorScheme.primary),
                              onPressed: _clearCustomVideo,
                            )
                          : null,
                      onTap: _pickBackgroundVideo,
                    ),
                    if (_customBgPath != null || _customBgWeb != null)
                      ListTile(
                        leading: Icon(Icons.center_focus_strong,
                            color: colorScheme.primary),
                        title: const Text('Reposition Background'),
                        subtitle: const Text('Adjust how the image is framed'),
                        trailing: const Icon(Icons.open_in_new, size: 20),
                        onTap: _openRepositionDialog,
                      ),
                  ]),
                  _group(context, [
                    _sectionHeader(context, 'Voice'),
                    SwitchListTile(
                      title: const Text('Voice Enabled'),
                      subtitle: const Text('Read affirmations aloud'),
                      value: tts.voiceEnabled,
                      onChanged: (value) {
                        HapticsService.feedback(FeedbackType.selection);
                        tts.setVoiceEnabled(value);
                      },
                      secondary: Icon(Icons.record_voice_over,
                          color: colorScheme.primary, size: 24),
                    ),
                    SwitchListTile(
                      title: const Text('Auto-Read'),
                      subtitle: const Text(
                          'Speak each affirmation when swiped. Leave this off for a quieter session.'),
                      value: tts.autoRead,
                      onChanged: tts.voiceEnabled
                          ? (value) {
                              HapticsService.feedback(FeedbackType.selection);
                              tts.setAutoRead(value);
                            }
                          : null,
                      secondary: Icon(Icons.autorenew,
                          color: colorScheme.primary, size: 24),
                    ),
                    SwitchListTile(
                      title: const Text('Auto-Play'),
                      subtitle: const Text(
                          'Starts when you open the app. Read and slide through Today\'s Affirmations and Daily Session hands-free.'),
                      value: tts.autoPlay,
                      onChanged: (value) {
                        HapticsService.feedback(FeedbackType.selection);
                        tts.setAutoPlay(value);
                      },
                      secondary: Icon(Icons.play_circle_outline,
                          color: colorScheme.primary, size: 24),
                    ),
                    SwitchListTile(
                      title: const Text('Loop'),
                      subtitle: const Text(
                          'Start again after the last card while Auto-Play is on.'),
                      value: tts.loopDeck,
                      onChanged: tts.autoPlay
                          ? (value) {
                              HapticsService.feedback(FeedbackType.selection);
                              tts.setLoopDeck(value);
                            }
                          : null,
                      secondary: Icon(Icons.repeat,
                          color: colorScheme.primary, size: 24),
                    ),
                    Padding(
                      padding: AppSpacing.horizontalLg,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Speech Rate',
                                  style:
                                      Theme.of(context).textTheme.bodyMedium),
                              Text(tts.speechRate.toStringAsFixed(2),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                          color: colorScheme.onSurfaceVariant)),
                            ],
                          ),
                          Text(
                            '0.50 is the natural pace. The system voice is used until you pick one.',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                          ),
                          Slider(
                            value: tts.speechRate,
                            min: 0.25,
                            max: 1.0,
                            divisions: 15,
                            onChanged: tts.voiceEnabled
                                ? (v) => tts.setSpeechRate(v)
                                : null,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Pitch',
                                  style:
                                      Theme.of(context).textTheme.bodyMedium),
                              Text(tts.pitch.toStringAsFixed(2),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                          color: colorScheme.onSurfaceVariant)),
                            ],
                          ),
                          Slider(
                            value: tts.pitch,
                            min: 0.5,
                            max: 2.0,
                            divisions: 15,
                            onChanged: tts.voiceEnabled
                                ? (v) => tts.setPitch(v)
                                : null,
                          ),
                        ],
                      ),
                    ),
                    if (tts.availableVoices.isNotEmpty)
                      ListTile(
                        leading: Icon(Icons.mic, color: colorScheme.primary),
                        title: const Text('Voice'),
                        subtitle: Text(tts.voiceSubtitle),
                        trailing: const Icon(Icons.chevron_right, size: 20),
                        onTap: tts.voiceEnabled
                            ? () => _showVoicePickerSheet(context, tts)
                            : null,
                      ),
                    SwitchListTile(
                      secondary:
                          Icon(Icons.auto_awesome, color: colorScheme.primary),
                      title: const Text('Kokoro voice'),
                      subtitle: Text(
                        KokoroVoice.supported
                            ? 'Installed with the web app. Natural speech stays on this device.'
                            : 'Available in the web app. This device uses its best installed voice.',
                      ),
                      value: KokoroVoice.supported &&
                          StorageService.kokoroEnabled.value,
                      onChanged: KokoroVoice.supported && tts.voiceEnabled
                          ? _toggleKokoro
                          : null,
                    ),
                    ListTile(
                      leading: Icon(Icons.play_circle_outline,
                          color: colorScheme.primary),
                      title: const Text('Preview Voice'),
                      subtitle: const Text('Hear the current voice settings'),
                      onTap: tts.voiceEnabled
                          ? () {
                              HapticsService.feedback(FeedbackType.selection);
                              tts.preview();
                            }
                          : null,
                    ),
                    ListTile(
                      leading: Icon(Icons.graphic_eq_rounded,
                          color: colorScheme.primary),
                      title: const Text('Sanctuary Sounds'),
                      subtitle: Text(sanctuary.settingsSubtitle()),
                      trailing: const Icon(Icons.chevron_right, size: 20),
                      onTap: () {
                        HapticsService.feedback(FeedbackType.selection);
                        showSanctuarySoundsSheet(context);
                      },
                    ),
                  ]),
                  _group(context, [
                    _sectionHeader(context, 'Reminders'),
                    SwitchListTile(
                      title: const Text('Daily Reminders'),
                      subtitle: const Text('Get notified for daily sessions'),
                      value: _notificationsEnabled,
                      onChanged: _onNotificationsToggle,
                      secondary:
                          Icon(Icons.notifications, color: colorScheme.primary),
                    ),
                    ListTile(
                      leading: Icon(Icons.schedule, color: colorScheme.primary),
                      title: const Text('Reminder Time'),
                      subtitle: Text(_reminderTime.format(context)),
                      trailing: const Icon(Icons.edit, size: 20),
                      onTap: _onReminderTimeTap,
                    ),
                  ]),
                  _group(context, [
                    _sectionHeader(context, 'Progress'),
                    ListTile(
                      leading: Icon(Icons.refresh, color: colorScheme.error),
                      title: const Text('Reset Progress'),
                      subtitle:
                          const Text('Clear all XP, levels, and favorites'),
                      onTap: () {
                        HapticsService.feedback(FeedbackType.warning);
                        _showResetDialog(context);
                      },
                    ),
                  ]),
                  _group(context, [
                    _sectionHeader(context, 'About'),
                    ListTile(
                      leading:
                          Icon(Icons.spa_outlined, color: colorScheme.primary),
                      title: const Text('Positive Phill'),
                      subtitle: Text(
                        '$_versionLabel\n'
                        'Gentle affirmations for everyday calm.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.35,
                            ),
                      ),
                      isThreeLine: true,
                    ),
                    ListTile(
                      leading: Icon(Icons.apartment_outlined,
                          color: colorScheme.primary),
                      title: const Text('Possum Mattern Studios'),
                      subtitle: const Text('Small studio, thoughtful apps'),
                    ),
                    ListTile(
                      leading: Icon(Icons.language, color: colorScheme.primary),
                      title: const Text('Website'),
                      subtitle: const Text('possummatternstudios.com'),
                      trailing: const Icon(Icons.open_in_new, size: 20),
                      onTap: () {
                        HapticsService.feedback(FeedbackType.selection);
                        _openExternalUrl('https://possummatternstudios.com');
                      },
                    ),
                    ListTile(
                      leading:
                          Icon(Icons.mail_outline, color: colorScheme.primary),
                      title: const Text('Contact'),
                      subtitle: const Text(
                          'Questions or feedback. We read every note.'),
                      trailing: const Icon(Icons.open_in_new, size: 20),
                      onTap: () {
                        HapticsService.feedback(FeedbackType.selection);
                        _contactSupport();
                      },
                    ),
                    ListTile(
                      leading:
                          Icon(Icons.privacy_tip, color: colorScheme.primary),
                      title: const Text('Privacy'),
                      subtitle: const Text('How we handle your data'),
                      trailing: const Icon(Icons.open_in_new, size: 20),
                      onTap: () {
                        HapticsService.feedback(FeedbackType.selection);
                        _openExternalUrl(
                            'https://positivephill.github.io/positive-phill/privacy.html');
                      },
                    ),
                    ListTile(
                      leading: Icon(Icons.grid_view_outlined,
                          color: colorScheme.primary),
                      title: const Text('YouImageFlip'),
                      subtitle:
                          const Text('A quiet companion game, kept off Home'),
                      trailing: const Icon(Icons.chevron_right, size: 20),
                      onTap: () {
                        HapticsService.feedback(FeedbackType.selection);
                        context.push('/webview');
                      },
                    ),
                    for (final preset in [
                      BoardVideoPreset.oceanCalm,
                      BoardVideoPreset.canopyLight,
                    ])
                      if (preset.creditUrl != null)
                        ListTile(
                          leading: Icon(Icons.movie_outlined,
                              color: colorScheme.onSurfaceVariant),
                          title: Text(
                            'Background video credit',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                          ),
                          subtitle: Text(
                            preset.creditLabel ?? '',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                          ),
                          trailing: Icon(Icons.open_in_new,
                              size: 18, color: colorScheme.onSurfaceVariant),
                          onTap: () {
                            HapticsService.feedback(FeedbackType.selection);
                            final url = preset.creditUrl;
                            if (url != null) _openExternalUrl(url);
                          },
                        ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      child: Text(
                        'Positive Phill supports daily wellbeing and is not a substitute '
                        'for professional care.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.4,
                            ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// RepositionDialog (unchanged)
// ──────────────────────────────────────────────────────────────────────────────

class RepositionDialog extends StatefulWidget {
  final String? bgPath;
  final String? bgWeb;
  final Alignment initialAlignment;
  final Future<void> Function(Alignment) onSave;

  const RepositionDialog({
    super.key,
    required this.bgPath,
    required this.bgWeb,
    required this.initialAlignment,
    required this.onSave,
  });

  @override
  State<RepositionDialog> createState() => _RepositionDialogState();
}

class _RepositionDialogState extends State<RepositionDialog> {
  late double _x;
  late double _y;

  @override
  void initState() {
    super.initState();
    _x = widget.initialAlignment.x;
    _y = widget.initialAlignment.y;
  }

  Alignment get _alignment =>
      Alignment(_x.clamp(-1.0, 1.0), _y.clamp(-1.0, 1.0));

  Widget _buildPreview() {
    final align = _alignment;
    if (kIsWeb && widget.bgWeb != null && widget.bgWeb!.isNotEmpty) {
      try {
        final bytes = base64Decode(widget.bgWeb!);
        return Image.memory(bytes, fit: BoxFit.cover, alignment: align);
      } catch (_) {
        return const Center(child: Text('Preview unavailable'));
      }
    }
    if (!kIsWeb && widget.bgPath != null && widget.bgPath!.isNotEmpty) {
      return BackgroundImageBuilder.build(widget.bgPath!, alignment: align);
    }
    return const Center(child: Text('Preview unavailable'));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('Reposition Background'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: _buildPreview(),
              ),
            ),
            const SizedBox(height: 24),
            Text('Move Left / Right', style: textTheme.titleSmall),
            Slider(
              value: _x,
              min: -1.0,
              max: 1.0,
              onChanged: (v) => setState(() => _x = v),
            ),
            Text('Move Up / Down', style: textTheme.titleSmall),
            Slider(
              value: _y,
              min: -1.0,
              max: 1.0,
              onChanged: (v) => setState(() => _y = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => setState(() {
            _x = 0;
            _y = 0;
          }),
          child: const Text('Reset'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            await widget.onSave(_alignment);
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
