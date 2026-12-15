import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/animated_project_card.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/gradient_header.dart';
import '../../main.dart';
import '../../models/project_model.dart';

class MandorHomeScreen extends ConsumerStatefulWidget {
  const MandorHomeScreen({super.key});

  @override
  ConsumerState<MandorHomeScreen> createState() => _MandorHomeScreenState();
}

class _MandorHomeScreenState extends ConsumerState<MandorHomeScreen> {
  late Future<List<ProjectModel>> _projectsFuture;
  String _userName = 'Mandor Lapangan';

  @override
  void initState() {
    super.initState();
    _projectsFuture = _loadProjects();
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    final name = await ref.read(supabaseServiceProvider).getCurrentUserName();
    if (mounted && name != null && name.isNotEmpty) {
      setState(() => _userName = name);
    }
  }

  Future<List<ProjectModel>> _loadProjects() async {
    final res = await ref.read(supabaseServiceProvider).fetchProjects();
    return res.dataOrNull ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: _userName,
            subtitle: 'Daftar survei & proyek berjalan (Mandor)',
            avatarText: _userName.isNotEmpty ? _userName[0].toUpperCase() : 'M',
            trailing: IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              tooltip: 'Keluar',
              onPressed: () async {
                final confirmed = await ConfirmDialog.show(
                  context,
                  title: 'Keluar dari Akun?',
                  message: 'Apakah Anda yakin ingin keluar dari MandorAja?',
                  confirmText: 'Keluar',
                  isDestructive: true,
                );
                if (confirmed) {
                  await ref.read(supabaseServiceProvider).signOut();
                }
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<List<ProjectModel>>(
              future: _projectsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final projects = snapshot.data ?? [];
                if (projects.isEmpty) {
                  return Center(
                    child: FadeSlideIn(
                      beginOffset: const Offset(0, 16),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.engineering_outlined,
                              size: 64,
                              color: AppTheme.primaryRed.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Belum ada tugas lapangan',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.darkNavy,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Proyek survei atau pengerjaan yang ditugaskan Admin akan muncul di sini.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    final future = _loadProjects();
                    setState(() {
                      _projectsFuture = future;
                    });
                    await future;
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: projects.length,
                    itemBuilder: (context, index) {
                      return AnimatedProjectCard(project: projects[index]);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
