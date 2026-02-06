// lib/pages/security_page.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/app_background.dart';

class SecurityPage extends StatefulWidget {
  const SecurityPage({super.key});

  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage> {
  final _oldC = TextEditingController();
  final _newC = TextEditingController();
  final _new2C = TextEditingController();

  bool _loading = false;
  bool _showOld = false;
  bool _showNew = false;
  bool _showNew2 = false;

  @override
  void dispose() {
    _oldC.dispose();
    _newC.dispose();
    _new2C.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _submit() async {
    final oldPass = _oldC.text.trim();
    final newPass = _newC.text.trim();
    final newPass2 = _new2C.text.trim();

    if (oldPass.isEmpty || newPass.isEmpty || newPass2.isEmpty) {
      _snack('Lengkapi semua kolom.');
      return;
    }
    if (newPass.length < 6) {
      _snack('Password baru minimal 6 karakter.');
      return;
    }
    if (newPass != newPass2) {
      _snack('Konfirmasi password baru tidak sama.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _snack('Sesi login tidak ditemukan. Silakan login ulang.');
      return;
    }
    final email = user.email;
    if (email == null || email.isEmpty) {
      _snack('Akun tidak punya email. Hubungi admin kampus.');
      return;
    }

    setState(() => _loading = true);
    try {
      // re-auth pakai password lama
      final cred =
          EmailAuthProvider.credential(email: email, password: oldPass);
      await user.reauthenticateWithCredential(cred);

      // update password
      await user.updatePassword(newPass);

      _oldC.clear();
      _newC.clear();
      _new2C.clear();

      _snack('Password berhasil diubah ✅');
      if (mounted) Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      final code = e.code.toLowerCase();
      if (code.contains('wrong-password') ||
          code.contains('invalid-credential')) {
        _snack('Password lama salah.');
      } else if (code.contains('requires-recent-login')) {
        _snack('Silakan login ulang lalu coba lagi.');
      } else {
        _snack('Gagal ubah password: ${e.message ?? e.code}');
      }
    } catch (e) {
      _snack('Gagal ubah password: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Keamanan'),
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                children: [
                  _InfoCard(cs: cs, isDark: isDark),
                  const SizedBox(height: 14),
                  _Field(
                    cs: cs,
                    isDark: isDark,
                    controller: _oldC,
                    label: 'Password lama',
                    hint: 'Masukkan password lama',
                    obscure: !_showOld,
                    enabled: !_loading,
                    onToggle: () => setState(() => _showOld = !_showOld),
                  ),
                  const SizedBox(height: 10),
                  _Field(
                    cs: cs,
                    isDark: isDark,
                    controller: _newC,
                    label: 'Password baru',
                    hint: 'Minimal 6 karakter',
                    obscure: !_showNew,
                    enabled: !_loading,
                    onToggle: () => setState(() => _showNew = !_showNew),
                  ),
                  const SizedBox(height: 10),
                  _Field(
                    cs: cs,
                    isDark: isDark,
                    controller: _new2C,
                    label: 'Konfirmasi password baru',
                    hint: 'Ulangi password baru',
                    obscure: !_showNew2,
                    enabled: !_loading,
                    onToggle: () => setState(() => _showNew2 = !_showNew2),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _loading ? null : _submit,
                      icon: const Icon(Icons.lock_reset_rounded),
                      label: Text(_loading ? 'Memproses...' : 'Ubah Password'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _OfflineResetNote(cs: cs, isDark: isDark),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  const _InfoCard({required this.cs, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? Colors.white.withOpacity(0.07)
        : Colors.white.withOpacity(0.78);
    final border = isDark
        ? Colors.white.withOpacity(0.10)
        : Colors.white.withOpacity(0.55);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: cs.secondary.withOpacity(isDark ? 0.22 : 0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.shield_outlined, color: cs.secondary),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Keamanan Akun',
                    style:
                        TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5)),
                SizedBox(height: 3),
                Text('Ubah password dengan verifikasi password lama.',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineResetNote extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  const _OfflineResetNote({required this.cs, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? Colors.white.withOpacity(0.06)
        : Colors.white.withOpacity(0.70);
    final border = isDark
        ? Colors.white.withOpacity(0.10)
        : Colors.white.withOpacity(0.55);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: cs.secondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Lupa password? Reset online tidak tersedia di aplikasi ini.\n'
              'Silakan hubungi pihak kampus/operator presensi secara offline.',
              style: TextStyle(
                color: cs.onSurface.withOpacity(0.85),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final TextEditingController controller;
  final String label;
  final String hint;
  final bool obscure;
  final bool enabled;
  final VoidCallback onToggle;

  const _Field({
    required this.cs,
    required this.isDark,
    required this.controller,
    required this.label,
    required this.hint,
    required this.obscure,
    required this.enabled,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final fill = isDark
        ? Colors.white.withOpacity(0.06)
        : Colors.white.withOpacity(0.72);
    final border = isDark
        ? Colors.white.withOpacity(0.10)
        : Colors.white.withOpacity(0.55);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
      ),
      child: TextField(
        controller: controller,
        enabled: enabled,
        obscureText: obscure,
        decoration: InputDecoration(
          border: InputBorder.none,
          labelText: label,
          hintText: hint,
          suffixIcon: IconButton(
            onPressed: enabled ? onToggle : null,
            icon: Icon(obscure
                ? Icons.visibility_rounded
                : Icons.visibility_off_rounded),
          ),
        ),
      ),
    );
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
        ? Colors.white.withOpacity(0.10)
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
