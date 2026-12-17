import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_role.dart';
import '../models/supabase_config.dart';
import '../theme/app_theme.dart';
import '../utils/room_code.dart';

class SetupResult {
  const SetupResult({
    required this.role,
    required this.roomCode,
    required this.useDemoMode,
    this.supabaseConfig,
  });

  final AppRole role;
  final String roomCode;
  final bool useDemoMode;
  final SupabaseConfig? supabaseConfig;
}

class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    this.initialRole = AppRole.home,
    this.initialRoomCode = '',
    this.initialSupabaseConfig,
    this.canCancel = false,
    required this.onComplete,
  });

  final AppRole initialRole;
  final String initialRoomCode;
  final SupabaseConfig? initialSupabaseConfig;
  final bool canCancel;
  final ValueChanged<SetupResult> onComplete;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late AppRole _selectedRole;
  late final TextEditingController _roomCodeController;
  late final TextEditingController _urlController;
  late final TextEditingController _keyController;
  bool _hideKey = true;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialRole;
    _roomCodeController = TextEditingController(text: widget.initialRoomCode);
    _urlController = TextEditingController(
      text: widget.initialSupabaseConfig?.url ?? '',
    );
    _keyController = TextEditingController(
      text: widget.initialSupabaseConfig?.publishableKey ?? '',
    );
  }

  @override
  void dispose() {
    _roomCodeController.dispose();
    _urlController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  void _generateCode() {
    setState(() {
      _roomCodeController.text = RoomCode.generate();
    });
  }

  Future<void> _pasteSetupBundle() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text ?? '';
    final parsed = SupabaseConfig.decodeSetupBundle(raw);
    if (!mounted) return;
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Copy a "homelist:..." setup code from the other phone\'s Settings first.',
          ),
        ),
      );
      return;
    }
    setState(() {
      _urlController.text = parsed.config.url;
      _keyController.text = parsed.config.publishableKey;
      _roomCodeController.text = parsed.roomCode;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Loaded setup for room ${parsed.roomCode}')),
    );
  }

  void _submitSupabase() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final config = SupabaseConfig(
      url: SupabaseConfig.normalizeUrl(_urlController.text),
      publishableKey: _keyController.text.trim(),
    );
    widget.onComplete(
      SetupResult(
        role: _selectedRole,
        roomCode: RoomCode.normalize(_roomCodeController.text),
        useDemoMode: false,
        supabaseConfig: config,
      ),
    );
  }

  void _startDemoMode() {
    final current = RoomCode.normalize(_roomCodeController.text);
    final code = RoomCode.validate(current) == null ? current : RoomCode.generate();
    widget.onComplete(
      SetupResult(
        role: _selectedRole,
        roomCode: code,
        useDemoMode: true,
        supabaseConfig: null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = _selectedRole.accentColor;

    return Scaffold(
      appBar: widget.canCancel
          ? AppBar(
              title: const Text('Supabase & Room Setup'),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!widget.canCancel) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: AppColors.outsideAccent,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Icon(
                            Icons.checklist_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'HomeList',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Simple real-time checklist synced through your free Supabase server.',
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 22),
                    ],

                    const Text(
                      '1. Choose your role on this phone',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final role in AppRole.values) ...[
                      _RoleOptionCard(
                        role: role,
                        selected: _selectedRole == role,
                        onTap: () => setState(() => _selectedRole = role),
                      ),
                      const SizedBox(height: 10),
                    ],

                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '2. Connect Supabase',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _pasteSetupBundle,
                          icon: const Icon(Icons.content_paste_rounded, size: 16),
                          label: const Text('Paste Setup Code'),
                          style: TextButton.styleFrom(
                            foregroundColor: accent,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ],
                    ),
                    const Text(
                      'Find these in Supabase → Project Settings → API.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _urlController,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Project URL',
                        hintText: 'https://xxxxxxxx.supabase.co',
                      ),
                      validator: SupabaseConfig.validateUrl,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _keyController,
                      obscureText: _hideKey,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: 'Publishable Key (or legacy anon key)',
                        hintText: 'sb_publishable_...',
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _hideKey = !_hideKey),
                          icon: Icon(
                            _hideKey
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                          ),
                          tooltip: _hideKey ? 'Show key' : 'Hide key',
                        ),
                      ),
                      validator: SupabaseConfig.validateKey,
                    ),

                    const SizedBox(height: 18),
                    const Text(
                      '3. Shared family room code',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Use the exact same code on both phones.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _roomCodeController,
                            textCapitalization: TextCapitalization.characters,
                            maxLength: RoomCode.maxLength,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[a-zA-Z0-9_\-\s]'),
                              ),
                            ],
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'e.g. HOME482K',
                              counterText: '',
                            ),
                            validator: RoomCode.validate,
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 52,
                          child: OutlinedButton(
                            onPressed: _generateCode,
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.border),
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.textPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text('Generate'),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: _submitSupabase,
                      style: FilledButton.styleFrom(backgroundColor: accent),
                      child: Text(
                        widget.canCancel ? 'Save & Reconnect' : 'Start Syncing',
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: _startDemoMode,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        backgroundColor: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Try Local Demo Mode (No Setup)'),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Tip: After setting up the first phone, open Settings → Copy Setup Code to configure the second phone in one paste.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  const _RoleOptionCard({
    required this.role,
    required this.selected,
    required this.onTap,
  });

  final AppRole role;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? role.tintColor : AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? role.accentColor : AppColors.border,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: selected ? role.accentColor : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  role.icon,
                  color: selected ? Colors.white : AppColors.textSecondary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      role.label,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      role.shortSubtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? role.accentColor : AppColors.border,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
