import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../models/reward_model.dart';
import '../../providers/stats_provider.dart';
import '../common/app_shimmer.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  List<_RewardStoreItem> _items = [];
  bool _isLoading = true;
  String? _redeemingId;

  final List<_RewardStoreItem> _defaultItems = [
    _RewardStoreItem(
      reward: Reward(
        id: '2f9241f8-6d21-4f34-8c59-75074a308ee2',
        title: '30 min 1-on-1 Mentoring Call',
        description:
        'Private 1-on-1 strtegy & portfolio review session with Vrajangna Patel (Prior booking required).',
        pointCost: 1500,
      ),
      imageUrl:
      'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=600&q=80',
    ),
    _RewardStoreItem(
      reward: Reward(
        id: '7a844c9f-4131-4c56-bfa9-7ff8e5052474',
        title: '15% Off Discount Voucher',
        description:
        'Redeem 15% discount on any advanced masterclass course or live offline workshop ticket.',
        pointCost: 3000,
      ),
      imageUrl:
      'https://images.unsplash.com/photo-1607082348824-0a96f2a4b9da?auto=format&fit=crop&w=600&q=80',
    ),
    _RewardStoreItem(
      reward: Reward(
        id: '6da1c6c9-ec32-41a2-b59b-64d1de4fd45d',
        title: 'Custom Artistry Journal with Pen',
        description:
        'Premium hardcover resin artist planner & goal tracking journal with signature metallic gel pen.',
        pointCost: 5000,
      ),
      imageUrl:
      'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?auto=format&fit=crop&w=600&q=80',
    ),
    _RewardStoreItem(
      reward: Reward(
        id: '7fc075bc-d122-4645-a393-8cd355451f99',
        title: 'Ravishing Art Physical Merch Kit',
        description:
        'Complete 9-Piece Merch Bundle: Badge/Fridge Magnet, Credit Card Goal Card, Lanyard Keychain, A5 Customized Notebook (80 pgs), Corrugated Box, Logo Pen, 8x4 Voucher, A5 Appreciation Card & 20mm Silicone Wrist Band.',
        pointCost: 8000,
      ),
      imageUrl:
      'https://images.unsplash.com/photo-1513519245088-0e12902e5a38?auto=format&fit=crop&w=600&q=80',
    ),
    _RewardStoreItem(
      reward: Reward(
        id: '4e26de5e-2b9c-4326-b71a-d902be30c6cf',
        title: '50% OFF Live Ticket + Physical Renaissance Certificate',
        description:
        '50% discount on live event ticket + physical printed Renaissance Master Certification awarded live on stage during event.',
        pointCost: 10000,
      ),
      imageUrl:
      'https://res.cloudinary.com/tvnoipkd/image/upload/v1795426578/lms/rewards/oi0yb8laoybzv6iqr1xg.jpg',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _fetchRewards();
  }

  static String _normalizeImageUrl(dynamic raw) {
    if (raw == null) return '';
    final String candidate;
    if (raw is Map) {
      candidate = (raw['url'] ??
          raw['secure_url'] ??
          raw['src'] ??
          raw['path'] ??
          '')
          .toString()
          .trim();
    } else {
      candidate = raw.toString().trim();
    }
    if (candidate.isEmpty) return '';
    if (candidate.startsWith('http://') || candidate.startsWith('https://')) {
      return candidate;
    }
    if (candidate.startsWith('//')) {
      return 'https:$candidate';
    }
    if (candidate.startsWith('/')) {
      return 'https://www.ravishingarthub.com$candidate';
    }
    return '';
  }

  String _extractImageUrl(Map<String, dynamic> map, Reward reward) {
    final raw = map['imageUrl'] ??
        map['image_url'] ??
        map['image'] ??
        map['thumbnailUrl'] ??
        map['thumbnail'];
    final normalized = _normalizeImageUrl(raw);
    if (normalized.isNotEmpty) return normalized;

    try {
      final dynamic dyn = reward;
      final modelUrl = _normalizeImageUrl(dyn.imageUrl);
      if (modelUrl.isNotEmpty) return modelUrl;
    } catch (_) {}

    return '';
  }

  Future<void> _fetchRewards() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final res = await ApiClient.get(Endpoints.rewards);
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final decoded = jsonDecode(res.body);
        final List<dynamic>? rawList = decoded is List
            ? decoded
            : (decoded is Map && decoded['rewards'] is List
            ? decoded['rewards'] as List<dynamic>
            : (decoded is Map && decoded['data'] is List
            ? decoded['data'] as List<dynamic>
            : null));

        if (rawList != null && rawList.isNotEmpty) {
          final parsed = <_RewardStoreItem>[];
          for (final entry in rawList) {
            if (entry is Map) {
              final map = Map<String, dynamic>.from(entry);
              final reward = Reward.fromJson(map);
              final imageUrl = _extractImageUrl(map, reward);
              parsed.add(_RewardStoreItem(reward: reward, imageUrl: imageUrl));
            }
          }
          if (parsed.isNotEmpty) {
            _items = parsed;
          } else {
            _items = _defaultItems;
          }
        } else {
          _items = _defaultItems;
        }
      } else {
        _items = _defaultItems;
      }
    } catch (_) {
      _items = _defaultItems;
    }
    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  Future<void> _handleRedeem(Reward reward, int currentPoints) async {
    if (_redeemingId != null) return;

    if (currentPoints < reward.pointCost) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Not enough points! You need ${reward.pointCost} XP.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
          ),
        );
      return;
    }

    setState(() => _redeemingId = reward.id);
    try {
      final res = await ApiClient.post(Endpoints.rewardRedeem(reward.id));
      final data =
      res.body.isNotEmpty ? jsonDecode(res.body) : <String, dynamic>{};
      if (!mounted) return;
      final bool isSuccess = res.statusCode >= 200 && res.statusCode < 300;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              (data is Map && data['message'] != null)
                  ? data['message'].toString()
                  : (isSuccess
                  ? 'Reward redeemed successfully! Please check your email.'
                  : 'Could not complete redemption.'),
            ),
            backgroundColor: isSuccess ? AppColors.emerald : AppColors.error,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
          ),
        );
      if (isSuccess) {
        await context.read<StatsProvider>().fetchStudentDashboard(silent: true);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not complete redemption.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.all(16),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _redeemingId = null);
      }
    }
  }

  _ProductVisualMeta _visualMetaForReward(Reward reward, int index) {
    final lower = reward.title.toLowerCase();
    if (lower.contains('mentoring') || lower.contains('call')) {
      return const _ProductVisualMeta(
        icon: Icons.video_camera_front_rounded,
        tag: '1-ON-1 SESSION',
        gradient: [AppColors.surfaceIvory, AppColors.accentPeach],
      );
    }
    if (lower.contains('voucher') || lower.contains('15%')) {
      return const _ProductVisualMeta(
        icon: Icons.local_offer_rounded,
        tag: 'VOUCHER',
        gradient: [AppColors.sageTealLight, AppColors.surfaceIvory],
      );
    }
    if (lower.contains('journal') || lower.contains('pen')) {
      return const _ProductVisualMeta(
        icon: Icons.auto_stories_rounded,
        tag: 'STUDIO GEAR',
        gradient: [AppColors.amberBgSoft, AppColors.amberBgLight],
      );
    }
    if (lower.contains('merch') || lower.contains('kit')) {
      return const _ProductVisualMeta(
        icon: Icons.inventory_2_rounded,
        tag: '9-PC BUNDLE',
        gradient: [AppColors.surfaceIvory, AppColors.accentRoseGold],
      );
    }
    if (lower.contains('certificate') || lower.contains('ticket')) {
      return const _ProductVisualMeta(
        icon: Icons.workspace_premium_rounded,
        tag: 'VIP PASS',
        gradient: [AppColors.amberBgLight, AppColors.accentPeach],
      );
    }

    const fallbacks = [
      _ProductVisualMeta(
        icon: Icons.card_giftcard_rounded,
        tag: 'REWARD',
        gradient: [AppColors.amberBgSoft, AppColors.surfaceIvory],
      ),
      _ProductVisualMeta(
        icon: Icons.redeem_rounded,
        tag: 'PERK',
        gradient: [AppColors.surfaceIvory, AppColors.accentPeach],
      ),
    ];
    return fallbacks[index % fallbacks.length];
  }

  void _openProductQuickView(
      BuildContext context,
      _RewardStoreItem item,
      _ProductVisualMeta meta,
      int currentPoints,
      ) {
    final reward = item.reward;
    final canAfford = currentPoints >= reward.pointCost;
    final progress = (currentPoints / reward.pointCost).clamp(0.0, 1.0);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final isRedeeming = _redeemingId == reward.id;
            return Container(
              margin: const EdgeInsets.only(top: 48),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              decoration: const BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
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
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      height: 164,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _RewardProductArtwork(
                            imageUrl: item.imageUrl,
                            meta: meta,
                            circleSize: 72,
                            iconSize: 34,
                          ),
                          Positioned(
                            top: 12,
                            left: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.cardSurface
                                    .withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Text(
                                meta.tag,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: canAfford
                                    ? AppColors.successBg
                                    : AppColors.surfaceMuted
                                    .withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                canAfford ? 'In Stock · Ready' : 'Locked',
                                style: TextStyle(
                                  color: canAfford
                                      ? AppColors.success
                                      : AppColors.textMuted,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          reward.title,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.amberBgLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${reward.pointCost} XP',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    reward.description,
                    style: const TextStyle(
                      color: AppColors.espressoMedium,
                      fontSize: 13.5,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'XP Progress',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '$currentPoints / ${reward.pointCost} XP',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: AppColors.surfaceMuted,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              canAfford ? AppColors.success : AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: canAfford && !isRedeeming
                          ? () async {
                        setModalState(() {});
                        Navigator.pop(ctx);
                        await _handleRedeem(reward, currentPoints);
                      }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.surfaceMuted,
                        disabledForegroundColor: AppColors.textMuted,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: isRedeeming
                          ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : Text(
                        canAfford
                            ? 'Redeem Now · ${reward.pointCost} XP'
                            : 'Need ${reward.pointCost - currentPoints} More XP',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final statsProvider = context.watch<StatsProvider>();
    final currentPoints = statsProvider.stats?.points ?? 0;
    final affordableCount =
        _items.where((item) => currentPoints >= item.reward.pointCost).length;

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cardSurface,
        foregroundColor: AppColors.textPrimary,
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
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Rewards & Merch Store',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 1),
                  Text(
                    'Ravishing Art Hub Official Perk Shop',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _fetchRewards,
        color: AppColors.primary,
        backgroundColor: AppColors.cardSurface,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.brandBrown,
                            AppColors.terracottaDark,
                            AppColors.primary,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.22),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            right: -28,
                            bottom: -28,
                            child: Container(
                              width: 130,
                              height: 130,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.08),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.16),
                                          borderRadius:
                                          BorderRadius.circular(99),
                                        ),
                                        child: const Text(
                                          'STUDENT XP WALLET',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        '$currentPoints XP',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 30,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -0.7,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        affordableCount > 0
                                            ? '$affordableCount ${affordableCount == 1 ? 'perk' : 'perks'} unlocked & ready to claim'
                                            : 'Complete daily routines to earn XP',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.88),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  width: 58,
                                  height: 58,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color:
                                      Colors.white.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.storefront_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Exclusive Merch & Perks',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16.5,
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
                            color: AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            '${_items.length} Items',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tap any item to view details or redeem with XP',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              const SliverToBoxAdapter(
                child: ShimmerGridSkeleton(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  Responsive.horizontalPadding(context),
                  4,
                  Responsive.horizontalPadding(context),
                  Responsive.bottomBarClearance(context),
                ),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: Responsive.gridColumns(context),
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 12,
                    childAspectRatio: Responsive.value(
                      context,
                      small: 0.52,
                      regular: 0.57,
                      large: 0.61,
                      tablet: 0.66,
                    ),
                  ),
                  delegate: SliverChildBuilderDelegate(
                        (context, index) {
                      final item = _items[index];
                      final reward = item.reward;
                      final meta = _visualMetaForReward(reward, index);
                      final canAfford = currentPoints >= reward.pointCost;
                      final isRedeeming = _redeemingId == reward.id;
                      final progress =
                      (currentPoints / reward.pointCost).clamp(0.0, 1.0);

                      return GestureDetector(
                        onTap: () => _openProductQuickView(
                          context,
                          item,
                          meta,
                          currentPoints,
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: canAfford
                                  ? AppColors.primary.withValues(alpha: 0.35)
                                  : AppColors.border,
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.textPrimary
                                    .withValues(alpha: 0.045),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(19),
                                ),
                                child: SizedBox(
                                  height: 116,
                                  width: double.infinity,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      _RewardProductArtwork(
                                        imageUrl: item.imageUrl,
                                        meta: meta,
                                        circleSize: 54,
                                        iconSize: 26,
                                      ),
                                      Positioned(
                                        top: 8,
                                        left: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.cardSurface
                                                .withValues(alpha: 0.92),
                                            borderRadius:
                                            BorderRadius.circular(99),
                                          ),
                                          child: Text(
                                            meta.tag,
                                            style: const TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.3,
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (canAfford)
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: Container(
                                            width: 22,
                                            height: 22,
                                            decoration: const BoxDecoration(
                                              color: AppColors.success,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.check_rounded,
                                              size: 14,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Padding(
                                  padding:
                                  const EdgeInsets.fromLTRB(12, 12, 12, 12),
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        reward.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          height: 1.25,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        reward.description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 11,
                                          height: 1.35,
                                        ),
                                      ),
                                      const Spacer(),
                                      Row(
                                        mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            '${reward.pointCost} XP',
                                            style: const TextStyle(
                                              color: AppColors.primary,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          Text(
                                            '${(progress * 100).round()}%',
                                            style: TextStyle(
                                              color: canAfford
                                                  ? AppColors.success
                                                  : AppColors.textMuted,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: progress,
                                          minHeight: 4,
                                          backgroundColor:
                                          AppColors.surfaceMuted,
                                          valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                            canAfford
                                                ? AppColors.success
                                                : AppColors.primary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        width: double.infinity,
                                        height: 36,
                                        child: ElevatedButton(
                                          onPressed: canAfford && !isRedeeming
                                              ? () => _handleRedeem(
                                            reward,
                                            currentPoints,
                                          )
                                              : null,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.primary,
                                            foregroundColor: Colors.white,
                                            disabledBackgroundColor:
                                            AppColors.surfaceMuted,
                                            disabledForegroundColor:
                                            AppColors.textMuted,
                                            elevation: 0,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                              BorderRadius.circular(11),
                                            ),
                                          ),
                                          child: isRedeeming
                                              ? const SizedBox(
                                            width: 15,
                                            height: 15,
                                            child:
                                            CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                              : Text(
                                            canAfford
                                                ? 'Claim Perk'
                                                : 'Need ${reward.pointCost - currentPoints} XP',
                                            maxLines: 1,
                                            overflow:
                                            TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                            ),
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
                      );
                    },
                    childCount: _items.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RewardStoreItem {
  final Reward reward;
  final String imageUrl;

  const _RewardStoreItem({
    required this.reward,
    required this.imageUrl,
  });
}

class _RewardProductArtwork extends StatelessWidget {
  final String imageUrl;
  final _ProductVisualMeta meta;
  final double circleSize;
  final double iconSize;

  const _RewardProductArtwork({
    required this.imageUrl,
    required this.meta,
    required this.circleSize,
    required this.iconSize,
  });

  Widget _fallback() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: meta.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Container(
          width: circleSize,
          height: circleSize,
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.14),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            meta.icon,
            color: AppColors.primary,
            size: iconSize,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return _fallback();
    }

    return Image.network(
      imageUrl,
      key: ValueKey(imageUrl),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: meta.gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          alignment: Alignment.center,
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: AppColors.primary,
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        debugPrint('Reward image failed ($imageUrl): $error');
        return _fallback();
      },
    );
  }
}

class _ProductVisualMeta {
  final IconData icon;
  final String tag;
  final List<Color> gradient;

  const _ProductVisualMeta({
    required this.icon,
    required this.tag,
    required this.gradient,
  });
}