import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:roam_campus_connect/features/chats/services/chat_service.dart';

class ChatDetailScreen extends StatefulWidget {
  final String name;
  final String initials;
  final Color avatarColor;
  final String conversationId;

  const ChatDetailScreen({
    super.key,
    required this.name,
    required this.initials,
    required this.avatarColor,
    required this.conversationId,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final ChatService _chatService = ChatService();
  final SupabaseClient _supabase = Supabase.instance.client;

  StreamSubscription<List<Map<String, dynamic>>>? _messageSubscription;

  List<Map<String, dynamic>> _messages = [];

  bool _isLoading = true;
  bool _isSending = false;
  bool _isMarkingSeen = false;

  String? _error;
  late String _currentUserId;

  @override
  void initState() {
    super.initState();

    _currentUserId = _chatService.currentUserId;

    _subscribeToMessages();
  }

  // --------------------------------------------------
  // REALTIME MESSAGE SUBSCRIPTION
  // --------------------------------------------------

  void _subscribeToMessages() {
    _messageSubscription?.cancel();

    _messageSubscription = _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', widget.conversationId)
        .order('created_at', ascending: true)
        .listen(
          (data) {
            if (!mounted) return;

            setState(() {
              _messages = data;
              _isLoading = false;
              _error = null;
            });

            _scrollToBottom();

            // Automatically mark incoming messages as seen.
            _markIncomingAsSeen(data);
          },
          onError: (error) {
            if (!mounted) return;

            setState(() {
              _isLoading = false;
              _error = error.toString();
            });

            debugPrint('Chat Realtime error: $error');
          },
        );
  }

  // --------------------------------------------------
  // AUTOMATIC READ RECEIPTS
  // --------------------------------------------------

  Future<void> _markIncomingAsSeen(
    List<Map<String, dynamic>> messages,
  ) async {
    if (_isMarkingSeen) return;

    final hasUnread = messages.any((message) {
      return message['sender_id'] != _currentUserId &&
          message['is_read'] != true;
    });

    if (!hasUnread) return;

    _isMarkingSeen = true;

    try {
      await _chatService.markMessagesAsSeen(widget.conversationId);
    } catch (e) {
      debugPrint('Could not mark messages as seen: $e');
    } finally {
      _isMarkingSeen = false;
    }
  }

  // --------------------------------------------------
  // SEND MESSAGE
  // --------------------------------------------------

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();

    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);

    try {
      await _chatService.sendMessage(
        conversationId: widget.conversationId,
        content: text,
      );

      _messageController.clear();

      // Realtime automatically receives the inserted message.
      // No manual fetchMessages() call is needed.
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send message: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  // --------------------------------------------------
  // SCROLL
  // --------------------------------------------------

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  // --------------------------------------------------
  // TIME FORMAT
  // --------------------------------------------------

  String _formatTime(String timestamp) {
    final date = DateTime.parse(timestamp).toLocal();
    return TimeOfDay.fromDateTime(date).format(context);
  }

  // --------------------------------------------------
  // DISPOSE
  // --------------------------------------------------

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // MAIN UI
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090A0B),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(75),
        child: _buildAppBar(),
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF8FCB79),
                    ),
                  )
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Could not load messages',
                          style: TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                              _error = null;
                            });
                            _subscribeToMessages();
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : _messages.isEmpty
                ? const Center(
                    child: Text(
                      'Say hello and start the conversation!',
                      style: TextStyle(color: Colors.white54),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(
                      18,
                      20,
                      18,
                      20,
                    ),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      return _buildMessage(_messages[index]);
                    },
                  ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // APP BAR
  // --------------------------------------------------

  Widget _buildAppBar() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 12, 18, 10),
          decoration: BoxDecoration(
            color: const Color(0xFF090A0B).withValues(alpha: 0.85),
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
                CircleAvatar(
                  radius: 21,
                  backgroundColor: widget.avatarColor,
                  child: Text(
                    widget.initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        widget.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'ROAM student',
                        style: TextStyle(
                          color: Color(0xFF8FCB79),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // MESSAGE BUBBLE
  // --------------------------------------------------

  Widget _buildMessage(Map<String, dynamic> message) {
    final isMe = message['sender_id'] == _currentUserId;

    final timestamp = message['created_at'].toString();
    final seenAt = message['seen_at'];

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFF8FCB79) : const Color(0xFF202326),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(17),
            topRight: const Radius.circular(17),
            bottomLeft: Radius.circular(isMe ? 17 : 5),
            bottomRight: Radius.circular(isMe ? 5 : 17),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              message['content']?.toString() ?? '',
              style: TextStyle(
                color: isMe ? const Color(0xFF101710) : Colors.white,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(timestamp),
                  style: TextStyle(
                    color: isMe ? const Color(0xFF344B30) : Colors.white54,
                    fontSize: 9,
                  ),
                ),
                if (isMe) ...[
                  const SizedBox(width: 5),
                  Text(
                    seenAt != null ? 'Seen' : 'Sent',
                    style: const TextStyle(
                      color: Color(0xFF344B30),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // MESSAGE INPUT
  // --------------------------------------------------

  Widget _buildMessageInput() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: const Color(0xFF111315),
          border: Border(
            top: BorderSide(
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF222629),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: TextField(
                  controller: _messageController,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Message...',
                    hintStyle: TextStyle(color: Colors.white38),
                    border: InputBorder.none,
                  ),
                  onSubmitted: (_) {
                    if (!_isSending) _sendMessage();
                  },
                ),
              ),
            ),
            const SizedBox(width: 9),
            Material(
              color: const Color(0xFF8FCB79),
              shape: const CircleBorder(),
              child: InkWell(
                onTap: _isSending ? null : _sendMessage,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: _isSending
                      ? const Padding(
                          padding: EdgeInsets.all(13),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF101710),
                          ),
                        )
                      : const Icon(
                          Icons.arrow_upward_rounded,
                          color: Color(0xFF101710),
                          size: 22,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
