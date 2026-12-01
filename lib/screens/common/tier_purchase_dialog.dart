import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../models/student_stats_model.dart';
import '../../providers/stats_provider.dart';

class TierPurchaseDialog extends StatefulWidget {
  final String preselectedTier;
  final List<LevelTier> tiers;

  const TierPurchaseDialog({
    super.key,
    this.preselectedTier = 'L1',
    this.tiers = const [],
  });

  static void show(
    BuildContext context, {
    String preselectedTier = 'L1',
    List<LevelTier> tiers = const [],
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => TierPurchaseDialog(
        preselectedTier: preselectedTier,
        tiers: tiers,
      ),
    );
  }

  @override
  State<TierPurchaseDialog> createState() => _TierPurchaseDialogState();
}

class _TierPurchaseDialogState extends State<TierPurchaseDialog> {
  late String _selectedCode;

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
      final liveMatch = sourceTiers
          .where((t) => t.code.toUpperCase() == code)
          .firstOrNull;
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
      });
    }
    return result;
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
    final visibleCatalog = _getVisibleCatalog();
    final activeTier = _getSelectedTierData();
    final benefits = (activeTier['benefits'] as List?)?.cast<String>() ?? const [];

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: AppColors.border, width: 1.2)),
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
                        'Purches Membership',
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

          // Tier selector tabs
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: visibleCatalog.map((tier) {
                  final isSelected = tier['code'] == _selectedCode;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedCode = tier['code'];
                        });
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          gradient: isSelected ? AppColors.primaryGradient : null,
                          color: isSelected ? null : AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.border,
                            width: 1.2,
                          ),
                          boxShadow: isSelected ? AppColors.smallShadow : null,
                        ),
                        child: Text(
                          '${tier['icon']} ${tier['code']} · ${tier['price']}',
                          style: TextStyle(
                            color: isSelected
                                ? AppColors.white
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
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
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentPeach,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.badgeBorder),
                            ),
                            child: Text(
                              activeTier['code'],
                              style: const TextStyle(
                                color: AppColors.terracottaDark,
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            activeTier['price'],
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            activeTier['originalPrice'],
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.lightPeachBanner,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.badgeBorder),
                            ),
                            child: const Text(
                              'SPECIAL OFFER',
                              style: TextStyle(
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
                          border: Border.all(color: AppColors.successBorder),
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
                        onPressed: () => _openWhatsAppAssistance(activeTier),
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.white,
                          foregroundColor: AppColors.success,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: AppColors.successBorder),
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
                  onTap: () => _openWhatsAppAssistance(activeTier),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.flash_on_rounded,
                        color: AppColors.white,
                        size: 19,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Enroll & Purchase · ${activeTier['price']}',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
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
    );
  }
}
