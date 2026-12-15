import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/pulsing_logo.dart';
import 'features/auth/auth_screen.dart';
import 'features/client/client_home_screen.dart';
import 'features/mandor/mandor_home_screen.dart';
import 'models/project_model.dart';
import 'services/supabase_service.dart';

final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return SupabaseService(Supabase.instance.client);
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ndjziuriqmcbbutpcvch.supabase.co',
  );
  const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_jmRJy8VNlOpupQM7VcT1wQ_yt_-ZV6N',
  );

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  runApp(const ProviderScope(child: MandorAjaApp()));
}

class MandorAjaApp extends ConsumerStatefulWidget {
  const MandorAjaApp({super.key});

  @override
  ConsumerState<MandorAjaApp> createState() => _MandorAjaAppState();
}

class _MandorAjaAppState extends ConsumerState<MandorAjaApp> {
  UserRole? _role;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _syncRole();
    Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      _syncRole();
    });
  }

  Future<void> _syncRole() async {
    final service = ref.read(supabaseServiceProvider);
    final res = await service.getCurrentUserRole();
    if (!mounted) return;

    final role = res.dataOrNull;
    if (role == UserRole.admin) {
      await service.signOut();
      if (!mounted) return;
      setState(() {
        _role = null;
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _role = role;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MandorAja',
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: _isLoading
          ? const PulsingLogo(height: 220)
          : switch (_role) {
              UserRole.client => const ClientHomeScreen(),
              UserRole.mandor => const MandorHomeScreen(),
              _ => const AuthScreen(),
            },
    );
  }
}
