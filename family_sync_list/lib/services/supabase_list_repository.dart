import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_role.dart';
import '../models/list_item.dart';
import '../models/sync_status.dart';
import '../utils/room_code.dart';
import 'list_repository.dart';

class SupabaseListRepository implements ListRepository {
  SupabaseListRepository({
    required this._client,
    required String roomCode,
  }) : _roomCode = RoomCode.normalize(roomCode) {
    _start();
  }

  final SupabaseClient _client;
  final String _roomCode;

  final StreamController<List<ListItem>> _itemsController =
      StreamController<List<ListItem>>.broadcast();
  final StreamController<SyncStatus> _statusController =
      StreamController<SyncStatus>.broadcast();

  StreamSubscription<List<Map<String, dynamic>>>? _streamSub;
  Timer? _retryTimer;
  List<ListItem> _latestItems = const [];
  SyncStatus _latestStatus = SyncStatus.connecting;
  bool _disposed = false;
  bool _joined = false;

  @override
  String get roomCode => _roomCode;

  @override
  bool get isLocalDemo => false;

  @override
  Stream<List<ListItem>> watchItems() async* {
    yield _latestItems;
    yield* _itemsController.stream;
  }

  @override
  Stream<SyncStatus> watchStatus() async* {
    yield _latestStatus;
    yield* _statusController.stream;
  }

  void _emitStatus(SyncStatus status) {
    if (_disposed) return;
    _latestStatus = status;
    _statusController.add(status);
  }

  void _emitItems(List<ListItem> items) {
    if (_disposed) return;
    _latestItems = items;
    _itemsController.add(items);
  }

  String _friendlyError(Object error) {
    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('anonymous') && msg.contains('disabled')) {
        return 'Enable Anonymous sign-ins in Supabase → Authentication → Sign In / Providers.';
      }
      return 'Auth error: ${error.message}';
    }
    if (error is PostgrestException) {
      if (error.code == '42P01' || error.message.contains('does not exist')) {
        return 'Tables missing. Run supabase_schema.sql in Supabase → SQL Editor first.';
      }
      if (error.code == '42501' ||
          error.message.toLowerCase().contains('row-level security')) {
        return 'Permission denied by RLS. Re-run supabase_schema.sql and check Anonymous sign-ins.';
      }
      return 'Database error: ${error.message}';
    }
    final text = error.toString();
    if (text.contains('SocketException') ||
        text.contains('Failed host lookup') ||
        text.contains('ClientException')) {
      return 'Cannot reach Supabase. Check internet connection and Project URL.';
    }
    return text;
  }

  Future<void> _ensureAuthenticatedAndJoined() async {
    final auth = _client.auth;
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }
    final userId = auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('Anonymous sign-in returned no user ID.');
    }

    await _client.from('room_members').upsert(
      {
        'room_code': _roomCode,
        'user_id': userId,
      },
      onConflict: 'room_code,user_id',
      ignoreDuplicates: true,
    );
    _joined = true;
  }

  Future<void> _start() async {
    _emitStatus(SyncStatus.connecting);
    try {
      await _ensureAuthenticatedAndJoined();
    } catch (e) {
      final text = _friendlyError(e);
      final isOffline = text.startsWith('Cannot reach Supabase');
      _emitStatus(
        isOffline
            ? const SyncStatus(SyncState.offline, message: 'No internet connection. Retrying…')
            : SyncStatus(SyncState.error, message: text),
      );
      if (isOffline && !_disposed) {
        _scheduleRetry();
      }
      return;
    }

    if (_disposed) return;
    _attachRealtimeStream();
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 5), () {
      if (!_disposed) {
        _start();
      }
    });
  }

  void _attachRealtimeStream() {
    _streamSub?.cancel();
    try {
      final stream = _client
          .from('home_items')
          .stream(primaryKey: ['id'])
          .eq('room_code', _roomCode);

      _streamSub = stream.listen(
        (rows) {
          final parsed = <ListItem>[];
          for (final row in rows) {
            final item = ListItem.fromSupabase(row);
            if (item.id.isNotEmpty && item.title.isNotEmpty) {
              parsed.add(item);
            }
          }
          _emitItems(ListItem.sortItems(parsed));
          _emitStatus(SyncStatus.live);
        },
        onError: (Object error) {
          final msg = _friendlyError(error);
          final isNetwork = msg.startsWith('Cannot reach Supabase') ||
              error is RealtimeSubscribeException;
          _emitStatus(
            isNetwork
                ? const SyncStatus(
                    SyncState.offline,
                    message: 'Realtime connection paused — reconnecting…',
                  )
                : SyncStatus(SyncState.error, message: msg),
          );
          if (isNetwork && !_disposed) {
            _retryTimer?.cancel();
            _retryTimer = Timer(const Duration(seconds: 4), () {
              if (!_disposed && _joined) {
                _attachRealtimeStream();
              }
            });
          }
        },
      );
    } catch (e) {
      _emitStatus(SyncStatus(SyncState.error, message: _friendlyError(e)));
    }
  }

  Future<void> _ensureReadyForWrite() async {
    if (!_joined) {
      await _ensureAuthenticatedAndJoined();
      if (_streamSub == null) {
        _attachRealtimeStream();
      }
    }
  }

  @override
  Future<void> addItem({
    required String title,
    String quantity = '',
    String note = '',
    required AppRole updatedBy,
  }) async {
    final cleanTitle = ListItem.sanitize(title, ListItem.maxTitleLength);
    if (cleanTitle.isEmpty) return;

    await _ensureReadyForWrite();
    final inserted = await _client
        .from('home_items')
        .insert({
          'room_code': _roomCode,
          'title': cleanTitle,
          'quantity': ListItem.sanitize(quantity, ListItem.maxQuantityLength),
          'note': ListItem.sanitize(note, ListItem.maxNoteLength),
          'done': false,
          'updated_by': updatedBy.storageKey,
        })
        .select()
        .single();

    final created = ListItem.fromSupabase(inserted);
    if (created.id.isNotEmpty) {
      final merged = _latestItems.where((e) => e.id != created.id).toList()
        ..add(created);
      _emitItems(ListItem.sortItems(merged));
    }
  }

  @override
  Future<void> updateItem({
    required String id,
    required String title,
    String quantity = '',
    String note = '',
    required AppRole updatedBy,
  }) async {
    final cleanTitle = ListItem.sanitize(title, ListItem.maxTitleLength);
    if (cleanTitle.isEmpty) return;

    await _ensureReadyForWrite();
    final updatedRow = await _client
        .from('home_items')
        .update({
          'title': cleanTitle,
          'quantity': ListItem.sanitize(quantity, ListItem.maxQuantityLength),
          'note': ListItem.sanitize(note, ListItem.maxNoteLength),
          'updated_by': updatedBy.storageKey,
        })
        .eq('id', id)
        .select()
        .single();

    final updated = ListItem.fromSupabase(updatedRow);
    final next = _latestItems
        .map((e) => e.id == id ? updated : e)
        .toList();
    _emitItems(ListItem.sortItems(next));
  }

  @override
  Future<void> toggleDone({
    required String id,
    required bool done,
    required AppRole updatedBy,
  }) async {
    await _ensureReadyForWrite();
    final previous = _latestItems;
    final optimistic = previous
        .map(
          (e) => e.id == id
              ? e.copyWith(
                  done: done,
                  updatedAt: DateTime.now().millisecondsSinceEpoch,
                  updatedBy: updatedBy,
                )
              : e,
        )
        .toList();
    _emitItems(ListItem.sortItems(optimistic));

    try {
      await _client
          .from('home_items')
          .update({
            'done': done,
            'updated_by': updatedBy.storageKey,
          })
          .eq('id', id);
    } catch (_) {
      _emitItems(previous);
      rethrow;
    }
  }

  @override
  Future<void> deleteItem(String id) async {
    await _ensureReadyForWrite();
    final previous = _latestItems;
    _emitItems(previous.where((e) => e.id != id).toList());
    try {
      await _client.from('home_items').delete().eq('id', id);
    } catch (_) {
      _emitItems(previous);
      rethrow;
    }
  }

  @override
  Future<void> restoreItem(ListItem item) async {
    await _ensureReadyForWrite();
    await _client.from('home_items').insert(item.toSupabaseRow(_roomCode));
    final merged = _latestItems.where((e) => e.id != item.id).toList()
      ..add(item);
    _emitItems(ListItem.sortItems(merged));
  }

  @override
  Future<void> clearDone(Iterable<String> doneIds) async {
    final ids = doneIds.where((id) => id.isNotEmpty).toList();
    if (ids.isEmpty) return;

    await _ensureReadyForWrite();
    final idSet = ids.toSet();
    final previous = _latestItems;
    _emitItems(previous.where((e) => !idSet.contains(e.id)).toList());
    try {
      await _client.from('home_items').delete().inFilter('id', ids);
    } catch (_) {
      _emitItems(previous);
      rethrow;
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _retryTimer?.cancel();
    await _streamSub?.cancel();
    await _itemsController.close();
    await _statusController.close();
  }
}
