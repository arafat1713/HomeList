import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/app_role.dart';
import 'models/supabase_config.dart';
import 'screens/checklist_screen.dart';
import 'screens/setup_screen.dart';
import 'services/list_repository.dart';
import 'services/local_demo_repository.dart';
import 'services/prefs_service.dart';
import 'services/supabase_list_repository.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await PrefsService.create();
  runApp(HomeListApp(prefs: prefs));
}

class HomeListApp extends StatefulWidget {
  const HomeListApp({
    super.key,
    required this.prefs,
  });

  final PrefsService prefs;

  @override
  State<HomeListApp> createState() => _HomeListAppState();
}

class _HomeListAppState extends State<HomeListApp> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();

  AppRole? _role;
  String? _roomCode;
  SupabaseConfig? _supabaseConfig;
  bool _useDemoMode = false;
  ListRepository? _repository;
  SupabaseConfig? _initializedConfig;
  bool _supabaseInitialized = false;
  bool _connecting = false;

  @override
  void initState() {
    super.initState();
    _role = widget.prefs.role;
    _roomCode = widget.prefs.roomCode;
    _useDemoMode = widget.prefs.useDemoMode;
    _supabaseConfig =
        widget.prefs.supabaseConfig ?? SupabaseConfig.fromEnvironment();

    if (_role != null && _roomCode != null) {
      if (_useDemoMode) {
        _repository = LocalDemoRepository(roomCode: _roomCode!);
      } else if (_supabaseConfig != null) {
        _connecting = true;
        _connectSupabase(
          config: _supabaseConfig!,
          roomCode: _roomCode!,
          role: _role!,
          fromInit: true,
        );
      }
    }
  }

  Future<SupabaseClient> _ensureSupabaseClient(SupabaseConfig config) async {
    final sameConfig = _supabaseInitialized &&
        _initializedConfig != null &&
        _initializedConfig!.url == config.url &&
        _initializedConfig!.publishableKey == config.publishableKey;

    if (sameConfig) {
      return Supabase.instance.client;
    }

    if (_supabaseInitialized) {
      await Supabase.instance.dispose();
      _supabaseInitialized = false;
      _initializedConfig = null;
    }

    await Supabase.initialize(
      url: config.url,
      publishableKey: config.publishableKey,
    );
    _supabaseInitialized = true;
    _initializedConfig = config;
    return Supabase.instance.client;
  }

  Future<void> _connectSupabase({
    required SupabaseConfig config,
    required String roomCode,
    required AppRole role,
    bool popRoute = false,
    bool fromInit = false,
  }) async {
    if (!fromInit) {
      if (_connecting) return;
      setState(() => _connecting = true);
    }

    final oldRepo = _repository;
    try {
      final client = await _ensureSupabaseClient(config);
      final nextRepo = SupabaseListRepository(
        client: client,
        roomCode: roomCode,
      );

      if (!mounted) {
        await nextRepo.dispose();
        return;
      }

      setState(() {
        _role = role;
        _roomCode = roomCode;
        _supabaseConfig = config;
        _useDemoMode = false;
        _repository = nextRepo;
        _connecting = false;
      });

      if (oldRepo != null) {
        await oldRepo.dispose();
      }
      if (popRoute) {
        _navKey.currentState?.maybePop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _connecting = false);
      final messenger = ScaffoldMessenger.maybeOf(_navKey.currentContext ?? context);
      messenger?.showSnackBar(
        SnackBar(content: Text('Could not initialize Supabase: $e')),
      );
    }
  }

  Future<void> _completeSetup(SetupResult result, {bool popRoute = false}) async {
    await widget.prefs.saveSession(
      role: result.role,
      roomCode: result.roomCode,
      useDemoMode: result.useDemoMode,
      supabaseConfig: result.supabaseConfig,
    );

    if (result.useDemoMode) {
      final oldRepo = _repository;
      final nextRepo = LocalDemoRepository(roomCode: result.roomCode);
      if (!mounted) {
        await nextRepo.dispose();
        return;
      }
      setState(() {
        _role = result.role;
        _roomCode = result.roomCode;
        _useDemoMode = true;
        _repository = nextRepo;
      });
      if (oldRepo != null) {
        await oldRepo.dispose();
      }
      if (popRoute) {
        _navKey.currentState?.maybePop();
      }
      return;
    }

    final config = result.supabaseConfig;
    if (config == null) return;
    await _connectSupabase(
      config: config,
      roomCode: result.roomCode,
      role: result.role,
      popRoute: popRoute,
    );
  }

  Future<void> _switchRole(AppRole role) async {
    await widget.prefs.saveRole(role);
    if (!mounted) return;
    setState(() => _role = role);
  }

  void _openRoomSetup() {
    _navKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => SetupScreen(
          initialRole: _role ?? AppRole.home,
          initialRoomCode: _roomCode ?? '',
          initialSupabaseConfig: _supabaseConfig,
          canCancel: true,
          onComplete: (result) => _completeSetup(result, popRoute: true),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _repository?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeRole = _role ?? AppRole.home;
    final repository = _repository;

    return MaterialApp(
      title: 'HomeList',
      navigatorKey: _navKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(seedColor: activeRole.accentColor),
      home: _connecting
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : (repository == null || _role == null)
              ? SetupScreen(
                  initialRole: activeRole,
                  initialRoomCode: _roomCode ?? '',
                  initialSupabaseConfig: _supabaseConfig,
                  onComplete: _completeSetup,
                )
              : ChecklistScreen(
                  repository: repository,
                  role: _role!,
                  supabaseConfig: _supabaseConfig,
                  onSwitchRole: _switchRole,
                  onOpenRoomSetup: _openRoomSetup,
                ),
    );
  }
}
