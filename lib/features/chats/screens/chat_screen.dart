import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:roam_campus_connect/features/chats/screens/chat_detail_screen.dart';
import 'package:roam_campus_connect/features/chats/services/chat_service.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ChatService _chatService = ChatService();

  List<Map<String, dynamic>> _chats = [];

  bool _isLoading = true;
  String? _error;

  final List<Color> _avatarColors = const [
    Color(0xFF547C69),
    Color(0xFF8A6480),
    Color(0xFF9A7950),
    Color(0xFF587A99),
    Color(0xFF766A9C),
  ];

  @override
  void initState() {
    super.initState();
    _loadChats();
  }

  // --------------------------------------------------
  // FETCH CONVERSATIONS FROM SUPABASE
  // --------------------------------------------------

  Future<void> _loadChats() async {
    try {
      final conversations = await _chatService.fetchConversations();

      if (!mounted) return;

      setState(() {
        _chats = conversations;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  // --------------------------------------------------
  // TIME FORMAT
  // --------------------------------------------------

  String _formatChatTime(dynamic timestamp) {
    if (timestamp == null) return '';

    final date = DateTime.parse(timestamp.toString()).toLocal();
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);
    final messageDay = DateTime(date.year, date.month, date.day);

    if (messageDay == today) {
      return TimeOfDay.fromDateTime(date).format(context);
    }

    if (messageDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    }

    return '${date.day}/${date.month}/${date.year}';
  }

  // --------------------------------------------------
  // MAIN UI
  // --------------------------------------------------

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredChats = _chats.where((chat) {
      final name = (chat['name'] ?? '').toString().toLowerCase();
      final username = (chat['username'] ?? '').toString().toLowerCase();
      final query = _searchController.text.toLowerCase();

      return name.contains(query) || username.contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF090A0B),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildSearch(),
              const SizedBox(height: 24),
              _buildSectionHeader(),
              const SizedBox(height: 12),

              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF8FCB79),
                        ),
                      )
                    : _error != null
                    ? _buildErrorState()
                    : filteredChats.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        color: const Color(0xFF8FCB79),
                        onRefresh: _loadChats,
                        child: ListView.separated(
                          padding: EdgeInsets.zero,
                          itemCount: filteredChats.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            return _buildChatTile(
                              filteredChats[index],
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // HEADER
  // --------------------------------------------------

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ROAM',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 3,
                color: Color(0xFF999DA1),
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Chats',
              style: TextStyle(
                fontSize: 29,
                fontWeight: FontWeight.w700,
                letterSpacing: -1,
                color: Color(0xFFF4F4F4),
              ),
            ),
          ],
        ),
        _glassButton(
          icon: Icons.edit_outlined,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('New chat will be available soon.'),
              ),
            );
          },
        ),
      ],
    );
  }

  // --------------------------------------------------
  // SEARCH
  // --------------------------------------------------

  Widget _buildSearch() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(17),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.055),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.09),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.search_rounded,
                color: Color(0xFF858A8F),
                size: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search conversations',
                    hintStyle: TextStyle(
                      color: Color(0xFF777D82),
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // SECTION HEADER
  // --------------------------------------------------

  Widget _buildSectionHeader() {
    return const Row(
      children: [
        Text(
          'RECENT MESSAGES',
          style: TextStyle(
            color: Color(0xFF858A8F),
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.8,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // CHAT TILE
  // --------------------------------------------------

  // --------------------------------------------------
  // EMPTY STATE
  // --------------------------------------------------

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.chat_bubble_outline_rounded,
            color: Colors.white.withValues(alpha: 0.3),
            size: 38,
          ),
          const SizedBox(height: 12),
          const Text(
            'No conversations yet',
            style: TextStyle(
              color: Color(0xFF858A8F),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Start a conversation with someone on ROAM.',
            style: TextStyle(
              color: Color(0xFF62676B),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // ERROR STATE
  // --------------------------------------------------

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.white54,
            size: 35,
          ),
          const SizedBox(height: 12),
          const Text(
            'Could not load conversations',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () {
              setState(() => _isLoading = true);
              _loadChats();
            },
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // GLASS BUTTON
  // --------------------------------------------------

  Widget _glassButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.15),
                ),
              ),
              child: Icon(
                icon,
                color: const Color(0xFFE8E8E8),
                size: 21,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChatTile(Map<String, dynamic> chat) {
    final unread = (chat['unread'] as num?)?.toInt() ?? 0;

    final name = chat['name']?.toString() ?? 'ROAM Student';
    final initials = chat['initials']?.toString() ?? 'R';
    final avatarUrl = chat['avatarUrl']?.toString();

    final colorIndex = name.hashCode.abs() % _avatarColors.length;
    final avatarColor = _avatarColors[colorIndex];

    final message = chat['message']?.toString() ?? 'Start a conversation';
    final time = _formatChatTime(chat['time']);

    return InkWell(
      borderRadius: BorderRadius.circular(19),
      onTap: () async {
        try {
          String conversationId;

          if (chat['conversationId'] == null) {
            conversationId = await _chatService.createConversation(
              chat['otherUserId'] as String,
            );
          } else {
            conversationId = chat['conversationId'] as String;
          }

          if (!mounted) return;

          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatDetailScreen(
                name: name,
                initials: initials,
                avatarColor: avatarColor,
                conversationId: conversationId,
              ),
            ),
          );

          if (mounted) {
            _loadChats();
          }
        } catch (e) {
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not open chat: $e')),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.035),
          borderRadius: BorderRadius.circular(19),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.055),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: avatarColor,
              backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
                  ? NetworkImage(avatarUrl)
                  : null,
              child: avatarUrl == null || avatarUrl.isEmpty
                  ? Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: Color(0xFFF2F2F2),
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: unread > 0
                          ? const Color(0xFFDADADA)
                          : const Color(0xFF858A8F),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  time,
                  style: const TextStyle(
                    color: Color(0xFF858A8F),
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 7),
                if (unread > 0)
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Color(0xFF8FCB79),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$unread',
                      style: const TextStyle(
                        color: Color(0xFF090A0B),
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
