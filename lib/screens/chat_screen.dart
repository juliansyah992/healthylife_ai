import 'package:flutter/material.dart';
import '../config/image_assets.dart';
import '../services/health_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_transitions.dart';
import '../widgets/common_widgets.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: AppMotion.duration(context, 240),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _send(HealthState state, [String? preset]) async {
    if (_isSending) return;
    final message = (preset ?? _input.text).trim();
    if (message.isEmpty) return;
    if (preset == null) _input.clear();
    setState(() => _isSending = true);
    _scrollToBottom();
    try {
      await state.addChatMessage(message);
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
      _scrollToBottom();
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Row(
          children: [
            ClipOval(
              child: Image.asset(
                AppImages.aiAssistant,
                width: 28,
                height: 28,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Text('AI Assistant'),
          ],
        ),
        actions: [
          if (state.chatMessages.length > 1)
            IconButton(
              tooltip: 'Bersihkan percakapan',
              onPressed: state.clearChat,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: WellnessBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: InfoNote(
                  text: 'Asisten VYRA memberikan panduan berdasarkan '
                      'profil, target kesehatan, dan progres harianmu.',
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final q in const [
                      'Apa yang harus saya makan?',
                      'Berapa kebutuhan kalori saya?',
                      'Apa olahraga hari ini?',
                      'Bagaimana cara tidur lebih baik?',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(q, style: const TextStyle(fontSize: 12)),
                          backgroundColor: AppColors.primarySoft,
                          side: BorderSide.none,
                          onPressed: () => _send(state, q),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: state.chatMessages.length + (_isSending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_isSending && index == state.chatMessages.length) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            'VYRA sedang mengetik...',
                            style: AppTextStyles.bodyMuted,
                          ),
                        ),
                      );
                    }
                    final isUser = index.isOdd;
                    return Align(
                      alignment: isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        constraints: const BoxConstraints(maxWidth: 340),
                        decoration: BoxDecoration(
                          color: isUser ? AppColors.primary : AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: isUser
                              ? null
                              : Border.all(color: AppColors.border),
                          boxShadow: isUser ? null : AppTheme.softShadow,
                        ),
                        child: Text(
                          state.chatMessages[index],
                          style: AppTextStyles.body.copyWith(
                            color:
                                isUser ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _input,
                          onSubmitted: (_) => _send(state),
                          decoration: const InputDecoration(
                            hintText: 'Tanya seputar makan, air, olahraga...',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: () => _send(state),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(12),
                        ),
                        icon: const Icon(Icons.send_rounded, size: 20),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
        ),
      ),
    );
  }
}
