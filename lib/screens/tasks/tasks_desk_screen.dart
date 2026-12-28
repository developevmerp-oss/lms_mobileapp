import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../models/assignment_model.dart';
import '../../providers/task_provider.dart';
import '../common/app_shimmer.dart';
import 'submit_artwork_screen.dart';

class TasksDeskScreen extends StatefulWidget {
  const TasksDeskScreen({super.key});

  @override
  State<TasksDeskScreen> createState() => _TasksDeskScreenState();
}

enum _ReviewFilter { all, todo, reviewing, approved }

class _TasksDeskScreenState extends State<TasksDeskScreen> {
  _ReviewFilter _selectedFilter = _ReviewFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TaskProvider>(context, listen: false).fetchAssignments();
    });
  }

  List<AssignmentModel> _applyFilter(List<AssignmentModel> items) {
    return items.where((task) {
      final status = task.mySubmission?.status;
      switch (_selectedFilter) {
        case _ReviewFilter.all:
          return true;
        case _ReviewFilter.todo:
          return status == null || status == 'rejected';
        case _ReviewFilter.reviewing:
          return status == 'pending';
        case _ReviewFilter.approved:
          return status == 'approved';
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context);
    final assignments = taskProvider.assignments;
    final filtered = _applyFilter(assignments);

    int approvedCount = 0;
    int totalXp = 0;
    for (final task in assignments) {
      totalXp += (task.xpReward as int? ?? 0);
      if (task.mySubmission?.status == 'approved') {
        approvedCount++;
      }
    }

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        titleSpacing: 16,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Homework & Artwork Review',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            Text(
              'Upload work, earn XP & read mentor critiques',
              style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => taskProvider.fetchAssignments(),
        child: taskProvider.isLoading
            ? const ShimmerListSkeleton(showSquareThumb: false)
            : assignments.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 140),
                      Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.0),
                          child: Column(
                            children: [
                              Icon(Icons.palette_outlined,
                                  size: 42, color: AppTheme.textMuted),
                              SizedBox(height: 12),
                              Text(
                                'No Artwork Tasks Yet',
                                style: TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w700),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Check back soon for new homework & review assignments.',
                                style: TextStyle(
                                    fontSize: 12, color: AppTheme.textMuted),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: Responsive.pagePadding(context, top: 8),
                    itemCount: filtered.length + 2,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _ReviewProgressHeader(
                          approvedCount: approvedCount,
                          totalCount: assignments.length,
                          totalXp: totalXp,
                        );
                      }
                      if (index == 1) {
                        return _ReviewFilterChips(
                          selected: _selectedFilter,
                          onChanged: (filter) =>
                              setState(() => _selectedFilter = filter),
                        );
                      }

                      final task = filtered[index - 2];
                      return _buildAssignmentCard(context, task);
                    },
                  ),
      ),
    );
  }

  Widget _buildAssignmentCard(BuildContext context, AssignmentModel task) {
    final sub = task.mySubmission;

    Color statusColor = Colors.orange;
    IconData statusIcon = Icons.edit_note_rounded;
    String statusText = 'Pending Submission';

    if (sub != null) {
      if (sub.status == 'approved') {
        statusColor = AppTheme.accentGreen;
        statusIcon = Icons.verified_rounded;
        statusText = 'Approved (+${sub.xpAwarded ?? task.xpReward} XP)';
      } else if (sub.status == 'pending') {
        statusColor = Colors.amber;
        statusIcon = Icons.hourglass_top_rounded;
        statusText = 'Under Mentor Review';
      } else {
        statusColor = Colors.redAccent;
        statusIcon = Icons.auto_fix_high_rounded;
        statusText = 'Revision Requested';
      }
    }

    final hasFeedback =
        sub?.feedbackNotes != null && sub!.feedbackNotes!.trim().isNotEmpty;
    final hasSubmitted = sub != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.navyCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderDark),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                  color: statusColor.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(statusIcon, size: 13, color: statusColor),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    statusText,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: statusColor,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.accentAmber.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '+${task.xpReward} XP',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.accentAmber,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      task.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      task.description,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                    if (hasFeedback) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceDark,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.accentGreen.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppTheme.accentGreen
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.record_voice_over_rounded,
                                size: 15,
                                color: AppTheme.accentGreen,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Mentor Critique',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.accentGreen,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    sub!.feedbackNotes!,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white70,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton.icon(
                        icon: Icon(
                          hasSubmitted
                              ? Icons.refresh_rounded
                              : Icons.camera_alt_outlined,
                          size: 18,
                        ),
                        label: Text(
                          hasSubmitted
                              ? 'Re-Submit Updated Photo'
                              : 'Upload Artwork for Review',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: hasSubmitted
                              ? AppColors.borderDark
                              : AppTheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  SubmitArtworkScreen(assignment: task),
                            ),
                          );
                        },
                      ),
                    ),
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

class _ReviewProgressHeader extends StatelessWidget {
  final int approvedCount;
  final int totalCount;
  final int totalXp;

  const _ReviewProgressHeader({
    required this.approvedCount,
    required this.totalCount,
    required this.totalXp,
  });

  @override
  Widget build(BuildContext context) {
    final progress =
        totalCount == 0 ? 0.0 : (approvedCount / totalCount).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.navyCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderDark),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'REVIEW PROGRESS',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$approvedCount of $totalCount Approved',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.accentAmber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppTheme.accentAmber.withValues(alpha: 0.3)),
                ),
                child: Text(
                  '$totalXp XP Available',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.accentAmber,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.borderDark,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppTheme.accentGreen),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewFilterChips extends StatelessWidget {
  final _ReviewFilter selected;
  final ValueChanged<_ReviewFilter> onChanged;

  const _ReviewFilterChips({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const labels = <_ReviewFilter, String>{
      _ReviewFilter.all: 'All',
      _ReviewFilter.todo: 'To Submit',
      _ReviewFilter.reviewing: 'In Review',
      _ReviewFilter.approved: 'Approved',
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _ReviewFilter.values.map((filter) {
            final isSelected = selected == filter;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(labels[filter]!),
                selected: isSelected,
                showCheckmark: false,
                onSelected: (_) => onChanged(filter),
                selectedColor: AppTheme.primary,
                backgroundColor: AppColors.navyCard,
                side: BorderSide(
                  color: isSelected ? AppTheme.primary : AppColors.borderDark,
                ),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppTheme.textMuted,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
