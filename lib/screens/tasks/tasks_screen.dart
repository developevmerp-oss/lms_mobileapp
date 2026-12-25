import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../models/assignment_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/task_provider.dart';
import '../common/app_shimmer.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

const String _brandLogoAsset = 'assets/images/logo/logoicon.png';



class _TasksScreenState extends State<TasksScreen> {
  bool _showCompleted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<TaskProvider>().fetchAssignments();
      }
    });
  }

  dynamic _resolveSubmission(AssignmentModel assn, String? userId) {
    return assn.mySubmission ??
        assn.submissions.where((s) => s.studentId == userId).firstOrNull ??
        assn.submissions.firstOrNull;
  }

  Future<void> _showSubmitModal(
      BuildContext context,
      AssignmentModel assignment,
      ) async {
    final taskProvider = context.read<TaskProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final resultUrl = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SubmitAssignmentSheet(assignment: assignment),
    );

    if (resultUrl != null && resultUrl.isNotEmpty) {
      final success = await taskProvider.submitAssignment(
        assignment.id,
        resultUrl,
      );

      if (!mounted) return;

      if (success) {
        messenger.showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Artwork submitted! Entered mentor review queue.',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.emerald,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: const Text(
              'Submission failed. Please try again.',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            backgroundColor: AppColors.rose,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final userId = auth.user?.id;
    final allAssignments = taskProvider.assignments;

    int approvedCount = 0;
    int pendingCount = 0;
    int activeCount = 0;
    int totalXp = 0;
    int earnedXp = 0;

    for (final assn in allAssignments) {
      final pts = (assn.points as int? ?? 0);
      totalXp += pts;
      final sub = _resolveSubmission(assn, userId);
      final status = sub?.status as String?;
      if (status == 'approved') {
        approvedCount++;
        earnedXp += (sub?.pointsAwarded as int? ?? pts);
      } else if (status == 'pending') {
        pendingCount++;
      } else {
        activeCount++;
      }
    }

    final visibleAssignments = allAssignments.where((assn) {
      final sub = _resolveSubmission(assn, userId);
      final isApproved = sub?.status == 'approved';
      return _showCompleted ? isApproved : !isApproved;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 70,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
        title: Row(
          children: [
            Material(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => Navigator.of(context).maybePop(),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 40,
              height: 40,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: AppColors.amberBgSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.28),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: Image.asset(
                  _brandLogoAsset,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Daily Tasks & Missions',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Ravishing Art Hub • Student Portal',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => taskProvider.fetchAssignments(),
        color: AppColors.primary,
        backgroundColor: AppColors.white,
        child: taskProvider.isLoading
            ? const ShimmerListSkeleton(showSquareThumb: false)
            : allAssignments.isEmpty
            ? ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            const SizedBox(height: 84),
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.white, AppColors.amberBgSoft],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.textPrimary.withValues(alpha: 0.045),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(
                      _brandLogoAsset,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Your Canvas is Clear!',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'All studio missions are complete.\nPull down anytime to check for new pours.',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        )
            : ListView.builder(
          padding: Responsive.pagePadding(context),
          itemCount: visibleAssignments.isEmpty
              ? 3
              : visibleAssignments.length + 2,
          itemBuilder: (ctx, idx) {
            if (idx == 0) {
              return _AtelierHeroCard(
                completed: approvedCount,
                pending: pendingCount,
                active: activeCount,
                total: allAssignments.length,
                earnedXp: earnedXp,
                totalXp: totalXp,
              );
            }

            if (idx == 1) {
              return _MyTasksTabHeader(
                showCompleted: _showCompleted,
                activeCount: allAssignments.length - approvedCount,
                completedCount: approvedCount,
                onSelect: (completed) =>
                    setState(() => _showCompleted = completed),
              );
            }

            if (visibleAssignments.isEmpty) {
              return _EmptyTabCard(showCompleted: _showCompleted);
            }

            final assn = visibleAssignments[idx - 2];
            final mySub = _resolveSubmission(assn, userId);
            return _WebPortalAssignmentCard(
              assignment: assn,
              submission: mySub,
              onSubmit: () => _showSubmitModal(context, assn),
            );
          },
        ),
      ),
    );
  }
}

class _AtelierHeroCard extends StatelessWidget {
  final int completed;
  final int pending;
  final int active;
  final int total;
  final int earnedXp;
  final int totalXp;

  const _AtelierHeroCard({
    required this.completed,
    required this.pending,
    required this.active,
    required this.total,
    required this.earnedXp,
    required this.totalXp,
  });

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);
    final percent = (progress * 100).round();

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: CustomPaint(
          painter: _ResinWavePainter(),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: progress),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) {
                        return Container(
                          width: 72,
                          height: 72,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.16),
                                blurRadius: 12,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 62,
                                height: 62,
                                child: CircularProgressIndicator(
                                  value: value,
                                  strokeWidth: 6.5,
                                  strokeCap: StrokeCap.round,
                                  backgroundColor: AppColors.surfaceMuted,
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                    AppColors.primary,
                                  ),
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '$percent%',
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const Text(
                                    'DONE',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'ATELIER MASTERY',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$completed of $total Artworks Approved',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.workspace_premium_rounded,
                                size: 15,
                                color: AppColors.amberVibrant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$earnedXp / $totalXp XP Collected',
                                style: const TextStyle(
                                  color: AppColors.espressoMedium,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      _PipelineStage(
                        icon: Icons.color_lens_outlined,
                        label: 'To Pour',
                        count: active,
                        color: AppColors.primary,
                      ),
                      const _PipelineDivider(),
                      _PipelineStage(
                        icon: Icons.hourglass_bottom_rounded,
                        label: 'Reviewing',
                        count: pending,
                        color: AppColors.amberVibrant,
                      ),
                      const _PipelineDivider(),
                      _PipelineStage(
                        icon: Icons.verified_outlined,
                        label: 'Mastered',
                        count: completed,
                        color: AppColors.emerald,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResinWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint1 = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    final path1 = Path()
      ..moveTo(size.width * 0.45, 0)
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.45,
        size.width,
        size.height * 0.25,
      )
      ..lineTo(size.width, 0)
      ..close();

    final paint2 = Paint()
      ..color = AppTheme.accentAmber.withValues(alpha: 0.07)
      ..style = PaintingStyle.fill;

    final path2 = Path()
      ..moveTo(size.width * 0.62, 0)
      ..cubicTo(
        size.width * 0.75,
        size.height * 0.55,
        size.width * 0.9,
        size.height * 0.2,
        size.width,
        size.height * 0.52,
      )
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path1, paint1);
    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PipelineStage extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;

  const _PipelineStage({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(
                '$count',
                style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PipelineDivider extends StatelessWidget {
  const _PipelineDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 26,
      color: AppColors.border,
    );
  }
}

class _MyTasksTabHeader extends StatelessWidget {
  final bool showCompleted;
  final int activeCount;
  final int completedCount;
  final ValueChanged<bool> onSelect;

  const _MyTasksTabHeader({
    required this.showCompleted,
    required this.activeCount,
    required this.completedCount,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'My Tasks',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '${activeCount + completedCount} Assignments',
                  style: const TextStyle(
                    color: AppColors.espressoMedium,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surfaceWarm,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => onSelect(false),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 10.5),
                    decoration: BoxDecoration(
                      color: !showCompleted ? AppColors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: !showCompleted
                          ? [
                        BoxShadow(
                          color: AppColors.textPrimary.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Active ($activeCount)',
                      style: TextStyle(
                        color: !showCompleted ? AppColors.textPrimary : AppColors.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => onSelect(true),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 10.5),
                    decoration: BoxDecoration(
                      color: showCompleted ? AppColors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: showCompleted
                          ? [
                        BoxShadow(
                          color: AppColors.textPrimary.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Completed ($completedCount)',
                      style: TextStyle(
                        color: showCompleted ? AppColors.textPrimary : AppColors.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _EmptyTabCard extends StatelessWidget {
  final bool showCompleted;

  const _EmptyTabCard({required this.showCompleted});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: showCompleted
                  ? AppColors.emeraldBg
                  : AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              showCompleted
                  ? Icons.workspace_premium_outlined
                  : Icons.check_circle_outline_rounded,
              size: 30,
              color: showCompleted ? AppColors.emerald : AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            showCompleted
                ? 'No Approved Artworks Yet'
                : 'No Pending Assignments',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            showCompleted
                ? 'Submit your active resin assignments to earn mentor approval and XP.'
                : 'Switch to the Completed tab to view your approved studio work.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _WebPortalAssignmentCard extends StatelessWidget {
  final AssignmentModel assignment;
  final dynamic submission;
  final VoidCallback onSubmit;

  const _WebPortalAssignmentCard({
    required this.assignment,
    required this.submission,
    required this.onSubmit,
  });

  String _formatDueDate(dynamic rawDue) {
    final datePart = rawDue.toString().split('T').first;
    final parsed = DateTime.tryParse(datePart);
    if (parsed == null) return datePart;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  @override
  Widget build(BuildContext context) {
    final status = submission?.status as String?;
    final dueFormatted = _formatDueDate(assignment.dueDate);

    Color badgeBg = AppColors.amberBgSoft;
    Color badgeBorder = AppColors.amberBorderLight;
    Color badgeColor = AppColors.amberVibrant;
    String badgeText = '+${assignment.points} XP';

    IconData statusIcon = Icons.schedule_rounded;
    Color statusColor = AppColors.infoBlue;
    String statusText = 'In Progress';

    if (status == 'approved') {
      final awarded = submission?.pointsAwarded ?? assignment.points;
      badgeBg = AppColors.emeraldBg;
      badgeBorder = AppColors.emeraldBorder;
      badgeColor = AppColors.emerald;
      badgeText = '+$awarded XP Earned';
      statusIcon = Icons.verified_rounded;
      statusColor = AppColors.emerald;
      statusText = 'Approved by Mentor';
    } else if (status == 'pending') {
      badgeBg = AppColors.amberBgSoft;
      badgeBorder = AppColors.amberBorderLight;
      badgeColor = AppColors.amberVibrant;
      badgeText = '+${assignment.points} XP';
      statusIcon = Icons.hourglass_top_rounded;
      statusColor = AppColors.amberVibrant;
      statusText = 'Under Mentor Review';
    } else if (status == 'rejected') {
      badgeBg = AppColors.roseBg;
      badgeBorder = AppColors.roseBorder;
      badgeColor = AppColors.rose;
      badgeText = 'Revision Needed';
      statusIcon = Icons.error_outline_rounded;
      statusColor = AppColors.rose;
      statusText = 'Revision Requested';
    }

    final canSubmit = status != 'approved' && status != 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.045),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  assignment.title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    height: 1.28,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: badgeBorder),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            assignment.description,
            style: const TextStyle(
              color: AppColors.espressoMedium,
              fontSize: 13,
              height: 1.48,
            ),
          ),
          const SizedBox(height: 14),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _TaskTagChip(label: 'Resin Art'),
              _TaskTagChip(label: 'Studio Review'),
            ],
          ),
          if (canSubmit) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primary],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.24),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: onSubmit,
                  icon: const Icon(Icons.cloud_upload_outlined, size: 17),
                  label: Text(
                    status == 'rejected'
                        ? 'Resubmit Artwork Link'
                        : 'Submit Artwork for Review',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 13),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 15.5, color: statusColor),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        statusText,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Due Date : $dueFormatted',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TaskTagChip extends StatelessWidget {
  final String label;

  const _TaskTagChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5.5),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.espressoMedium,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SubmitAssignmentSheet extends StatefulWidget {
  final AssignmentModel assignment;

  const _SubmitAssignmentSheet({required this.assignment});

  @override
  State<_SubmitAssignmentSheet> createState() => _SubmitAssignmentSheetState();
}

class _SubmitAssignmentSheetState extends State<_SubmitAssignmentSheet> {
  late final TextEditingController _urlController;
  String? _errorText;
  String _selectedHost = 'Google Drive';

  static const Map<String, String> _hostPlaceholders = {
    'Google Drive': 'https://drive.google.com/file/d/...',
    'Imgur': 'https://imgur.com/gallery/...',
    'Cloud / Other': 'https://...',
  };

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty && mounted) {
      _urlController.text = text;
      _urlController.selection = TextSelection.fromPosition(
        TextPosition(offset: text.length),
      );
      if (_errorText != null) {
        setState(() => _errorText = null);
      }
    }
  }

  void _handleSubmit() {
    final url = _urlController.text.trim();
    final uri = Uri.tryParse(url);
    final isValidUrl = uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;

    if (!isValidUrl) {
      setState(() => _errorText = 'Please enter a valid http/https URL');
      return;
    }

    Navigator.of(context).pop(url);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.amberBgSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Image.asset(
                      _brandLogoAsset,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'SUBMIT STUDIO ARTWORK',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.amberBgSoft,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                '+${widget.assignment.points} XP',
                                style: const TextStyle(
                                  color: AppColors.amberVibrant,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.assignment.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Choose where your finished resin photo or video is hosted, then paste the public share link below.',
                style: TextStyle(
                  color: AppColors.espressoMedium,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: _hostPlaceholders.keys.map((host) {
                  final selected = _selectedHost == host;
                  return ChoiceChip(
                    label: Text(host),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _selectedHost = host),
                    selectedColor: AppColors.textPrimary,
                    backgroundColor: AppColors.surfaceMuted,
                    side: BorderSide(
                      color: selected ? AppColors.textPrimary : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : AppColors.espressoMedium,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                autofocus: true,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5),
                onChanged: (_) {
                  if (_errorText != null) {
                    setState(() => _errorText = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: '$_selectedHost Link',
                  labelStyle: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                  hintText: _hostPlaceholders[_selectedHost],
                  hintStyle: const TextStyle(
                    color: AppColors.textSubtle,
                    fontSize: 12.5,
                  ),
                  errorText: _errorText,
                  filled: true,
                  fillColor: AppColors.surfaceMuted,
                  prefixIcon: const Icon(
                    Icons.link_rounded,
                    color: AppColors.textMuted,
                    size: 19,
                  ),
                  suffixIcon: TextButton(
                    onPressed: _pasteFromClipboard,
                    child: const Text(
                      'Paste',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.rose),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.rose, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.espressoMedium,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 13.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _handleSubmit,
                      icon: const Icon(Icons.send_rounded, size: 16),
                      label: const Text(
                        'Submit for Review',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
