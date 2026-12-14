import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../main.dart';
import '../../models/project_model.dart';

class MandorHomeScreen extends ConsumerStatefulWidget {
  const MandorHomeScreen({super.key});

  @override
  ConsumerState<MandorHomeScreen> createState() => _MandorHomeScreenState();
}

class _MandorHomeScreenState extends ConsumerState<MandorHomeScreen> {
  late Future<List<ProjectModel>> _projectsFuture;

  @override
  void initState() {
    super.initState();
    _projectsFuture = _loadProjects();
  }

  Future<List<ProjectModel>> _loadProjects() async {
    final res = await ref.read(supabaseServiceProvider).fetchProjects();
    return res.dataOrNull ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tugas Lapangan (Mandor)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(supabaseServiceProvider).signOut(),
          ),
        ],
      ),
      body: FutureBuilder<List<ProjectModel>>(
        future: _projectsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final projects = snapshot.data ?? [];
          if (projects.isEmpty) {
            return const Center(
              child: Text('Belum ada proyek atau survei yang ditugaskan.'),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _projectsFuture = _loadProjects());
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: projects.length,
              itemBuilder: (context, index) {
                final project = projects[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text(project.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${project.address}\nStatus: ${project.status.value}'),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
