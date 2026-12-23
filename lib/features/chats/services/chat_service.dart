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

  // --------------------------------------------------
  // FETCH ALL CONVERSATIONS FOR THE LOGGED-IN STUDENT
  // --------------------------------------------------

  Future<List<Map<String, dynamic>>> fetchConversations() async {
    final userId = currentUserId;

    // Find conversations this student belongs to.
    final participantResponse = await _client
        .from('conversation_participants')
        .select('conversation_id')
        .eq('user_id', userId);

    final conversationIds = participantResponse
        .map((row) => row['conversation_id'] as String)
        .toList();

    if (conversationIds.isEmpty) return [];

    // Fetch conversation records.
    final conversations = await _client
        .from('conversations')
        .select('id, created_at, updated_at')
        .inFilter('id', conversationIds);

    // Fetch participants in these conversations.
    final participants = await _client
        .from('conversation_participants')
        .select('conversation_id, user_id')
        .inFilter('conversation_id', conversationIds);

    final otherUserIds = participants
        .map((row) => row['user_id'] as String)
        .where((id) => id != userId)
        .toSet()
        .toList();

    if (otherUserIds.isEmpty) return [];

    // Fetch the other students' profiles.
    final profiles = await _client
        .from('profiles')
        .select('id, username, full_name, avatar_url')
        .inFilter('id', otherUserIds);

    // Fetch messages belonging to these conversations.
    final messages = await _client
        .from('messages')
        .select(
          'id, conversation_id, sender_id, content, '
          'created_at, is_read, seen_at',
        )
        .inFilter('conversation_id', conversationIds)
        .order('created_at', ascending: false);

    final result = <Map<String, dynamic>>[];

    for (final conversation in conversations) {
      final conversationId = conversation['id'] as String;

      // Find the other participant.
      final otherParticipant = participants.firstWhere(
        (p) => p['conversation_id'] == conversationId && p['user_id'] != userId,
        orElse: () => <String, dynamic>{},
      );

      if (otherParticipant.isEmpty) continue;

      final otherId = otherParticipant['user_id'] as String;

      // Find their profile.
      final profile = profiles.firstWhere(
        (p) => p['id'] == otherId,
        orElse: () => <String, dynamic>{},
      );

      final fullName =
          (profile['full_name'] ?? profile['username'] ?? 'ROAM Student')
              .toString();

      // Messages are ordered newest first.
      final conversationMessages = messages
          .where((m) => m['conversation_id'] == conversationId)
          .toList();

      final latestMessage = conversationMessages.isEmpty
          ? null
          : conversationMessages.first;

      // Count unread messages sent by the other student.
      final unreadCount = conversationMessages.where((m) {
        return m['sender_id'] != userId && m['is_read'] == false;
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
        'otherUserId': otherId,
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

    // Sort conversations by latest message.
    result.sort((a, b) {
      final aTime = a['time'] == null
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : DateTime.parse(a['time'] as String);

      final bTime = b['time'] == null
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : DateTime.parse(b['time'] as String);

      return bTime.compareTo(aTime);
    });

    return result;
  }

  // --------------------------------------------------
  // CREATE A PRIVATE CONVERSATION
  // --------------------------------------------------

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

  // --------------------------------------------------
  // FETCH MESSAGES
  // --------------------------------------------------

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

  // --------------------------------------------------
  // SEND A MESSAGE
  // --------------------------------------------------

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

  // --------------------------------------------------
  // MARK INCOMING MESSAGES AS SEEN
  // --------------------------------------------------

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
