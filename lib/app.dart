import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/note_provider.dart';
import 'providers/task_provider.dart';
import 'screens/notes/notes_screen.dart';
import 'screens/tasks/tasks_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'services/notification_service.dart';

class NonotedApp extends StatelessWidget {
  const NonotedApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProxyProvider<AuthProvider, NoteProvider>(
          create: (_) => NoteProvider(),
          update: (_, auth, noteProvider) {
            if (auth.userId != null) {
              noteProvider?.loadNotes(auth.userId!);
            } else {
              noteProvider?.loadNotes(null);
            }
            return noteProvider!;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, TaskProvider>(
          create: (_) => TaskProvider(),
          update: (_, auth, taskProvider) {
            if (auth.userId != null) {
              taskProvider?.loadTasks(auth.userId!);
            } else {
              taskProvider?.loadTasks(null);
            }
            return taskProvider!;
          },
        ),
      ],
      child: MaterialApp(
        title: 'Nonoted',
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        home: const MainShell(),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    NotesScreen(),
    TasksScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // 📍 Cek Izin Notifikasi di Awal (Global)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkNotificationPermissions();
    });
  }

  Future<void> _checkNotificationPermissions() async {
    // 1. Lu memicu permintaan perizinan sistem secara otomatis (khusus Android 13+)
    await NotificationService().requestNotificationPermission();

    // 2. Tunggu sebentar biar sistem update statusnya
    await Future.delayed(const Duration(milliseconds: 500));

    // 3. Cek hasil perizinan (Notifikasi + Exact Alarm)
    final bool isExactGranted =
        await NotificationService().isExactAlarmPermissionGranted();
    final bool isNotifGranted =
        await NotificationService().isNotificationPermissionGranted();

    // 4. Kalau masih belum dikasih (misal user klik "Deny"), baru munculin dialog panduan
    if ((!isExactGranted || !isNotifGranted) && mounted) {
      _showPermissionGuideDialog();
    }
  }

  void _showPermissionGuideDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.notifications_active_rounded,
                color: AppColors.primary),
            const SizedBox(width: 12),
            Text('Izin Notifikasi',
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Biar lu gak ketinggalan tugas penting, Nonoted perlu izin buat ngirim pengingat tepat waktu.',
              style:
                  GoogleFonts.poppins(fontSize: 14, color: AppColors.grey700),
            ),
            const SizedBox(height: 20),
            _buildPermissionItem(
              icon: Icons.alarm_on_rounded,
              title: 'Alarms & Reminders',
              subtitle: 'Wajib biar notifikasi pas (Exact Alarm)',
              onTap: () async {
                await NotificationService().openAlarmSettings();
              },
            ),
            const SizedBox(height: 12),
            _buildPermissionItem(
              icon: Icons.notifications_active_rounded,
              title: 'Notification Access',
              subtitle: 'Izin buat nampilin pop-up pengingat',
              onTap: () async {
                await NotificationService().openNotificationSettings();
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Nanti Saja',
                style: GoogleFonts.poppins(color: AppColors.grey500)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Siap!', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600, fontSize: 13)),
                  Text(subtitle,
                      style: GoogleFonts.poppins(
                          fontSize: 11, color: AppColors.grey500)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.grey400, size: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: false,
      body: _FadeIndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: _StandardNavBar(
        current: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}

class _FadeIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;

  const _FadeIndexedStack({
    required this.index,
    required this.children,
  });

  @override
  State<_FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<_FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 250));
    _controller.forward();
  }

  @override
  void didUpdateWidget(_FadeIndexedStack oldWidget) {
    if (widget.index != oldWidget.index) {
      _controller.forward(from: 0.0);
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller,
      child: IndexedStack(
        index: widget.index,
        children: widget.children,
      ),
    );
  }
}

class _StandardNavBar extends StatelessWidget {
  final int current;
  final ValueChanged<int> onTap;

  const _StandardNavBar({required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 85,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.grey200, width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavBarItem(
              icon: Icons.article_outlined,
              activeIcon: Icons.article_rounded,
              label: 'Catatan',
              isActive: current == 0,
              onTap: () => onTap(0),
            ),
            _NavBarItem(
              icon: Icons.check_circle_outline_rounded,
              activeIcon: Icons.check_circle_rounded,
              label: 'Task',
              isActive: current == 1,
              onTap: () => onTap(1),
            ),
            _NavBarItem(
              icon: Icons.person_outline_rounded,
              activeIcon: Icons.person_rounded,
              label: 'Profil',
              isActive: current == 2,
              onTap: () => onTap(2),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isActive ? activeIcon : icon,
            color: isActive ? AppColors.primary : AppColors.grey400,
            size: 26,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
              color: isActive ? AppColors.primary : AppColors.grey400,
            ),
          ),
        ],
      ),
    );
  }
}
