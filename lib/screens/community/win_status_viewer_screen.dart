import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../models/community_win_model.dart';
import '../../providers/community_provider.dart';

class WinStatusViewerScreen extends StatefulWidget {
  final List<CommunityWin> wins;
  final int initialIndex;

  const WinStatusViewerScreen({
    super.key,
    required this.wins,
    this.initialIndex = 0,
  });

  @override
  State<WinStatusViewerScreen> createState() => _WinStatusViewerScreenState();
}

class _WinStatusViewerScreenState extends State<WinStatusViewerScreen>
    with SingleTickerProviderStateMixin {
  late int _currentIndex;
  late final AnimationController _progressController;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.wins.length - 1);
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _nextStory();
        }
      });
    _startStory();
  }

  void _startStory() {
    _progressController.forward(from: 0);
  }

  void _nextStory() {
    if (!mounted) return;
    if (_currentIndex < widget.wins.length - 1) {
      setState(() => _currentIndex++);
      _startStory();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _previousStory() {
    if (!mounted) return;
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
      _startStory();
    } else {
      _startStory();
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  Widget _buildMedia(CommunityWin win) {
    final url = (win.imageUrl ?? '').trim();
    if (url.startsWith('data:image/') && url.contains('base64,')) {
      try {
        final bytes = base64Decode(url.split('base64,').last);
        return Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: 0.25,
              child: Image.memory(
                bytes,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            Image.memory(
              bytes,
              fit: BoxFit.contain,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, __, ___) => _buildTextOnlyBackdrop(win),
            ),
          ],
        );
      } catch (_) {
        return _buildTextOnlyBackdrop(win);
      }
    }
    if (url.isNotEmpty) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: 0.25,
            child: Image.network(
              url,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          Image.network(
            url,
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
            loadingBuilder: (_, child, progress) {
              if (progress == null) return child;
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
              );
            },
            errorBuilder: (_, __, ___) => _buildTextOnlyBackdrop(win),
          ),
        ],
      );
    }
    return _buildTextOnlyBackdrop(win);
  }

  Widget _buildTextOnlyBackdrop(CommunityWin win) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.terracottaDark,
            AppColors.primary,
            AppColors.darkHeroSurface,
          ],
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white70,
              size: 42,
            ),
            const SizedBox(height: 16),
            Text(
              win.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                height: 1.25,
              ),
            ),
            if (win.achievement.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                win.achievement,
                textAlign: TextAlign.center,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 14.5,
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final community = context.watch<CommunityProvider>();
    final rawWin = widget.wins[_currentIndex];
    final win = community.wins.firstWhere(
      (w) => w.id == rawWin.id && rawWin.id.isNotEmpty,
      orElse: () => rawWin,
    );

    final initials = win.studentName.trim().isNotEmpty
        ? win.studentName
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((p) => p[0].toUpperCase())
            .join()
        : 'A';

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: GestureDetector(
          onLongPressStart: (_) => _progressController.stop(),
          onLongPressEnd: (_) => _progressController.forward(),
          onTapUp: (details) {
            final width = MediaQuery.sizeOf(context).width;
            if (details.localPosition.dx < width * 0.35) {
              _previousStory();
            } else {
              _nextStory();
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Story Media
              Center(child: _buildMedia(win)),

              // Top Scrim
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 110,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.72),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom Scrim
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 280,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.90),
                        Colors.black.withValues(alpha: 0.55),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Top Progress Bars + Author Header
              Positioned(
                top: 10,
                left: 12,
                right: 12,
                child: Column(
                  children: [
                    Row(
                      children: List.generate(widget.wins.length, (i) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: SizedBox(
                                height: 3,
                                child: i < _currentIndex
                                    ? Container(color: Colors.white)
                                    : i > _currentIndex
                                        ? Container(
                                            color: Colors.white
                                                .withValues(alpha: 0.30),
                                          )
                                        : AnimatedBuilder(
                                            animation: _progressController,
                                            builder: (_, __) =>
                                                LinearProgressIndicator(
                                              value: _progressController.value,
                                              backgroundColor: Colors.white
                                                  .withValues(alpha: 0.30),
                                              valueColor:
                                                  const AlwaysStoppedAnimation<
                                                      Color>(Colors.white),
                                            ),
                                          ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.accentPeach,
                          child: Text(
                            initials,
                            style: const TextStyle(
                              color: AppColors.terracottaDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      win.studentName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  const Icon(
                                    Icons.verified_rounded,
                                    color: Color(0xFF34D399),
                                    size: 15,
                                  ),
                                ],
                              ),
                              Text(
                                win.timeAgo,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Bottom Caption & Like Bar (Reference Story UI)
              Positioned(
                left: 18,
                right: 18,
                bottom: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.emerald.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(0xFF34D399),
                              width: 1,
                            ),
                          ),
                          child: const Text(
                            'Verified Win',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (win.amount != null &&
                            win.amount!.trim().isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              win.amount!.contains('₹')
                                  ? 'Sale · ${win.amount!}'
                                  : 'Sale · ₹${win.amount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            win.studentName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (win.studentLevel != null &&
                            win.studentLevel!.trim().isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            win.studentLevel!,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.80),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      win.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFFBBF24),
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (win.achievement.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        win.achievement,
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () => community.likeWin(win.id),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              win.likedByMe
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: win.likedByMe
                                  ? Colors.redAccent
                                  : Colors.white,
                              size: 17,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${win.likes}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
