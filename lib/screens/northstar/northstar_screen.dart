import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/form_validators.dart';
import '../../core/utils/level_helper.dart';
import '../../core/utils/responsive.dart';
import '../../providers/auth_provider.dart';
import '../../providers/stats_provider.dart';
import '../common/app_snackbar.dart';
import '../common/tier_purchase_dialog.dart';
import '../main_navigation_screen.dart';


class NorthstarScreen extends StatefulWidget {
  const NorthstarScreen({super.key});

  @override
  State<NorthstarScreen> createState() => _NorthstarScreenState();
}

class _NorthstarScreenState extends State<NorthstarScreen> {
  static const int _maxCachedImages = 50;

  final _amountController = TextEditingController();
  final _productNameController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  bool _useFifoOrder = true;

  // FIFO queue + maps for image cache (first-in evicted first)
  static final Queue<String> _fifoImageKeys = Queue<String>();
  static final Map<String, Uint8List> _persistedImageBytes = {};
  static final Map<String, String> _persistedImagePaths = {};

  @override
  void dispose() {
    _amountController.dispose();
    _productNameController.dispose();
    super.dispose();
  }

  void _enqueueImageCache(String key, {Uint8List? bytes, String? path}) {
    if (key.isEmpty) return;

    if (_fifoImageKeys.contains(key)) {
      _fifoImageKeys.remove(key);
    }
    _fifoImageKeys.addLast(key);

    if (bytes != null && bytes.isNotEmpty) {
      _persistedImageBytes[key] = bytes;
    }
    if (path != null && path.isNotEmpty) {
      _persistedImagePaths[key] = path;
    }

    // Evict oldest (first-in) entries if queue exceeds max capacity
    while (_fifoImageKeys.length > _maxCachedImages) {
      final oldestKey = _fifoImageKeys.removeFirst();
      _persistedImageBytes.remove(oldestKey);
      _persistedImagePaths.remove(oldestKey);
    }
  }

  void _removeImageCacheKey(String key) {
    _fifoImageKeys.remove(key);
    _persistedImageBytes.remove(key);
    _persistedImagePaths.remove(key);
  }

  List<dynamic> _applyFifoOrdering(List<dynamic> records) {
    // Most APIs return newest-first; reversing gives First-In, First-Out (oldest-first).
    if (!_useFifoOrder) return records;
    return records.reversed.toList();
  }

  String _dateOnly(String rawDate) {
    final trimmed = rawDate.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.split(RegExp(r'[T ]')).first;
  }

  String _normalizedAmount(dynamic rawAmt) {
    if (rawAmt is num) return rawAmt.toDouble().toStringAsFixed(2);
    final parsed = num.tryParse(rawAmt?.toString().trim() ?? '');
    if (parsed != null) return parsed.toDouble().toStringAsFixed(2);
    return rawAmt?.toString().trim() ?? '0.00';
  }

  String _contentKey({
    required String name,
    required dynamic amount,
    required String date,
  }) {
    return 'sale:${name.trim().toLowerCase()}|${_normalizedAmount(amount)}|${_dateOnly(date)}';
  }

  List<String> _allKeysForSale(Map sale) {
    final keys = <String>[];
    final id = sale['id']?.toString().trim() ?? '';
    if (id.isNotEmpty) {
      keys.add('id:$id');
    }
    final name = sale['productName']?.toString() ?? '';
    final amt = sale['amount'];
    final date = sale['date']?.toString() ?? '';
    keys.add(_contentKey(name: name, amount: amt, date: date));
    return keys;
  }

  Uint8List? _decodeBase64Image(dynamic raw) {
    if (raw is Uint8List) return raw;
    if (raw is List<int>) return Uint8List.fromList(raw);
    if (raw is String && raw.trim().isNotEmpty) {
      final str = raw.trim();
      final payload = str.contains(',') ? str.split(',').last : str;
      try {
        return base64Decode(payload);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  String? _extractImageRef(Map sale) {
    for (final key in const [
      'imageUrl',
      'image_url',
      'photoUrl',
      'photo_url',
      'thumbnail',
      'artworkImage',
      'artwork_image',
      'image',
      'imagePath',
      'image_path',
      'filePath',
      'file_path',
    ]) {
      final val = sale[key]?.toString().trim();
      if (val != null && val.isNotEmpty) {
        if (val.startsWith('/') && !File(val).existsSync()) {
          return Endpoints.resolveMediaUrl(val);
        }
        return val;
      }
    }
    for (final k in _allKeysForSale(sale)) {
      final cachedPath = _persistedImagePaths[k];
      if (cachedPath != null && cachedPath.isNotEmpty) {
        return cachedPath;
      }
    }
    return null;
  }

  Uint8List? _resolveSaleBytes(Map sale) {
    final directBytes = _decodeBase64Image(
      sale['imageBase64'] ??
          sale['image_base64'] ??
          sale['imageBytes'] ??
          sale['image_bytes'] ??
          sale['image'],
    );
    if (directBytes != null && directBytes.isNotEmpty) {
      return directBytes;
    }
    for (final k in _allKeysForSale(sale)) {
      final cachedBytes = _persistedImageBytes[k];
      if (cachedBytes != null && cachedBytes.isNotEmpty) {
        return cachedBytes;
      }
    }
    return null;
  }

  bool _hasSaleImage(Map sale) {
    if (_resolveSaleBytes(sale) != null) return true;
    final ref = _extractImageRef(sale);
    if (ref == null || ref.isEmpty) return false;
    if (ref.startsWith('http://') ||
        ref.startsWith('https://') ||
        ref.startsWith('data:image')) {
      return true;
    }
    final cleanPath =
    ref.startsWith('file://') ? ref.replaceFirst('file://', '') : ref;
    return File(cleanPath).existsSync();
  }

  Widget? _buildFullImageWidget(Map sale) {
    final bytes = _resolveSaleBytes(sale);
    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(
        bytes,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    }

    final ref = _extractImageRef(sale);
    if (ref == null || ref.isEmpty) return null;

    if (ref.startsWith('http://') || ref.startsWith('https://')) {
      return Image.network(
        ref,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    }

    if (ref.startsWith('data:image')) {
      final dataBytes = _decodeBase64Image(ref);
      if (dataBytes != null && dataBytes.isNotEmpty) {
        return Image.memory(
          dataBytes,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        );
      }
    }

    final cleanPath =
    ref.startsWith('file://') ? ref.replaceFirst('file://', '') : ref;
    final file = File(cleanPath);
    if (file.existsSync()) {
      return Image.file(
        file,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    }

    return null;
  }

  Widget _buildSaleThumbnail(Map sale) {
    final bytes = _resolveSaleBytes(sale);
    if (bytes != null && bytes.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          bytes,
          width: 48,
          height: 48,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => _defaultSaleIcon(),
        ),
      );
    }

    final ref = _extractImageRef(sale);
    if (ref != null && ref.isNotEmpty) {
      if (ref.startsWith('http://') || ref.startsWith('https://')) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            ref,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _defaultSaleIcon(),
          ),
        );
      }

      if (ref.startsWith('data:image')) {
        final dataBytes = _decodeBase64Image(ref);
        if (dataBytes != null && dataBytes.isNotEmpty) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              dataBytes,
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => _defaultSaleIcon(),
            ),
          );
        }
      }

      final cleanPath =
      ref.startsWith('file://') ? ref.replaceFirst('file://', '') : ref;
      final file = File(cleanPath);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            file,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _defaultSaleIcon(),
          ),
        );
      }
    }

    return _defaultSaleIcon();
  }

  Widget _defaultSaleIcon() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.emerald.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.currency_rupee_rounded,
        color: AppColors.emerald,
        size: 20,
      ),
    );
  }

  void _showImagePreviewDialog(BuildContext context, Map sale, String title) {
    if (!_hasSaleImage(sale)) return;

    showDialog(
      context: context,
      builder: (ctx) {
        final imageWidget = _buildFullImageWidget(sale);
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
          const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.border, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.textPrimary.withValues(alpha: 0.12),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border, width: 1.2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (imageWidget != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 340),
                        child: imageWidget,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  InputDecoration _dialogInputDecoration({
    required String labelText,
    required String hintText,
    IconData? prefixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      filled: true,
      fillColor: AppColors.inputBg,
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, size: 19, color: AppColors.textMuted)
          : null,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      labelStyle: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(
        color: AppColors.textPlaceholder,
        fontSize: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }

  void _showAddSaleDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    XFile? pickedImage;
    Uint8List? pickedBytes;
    String? uploadedImageUrl;
    bool isUploading = false;
    bool isSubmitting = false;
    String? uploadError;
    final restoreBottomBar = MainNavigationScreen.hideBottomBar(context);

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.textPrimary.withValues(alpha: 0.45),
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Future<void> selectImage(ImageSource source) async {
            if (isUploading || isSubmitting) return;
            try {
              final img = await _picker.pickImage(
                source: source,
                imageQuality: 80,
                maxWidth: 1280,
              );
              if (img == null) return;
              final bytes = await img.readAsBytes();
              if (!ctx.mounted) return;
              setDialogState(() {
                pickedImage = img;
                pickedBytes = bytes;
                uploadedImageUrl = null;
                uploadError = null;
                isUploading = true;
              });

              final res = await ApiClient.uploadFile(
                Endpoints.uploadVideo,
                File(img.path),
                fieldName: 'video',
              );

              dynamic decoded;
              try {
                decoded = jsonDecode(res.body);
              } catch (_) {}

              if (!ctx.mounted) return;
              if (res.statusCode >= 200 &&
                  res.statusCode < 300 &&
                  decoded is Map &&
                  decoded['url'] != null &&
                  decoded['url'].toString().trim().isNotEmpty) {
                final resolved = Endpoints.resolveMediaUrl(decoded['url']);
                setDialogState(() {
                  uploadedImageUrl = resolved;
                  isUploading = false;
                  uploadError = null;
                });
              } else {
                final msg = (decoded is Map ? decoded['message'] : null)
                        ?.toString() ??
                    'Failed to upload image. Please try again.';
                setDialogState(() {
                  uploadedImageUrl = null;
                  isUploading = false;
                  uploadError = msg;
                });
              }
            } catch (_) {
              if (!ctx.mounted) return;
              setDialogState(() {
                uploadedImageUrl = null;
                isUploading = false;
                uploadError = 'Failed to upload image. Please try again.';
              });
            }
          }

          final bottomInset = MediaQuery.viewInsetsOf(dialogContext).bottom;
          final bottomSafe = MediaQuery.paddingOf(dialogContext).bottom;
          final screenSize = MediaQuery.sizeOf(dialogContext);
          final maxHeight = screenSize.height * 0.88;
          final isSmall = screenSize.width < 360;

          return AnimatedPadding(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Center(
              heightFactor: 1.0,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: Responsive.maxSheetWidth,
                  maxHeight: maxHeight,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    border: Border.all(color: AppColors.border, width: 1.2),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      isSmall ? 16 : 20,
                      12,
                      isSmall ? 16 : 20,
                      20 + bottomSafe,
                    ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Drag Handle
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.divider,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Header Row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.accentPeach,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.badgeBorder,
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.bolt_rounded,
                                        size: 14,
                                        color: AppColors.primary,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        '+100 XP Reward',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Log Client Sale',
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontDisplay,
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 21,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Record your artwork sale to track progress.',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          InkWell(
                            onTap: () => Navigator.pop(ctx),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.cream,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Form Fields
                      Form(
                        key: formKey,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextFormField(
                              controller: _amountController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              textInputAction: TextInputAction.next,
                              validator: (v) => FormValidators.positiveNumber(
                                v,
                                fieldName: 'Sale amount',
                              ),
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 14.5,
                              ),
                              decoration: _dialogInputDecoration(
                                labelText: 'Amount (₹) *',
                                hintText: 'e.g. 5000',
                                prefixIcon: Icons.currency_rupee_rounded,
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _productNameController,
                              textInputAction: TextInputAction.done,
                              validator: (v) => FormValidators.requiredField(
                                v,
                                fieldName: 'Product name',
                              ),
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 14.5,
                              ),
                              decoration: _dialogInputDecoration(
                                labelText: 'Artwork / Product Name *',
                                hintText: 'e.g. 18" Ocean Wall Clock',
                                prefixIcon: Icons.palette_outlined,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Artwork Image Upload Box
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.cream,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Flexible(
                                  child: Text(
                                    'Artwork Photo *',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (isUploading)
                                  const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 12,
                                        height: 12,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Uploading...',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  )
                                else if (uploadedImageUrl != null)
                                  const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 14,
                                        color: AppColors.emerald,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Uploaded',
                                        style: TextStyle(
                                          color: AppColors.emerald,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (pickedBytes != null) ...[
                              Stack(
                                alignment: Alignment.topRight,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.memory(
                                      pickedBytes!,
                                      height: 140,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      gaplessPlayback: true,
                                    ),
                                  ),
                                  if (!isUploading && !isSubmitting)
                                    InkWell(
                                      onTap: () => setDialogState(() {
                                        pickedImage = null;
                                        pickedBytes = null;
                                        uploadedImageUrl = null;
                                        uploadError = null;
                                      }),
                                      child: Container(
                                        margin: const EdgeInsets.all(8),
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(
                                          color: AppColors.textPrimary
                                              .withValues(alpha: 0.75),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                            ],
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: (isUploading || isSubmitting)
                                        ? null
                                        : () =>
                                            selectImage(ImageSource.gallery),
                                    icon: const Icon(
                                      Icons.photo_library_outlined,
                                      size: 17,
                                      color: AppColors.primary,
                                    ),
                                    label: Text(
                                      pickedBytes == null
                                          ? 'Upload Image'
                                          : 'Change Image',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: AppColors.cardSurface,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                        horizontal: 12,
                                      ),
                                      side: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: OutlinedButton.icon(
                                    onPressed: (isUploading || isSubmitting)
                                        ? null
                                        : () => selectImage(ImageSource.camera),
                                    icon: const Icon(
                                      Icons.camera_alt_outlined,
                                      size: 17,
                                      color: AppColors.primary,
                                    ),
                                    label: const Text(
                                      'Camera',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: AppColors.cardSurface,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                        horizontal: 14,
                                      ),
                                      side: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (uploadError != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.error.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color:
                                        AppColors.error.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Text(
                                  uploadError!,
                                  style: const TextStyle(
                                    color: AppColors.error,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Bottom Actions
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: AppColors.cream,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                side: const BorderSide(color: AppColors.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 3,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradient,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: AppColors.smallShadow,
                              ),
                              child: ElevatedButton(
                                onPressed: (isUploading || isSubmitting)
                                    ? null
                                    : () async {
                                        if (!(formKey.currentState
                                                ?.validate() ??
                                            false)) {
                                          return;
                                        }
                                        final amt = num.tryParse(
                                          _amountController.text.trim(),
                                        );
                                        final name =
                                            _productNameController.text.trim();
                                        if (amt == null || name.isEmpty) return;

                                        if (uploadedImageUrl == null ||
                                            uploadedImageUrl!.isEmpty) {
                                          setDialogState(() {
                                            uploadError =
                                                'Please upload an artwork photo.';
                                          });
                                          return;
                                        }

                                        final imagePath = pickedImage?.path;
                                        final imageBytes = pickedBytes;
                                        final statsProvider =
                                            context.read<StatsProvider>();

                                        setDialogState(() {
                                          isSubmitting = true;
                                          uploadError = null;
                                        });

                                        final today = DateTime.now()
                                            .toIso8601String()
                                            .split('T')[0];

                                        final cKey = _contentKey(
                                          name: name,
                                          amount: amt,
                                          date: today,
                                        );
                                        if (imagePath != null ||
                                            imageBytes != null) {
                                          _enqueueImageCache(
                                            cKey,
                                            bytes: imageBytes,
                                            path: imagePath,
                                          );
                                        }

                                        final success =
                                            await statsProvider.addSale(
                                          amount: amt,
                                          productName: name,
                                          date: today,
                                          imageUrl: uploadedImageUrl,
                                        );

                                        if (!success) {
                                          if (ctx.mounted) {
                                            setDialogState(() {
                                              isSubmitting = false;
                                              uploadError =
                                                  'Failed to log sale. Please try again.';
                                            });
                                          }
                                          return;
                                        }

                                        if (ctx.mounted) {
                                          Navigator.pop(ctx);
                                        }

                                        if (mounted &&
                                            (imagePath != null ||
                                                imageBytes != null)) {
                                          final sales = statsProvider
                                              .stats
                                              ?.salesRecords;
                                          if (sales is List) {
                                            for (final entry
                                                in sales.whereType()) {
                                              final entryKey = _contentKey(
                                                name: entry['productName']
                                                        ?.toString() ??
                                                    '',
                                                amount: entry['amount'],
                                                date: entry['date']
                                                        ?.toString() ??
                                                    '',
                                              );
                                              if (entryKey == cKey) {
                                                for (final k in _allKeysForSale(
                                                    entry)) {
                                                  _enqueueImageCache(
                                                    k,
                                                    bytes: imageBytes,
                                                    path: imagePath,
                                                  );
                                                }
                                                if (imagePath != null &&
                                                    imagePath.isNotEmpty) {
                                                  entry['imagePath'] ??=
                                                      imagePath;
                                                }
                                              }
                                            }
                                          }
                                          setState(() {});
                                        }

                                        _amountController.clear();
                                        _productNameController.clear();

                                        if (context.mounted) {
                                          AppSnackBar.show(
                                            context,
                                            message:
                                                'Sale logged! +100 XP awarded to your profile!',
                                            type: AppSnackBarType.success,
                                          );
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  disabledBackgroundColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: isSubmitting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'Save Sale',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14.5,
                                        ),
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
              ),
            ),
          );
        },
      ),
    ).whenComplete(() => restoreBottomBar?.call());
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final statsProvider = context.watch<StatsProvider>();
    final stats = statsProvider.stats;

    final user = auth.user;
    final effectiveLevel = LevelHelper.resolveEffectiveLevel(
      stats: stats,
      userLevel: user?.membershipLevel,
      userRank: user?.rank,
    );
    final isAccessible = LevelHelper.isNorthstarAccessible(effectiveLevel);

    if (!isAccessible) {
      return Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          backgroundColor: AppColors.cardSurface,
          foregroundColor: AppColors.textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: AppColors.border),
          ),
          title: const Text(
            'Northstar Tracking',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(24),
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
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      color: AppColors.amberBgSoft,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.28),
                      ),
                    ),
                    child: const Icon(
                      Icons.track_changes_rounded,
                      color: AppColors.primary,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Northstar System Locked',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Northstar revenue tracking, sales goal projections, and 90-day business KPI scorecards unlock at Level 3 (Diamond Membership).',
                    style: TextStyle(
                      color: AppColors.espressoMedium,
                      fontSize: 13,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.primary],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.24),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () => TierPurchaseDialog.show(
                          context,
                          preselectedTier: 'L3',
                        ),
                        icon: const Icon(Icons.diamond_rounded, size: 18),
                        label: const Text('Enroll & Purchase (L3)'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                          textStyle:
                          const TextStyle(fontWeight: FontWeight.w900),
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
      );
    }

    final rawSales = stats?.salesRecords ?? [];
    final orderedSales = _applyFifoOrdering(rawSales);

    num totalRevenue = 0;
    for (var r in rawSales) {
      if (r is Map) {
        totalRevenue += (r['amount'] is num
            ? r['amount']
            : (num.tryParse(r['amount']?.toString() ?? '0') ?? 0));
      }
    }
    const targetGoal = 300000;
    final progress = (totalRevenue / targetGoal).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cardSurface,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
        title: const Text(
          'Northstar Revenue Tracker',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Fixed Revenue & Goal Card
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.cardSurface,
                    AppColors.amberBgSoft.withValues(alpha: 0.65),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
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
                  const Text(
                    'Total Logged Client Revenue',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '₹${totalRevenue.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Roadmap Target: ₹3,00,000 / month',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          '${(progress * 100).toInt()}%',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: AppColors.surfaceMuted,
                      valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                      minHeight: 9,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Fixed Sales Log Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Text(
                      'Client Sales Log',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => setState(() => _useFifoOrder = !_useFifoOrder),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                      ),
                    ),
                  ],
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _showAddSaleDialog(context),
                      borderRadius: BorderRadius.circular(12),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Add Sale (+100 XP)',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Scrollable Client Sales List Only
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => statsProvider.fetchStudentDashboard(),
                color: AppColors.primary,
                backgroundColor: AppColors.cardSurface,
                child: orderedSales.isEmpty
                    ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 28),
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 36,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Center(
                        child: Text(
                          'No client sales logged yet. Tap "Add Sale" to record your art revenue!',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                )
                    : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 28),
                  itemCount: orderedSales.length,
                  itemBuilder: (context, index) {
                    final s = orderedSales[index];
                    final map = s is Map ? s : const <dynamic, dynamic>{};
                    final id = map['id']?.toString() ?? '';
                    final name =
                        map['productName']?.toString() ?? 'Piece';
                    final amt = map['amount']?.toString() ?? '0';
                    final date = _dateOnly(map['date']?.toString() ?? '');
                    final hasImage = _hasSaleImage(map);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.textPrimary.withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: hasImage
                                ? () => _showImagePreviewDialog(
                              context,
                              map,
                              name,
                            )
                                : null,
                            child: _buildSaleThumbnail(map),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                                if (date.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    date,
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Text(
                            '₹$amt',
                            style: const TextStyle(
                              color: AppColors.emerald,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                          if (id.isNotEmpty)
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.error,
                                size: 18,
                              ),
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (c) => Dialog(
                                    backgroundColor: Colors.transparent,
                                    insetPadding:
                                    const EdgeInsets.symmetric(
                                      horizontal: 24,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceMuted,
                                        borderRadius:
                                        BorderRadius.circular(26),
                                        border: Border.all(
                                          color: AppColors.border,
                                          width: 1.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.textPrimary
                                                .withValues(alpha: 0.12),
                                            blurRadius: 18,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(20),
                                        decoration: BoxDecoration(
                                          color: AppColors.cardSurface,
                                          borderRadius:
                                          BorderRadius.circular(22),
                                          border: Border.all(
                                            color: AppColors.border,
                                            width: 1.2,
                                          ),
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Delete Sale?',
                                              style: TextStyle(
                                                color: AppColors.textPrimary,
                                                fontWeight:
                                                FontWeight.w800,
                                                fontSize: 16.5,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            const Text(
                                              'Are you sure you want to delete this sales entry?',
                                              style: TextStyle(
                                                color: AppColors.espressoMedium,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                            const SizedBox(height: 18),
                                            Row(
                                              mainAxisAlignment:
                                              MainAxisAlignment.end,
                                              children: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                        c,
                                                        false,
                                                      ),
                                                  child: const Text(
                                                    'Cancel',
                                                    style: TextStyle(
                                                      color: AppColors.textMuted,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                ElevatedButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                        c,
                                                        true,
                                                      ),
                                                  style: ElevatedButton
                                                      .styleFrom(
                                                    backgroundColor:
                                                    AppColors.error,
                                                    foregroundColor:
                                                    Colors.white,
                                                    elevation: 0,
                                                    shape:
                                                    RoundedRectangleBorder(
                                                      borderRadius:
                                                      BorderRadius
                                                          .circular(
                                                        10,
                                                      ),
                                                    ),
                                                  ),
                                                  child: const Text(
                                                    'Delete',
                                                    style: TextStyle(
                                                      fontWeight:
                                                      FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                                if (confirm == true) {
                                  for (final k in _allKeysForSale(map)) {
                                    _removeImageCacheKey(k);
                                  }
                                  await statsProvider.deleteSale(id);
                                }
                              },
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
