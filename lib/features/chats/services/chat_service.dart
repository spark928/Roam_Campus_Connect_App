import 'package:supabase_flutter/supabase_flutter.dart';

class ChatService {
  final SupabaseClient _client = Supabase.instance.client;

  String get currentUserId {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('You must be logged in to use chats.');
    }
    return user.id;
  }

  // Fetch ALL accepted friends, including those with no conversations.
  Future<List<Map<String, dynamic>>> fetchConversations() async {
    final userId = currentUserId;

    // 1. Fetch accepted friendships.
    final friendships = await _client
        .from('friendships')
        .select('user1_id, user2_id')
        .or('user1_id.eq.$userId,user2_id.eq.$userId');

    final friendIds = <String>{};

    for (final friendship in friendships) {
      final user1 = friendship['user1_id'] as String;
      final user2 = friendship['user2_id'] as String;

      friendIds.add(user1 == userId ? user2 : user1);
    }

    if (friendIds.isEmpty) return [];

    // 2. Fetch every friend's profile.
    final profiles = await _client
        .from('profiles')
        .select('id, username, full_name, avatar_url')
        .inFilter('id', friendIds.toList());

    // 3. Find existing conversations belonging to this user.
    final myParticipations = await _client
        .from('conversation_participants')
        .select('conversation_id')
        .eq('user_id', userId);

    final conversationIds = myParticipations
        .map((row) => row['conversation_id'] as String)
        .toSet()
        .toList();

    final conversationByFriend = <String, String>{};

    if (conversationIds.isNotEmpty) {
      final participants = await _client
          .from('conversation_participants')
          .select('conversation_id, user_id')
          .inFilter('conversation_id', conversationIds);

      for (final participant in participants) {
        final otherId = participant['user_id'] as String;
        if (friendIds.contains(otherId)) {
          conversationByFriend.putIfAbsent(
            otherId,
            () => participant['conversation_id'] as String,
          );
        }
      }
    }

    // 4. Fetch messages only if conversations exist.
    final messages = conversationIds.isEmpty
        ? <Map<String, dynamic>>[]
        : List<Map<String, dynamic>>.from(
            await _client
                .from('messages')
                .select(
                  'id, conversation_id, sender_id, content, '
                  'created_at, is_read, seen_at',
                )
                .inFilter('conversation_id', conversationIds)
                .order('created_at', ascending: false),
          );

    // 5. Build one chat entry for every accepted friend.
    final result = <Map<String, dynamic>>[];

    for (final friendId in friendIds) {
      final profile = profiles.firstWhere(
        (p) => p['id'] == friendId,
        orElse: () => <String, dynamic>{},
      );

      final fullName =
          (profile['full_name'] ?? profile['username'] ?? 'ROAM Student')
              .toString();

      final conversationId = conversationByFriend[friendId];

      final friendMessages = conversationId == null
          ? <Map<String, dynamic>>[]
          : messages
                .where((m) => m['conversation_id'] == conversationId)
                .toList();

      final latestMessage = friendMessages.isEmpty
          ? null
          : friendMessages.first;

      final unreadCount = friendMessages.where((m) {
        return m['sender_id'] != userId && m['is_read'] != true;
      }).length;

      final initials = fullName
          .trim()
          .split(RegExp(r'\s+'))
          .where((part) => part.isNotEmpty)
          .take(2)
          .map((part) => part[0].toUpperCase())
          .join();

      result.add({
        'conversationId': conversationId,
        'otherUserId': friendId,
        'name': fullName,
        'username': profile['username'],
        'avatarUrl': profile['avatar_url'],
        'initials': initials.isEmpty ? 'R' : initials,
        'message': latestMessage?['content'] ?? 'Start a conversation',
        'time': latestMessage?['created_at'],
        'unread': unreadCount,
        'lastMessageIsRead': latestMessage == null
            ? false
            : latestMessage['sender_id'] == userId
            ? latestMessage['is_read'] == true
            : false,
        'lastMessageSeenAt': latestMessage?['seen_at'],
      });
    }

    // Friends with recent messages appear first.
    result.sort((a, b) {
      final aTime = a['time'] == null
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : DateTime.parse(a['time'].toString());

      final bTime = b['time'] == null
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : DateTime.parse(b['time'].toString());

      return bTime.compareTo(aTime);
    });

    return result;
  }

  // Create or retrieve a private conversation.
  Future<String> createConversation(String otherUserId) async {
    final userId = currentUserId;

    if (userId == otherUserId) {
      throw Exception('You cannot chat with yourself.');
    }

    final response = await _client.rpc(
      'create_conversation',
      params: {
        'participant_ids': [userId, otherUserId],
      },
    );

    return response as String;
  }

  Future<List<Map<String, dynamic>>> fetchMessages(
    String conversationId,
  ) async {
    final response = await _client
        .from('messages')
        .select(
          'id, conversation_id, sender_id, content, '
          'created_at, is_read, seen_at',
        )
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);

    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> sendMessage({
    required String conversationId,
    required String content,
  }) async {
    final text = content.trim();
    if (text.isEmpty) return;

    await _client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': currentUserId,
      'content': text,
    });
  }

  Future<void> markMessagesAsSeen(String conversationId) async {
    await _client
        .from('messages')
        .update({
          'is_read': true,
          'seen_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('conversation_id', conversationId)
        .neq('sender_id', currentUserId)
        .eq('is_read', false);
  }
}
