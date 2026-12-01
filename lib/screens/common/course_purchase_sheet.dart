import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/course_model.dart';
import '../../models/student_stats_model.dart';
import 'tier_purchase_dialog.dart';

class CoursePurchaseSheet extends StatefulWidget {
  final Course course;
  final List<LevelTier> tiers;

  const CoursePurchaseSheet({
    super.key,
    required this.course,
    this.tiers = const [],
  });

  static void show(
    BuildContext context, {
    required Course course,
    List<LevelTier> tiers = const [],
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CoursePurchaseSheet(
        course: course,
        tiers: tiers,
      ),
    );
  }

  @override
  State<CoursePurchaseSheet> createState() => _CoursePurchaseSheetState();
}

class _CoursePurchaseSheetState extends State<CoursePurchaseSheet> {
  bool _isProcessing = false;

  num _parseAmount(String? rawPrice) {
    final cleaned = (rawPrice ?? '').replaceAll(RegExp(r'[^0-9.]'), '');
    return num.tryParse(cleaned) ?? 499;
  }

  String _formatPrice(num amount) {
    if (amount == amount.roundToDouble()) {
      return '₹${amount.toInt()}';
    }
    return '₹${amount.toStringAsFixed(2)}';
  }

  num _effectiveAmount() {
    final base = _parseAmount(widget.course.price);
    final course = widget.course;
    if (!course.offerActive || course.discountValue == null) return base;
    final val = course.discountValue!;
    final type = (course.discountType ?? '').toLowerCase();
    if (type.contains('percent')) {
      return (base - (base * val / 100)).clamp(0, base);
    }
    return (base - val).clamp(0, base);
  }

  Future<void> _openCourseWhatsApp(String displayPrice, {String? orderId}) async {
    final orderNote =
        (orderId != null && orderId.isNotEmpty) ? '\nOrder ID: $orderId' : '';
    final text = Uri.encodeComponent(
      'Hello Vrajangna Ma\'am / Team Ravishing Art Hub!\n\n'
      'I want to purchase the individual course:\n'
      '*${widget.course.title}* ($displayPrice)$orderNote\n\n'
      'Please share the payment / enrollment confirmation.',
    );
    await launchUrl(
      Uri.parse('https://wa.me/919429424263?text=$text'),
      mode: LaunchMode.externalApplication,
    );
  }

  Future<void> _handlePurchase() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    final amount = _effectiveAmount();
    final displayPrice = _formatPrice(amount);

    try {
      final res = await ApiClient.post(
        Endpoints.createOrder,
        body: {
          'courseId': widget.course.id,
          'amount': amount,
          'type': 'course',
        },
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = jsonDecode(res.body);
        final paymentUrl = (data is Map
                ? (data['paymentUrl'] ??
                    data['checkoutUrl'] ??
                    data['short_url'] ??
                    data['url'])
                : null)
            ?.toString();
        final orderId = (data is Map
                ? (data['orderId'] ??
                    data['razorpayOrderId'] ??
                    data['id'] ??
                    data['order']?['id'])
                : null)
            ?.toString();

        if (paymentUrl != null && paymentUrl.trim().isNotEmpty) {
          final uri = Uri.tryParse(paymentUrl.trim());
          if (uri != null && await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
            if (mounted) Navigator.pop(context);
            return;
          }
        }

        await _openCourseWhatsApp(displayPrice, orderId: orderId);
        if (mounted) Navigator.pop(context);
        return;
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() => _isProcessing = false);
    await _openCourseWhatsApp(displayPrice);
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    final baseAmount = _parseAmount(course.price);
    final finalAmount = _effectiveAmount();
    final hasDiscount = finalAmount < baseAmount;
    final displayPrice = _formatPrice(finalAmount);
    final originalPrice = _formatPrice(baseAmount);
    final validityText =
        (course.validityMonths != null && course.validityMonths! > 0)
            ? '${course.validityMonths! * 30} Days Access'
            : 'Lifetime Access';
    final imgUrl = course.displayImageUrl;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      decoration: const BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: AppColors.border, width: 1.2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.inputBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 16, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.accentPeach,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.badgeBorder),
                  ),
                  child: const Icon(
                    Icons.auto_stories_rounded,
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
                        'Enroll & Purchase Course',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.fontDisplay,
                          color: AppColors.textPrimary,
                          fontSize: 18.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Instant access to all lessons & recordings',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppColors.smallShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: SizedBox(
                                width: 72,
                                height: 72,
                                child: imgUrl.isNotEmpty
                                    ? Image.network(
                                        imgUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Container(
                                          color: AppColors.accentPeach,
                                          child: const Icon(
                                            Icons.palette_rounded,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      )
                                    : Container(
                                        color: AppColors.accentPeach,
                                        child: const Icon(
                                          Icons.palette_rounded,
                                          color: AppColors.primary,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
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
                                      color: AppColors.accentPeach,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      validityText.toUpperCase(),
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    course.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (course.description.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            course.description,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cream,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Course Price',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Row(
                                children: [
                                  if (hasDiscount) ...[
                                    Text(
                                      originalPrice,
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 13,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Text(
                                    displayPrice,
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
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
                  if (course.chapters.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Included Topics (${course.chapters.length})',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: course.chapters
                            .map(
                              (ch) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 16,
                                      color: AppColors.emerald,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        ch.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        TierPurchaseDialog.show(
                          context,
                          preselectedTier: 'L0',
                          tiers: widget.tiers,
                        );
                      },
                      child: const Text(
                        'Or view full Membership Plans →',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              14 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: const BoxDecoration(
              color: AppColors.cardSurface,
              border: Border(top: BorderSide(color: AppColors.divider)),
            ),
            child: Container(
              width: double.infinity,
              height: 50,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppColors.smallShadow,
              ),
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _handlePurchase,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Buy Individual Course · $displayPrice',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
