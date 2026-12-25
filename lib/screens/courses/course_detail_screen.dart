import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../models/course_model.dart';
import '../../providers/course_provider.dart';

class CourseDetailScreen extends StatefulWidget {
  final Course course;

  const CourseDetailScreen({super.key, required this.course});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {

  late Course _course;
  Chapter? _activeChapter;
  bool _isSyncingApi = false;

  @override
  void initState() {
    super.initState();
    _course = widget.course;
    if (_course.chapters.isNotEmpty) {
      _activeChapter = _course.chapters.first;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncCourseFromApi();
    });
  }

  String _normalizeMediaUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('//')) {
      return 'https:$trimmed';
    }
    if (trimmed.startsWith('/')) {
      return 'https://www.ravishingarthub.com$trimmed';
    }
    return '';
  }

  String _resolveBannerImageUrl() {
    final primary = _normalizeMediaUrl(_course.image);
    if (primary.isNotEmpty) return primary;
    return _normalizeMediaUrl(_course.flyerImage);
  }

  Future<void> _syncCourseFromApi() async {
    if (!mounted) return;
    setState(() => _isSyncingApi = true);
    try {
      final courseProvider = context.read<CourseProvider>();
      final dynamic providerRef = courseProvider;

      Course? updatedCourse;
      if (_course.id.isNotEmpty) {
        try {
          final result = await providerRef.fetchCourseById(_course.id);
          if (result is Course) {
            updatedCourse = result;
          }
        } catch (_) {
          // Fallback to refreshing course list from provider
        }
      }

      if (updatedCourse == null) {
        await courseProvider.fetchCourses();
        for (final c in courseProvider.courses) {
          if (_course.id.isNotEmpty && c.id == _course.id) {
            updatedCourse = c;
            break;
          }
          if (_course.id.isEmpty && c.title == _course.title) {
            updatedCourse = c;
            break;
          }
        }
      }

      if (updatedCourse != null && mounted) {
        setState(() {
          _course = updatedCourse!;
          if (_activeChapter != null && _course.chapters.isNotEmpty) {
            final match = _course.chapters
                .where((ch) => ch.id == _activeChapter!.id)
                .toList();
            if (match.isNotEmpty) {
              _activeChapter = match.first;
            }
          } else if (_activeChapter == null && _course.chapters.isNotEmpty) {
            _activeChapter = _course.chapters.first;
          }
        });
      }
    } catch (_) {
      // Keep existing course data if network request fails
    } finally {
      if (mounted) {
        setState(() => _isSyncingApi = false);
      }
    }
  }

  void _launchMediaUrl(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = _course;
    final chapters = course.chapters;
    final bannerImageUrl = _resolveBannerImageUrl();
    final hasVideo =
        _activeChapter?.videoUrl != null && _activeChapter!.videoUrl!.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text(
          course.title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16.5,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          if (_isSyncingApi)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.cream, AppColors.surfaceWarm],
          ),
        ),
        child: Column(
          children: [
            // Active Video & Artwork Banner
            Padding(
              padding: EdgeInsets.fromLTRB(
                Responsive.horizontalPadding(context),
                6,
                Responsive.horizontalPadding(context),
                4,
              ),
              child: _StaggeredEntrance(
                index: 0,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  child: Container(
                    key: ValueKey<String>(
                      '${_activeChapter?.id ?? 'empty'}_$bannerImageUrl',
                    ),
                    height: Responsive.value(
                      context,
                      small: 172.0,
                      regular: 196.0,
                      large: 214.0,
                      tablet: 240.0,
                    ),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.espressoDark,
                          AppColors.espressoMedium,
                          AppColors.brandBrown,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppColors.roseGold.withValues(alpha: 0.65),
                        width: 1.3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.textPrimary.withValues(alpha: 0.14),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (bannerImageUrl.isNotEmpty)
                            Image.network(
                              bannerImageUrl,
                              fit: BoxFit.cover,
                              loadingBuilder: (_, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return const Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                );
                              },
                              errorBuilder: (_, __, ___) =>
                              const SizedBox.shrink(),
                            ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.35),
                                  Colors.black.withValues(alpha: 0.72),
                                ],
                              ),
                            ),
                          ),
                          _activeChapter != null
                              ? Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.25,
                                    ),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.roseGold.withValues(
                                        alpha: 0.7,
                                      ),
                                      width: 1.4,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.play_circle_filled_rounded,
                                    color: AppColors.primaryLight,
                                    size: 42,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _activeChapter!.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (hasVideo) ...[
                                  const SizedBox(height: 12),
                                  _PressScaleWrapper(
                                    borderRadius:
                                    BorderRadius.circular(14),
                                    onTap: () => _launchMediaUrl(
                                      _activeChapter!.videoUrl,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            AppColors.primaryLight,
                                            AppColors.primary,
                                          ],
                                        ),
                                        borderRadius:
                                        BorderRadius.circular(14),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.primary
                                                .withValues(alpha: 0.35),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.open_in_new_rounded,
                                            size: 16,
                                            color: Colors.white,
                                          ),
                                          SizedBox(width: 7),
                                          Text(
                                            'Play Full Video Lesson',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          )
                              : const Center(
                            child: Text(
                              'No video lessons available',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Course info & chapters list
            Expanded(
              child: RefreshIndicator(
                onRefresh: _syncCourseFromApi,
                color: AppColors.primary,
                child: ListView(
                  padding: Responsive.pagePadding(context, top: 12),
                  children: [
                    _StaggeredEntrance(
                      index: 1,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.cardSurface,
                              AppColors.surfaceIvory,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppColors.border, width: 1.25),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.textPrimary.withValues(alpha: 0.05),
                              blurRadius: 16,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              course.title,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 18.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.35,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              course.description,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 13,
                                height: 1.45,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Chapters header
                    _StaggeredEntrance(
                      index: 2,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Curriculum & Lessons',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentRoseGold.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${chapters.length} Total',
                              style: const TextStyle(
                                color: AppColors.terracottaDark,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (chapters.isEmpty)
                      _StaggeredEntrance(
                        index: 3,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border, width: 1.2),
                          ),
                          child: const Text(
                            'Curriculum lessons will be posted soon.',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      )
                    else
                      ...chapters.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final ch = entry.value;
                        final isPlaying = _activeChapter?.id == ch.id;
                        final hasPdf = ch.pdfUrl != null && ch.pdfUrl!.isNotEmpty;

                        return _StaggeredEntrance(
                          index: idx + 3,
                          child: _PressScaleWrapper(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () {
                              setState(() {
                                _activeChapter = ch;
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.only(bottom: 11),
                              decoration: BoxDecoration(
                                gradient: isPlaying
                                    ? LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.cardSurface,
                                    AppColors.accentRoseGold.withValues(alpha: 0.52),
                                  ],
                                )
                                    : null,
                                color: isPlaying ? null : AppColors.cardSurface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isPlaying ? AppColors.primary : AppColors.border,
                                  width: isPlaying ? 1.5 : 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (isPlaying ? AppColors.primary : AppColors.textPrimary)
                                        .withValues(
                                      alpha: isPlaying ? 0.11 : 0.04,
                                    ),
                                    blurRadius: 14,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 4,
                                ),
                                leading: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    gradient: isPlaying
                                        ? const LinearGradient(
                                      colors: [
                                        AppColors.primaryLight,
                                        AppTheme.primary,
                                      ],
                                    )
                                        : null,
                                    color: isPlaying
                                        ? null
                                        : AppColors.surfaceMuted,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isPlaying
                                          ? AppColors.primary
                                          : AppColors.border.withValues(alpha: 0.7),
                                    ),
                                  ),
                                  child: Icon(
                                    isPlaying
                                        ? Icons.play_arrow_rounded
                                        : Icons.lock_open_rounded,
                                    color: isPlaying ? Colors.white : AppColors.textMuted,
                                    size: 18,
                                  ),
                                ),
                                title: Text(
                                  ch.title,
                                  style: TextStyle(
                                    color: isPlaying ? AppColors.textPrimary : AppColors.textMuted,
                                    fontSize: 13.5,
                                    fontWeight: isPlaying
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                                trailing: hasPdf
                                    ? _PressScaleWrapper(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => _launchMediaUrl(ch.pdfUrl),
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.amberBg,
                                      borderRadius:
                                      BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppColors.roseGold
                                            .withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.picture_as_pdf_rounded,
                                      color: AppColors.terracottaDark,
                                      size: 19,
                                    ),
                                  ),
                                )
                                    : null,
                              ),
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StaggeredEntrance extends StatelessWidget {
  final int index;
  final Widget child;

  const _StaggeredEntrance({
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final ms = (340 + (index * 65)).clamp(340, 820);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
      builder: (context, value, childWidget) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1.0 - value) * 16),
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }
}

class _PressScaleWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;

  const _PressScaleWrapper({
    required this.child,
    this.onTap,
    required this.borderRadius,
  });

  @override
  State<_PressScaleWrapper> createState() => _PressScaleWrapperState();
}

class _PressScaleWrapperState extends State<_PressScaleWrapper> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown:
      widget.onTap != null ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.onTap != null
          ? (_) {
        setState(() => _pressed = false);
        widget.onTap?.call();
      }
          : null,
      onTapCancel:
      widget.onTap != null ? () => setState(() => _pressed = false) : null,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 115),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
