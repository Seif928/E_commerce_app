import 'package:cached_network_image/cached_network_image.dart';
import 'package:e_commerce_app/Presentation/controller/chatbot_cubit/chatbot_cubit.dart';
import 'package:e_commerce_app/Presentation/views/widgets/verve_ai_dock_button.dart';
import 'package:e_commerce_app/core/localization/app_localizations.dart';
import 'package:e_commerce_app/core/utils/app_colors.dart';
import 'package:e_commerce_app/core/utils/app_route.dart';
import 'package:e_commerce_app/core/utils/responsive_layout.dart';
import 'package:e_commerce_app/domain/entities/chat_message.dart';
import 'package:e_commerce_app/domain/entities/product.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ChatbotPage extends StatefulWidget {
  const ChatbotPage({super.key});

  @override
  State<ChatbotPage> createState() => _ChatbotPageState();
}

class _ChatbotPageState extends State<ChatbotPage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.read<ChatbotCubit>().initWelcome(isArabic: context.isArabic);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _send(BuildContext context, [String? preset]) {
    final text = preset ?? _controller.text;
    if (text.trim().isEmpty) return;
    if (preset == null) {
      _controller.clear();
    }
    context.read<ChatbotCubit>().sendMessage(
          text,
          isArabic: context.isArabic,
        );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = context.isArabic;
    final cardBg = isDark ? AppColors.surfaceCardDark : AppColors.surfaceCard;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.black;
    final brandColor = isDark ? AppColors.accentColor : AppColors.primaryColor;

    final quickReplies = isArabic
        ? ['تتبع طلبي', 'أفضل المنتجات', 'دليل المقاسات', 'السلة', 'عطور تحت 60']
        : ['Track order', 'Top rated', 'Size guide', 'My cart', 'Watches under 100'];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            const VerveAiBadge(size: 36),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic ? 'مساعد Verve الذكي' : 'Verve AI Assistant',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                ),
                Text(
                  isArabic ? 'متاح الآن' : 'Online',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.teal,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isArabic ? 'محادثة جديدة' : 'New chat',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () =>
                context.read<ChatbotCubit>().clearChat(isArabic: isArabic),
          ),
        ],
      ),
      body: WebContentWrapper(
        maxWidth: 920,
        child: BlocConsumer<ChatbotCubit, ChatbotState>(
        listener: (_, __) => _scrollToBottom(),
        builder: (context, state) {
          return Column(
            children: [
              // Quick replies bar
              SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  itemCount: quickReplies.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final label = quickReplies[index];
                    return ActionChip(
                      label: Text(
                        label,
                        style: TextStyle(
                          fontSize: 12,
                          color: textColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      backgroundColor: cardBg,
                      side: BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      onPressed: () => _send(context, label),
                    );
                  },
                ),
              ),
              const Divider(height: 1),
              // Messages list
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  itemCount: state.messages.length + (state.isTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == state.messages.length) {
                      return _TypingBubble(cardBg: cardBg, borderColor: borderColor);
                    }
                    final message = state.messages[index];
                    return _MessageBubble(
                      message: message,
                      cardBg: cardBg,
                      borderColor: borderColor,
                      textColor: textColor,
                      isArabic: isArabic,
                    );
                  },
                ),
              ),
              // Input bar
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  decoration: BoxDecoration(
                    color: cardBg,
                    border: Border(top: BorderSide(color: borderColor)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(context),
                          decoration: InputDecoration(
                            hintText: isArabic
                                ? 'اكتب سؤالك هنا...'
                                : 'Ask about products, sizes, or orders...',
                            filled: true,
                            fillColor: isDark
                                ? AppColors.surfaceSoftDark
                                : AppColors.surfaceSoft,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide(color: borderColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide(color: borderColor),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        backgroundColor: brandColor,
                        radius: 22,
                        child: IconButton(
                          icon: const Icon(
                            Icons.send_rounded,
                            color: AppColors.white1,
                            size: 20,
                          ),
                          onPressed: () => _send(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final Color cardBg;
  final Color borderColor;
  final Color textColor;
  final bool isArabic;

  const _MessageBubble({
    required this.message,
    required this.cardBg,
    required this.borderColor,
    required this.textColor,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isUser ? AppColors.primaryColor : cardBg,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isUser ? 16 : 4),
                bottomRight: Radius.circular(isUser ? 4 : 16),
              ),
              border: isUser ? null : Border.all(color: borderColor),
            ),
            child: Text(
              message.text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isUser ? AppColors.white1 : textColor,
                    height: 1.4,
                  ),
            ),
          ),
          if (message.products.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 176,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: message.products.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) => _ChatProductCard(
                  product: message.products[index],
                  cardBg: cardBg,
                  borderColor: borderColor,
                  textColor: textColor,
                ),
              ),
            ),
          ],
          if (message.actionType == ChatActionType.openCart) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pushNamed(AppRoute.cartRoute),
              icon: const Icon(Icons.shopping_bag_outlined, size: 18),
              label: Text(isArabic ? 'عرض السلة' : 'View Cart'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChatProductCard extends StatelessWidget {
  final Product product;
  final Color cardBg;
  final Color borderColor;
  final Color textColor;

  const _ChatProductCard({
    required this.product,
    required this.cardBg,
    required this.borderColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        Navigator.of(context).pushNamed(
          AppRoute.productDetailsRoute,
          arguments: product.id,
        );
      },
      child: Container(
        width: 136,
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
              child: CachedNetworkImage(
                imageUrl: product.imgUrl,
                height: 96,
                width: double.infinity,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => const SizedBox(
                  height: 96,
                  child: Icon(Icons.shopping_bag_outlined, color: AppColors.grey1),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: textColor,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '\$${product.price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: AppColors.accentColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 13, color: Colors.amber),
                          const SizedBox(width: 2),
                          Text(
                            product.averageRate.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 11,
                              color: textColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  final Color cardBg;
  final Color borderColor;

  const _TypingBubble({required this.cardBg, required this.borderColor});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
        ),
        child: const SizedBox(
          width: 24,
          height: 16,
          child: Center(
            child: SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator.adaptive(strokeWidth: 2),
            ),
          ),
        ),
      ),
    );
  }
}
