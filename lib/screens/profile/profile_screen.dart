import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/note_provider.dart';
import '../../providers/task_provider.dart';
import '../../services/profile_service.dart';
import '../../models/profile_model.dart';
import '../auth/auth_dialog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ProfileService _profileService = ProfileService();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final auth = context.read<AuthProvider>();
    final uid = auth.userId;
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      // Reload profile data in AuthProvider
      await auth.reloadProfile();
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  ImageProvider? _getAvatarProvider(String? avatarUrl) {
    if (avatarUrl == null || avatarUrl.isEmpty) return null;
    if (avatarUrl.startsWith('data:image')) {
      final base64String = avatarUrl.split(',').last;
      return MemoryImage(base64Decode(base64String));
    }
    return NetworkImage(avatarUrl);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final noteProvider = context.watch<NoteProvider>();
    final taskProvider = context.watch<TaskProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Profil',
            style:
                GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 22)),
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: false,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : auth.isLoggedIn
              ? _buildAuthenticatedUI(context, auth, noteProvider, taskProvider)
              : _buildGuestUI(context),
    );
  }

  Widget _buildGuestUI(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_off_rounded,
                  size: 64, color: AppColors.primary),
            ),
            const SizedBox(height: 32),
            Text(
              'Catatan kamu belum aman!',
              style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.grey900),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Masuk atau daftar sekarang untuk menyimpan catatan dan task kamu secara aman di cloud Supabase.',
              style: GoogleFonts.poppins(
                  fontSize: 14, color: AppColors.grey500, height: 1.6),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => const AuthDialog(),
                ),
                child: const Text('Masuk atau Daftar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthenticatedUI(BuildContext context, AuthProvider auth,
      NoteProvider noteProvider, TaskProvider taskProvider) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadProfile,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        children: [
          // Avatar header
          Center(
            child: Column(
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.grey300.withOpacity(0.5),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                    image: auth.userProfile?.avatars != null &&
                            auth.userProfile!.avatars!.isNotEmpty
                        ? DecorationImage(
                            image:
                                _getAvatarProvider(auth.userProfile!.avatars!)!,
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: auth.userProfile?.avatars == null ||
                          auth.userProfile!.avatars!.isEmpty
                      ? Center(
                          child: Text(
                            auth.userProfile?.initials ?? '?',
                            style: GoogleFonts.poppins(
                              fontSize: 36,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 16),
                Text(
                  auth.userProfile?.displayName ?? 'Pengguna',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.grey900,
                  ),
                ),
                if (auth.userId != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: auth.userId!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('User ID disalin!')),
                        );
                      },
                      child: Text(
                        'ID: ${auth.userId!.substring(0, 8)}...',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: AppColors.grey400,
                          decoration: TextDecoration.underline,
                          decorationColor: AppColors.grey300,
                        ),
                      ),
                    ),
                  ),
                if (auth.userProfile?.bio != null &&
                    auth.userProfile!.bio!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    auth.userProfile!.bio!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: AppColors.grey500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 32),
          // Stats
          Row(
            children: [
              Expanded(
                  child: _StatCard(
                label: 'Catatan',
                value: '${noteProvider.allNotes.length}',
                icon: Icons.notes_rounded,
                color: AppColors.primary,
              )),
              const SizedBox(width: 12),
              Expanded(
                  child: _StatCard(
                label: 'Selesai',
                value: '${taskProvider.doneTasks.length}',
                icon: Icons.check_circle_rounded,
                color: AppColors.success,
              )),
            ],
          ),
          const SizedBox(height: 24),
          // Settings menu
          _SectionTitle('Pengaturan'),
          const SizedBox(height: 12),
          _MenuItem(
            icon: Icons.person_outline_rounded,
            label: 'Edit Profil',
            onTap: () => _showEditProfile(context, auth),
          ),
          _MenuItem(
            icon: Icons.notifications_outlined,
            label: 'Notifikasi',
            onTap: () => _showNotificationSettings(context),
          ),
          _MenuItem(
            icon: Icons.lock_outline_rounded,
            label: 'Ubah Password',
            onTap: () => _showChangePassword(context),
          ),
          const SizedBox(height: 20),
          _SectionTitle('Tentang'),
          const SizedBox(height: 12),
          _MenuItem(
            icon: Icons.info_outline_rounded,
            label: 'Versi Aplikasi',
            trailing: Text('1.0.0',
                style: GoogleFonts.poppins(
                    fontSize: 13, color: AppColors.grey400)),
            onTap: () {},
          ),
          _MenuItem(
            icon: Icons.code_rounded,
            label: 'Info Developer',
            onTap: () => _showDeveloperInfo(context),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text('Keluar?',
                        style:
                            GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                    content: Text('Kamu yakin ingin keluar dari akun?',
                        style: GoogleFonts.poppins()),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Batal')),
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text('Keluar',
                              style: TextStyle(color: AppColors.error))),
                    ],
                  ),
                );
                if (confirm == true) await auth.signOut();
              },
              icon: const Icon(Icons.logout_rounded, color: AppColors.error),
              label: Text('Keluar',
                  style: GoogleFonts.poppins(
                      color: AppColors.error, fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.error),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  void _showDeveloperInfo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                  color: AppColors.grey300,
                  borderRadius: BorderRadius.circular(2)),
            ),
            Text('Info Developer',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 24),
            _DevContactItem(
              icon: FontAwesomeIcons.instagram,
              label: 'Instagram',
              value: '@errdhikaa',
              color: const Color(0xFFE4405F), // IG Pink
              onTap: () {},
            ),
            const SizedBox(height: 12),
            _DevContactItem(
              icon: FontAwesomeIcons.tiktok,
              label: 'TikTok',
              value: '@errdhikaa',
              color: const Color(0xFF000000), // TikTok Black
              onTap: () {},
            ),
            const SizedBox(height: 12),
            _DevContactItem(
              icon: FontAwesomeIcons.whatsapp,
              label: 'WhatsApp',
              value: '+62 851 7672 9586',
              color: const Color(0xFF25D366), // WA Green
              onTap: () {},
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showEditProfile(BuildContext context, AuthProvider auth) {
    final nameCtrl =
        TextEditingController(text: auth.userProfile?.displayName ?? '');
    final bioCtrl = TextEditingController(text: auth.userProfile?.bio ?? '');
    File? pickedImage;
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
              20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.grey300,
                    borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
              Text('Edit Profil',
                  style: GoogleFonts.poppins(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 24),
              // Image Picker
              GestureDetector(
                onTap: () async {
                  final picker = ImagePicker();
                  final image = await picker.pickImage(
                      source: ImageSource.gallery, imageQuality: 70);
                  if (image != null) {
                    setSheetState(() => pickedImage = File(image.path));
                  }
                },
                child: Stack(
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: AppColors.grey100,
                        shape: BoxShape.circle,
                        image: pickedImage != null
                            ? DecorationImage(
                                image: FileImage(pickedImage!),
                                fit: BoxFit.cover)
                            : (auth.userProfile?.avatars != null
                                ? DecorationImage(
                                    image: _getAvatarProvider(
                                        auth.userProfile!.avatars!)!,
                                    fit: BoxFit.cover)
                                : null),
                      ),
                      child: pickedImage == null &&
                              auth.userProfile?.avatars == null
                          ? const Icon(Icons.camera_alt_rounded,
                              size: 32, color: AppColors.grey400)
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                            color: AppColors.primary, shape: BoxShape.circle),
                        child: const Icon(Icons.edit_rounded,
                            size: 16, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    prefixIcon: Icon(Icons.person_outline_rounded)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bioCtrl,
                decoration: const InputDecoration(
                    labelText: 'Bio (opsional)',
                    prefixIcon: Icon(Icons.notes_rounded)),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final uid = context.read<AuthProvider>().userId;
                          if (uid == null) return;
                          try {
                            setSheetState(() => saving = true);

                            String? newAvatarUrl = auth.userProfile?.avatars;
                            if (pickedImage != null) {
                              newAvatarUrl = await _profileService.uploadAvatar(
                                  uid, pickedImage!);
                            }

                            await _profileService.upsertProfile(
                              ProfileModel(
                                id: uid,
                                displayName: nameCtrl.text.trim(),
                                bio: bioCtrl.text.trim(),
                                avatars: newAvatarUrl,
                              ),
                            );

                            if (mounted) {
                              await auth.reloadProfile();
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Profil berhasil diperbarui!')),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              setSheetState(() => saving = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text('Gagal simpan profil: $e'),
                                    backgroundColor: AppColors.error),
                              );
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Simpan Perubahan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showNotificationSettings(BuildContext context) {
    bool taskReminders = true;
    bool systemUpdates = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                    color: AppColors.grey300,
                    borderRadius: BorderRadius.circular(2)),
              ),
              Text('Notifikasi',
                  style: GoogleFonts.poppins(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 24),
              _NotificationItem(
                icon: Icons.check_circle_outline_rounded,
                label: 'Pengingat Task',
                value: taskReminders,
                onChanged: (v) => setSheetState(() => taskReminders = v),
              ),
              const SizedBox(height: 12),
              _NotificationItem(
                icon: Icons.update_rounded,
                label: 'Pembaruan Sistem',
                value: systemUpdates,
                onChanged: (v) => setSheetState(() => systemUpdates = v),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Simpan Pengaturan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChangePassword(BuildContext context) {
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool loading = false;
    String? error;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
              20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.grey300,
                    borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
              Text('Ubah Password',
                  style: GoogleFonts.poppins(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 24),
              if (error != null) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8)),
                  child: Text(error!,
                      style: GoogleFonts.poppins(
                          color: AppColors.error, fontSize: 13)),
                ),
                const SizedBox(height: 16),
              ],
              TextField(
                controller: newPassCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'Password Baru',
                    prefixIcon: Icon(Icons.lock_outline_rounded)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmPassCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'Konfirmasi Password',
                    prefixIcon: Icon(Icons.lock_reset_rounded)),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: loading
                      ? null
                      : () async {
                          if (newPassCtrl.text.isEmpty) {
                            setSheetState(
                                () => error = 'Masukan password baru');
                            return;
                          }
                          if (newPassCtrl.text.length < 6) {
                            setSheetState(
                                () => error = 'Password minimal 6 karakter');
                            return;
                          }
                          if (newPassCtrl.text != confirmPassCtrl.text) {
                            setSheetState(() =>
                                error = 'Konfirmasi password tidak cocok');
                            return;
                          }

                          setSheetState(() {
                            loading = true;
                            error = null;
                          });

                          try {
                            await Supabase.instance.client.auth.updateUser(
                                UserAttributes(password: newPassCtrl.text));

                            if (!mounted) return;

                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text('Password berhasil diperbarui')),
                            );
                            Navigator.pop(ctx);
                          } catch (e) {
                            if (!mounted) return;
                            setSheetState(() {
                              loading = false;
                              error = 'Gagal memperbarui password';
                            });
                          }
                        },
                  child: loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Simpan Password Baru'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(value,
              style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.grey900)),
          Text(label,
              style:
                  GoogleFonts.poppins(fontSize: 13, color: AppColors.grey500)),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(title,
        style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.grey400,
            letterSpacing: 0.8));
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback onTap;

  const _MenuItem(
      {required this.icon,
      required this.label,
      this.trailing,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey200),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.grey100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: AppColors.grey700),
        ),
        title: Text(label,
            style: GoogleFonts.poppins(fontSize: 14, color: AppColors.grey700)),
        trailing: trailing ??
            const Icon(Icons.chevron_right_rounded, color: AppColors.grey400),
        onTap: onTap,
      ),
    );
  }
}

class _DevContactItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  const _DevContactItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(10),
              ),
              child: FaIcon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.grey500,
                        fontWeight: FontWeight.w500)),
                Text(value,
                    style: GoogleFonts.poppins(
                        fontSize: 15,
                        color: AppColors.grey900,
                        fontWeight: FontWeight.w600)),
              ],
            ),
            const Spacer(),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: color.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }
}

class _NotificationItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _NotificationItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.grey700)),
          const Spacer(),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
