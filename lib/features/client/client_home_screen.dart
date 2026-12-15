import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/animated_press_button.dart';
import '../../core/widgets/animated_project_card.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/gradient_header.dart';
import '../../main.dart';
import '../../models/project_model.dart';
import 'create_project_sheet.dart';
import 'project_detail_screen.dart';

class ClientHomeScreen extends ConsumerStatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  ConsumerState<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends ConsumerState<ClientHomeScreen> {
  late Future<List<ProjectModel>> _projectsFuture;
  String _userName = 'Pengguna MandorAja';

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

  void _openCreateProject() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => CreateProjectSheet(
        onCreated: () {
          setState(() {
            _projectsFuture = _loadProjects();
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryRed,
        foregroundColor: Colors.white,
        onPressed: _openCreateProject,
        icon: const Icon(Icons.add),
        label: const Text('Survei Baru'),
      ),
      body: Column(
        children: [
          GradientHeader(
            title: _userName,
            subtitle: 'Pantau progres & penawaran RAB Anda',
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
                              Icons.home_repair_service_outlined,
                              size: 64,
                              color: AppTheme.primaryRed.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Belum ada proyek aktif',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.darkNavy,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Ajukan survei lokasi pertama Anda untuk mendapatkan estimasi RAB.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.black54),
                            ),
                            const SizedBox(height: 20),
                            AnimatedPressButton(
                              onPressed: _openCreateProject,
                              child: const Text('Ajukan Survei Baru'),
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
                      final project = projects[index];
                      return AnimatedProjectCard(
                        project: project,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProjectDetailScreen(project: project),
                            ),
                          );
                        },
                      );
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
