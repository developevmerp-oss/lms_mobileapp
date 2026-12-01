import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/assignment_model.dart';
import '../../providers/task_provider.dart';

class SubmitArtworkScreen extends StatefulWidget {
  final AssignmentModel assignment;
  const SubmitArtworkScreen({super.key, required this.assignment});

  @override
  State<SubmitArtworkScreen> createState() => _SubmitArtworkScreenState();
}

class _SubmitArtworkScreenState extends State<SubmitArtworkScreen> {
  final _notesController = TextEditingController();
  File? _pickedFile;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);

    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final success = await taskProvider.submitArtwork(
        widget.assignment.id,
        _notesController.text.trim(),
        _pickedFile,
      );

      if (!mounted) return;

      if (success) {
        if (navigator.canPop()) {
          navigator.pop(true);
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Artwork submitted successfully! Placed in mentor review queue.',
              ),
              backgroundColor: AppTheme.accentGreen,
              behavior: SnackBarBehavior.floating,
            ),
          );
        });
      } else {
        setState(() => _isSubmitting = false);
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Could not submit artwork. Please try again.'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Submission error: $e'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _onPickArtworkTap() {
    if (_isSubmitting) return;
    // Wire ImagePicker here in production and call setState(() => _pickedFile = File(picked.path));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Camera / Gallery selector active.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = _isSubmitting;

    return PopScope(
      canPop: !isSubmitting,
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          titleSpacing: 16,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Submit Homework',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              Text(
                'Upload clear photos & process notes',
                style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _MissionBriefCard(assignment: widget.assignment),
                      const SizedBox(height: 18),

                      const Text(
                        'Artwork Photo',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      _ArtworkUploadCard(
                        pickedFile: _pickedFile,
                        onTap: isSubmitting ? null : _onPickArtworkTap,
                        onClear: _pickedFile == null || isSubmitting
                            ? null
                            : () => setState(() => _pickedFile = null),
                      ),
                      const SizedBox(height: 20),

                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Project Notes & Formulas Used',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          Text(
                            'Optional',
                            style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.navyCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.borderDark),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: _notesController,
                              enabled: !isSubmitting,
                              maxLines: 4,
                              style: const TextStyle(fontSize: 13, height: 1.45),
                              decoration: const InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                hintText:
                                'e.g. Mixed 150g 2:1 resin, heated with gun at 45 degree angle for 30s. Pigment was Titanium White...',
                                hintStyle: TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 12,
                                  height: 1.45,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Divider(height: 1, color: AppColors.borderDark),
                            const SizedBox(height: 10),
                            const Row(
                              children: [
                                Icon(
                                  Icons.tips_and_updates_outlined,
                                  size: 14,
                                  color: AppTheme.accentAmber,
                                ),
                                SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Include mix ratios, pigments, cure time, or heat settings to help your mentor give sharper feedback.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.textMuted,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceDark,
                  border: Border(
                    top: BorderSide(color: AppColors.borderDark.withValues(alpha: 0.8)),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: isSubmitting ? null : _handleSubmit,
                    icon: isSubmitting
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.send_rounded, size: 18),
                    label: Text(
                      isSubmitting ? 'Submitting Artwork...' : 'Submit for Mentor Evaluation',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: AppTheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MissionBriefCard extends StatelessWidget {
  final AssignmentModel assignment;

  const _MissionBriefCard({required this.assignment});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.navyCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderDark),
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
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.accentAmber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: AppTheme.accentAmber.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  '+${assignment.xpReward} XP',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.accentAmber,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Upload crisp, clear photos of your finished resin artwork. Your mentor will review your cell structure, finish, and award +${assignment.xpReward} XP.',
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _ArtworkUploadCard extends StatelessWidget {
  final File? pickedFile;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  const _ArtworkUploadCard({
    required this.pickedFile,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = pickedFile != null;

    return Material(
      color: AppColors.navyCard,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 190,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: hasFile
                  ? AppTheme.accentGreen.withValues(alpha: 0.5)
                  : AppTheme.primary.withValues(alpha: 0.45),
              width: 1.2,
            ),
          ),
          child: hasFile
              ? Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: Image.file(
                  pickedFile!,
                  fit: BoxFit.cover,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(17),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.65),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Row(
                  children: [
                    _OverlayPillButton(
                      icon: Icons.swap_horiz_rounded,
                      label: 'Change',
                      onTap: onTap,
                    ),
                    if (onClear != null) ...[
                      const SizedBox(width: 6),
                      _OverlayPillButton(
                        icon: Icons.close_rounded,
                        label: 'Remove',
                        onTap: onClear,
                      ),
                    ],
                  ],
                ),
              ),
              Positioned(
                left: 12,
                bottom: 12,
                right: 12,
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: AppTheme.accentGreen,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        pickedFile!.path.split(Platform.pathSeparator).last,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          )
              : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add_a_photo_outlined,
                  size: 30,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Tap to Take Photo or Pick from Gallery',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              const SizedBox(height: 4),
              const Text(
                'High-resolution JPG or PNG supported',
                style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverlayPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _OverlayPillButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}