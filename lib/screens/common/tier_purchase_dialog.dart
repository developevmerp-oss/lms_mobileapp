import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services/razorpay_payment_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../models/student_stats_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/stats_provider.dart';
import '../main_navigation_screen.dart';

class TierPurchaseDialog extends StatefulWidget {
  final String preselectedTier;
  final List<LevelTier> tiers;

  const TierPurchaseDialog({
    super.key,
    this.preselectedTier = 'L1',
    this.tiers = const [],
  });

  static Future<void> show(
    BuildContext context, {
    String preselectedTier = 'L1',
    List<LevelTier> tiers = const [],
  }) async {
    final restoreBottomBar = MainNavigationScreen.hideBottomBar(context);
    try {
      await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => TierPurchaseDialog(
          preselectedTier: preselectedTier,
          tiers: tiers,
        ),
      );
    } finally {
      restoreBottomBar?.call();
    }
  }

  @override
  State<TierPurchaseDialog> createState() => _TierPurchaseDialogState();
}

class _TierPurchaseDialogState extends State<TierPurchaseDialog> {
  late String _selectedCode;
  final RazorpayPaymentService _paymentService = RazorpayPaymentService();
  bool _isProcessing = false;
  bool _useInstallment = false;
  String _selectedFrequency = 'monthly';

  static const Map<String, String> _periodLabels = {
    'weekly': 'Weekly',
    'biweekly': 'Bi-Weekly',
    'monthly': 'Monthly',
    '2months': 'Every 2 Months',
    '3months': 'Every 3 Months',
    'quarterly': 'Quarterly',
    '6months': 'Every 6 Months',
    'halfyearly': 'Half-Yearly',
  };

  final List<Map<String, dynamic>> _defaultCatalog = [
    {
      'code': 'L0',
      'name': 'Fast Track',
      'price': '₹499',
      'originalPrice': '₹2,499',
      'icon': '⚡',
      'desc':
          'Foundational resin chemistry, bubble-free mixing, and essential art setup.',
      'benefits': [
        '3 Foundational video courses',
        'Resin safety & PPE guidelines',
        'Ratio calculators & tools list',
        'Win Wall community access',
      ],
    },
    {
      'code': 'L1',
      'name': 'Explore Membership',
      'price': '₹4,999',
      'originalPrice': '₹9,999',
      'icon': '🥈',
      'desc':
          'Core casting techniques, marbling, lotus ponds, and first client sales.',
      'benefits': [
        'All 5 Level 1 video masterclasses',
        'Coasters, keychains, ocean waves',
        'Weekly live coaching calls with Vrajangna',
        'Client pricing templates',
      ],
    },
    {
      'code': 'L2',
      'name': 'Master Membership',
      'price': '₹19,999',
      'originalPrice': '₹34,999',
      'icon': '🏆',
      'desc':
          'High-ticket geode wall art, luxury clocks, and advanced 3D ripple ocean pours.',
      'benefits': [
        'All 12+ Courses across L0, L1, L2',
        'Crystal cluster geode wall art',
        '3D ripple ocean pours & luxury clocks',
        'Priority critique & portfolio review',
      ],
    },
    {
      'code': 'L3',
      'name': 'Renaissance Certification',
      'price': '₹59,999',
      'originalPrice': '₹99,999',
      'icon': '💎',
      'desc':
          'Commercial business scaling to ₹3 Lakhs/month, river tables, and flower preservation.',
      'benefits': [
        'All 30 masterclasses unlocked',
        'Wood river tables & varmala preservation',
        'Northstar Business Revenue Tracker',
        'Commercial branding blueprint',
      ],
    },
  ];

  List<Map<String, dynamic>> _getVisibleCatalog() {
    List<LevelTier> sourceTiers = widget.tiers;
    if (sourceTiers.isEmpty && mounted) {
      try {
        sourceTiers = context.read<StatsProvider>().liveTiers;
      } catch (_) {}
    }
    if (sourceTiers.isEmpty) return _defaultCatalog;
    final result = <Map<String, dynamic>>[];
    for (final catItem in _defaultCatalog) {
      final code = catItem['code'].toString().toUpperCase();
      final liveMatch =
          sourceTiers.where((t) => t.code.toUpperCase() == code).firstOrNull;
      if (liveMatch != null && !liveMatch.isPublished) {
        continue; // Hidden from purchase because disabled by admin
      }
      result.add({
        ...catItem,
        if (liveMatch != null && liveMatch.name.trim().isNotEmpty)
          'name': liveMatch.name,
        if (liveMatch != null && liveMatch.price.trim().isNotEmpty)
          'price': liveMatch.price,
        if (liveMatch != null &&
            liveMatch.originalPrice != null &&
            liveMatch.originalPrice!.trim().isNotEmpty)
          'originalPrice': liveMatch.originalPrice,
        if (liveMatch != null && liveMatch.description.trim().isNotEmpty)
          'desc': liveMatch.description,
        if (liveMatch != null && liveMatch.icon.trim().isNotEmpty)
          'icon': liveMatch.icon,
        'liveTier': liveMatch,
      });
    }
    return result;
  }

  @override
  void dispose() {
    _paymentService.dispose();
    super.dispose();
  }

  num _parseAmount(dynamic rawPrice) {
    final cleaned =
        (rawPrice ?? '').toString().replaceAll(RegExp(r'[^0-9.]'), '');
    return num.tryParse(cleaned) ?? 499;
  }

  String _formatInr(num amount) {
    if (amount == amount.roundToDouble()) {
      return '₹${amount.toInt()}';
    }
    return '₹${amount.toStringAsFixed(2)}';
  }

  ({num finalAmount, num baseAmount, String? offerBadge}) _resolvePricing(
    Map<String, dynamic> tier,
  ) {
    final base = _parseAmount(tier['price']);
    final live = tier['liveTier'] as LevelTier?;
    if (live != null &&
        live.offerActive == true &&
        live.discountValue != null &&
        live.discountValue! > 0 &&
        base > 0) {
      final val = live.discountValue!;
      final type = (live.discountType ?? '').toLowerCase();
      if (type.contains('percent')) {
        final discounted = (base * (1 - val / 100)).round().clamp(1, base);
        return (
          finalAmount: discounted,
          baseAmount: base,
          offerBadge: '${val.toInt()}% OFF',
        );
      } else {
        final discounted = (base - val).round().clamp(1, base);
        return (
          finalAmount: discounted,
          baseAmount: base,
          offerBadge: '₹${val.toInt()} OFF',
        );
      }
    }
    return (finalAmount: base, baseAmount: base, offerBadge: null);
  }

  List<({String frequency, String label, int totalInstallments})>
      _resolveInstallmentOptions(Map<String, dynamic> tier) {
    final live = tier['liveTier'] as LevelTier?;
    final enabled =
        live != null ? live.installmentsEnabled == true : tier['code'] == 'L3';
    if (!enabled) return const [];

    final defaultTotal = (live?.totalInstallments ?? 3).clamp(2, 24);
    final rawPlans = live?.installmentPlans;

    if (rawPlans == null || rawPlans.isEmpty) {
      return [
        (
          frequency: 'monthly',
          label: 'Monthly',
          totalInstallments: defaultTotal,
        ),
        (
          frequency: 'biweekly',
          label: 'Bi-Weekly',
          totalInstallments: defaultTotal,
        ),
        (
          frequency: '2months',
          label: 'Every 2 Months',
          totalInstallments: defaultTotal,
        ),
        (
          frequency: '3months',
          label: 'Every 3 Months',
          totalInstallments: defaultTotal,
        ),
      ];
    }

    final parsed =
        <({String frequency, String label, int totalInstallments})>[];
    for (final p in rawPlans) {
      if (p is String) {
        parsed.add((
          frequency: p,
          label: _periodLabels[p] ?? p,
          totalInstallments: defaultTotal,
        ));
      } else if (p is Map) {
        final isEnabled = p['enabled'] == true || p['isActive'] != false;
        if (!isEnabled) continue;
        final freq = p['frequency']?.toString() ?? 'monthly';
        final label =
            (p['label'] ?? p['frequencyLabel'] ?? _periodLabels[freq] ?? freq)
                .toString();
        final total = int.tryParse(
                (p['totalInstallments'] ?? p['installments'] ?? defaultTotal)
                    .toString()) ??
            defaultTotal;
        parsed.add((
          frequency: freq,
          label: label,
          totalInstallments: total.clamp(2, 24),
        ));
      }
    }
    return parsed;
  }

  Future<void> _handleRazorpayPurchase(
    Map<String, dynamic> activeTier,
    num payableAmount, {
    required bool isInstallment,
    ({String frequency, String label, int totalInstallments})? activePlan,
  }) async {
    if (_isProcessing) return;

    final auth = context.read<AuthProvider>();
    StatsProvider? statsProvider;
    CourseProvider? courseProvider;
    try {
      statsProvider = context.read<StatsProvider>();
    } catch (_) {}
    try {
      courseProvider = context.read<CourseProvider>();
    } catch (_) {}
    final user = auth.user;
    final email = (user?.email ?? '').trim();

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in with a valid email before purchasing.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final rootMessenger =
        ScaffoldMessenger.maybeOf(Navigator.of(context, rootNavigator: true).context) ??
            ScaffoldMessenger.of(context);

    setState(() => _isProcessing = true);

    final tierCode = activeTier['code'].toString();
    final tierName = activeTier['name'].toString();
    final totalInst = activePlan?.totalInstallments ?? 3;
    final freq = activePlan?.frequency ?? 'monthly';
    final freqLabel = activePlan?.label ?? (_periodLabels[freq] ?? 'Monthly');

    final result = await _paymentService.startPayment(
      amount: payableAmount,
      tierCode: tierCode,
      tierName: tierName,
      customerEmail: email,
      customerName: user?.name ?? 'Art Student',
      customerPhone: user?.phone,
      isInstallment: isInstallment,
      planId: isInstallment
          ? 'plan_${freq}_${totalInst}_${DateTime.now().millisecondsSinceEpoch}'
          : null,
      planName: isInstallment ? '$totalInst Instalments ($freqLabel)' : null,
      planFrequency: isInstallment ? freq : null,
      installmentAmount: isInstallment ? payableAmount : null,
      totalInstallments: isInstallment ? totalInst : null,
      description: isInstallment
          ? '$tierName ($tierCode) - 1st Installment'
          : '$tierName ($tierCode) Membership',
    );

    if (!mounted) return;
    setState(() => _isProcessing = false);
    Navigator.of(context).pop();

    if (result.isSuccess) {
      rootMessenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            isInstallment
                ? '1st installment paid! $tierName ($tierCode) is now unlocked.'
                : 'Payment successful! $tierName ($tierCode) is now unlocked.',
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
      try {
        await auth.checkAuth();
      } catch (_) {}
      try {
        await statsProvider?.fetchDashboardStats();
      } catch (_) {}
      try {
        await courseProvider?.fetchCourses();
      } catch (_) {}
    } else {
      rootMessenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(result.message),
          backgroundColor:
              result.isCancelled ? AppColors.amber : AppColors.error,
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    final visible = _getVisibleCatalog();
    if (visible.any((t) => t['code'] == widget.preselectedTier)) {
      _selectedCode = widget.preselectedTier;
    } else if (visible.isNotEmpty) {
      _selectedCode = visible.first['code'];
    } else {
      _selectedCode = widget.preselectedTier;
    }
  }

  Map<String, dynamic> _getSelectedTierData() {
    final visible = _getVisibleCatalog();
    return visible.firstWhere(
      (t) => t['code'] == _selectedCode,
      orElse: () => visible.isNotEmpty ? visible.first : _defaultCatalog[1],
    );
  }

  void _openWhatsAppAssistance(Map<String, dynamic> tier) {
    final text = Uri.encodeComponent(
      'Hello Vrajangna Ma\'am / Team Ravishing Art Hub!\n\n'
      'I want to upgrade my LMS account to *${tier['name']} (${tier['code']})* (${tier['price']}).\n'
      'Please assist me with instant enrollment.',
    );
    launchUrl(
      Uri.parse('https://wa.me/919429424263?text=$text'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeTier = _getSelectedTierData();
    final benefits =
        (activeTier['benefits'] as List?)?.cast<String>() ?? const [];
    final pricing = _resolvePricing(activeTier);
    final installmentOptions = _resolveInstallmentOptions(activeTier);
    final hasInstallments = installmentOptions.isNotEmpty;
    final activePlan = hasInstallments
        ? installmentOptions.firstWhere(
            (p) => p.frequency == _selectedFrequency,
            orElse: () => installmentOptions.first,
          )
        : null;
    final isPayingInstallment =
        _useInstallment && hasInstallments && activePlan != null;
    final num installmentPayAmount = activePlan != null
        ? (pricing.finalAmount / activePlan.totalInstallments)
            .round()
            .clamp(1, pricing.finalAmount)
        : pricing.finalAmount;
    final num effectivePayAmount =
        isPayingInstallment ? installmentPayAmount : pricing.finalAmount;

    return Center(
      heightFactor: 1.0,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: Responsive.maxSheetWidth,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border:
                Border(top: BorderSide(color: AppColors.border, width: 1.2)),
          ),
          child: Column(
            children: [
              // Drag handle
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.inputBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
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
                        Icons.workspace_premium_rounded,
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
                            'Purchase Membership',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTheme.fontDisplay,
                              color: AppColors.textPrimary,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Select a tier to unlock courses, masterclasses & perks',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textMuted,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: AppColors.divider, height: 1),
              const SizedBox(height: 14),

              // Details content
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    // Price & Name Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.border, width: 1.2),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${activeTier['icon']} ${activeTier['name']}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontDisplay,
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 6,
                            children: [
                              Text(
                                _formatInr(pricing.finalAmount),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              if (pricing.offerBadge != null) ...[
                                Text(
                                  _formatInr(pricing.baseAmount),
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                              ] else if (activeTier['originalPrice'] !=
                                  null) ...[
                                Text(
                                  activeTier['originalPrice'],
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                              ],
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.lightPeachBanner,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: AppColors.badgeBorder),
                                ),
                                child: Text(
                                  pricing.offerBadge ?? 'SPECIAL OFFER',
                                  style: const TextStyle(
                                    color: AppColors.terracottaDark,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            activeTier['desc'],
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),
                          if (activePlan != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.cream,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => setState(
                                          () => _useInstallment = false),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 9),
                                        decoration: BoxDecoration(
                                          color: !_useInstallment
                                              ? AppColors.primary
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          'Pay Full · ${_formatInr(pricing.finalAmount)}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: !_useInstallment
                                                ? Colors.white
                                                : AppColors.textSecondary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => setState(
                                          () => _useInstallment = true),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 9),
                                        decoration: BoxDecoration(
                                          color: _useInstallment
                                              ? AppColors.primary
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          'Installments (${activePlan.totalInstallments}x)',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: _useInstallment
                                                ? Colors.white
                                                : AppColors.textSecondary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_useInstallment) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: installmentOptions.map((opt) {
                                  final selected =
                                      opt.frequency == activePlan.frequency;
                                  return ChoiceChip(
                                    label: Text(
                                        '${opt.label} (${opt.totalInstallments}x)'),
                                    selected: selected,
                                    onSelected: (_) => setState(() {
                                      _selectedFrequency = opt.frequency;
                                    }),
                                    selectedColor: AppColors.accentPeach,
                                    labelStyle: TextStyle(
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.textSecondary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    side: BorderSide(
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.border,
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Pay ${_formatInr(installmentPayAmount)} today (${activePlan.totalInstallments} ${activePlan.label.toLowerCase()} installments)',
                                style: const TextStyle(
                                  color: AppColors.terracottaDark,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Benefits Checklist
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.border, width: 1.2),
                        boxShadow: AppColors.smallShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'What You Will Unlock',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...benefits.map(
                            (b) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: const BoxDecoration(
                                      color: AppColors.successBg,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.check_rounded,
                                      color: AppColors.success,
                                      size: 14,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      b,
                                      style: const TextStyle(
                                        color: AppColors.textBody,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // WhatsApp Support Option
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.successBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.successBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: AppColors.successBorder),
                            ),
                            child: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              color: AppColors.success,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Need assistance or EMI option?',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Chat directly with Vrajangna Ma\'am\'s team on WhatsApp',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          TextButton(
                            onPressed: () =>
                                _openWhatsAppAssistance(activeTier),
                            style: TextButton.styleFrom(
                              backgroundColor: AppColors.white,
                              foregroundColor: AppColors.success,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(
                                    color: AppColors.successBorder),
                              ),
                            ),
                            child: const Text(
                              'Chat',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),

              // Bottom Action
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  14,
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
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _isProcessing
                          ? null
                          : () => _handleRazorpayPurchase(
                                activeTier,
                                effectivePayAmount,
                                isInstallment: isPayingInstallment,
                                activePlan: activePlan,
                              ),
                      child: _isProcessing
                          ? const Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.3,
                                  color: AppColors.white,
                                ),
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.flash_on_rounded,
                                  color: AppColors.white,
                                  size: 19,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    isPayingInstallment
                                        ? 'Pay 1st Installment · ${_formatInr(effectivePayAmount)}'
                                        : 'Enroll & Purchase · ${_formatInr(effectivePayAmount)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14.5,
                                    ),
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
        ),
      ),
    );
  }
}
