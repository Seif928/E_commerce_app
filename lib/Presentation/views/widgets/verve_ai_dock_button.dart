import 'dart:async';

import 'package:e_commerce_app/core/localization/app_localizations.dart';
import 'package:e_commerce_app/core/utils/app_colors.dart';
import 'package:e_commerce_app/core/utils/app_route.dart';
import 'package:flutter/material.dart';

/// Custom-branded Verve Store AI emblem (shopping bag + 'V' + sparkle).
class VerveAiBadge extends StatelessWidget {
  final double size;

  const VerveAiBadge({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.accentColor, AppColors.plum],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: AppColors.accentColor.withValues(alpha: 0.32),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            'V',
            style: TextStyle(
              color: AppColors.white1,
              fontWeight: FontWeight.w900,
              fontSize: size * 0.52,
              height: 1,
            ),
          ),
          Positioned(
            top: size * 0.14,
            right: size * 0.14,
            child: Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.white1,
              size: size * 0.28,
            ),
          ),
        ],
      ),
    );
  }
}

/// Edge-docked floating AI assistant button that stays tucked at the screen
/// edge and slides out smoothly when tapped.
class VerveAiDockButton extends StatefulWidget {
  const VerveAiDockButton({super.key});

  @override
  State<VerveAiDockButton> createState() => _VerveAiDockButtonState();
}

class _VerveAiDockButtonState extends State<VerveAiDockButton> {
  bool _isExpanded = false;
  Timer? _autoCollapseTimer;

  @override
  void dispose() {
    _autoCollapseTimer?.cancel();
    super.dispose();
  }

  void _expand() {
    _autoCollapseTimer?.cancel();
    setState(() => _isExpanded = true);
    _autoCollapseTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isExpanded) {
        setState(() => _isExpanded = false);
      }
    });
  }

  void _collapse() {
    _autoCollapseTimer?.cancel();
    if (_isExpanded) {
      setState(() => _isExpanded = false);
    }
  }

  void _openChatbot() {
    _collapse();
    Navigator.of(context, rootNavigator: true).pushNamed(AppRoute.chatbotRoute);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = context.isArabic;
    final cardBg = isDark ? AppColors.surfaceCardDark : AppColors.surfaceCard;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.black;

    return AnimatedPositionedDirectional(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      bottom: 18,
      end: _isExpanded ? 14 : 0,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: _isExpanded ? 1.0 : 0.88,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: _isExpanded
                ? BorderRadius.circular(28)
                : const BorderRadiusDirectional.horizontal(
                    start: Radius.circular(24),
                  ).resolve(Directionality.of(context)),
            onTap: _isExpanded ? _openChatbot : _expand,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              padding: EdgeInsetsDirectional.only(
                start: _isExpanded ? 8 : 6,
                end: _isExpanded ? 14 : 4,
                top: 6,
                bottom: 6,
              ),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: _isExpanded
                    ? BorderRadius.circular(28)
                    : const BorderRadiusDirectional.horizontal(
                        start: Radius.circular(24),
                      ),
                border: Border.all(
                  color: _isExpanded
                      ? AppColors.accentColor.withValues(alpha: 0.6)
                      : borderColor,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.14),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VerveAiBadge(size: _isExpanded ? 36 : 30),
                  if (_isExpanded) ...[
                    const SizedBox(width: 10),
                    Text(
                      isArabic ? 'مساعد Verve' : 'Verve AI',
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: _collapse,
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.grey1,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
