import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/form_validators.dart';
import '../../core/utils/responsive.dart';
import '../../providers/stats_provider.dart';
import '../common/app_snackbar.dart';

class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({super.key});

  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  final _titleController = TextEditingController();
  final _imageController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  String? _technique;

  final _techniques = [
    'Resin Basics',
    'Marbling',
    'Beach Theme',
    'Geode Art',
    '3D Encapsulation',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _imageController.dispose();
    super.dispose();
  }

  void _showSubmitModal(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    String mediaSource = 'upload'; // 'upload' | 'url'
    String uploadedUrl = '';
    String selectedFileName = '';
    bool isUploadingMedia = false;
    bool isSubmitting = false;
    String modalError = '';

    Future<void> pickAndUploadMedia({
      required bool isVideo,
      required ImageSource source,
      required StateSetter setDialogState,
    }) async {
      try {
        final XFile? picked = isVideo
            ? await _picker.pickVideo(source: source)
            : await _picker.pickImage(
                source: source,
                imageQuality: 88,
              );
        if (picked == null) return;

        setDialogState(() {
          isUploadingMedia = true;
          modalError = '';
          selectedFileName = picked.name;
        });

        final res = await ApiClient.uploadFile(
          Endpoints.uploadVideo,
          File(picked.path),
          fieldName: 'video',
        );

        final dynamic decoded = jsonDecode(res.body);
        if (res.statusCode >= 200 &&
            res.statusCode < 300 &&
            decoded is Map &&
            decoded['url'] != null &&
            decoded['url'].toString().trim().isNotEmpty) {
          final resolved = Endpoints.resolveMediaUrl(decoded['url']);
          setDialogState(() {
            uploadedUrl = resolved.isNotEmpty
                ? resolved
                : decoded['url'].toString().trim();
            isUploadingMedia = false;
          });
        } else {
          final msg = (decoded is Map ? decoded['message']?.toString() : null) ??
              'Failed to upload file (${res.statusCode})';
          setDialogState(() {
            modalError = msg;
            isUploadingMedia = false;
          });
        }
      } catch (e) {
        setDialogState(() {
          modalError = 'Upload error: $e';
          isUploadingMedia = false;
        });
      }
    }

    showDialog(
      context: context,
      barrierDismissible: !isSubmitting,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final mq = MediaQuery.sizeOf(ctx);
          final isSmall = mq.width < 360;
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: EdgeInsets.symmetric(
              horizontal: isSmall ? 12 : 20,
              vertical: 20,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 520,
                maxHeight: mq.height * 0.88,
              ),
              child: Container(
                padding: EdgeInsets.all(isSmall ? 18 : 24),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: AppColors.border, width: 1.2),
                  boxShadow: AppColors.cardShadow,
                ),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.accentPeach,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.badgeBorder),
                              ),
                              child: const Icon(
                                Icons.image_outlined,
                                color: AppColors.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Upload Artwork',
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontDisplay,
                                      color: AppColors.textPrimary,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Submit your masterpiece for mentor review',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () => Navigator.pop(ctx),
                              icon: const Icon(
                                Icons.close_rounded,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'PROJECT TITLE',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _titleController,
                          validator: (v) => FormValidators.requiredField(
                            v,
                            fieldName: 'Project title',
                          ),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText: 'e.g. Ocean Wave Coaster',
                            hintStyle:
                                const TextStyle(color: AppColors.textSubtle),
                            filled: true,
                            fillColor: AppColors.cream,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: AppColors.borderWarm),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: AppColors.borderWarm),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'TECHNIQUE USED',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          value: _technique,
                          dropdownColor: Colors.white,
                          hint: const Text(
                            'Select a technique...',
                            style: TextStyle(
                              color: AppColors.textSubtle,
                              fontSize: 13.5,
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty)
                              ? 'Please select a technique'
                              : null,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: AppColors.cream,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: AppColors.borderWarm),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: AppColors.borderWarm),
                            ),
                          ),
                          items: _techniques
                              .map((t) =>
                                  DropdownMenuItem(value: t, child: Text(t)))
                              .toList(),
                          onChanged: (val) =>
                              setDialogState(() => _technique = val),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.cream,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: const BoxDecoration(
                                          color: AppColors.accentPeach,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.perm_media_outlined,
                                          color: AppColors.primary,
                                          size: 17,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'Artwork Media',
                                        style: TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _MediaSourcePill(
                                        icon: Icons.link_rounded,
                                        label: 'URL',
                                        active: mediaSource == 'url',
                                        onTap: () => setDialogState(() {
                                          mediaSource = 'url';
                                          modalError = '';
                                        }),
                                      ),
                                      const SizedBox(width: 6),
                                      _MediaSourcePill(
                                        icon: Icons.upload_rounded,
                                        label: 'Upload',
                                        active: mediaSource == 'upload',
                                        onTap: () => setDialogState(() {
                                          mediaSource = 'upload';
                                          modalError = '';
                                        }),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const Divider(height: 22, color: AppColors.divider),
                              if (mediaSource == 'url') ...[
                                TextFormField(
                                  controller: _imageController,
                                  keyboardType: TextInputType.url,
                                  validator: (v) => mediaSource == 'url'
                                      ? FormValidators.url(
                                          v,
                                          fieldName: 'Media URL',
                                          required: true,
                                        )
                                      : null,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 13.5,
                                  ),
                                  decoration: InputDecoration(
                                    hintText:
                                        'https://... or Google Drive / Image / Video URL',
                                    hintStyle: const TextStyle(
                                        color: AppColors.textSubtle),
                                    filled: true,
                                    fillColor: Colors.white,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                          color: AppColors.borderWarm),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                          color: AppColors.borderWarm),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Paste image, video, Google Drive, or CDN media link.',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ] else ...[
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: isUploadingMedia
                                          ? null
                                          : () => pickAndUploadMedia(
                                                isVideo: false,
                                                source: ImageSource.gallery,
                                                setDialogState: setDialogState,
                                              ),
                                      icon: const Icon(
                                        Icons.photo_library_outlined,
                                        size: 16,
                                      ),
                                      label: const Text('Choose Photo'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.textPrimary,
                                        backgroundColor: Colors.white,
                                        side: const BorderSide(
                                            color: AppColors.borderWarm),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: isUploadingMedia
                                          ? null
                                          : () => pickAndUploadMedia(
                                                isVideo: false,
                                                source: ImageSource.camera,
                                                setDialogState: setDialogState,
                                              ),
                                      icon: const Icon(
                                        Icons.camera_alt_outlined,
                                        size: 16,
                                      ),
                                      label: const Text('Camera'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.textPrimary,
                                        backgroundColor: Colors.white,
                                        side: const BorderSide(
                                            color: AppColors.borderWarm),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: isUploadingMedia
                                          ? null
                                          : () => pickAndUploadMedia(
                                                isVideo: true,
                                                source: ImageSource.gallery,
                                                setDialogState: setDialogState,
                                              ),
                                      icon: const Icon(
                                        Icons.videocam_outlined,
                                        size: 16,
                                      ),
                                      label: const Text('Choose Video'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.textPrimary,
                                        backgroundColor: Colors.white,
                                        side: const BorderSide(
                                            color: AppColors.borderWarm),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                if (isUploadingMedia)
                                  const Row(
                                    children: [
                                      SizedBox(
                                        width: 15,
                                        height: 15,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Uploading media file... Please wait',
                                          style: TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                else if (uploadedUrl.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.successBg,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: AppColors.successBorder),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          color: AppColors.success,
                                          size: 17,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            selectedFileName.isNotEmpty
                                                ? '$selectedFileName uploaded!'
                                                : 'Media file uploaded & attached!',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppColors.success,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          constraints: const BoxConstraints(),
                                          padding: EdgeInsets.zero,
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 16,
                                            color: AppColors.textMuted,
                                          ),
                                          onPressed: () => setDialogState(() {
                                            uploadedUrl = '';
                                            selectedFileName = '';
                                          }),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  const Text(
                                    'Choose a photo or video from your device (JPEG, PNG, WEBP, MP4).',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 11.5,
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                        if (modalError.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.errorBg,
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: AppColors.errorBorder),
                            ),
                            child: Text(
                              modalError,
                              style: const TextStyle(
                                color: AppColors.error,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: AppColors.smallShadow,
                            ),
                            child: ElevatedButton.icon(
                              onPressed: (isUploadingMedia || isSubmitting)
                                  ? null
                                  : () async {
                                      if (!(formKey.currentState?.validate() ??
                                          false)) {
                                        return;
                                      }
                                      final finalMediaUrl =
                                          mediaSource == 'upload'
                                              ? uploadedUrl.trim()
                                              : _imageController.text.trim();
                                      if (finalMediaUrl.isEmpty) {
                                        setDialogState(() {
                                          modalError = mediaSource == 'upload'
                                              ? 'Please upload an artwork photo or video.'
                                              : 'Please enter a valid media URL.';
                                        });
                                        return;
                                      }

                                      setDialogState(() {
                                        isSubmitting = true;
                                        modalError = '';
                                      });

                                      final title =
                                          _titleController.text.trim();
                                      final tech = _technique ?? 'Resin Basics';
                                      final statsProvider =
                                          context.read<StatsProvider>();
                                      final messenger =
                                          ScaffoldMessenger.of(this.context);

                                      final success =
                                          await statsProvider.submitPortfolio(
                                        title: title,
                                        technique: tech,
                                        imageUrl: finalMediaUrl,
                                      );

                                      if (!mounted) return;
                                      if (success) {
                                        _titleController.clear();
                                        _imageController.clear();
                                        _technique = null;
                                        if (ctx.mounted) Navigator.pop(ctx);
                                        AppSnackBar.show(
                                          this.context,
                                          messenger: messenger,
                                          message:
                                              'Artwork submitted! A mentor will review it shortly.',
                                          type: AppSnackBarType.success,
                                        );
                                      } else {
                                        setDialogState(() {
                                          isSubmitting = false;
                                          modalError =
                                              'Submission failed. Please try again.';
                                        });
                                      }
                                    },
                              icon: isSubmitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.send_rounded, size: 17),
                              label: Text(
                                isSubmitting
                                    ? 'Submitting...'
                                    : 'Submit to Mentor',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                foregroundColor: Colors.white,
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
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statsProvider = context.watch<StatsProvider>();
    final portfolios = statsProvider.stats?.portfolios ?? [];

    return Scaffold(
      backgroundColor: AppTheme.bglight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text(
          'My Artwork Portfolio',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => statsProvider.fetchStudentDashboard(),
        color: AppTheme.primaryOrange,
        backgroundColor: Colors.white,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: Responsive.pagePadding(context),
          children: [
            // Hero Showcase Banner
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.indigoDeep,
                    AppColors.purpleMidnight,
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.purpleMidnight.withValues(alpha: 0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
                    ),
                    child: const Text(
                      'DIAMOND MENTOR REVIEW',
                      style: TextStyle(
                        color: AppColors.amberGold,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Showcase Your Artwork Journey',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Upload your finished resin pieces here. Our Diamond Mentors will review your work, provide feedback, and update your Skill Mastery scores!',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: () => _showSubmitModal(context),
                      icon: const Icon(Icons.send_rounded, size: 16),
                      label: const Text(
                        'Submit New Artwork',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryOrange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (portfolios.isEmpty)
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.auto_awesome_mosaic_outlined,
                      size: 38,
                      color: AppTheme.primaryOrange,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No artworks submitted yet. Tap "Submit New Artwork" above to share your work with mentors!',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              ...portfolios.map((p) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.textPrimary.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (p.imageUrl.isNotEmpty)
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                          child: Image.network(
                            p.imageUrl,
                            height: 190,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              height: 190,
                              color: AppColors.surfaceMuted,
                              child: const Center(
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  color: AppColors.textSubtle,
                                  size: 32,
                                ),
                              ),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.purpleBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                p.technique,
                                style: const TextStyle(
                                  color: AppColors.purpleVibrant,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              p.title,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (p.feedback != null && p.feedback!.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.amberBgSoft,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.amberBorderLight,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.comment_rounded,
                                      color: AppColors.amberVibrant,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Mentor Feedback: ${p.feedback}',
                                        style: const TextStyle(
                                          color: AppColors.brownDeep,
                                          fontSize: 11.5,
                                          height: 1.4,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}


class _MediaSourcePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _MediaSourcePill({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.terracottaDark : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? AppColors.terracottaDark : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : AppColors.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
