enum SyncState {
  connecting,
  live,
  offline,
  localDemo,
  error,
}

class SyncStatus {
  const SyncStatus(this.state, {this.message});

  final SyncState state;
  final String? message;

  static const SyncStatus connecting = SyncStatus(SyncState.connecting);
  static const SyncStatus live = SyncStatus(SyncState.live);
  static const SyncStatus offline = SyncStatus(SyncState.offline);
  static const SyncStatus localDemo = SyncStatus(
    SyncState.localDemo,
    message:
        'Demo mode — connect your free Supabase project in Settings for live sync.',
  );

  String get label => switch (state) {
        SyncState.connecting => 'Syncing…',
        SyncState.live => 'Live',
        SyncState.offline => 'Offline',
        SyncState.localDemo => 'Demo',
        SyncState.error => 'Error',
      };
}
