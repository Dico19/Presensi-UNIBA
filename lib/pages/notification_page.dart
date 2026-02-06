// lib/pages/notification_page.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/app_background.dart';
import '../services/notification_service.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  // prefs keys
  static const kEnabled = 'notif_enabled';
  static const kScheduleReminder = 'notif_schedule_reminder';
  static const kPresenceReminder = 'notif_presence_reminder';
  static const kSystemInfo = 'notif_system_info';
  static const kSound = 'notif_sound';
  static const kVibrate = 'notif_vibrate';
  static const kMinutesBefore = 'notif_minutes_before';
  static const kDnd = 'notif_dnd';
  static const kDndStart = 'notif_dnd_start'; // "22:00"
  static const kDndEnd = 'notif_dnd_end'; // "06:00"

  bool enabled = true;
  bool scheduleReminder = true;
  bool presenceReminder = true;
  bool systemInfo = true;
  bool sound = true;
  bool vibrate = true;

  int minutesBefore = 10;

  bool dnd = false;
  String dndStart = '22:00';
  String dndEnd = '06:00';

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();

    enabled = p.getBool(kEnabled) ?? true;
    scheduleReminder = p.getBool(kScheduleReminder) ?? true;
    presenceReminder = p.getBool(kPresenceReminder) ?? true;
    systemInfo = p.getBool(kSystemInfo) ?? true;
    sound = p.getBool(kSound) ?? true;
    vibrate = p.getBool(kVibrate) ?? true;
    minutesBefore = p.getInt(kMinutesBefore) ?? 10;
    dnd = p.getBool(kDnd) ?? false;
    dndStart = p.getString(kDndStart) ?? '22:00';
    dndEnd = p.getString(kDndEnd) ?? '06:00';

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(kEnabled, enabled);
    await p.setBool(kScheduleReminder, scheduleReminder);
    await p.setBool(kPresenceReminder, presenceReminder);
    await p.setBool(kSystemInfo, systemInfo);
    await p.setBool(kSound, sound);
    await p.setBool(kVibrate, vibrate);
    await p.setInt(kMinutesBefore, minutesBefore);
    await p.setBool(kDnd, dnd);
    await p.setString(kDndStart, dndStart);
    await p.setString(kDndEnd, dndEnd);
  }

  Future<void> _pickTime({required bool start}) async {
    final current = (start ? dndStart : dndEnd).split(':');
    final init = TimeOfDay(
      hour: int.tryParse(current[0]) ?? 22,
      minute: int.tryParse(current[1]) ?? 0,
    );

    final picked = await showTimePicker(
      context: context,
      initialTime: init,
      helpText: start ? 'Mulai Jangan Ganggu' : 'Selesai Jangan Ganggu',
    );

    if (picked == null) return;

    final str =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (start) {
        dndStart = str;
      } else {
        dndEnd = str;
      }
    });
    await _save();
  }

  Future<void> _toggleMaster(bool v) async {
    setState(() => enabled = v);
    await _save();

    if (!enabled) {
      await NotificationService.I.cancelAll();
      if (mounted) NotificationService.toast(context, 'Notifikasi dimatikan.');
      return;
    }

    final ok = await NotificationService.I.requestPermissionIfNeeded();
    if (!ok && mounted) {
      NotificationService.toast(
        context,
        'Izin notifikasi belum diberikan. Aktifkan lewat Pengaturan HP.',
      );
    }
  }

  bool get _subEnabled => enabled;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Notifikasi'),
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: _GlassPanel(
              isDark: isDark,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                      children: [
                        _SectionTitle(
                          title: 'Umum',
                          cs: cs,
                          subtitle:
                              'Pengingat jadwal, presensi, dan info sistem.',
                        ),
                        const SizedBox(height: 10),
                        _GroupCard(
                          cs: cs,
                          isDark: isDark,
                          children: [
                            _SwitchSettingRow(
                              cs: cs,
                              isDark: isDark,
                              icon: Icons.notifications_none_rounded,
                              title: 'Notifikasi',
                              subtitle:
                                  'Aktifkan/Nonaktifkan semua notifikasi aplikasi.',
                              value: enabled,
                              onChanged: _toggleMaster,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _SectionTitle(
                          title: 'Pengingat Jadwal',
                          cs: cs,
                          subtitle:
                              'Notifikasi sebelum jadwal mengajar dimulai.',
                        ),
                        const SizedBox(height: 10),
                        _GroupCard(
                          cs: cs,
                          isDark: isDark,
                          children: [
                            _SwitchSettingRow(
                              cs: cs,
                              isDark: isDark,
                              icon: Icons.event_available_rounded,
                              title: 'Pengingat Jadwal Mengajar',
                              subtitle:
                                  'Kirim pengingat sesuai jadwal di aplikasi.',
                              value: scheduleReminder,
                              enabled: _subEnabled,
                              onChanged: (v) async {
                                setState(() => scheduleReminder = v);
                                await _save();
                              },
                            ),
                            _DropdownSettingRow<int>(
                              cs: cs,
                              isDark: isDark,
                              icon: Icons.schedule_rounded,
                              title: 'Ingatkan sebelum mulai',
                              subtitle:
                                  'Semakin kecil, notifikasi semakin mepet.',
                              value: minutesBefore,
                              enabled: _subEnabled && scheduleReminder,
                              items: const [0, 5, 10, 15, 30, 60],
                              labelBuilder: (m) =>
                                  m == 0 ? 'Tepat waktu' : '$m menit',
                              onChanged: (v) async {
                                if (v == null) return;
                                setState(() => minutesBefore = v);
                                await _save();
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _SectionTitle(
                          title: 'Presensi',
                          cs: cs,
                          subtitle: 'Info sesi presensi & pengingat penting.',
                        ),
                        const SizedBox(height: 10),
                        _GroupCard(
                          cs: cs,
                          isDark: isDark,
                          children: [
                            _SwitchSettingRow(
                              cs: cs,
                              isDark: isDark,
                              icon: Icons.qr_code_2_rounded,
                              title: 'Pengingat Presensi',
                              subtitle:
                                  'Notifikasi saat waktu presensi mendekat.',
                              value: presenceReminder,
                              enabled: _subEnabled,
                              onChanged: (v) async {
                                setState(() => presenceReminder = v);
                                await _save();
                              },
                            ),
                            _SwitchSettingRow(
                              cs: cs,
                              isDark: isDark,
                              icon: Icons.info_rounded,
                              title: 'Info Sistem',
                              subtitle:
                                  'Pembaruan fitur, pemeliharaan, dan pengumuman.',
                              value: systemInfo,
                              enabled: _subEnabled,
                              onChanged: (v) async {
                                setState(() => systemInfo = v);
                                await _save();
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _SectionTitle(
                          title: 'Preferensi',
                          cs: cs,
                          subtitle: 'Kontrol suara, getar, dan mode senyap.',
                        ),
                        const SizedBox(height: 10),
                        _GroupCard(
                          cs: cs,
                          isDark: isDark,
                          children: [
                            _SwitchSettingRow(
                              cs: cs,
                              isDark: isDark,
                              icon: Icons.volume_up_rounded,
                              title: 'Suara',
                              subtitle: 'Putar suara saat notifikasi masuk.',
                              value: sound,
                              enabled: _subEnabled,
                              onChanged: (v) async {
                                setState(() => sound = v);
                                await _save();
                              },
                            ),
                            _SwitchSettingRow(
                              cs: cs,
                              isDark: isDark,
                              icon: Icons.vibration_rounded,
                              title: 'Getar',
                              subtitle: 'Getarkan perangkat saat notifikasi.',
                              value: vibrate,
                              enabled: _subEnabled,
                              onChanged: (v) async {
                                setState(() => vibrate = v);
                                await _save();
                              },
                            ),
                            _SwitchSettingRow(
                              cs: cs,
                              isDark: isDark,
                              icon: Icons.bedtime_rounded,
                              title: 'Jangan Ganggu',
                              subtitle:
                                  'Nonaktifkan notifikasi pada jam tertentu.',
                              value: dnd,
                              enabled: _subEnabled,
                              onChanged: (v) async {
                                setState(() => dnd = v);
                                await _save();
                              },
                            ),
                            _TimePickRow(
                              cs: cs,
                              isDark: isDark,
                              icon: Icons.nights_stay_rounded,
                              title: 'Mulai',
                              value: dndStart,
                              enabled: _subEnabled && dnd,
                              onTap: () => _pickTime(start: true),
                            ),
                            _TimePickRow(
                              cs: cs,
                              isDark: isDark,
                              icon: Icons.wb_sunny_rounded,
                              title: 'Selesai',
                              value: dndEnd,
                              enabled: _subEnabled && dnd,
                              onTap: () => _pickTime(start: false),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _SectionTitle(
                          title: 'Tes & Perawatan',
                          cs: cs,
                          subtitle: 'Cek izin notifikasi dan bersihkan jadwal.',
                        ),
                        const SizedBox(height: 10),
                        _GroupCard(
                          cs: cs,
                          isDark: isDark,
                          children: [
                            _ActionRow(
                              cs: cs,
                              isDark: isDark,
                              enabled: _subEnabled,
                              icon: Icons.notifications_active_rounded,
                              title: 'Tes Notifikasi',
                              subtitle:
                                  'Kirim notifikasi percobaan ke perangkat.',
                              onTap: () async {
                                final ok = await NotificationService.I
                                    .requestPermissionIfNeeded();
                                if (!ok && mounted) {
                                  NotificationService.toast(
                                    context,
                                    'Izin notifikasi belum aktif.',
                                  );
                                  return;
                                }
                                await NotificationService.I.showTest(
                                  body: 'Pengingat notifikasi siap digunakan.',
                                );
                                if (mounted) {
                                  NotificationService.toast(
                                    context,
                                    'Tes notifikasi dikirim.',
                                  );
                                }
                              },
                            ),
                            _ActionRow(
                              cs: cs,
                              isDark: isDark,
                              enabled: _subEnabled,
                              icon: Icons.cleaning_services_rounded,
                              title: 'Reset Jadwal Notifikasi',
                              subtitle:
                                  'Hapus semua notifikasi terjadwal di perangkat.',
                              onTap: () async {
                                await NotificationService.I.cancelAll();
                                if (mounted) {
                                  NotificationService.toast(
                                    context,
                                    'Semua jadwal notifikasi dihapus.',
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _HintBanner(
                          cs: cs,
                          isDark: isDark,
                          icon: Icons.lightbulb_rounded,
                          title: 'Tips',
                          message:
                              'Jika notifikasi tidak muncul, pastikan izin notifikasi aktif dan mode hemat baterai tidak membatasi aplikasi.',
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/* =========================
   UI (STYLE SAMA SETTINGS)
   ========================= */

class _SectionTitle extends StatelessWidget {
  final String title;
  final ColorScheme cs;
  final String subtitle;

  const _SectionTitle({
    required this.title,
    required this.cs,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: cs.onSurface.withOpacity(0.9),
            fontWeight: FontWeight.w900,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: cs.onSurface.withOpacity(0.62),
            fontWeight: FontWeight.w700,
            fontSize: 12.2,
            height: 1.25,
          ),
        ),
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  final List<Widget> children;
  final ColorScheme cs;
  final bool isDark;

  const _GroupCard({
    required this.children,
    required this.cs,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? Colors.white.withOpacity(0.08)
        : Colors.white.withOpacity(0.72);

    final border = isDark
        ? Colors.white.withOpacity(0.12)
        : Colors.white.withOpacity(0.55);

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: border),
          ),
          child: Column(
            children: _withDividers(
              children,
              Divider(
                height: 1,
                thickness: 1,
                color: cs.onSurface.withOpacity(isDark ? 0.12 : 0.08),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _withDividers(List<Widget> items, Widget divider) {
    final out = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      out.add(items[i]);
      if (i != items.length - 1) out.add(divider);
    }
    return out;
  }
}

class _GlassPanel extends StatelessWidget {
  final Widget child;
  final bool isDark;

  const _GlassPanel({required this.child, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? const Color(0xFF0E1A30).withOpacity(0.45)
        : Colors.white.withOpacity(0.68);

    final border = isDark
        ? Colors.white.withOpacity(0.12)
        : Colors.white.withOpacity(0.55);

    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.25 : 0.10),
                blurRadius: 22,
                offset: const Offset(0, 14),
              )
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// ✅ ICON FIX: selalu muncul, kontras, tidak ketimpa blur
class _LeadingIconBubble extends StatelessWidget {
  final IconData icon;
  final ColorScheme cs;
  final bool isDark;
  final bool enabled;

  const _LeadingIconBubble({
    required this.icon,
    required this.cs,
    required this.isDark,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? const Color(0xFFFFC107).withOpacity(enabled ? 0.22 : 0.12)
        : const Color(0xFFFFC107).withOpacity(enabled ? 0.35 : 0.18);

    final border = isDark
        ? Colors.white.withOpacity(0.16)
        : Colors.black.withOpacity(0.06);

    final iconColor = enabled
        ? (isDark ? const Color(0xFFFFD54F) : const Color(0xFFB56A00))
        : cs.onSurface.withOpacity(0.40);

    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Icon(icon, color: iconColor),
    );
  }
}

class _SwitchSettingRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final ColorScheme cs;
  final bool isDark;
  final bool enabled;

  const _SwitchSettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    required this.cs,
    required this.isDark,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final fg = enabled ? cs.onSurface : cs.onSurface.withOpacity(0.45);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? () => onChanged(!value) : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              _LeadingIconBubble(
                icon: icon,
                cs: cs,
                isDark: isDark,
                enabled: enabled,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: fg.withOpacity(0.78),
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Switch.adaptive(
                value: value,
                onChanged: enabled ? onChanged : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DropdownSettingRow<T> extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final T value;
  final List<T> items;
  final String Function(T) labelBuilder;
  final ValueChanged<T?> onChanged;
  final ColorScheme cs;
  final bool isDark;
  final bool enabled;

  const _DropdownSettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.items,
    required this.labelBuilder,
    required this.onChanged,
    required this.cs,
    required this.isDark,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final fg = enabled ? cs.onSurface : cs.onSurface.withOpacity(0.45);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          _LeadingIconBubble(
            icon: icon,
            cs: cs,
            isDark: isDark,
            enabled: enabled,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: fg.withOpacity(0.78),
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: (isDark
                      ? Colors.white.withOpacity(0.06)
                      : Colors.white.withOpacity(0.70))
                  .withOpacity(enabled ? 1 : 0.60),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: cs.onSurface.withOpacity(isDark ? 0.10 : 0.08),
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T>(
                value: value,
                onChanged: enabled ? onChanged : null,
                items: items
                    .map(
                      (e) => DropdownMenuItem<T>(
                        value: e,
                        child: Text(
                          labelBuilder(e),
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: fg.withOpacity(0.88),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimePickRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;
  final ColorScheme cs;
  final bool isDark;
  final bool enabled;

  const _TimePickRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
    required this.cs,
    required this.isDark,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final fg = enabled ? cs.onSurface : cs.onSurface.withOpacity(0.45);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              _LeadingIconBubble(
                icon: icon,
                cs: cs,
                isDark: isDark,
                enabled: enabled,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: TextStyle(
                        color: fg.withOpacity(0.78),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.edit_rounded, color: fg.withOpacity(0.55)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final bool enabled;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final ColorScheme cs;
  final bool isDark;

  const _ActionRow({
    required this.enabled,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.cs,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final fg = enabled ? cs.onSurface : cs.onSurface.withOpacity(0.45);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              _LeadingIconBubble(
                icon: icon,
                cs: cs,
                isDark: isDark,
                enabled: enabled,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: fg.withOpacity(0.78),
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.chevron_right, color: fg.withOpacity(0.55)),
            ],
          ),
        ),
      ),
    );
  }
}

class _HintBanner extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final ColorScheme cs;
  final bool isDark;

  const _HintBanner({
    required this.icon,
    required this.title,
    required this.message,
    required this.cs,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? cs.secondary.withOpacity(0.12)
        : cs.secondary.withOpacity(0.10);

    final border = isDark
        ? cs.secondary.withOpacity(0.18)
        : cs.secondary.withOpacity(0.16);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: cs.secondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface.withOpacity(0.90),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface.withOpacity(0.70),
                    height: 1.25,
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
