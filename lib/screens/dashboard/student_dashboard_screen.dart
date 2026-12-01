// // // import 'package:flutter/material.dart';
// // // import 'package:provider/provider.dart';
// // // import 'package:url_launcher/url_launcher.dart';
// // //
// // // import '../../core/theme/app_colors.dart';
// // // import '../../core/theme/app_theme.dart';
// // // import '../../models/course_model.dart';
// // // import '../../models/live_class_model.dart';
// // // import '../../providers/auth_provider.dart';
// // // import '../../providers/class_provider.dart';
// // // import '../../providers/course_provider.dart';
// // // import '../../providers/stats_provider.dart';
// // //
// // // import '../certificates/certificates_screen.dart';
// // // import '../classes/classes_screen.dart';
// // // import '../courses/course_detail_screen.dart';
// // // import '../leaderboard/leaderboard_screen.dart';
// // // import '../northstar/sales_tracker_screen.dart';
// // // import '../notifications/notifications_screen.dart';
// // // import '../portfolio/portfolio_screen.dart';
// // // import '../profile/student_profile_screen.dart';
// // //
// // // class StudentDashboardScreen extends StatefulWidget {
// // //   const StudentDashboardScreen({super.key});
// // //
// // //   @override
// // //   State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
// // // }
// // //
// // // class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
// // //   bool _isCompletingAllHabits = false;
// // //   final Set<int> _togglingHabitIndices = <int>{};
// // //
// // //   @override
// // //   void initState() {
// // //     super.initState();
// // //     WidgetsBinding.instance.addPostFrameCallback((_) {
// // //       if (!mounted) return;
// // //       _loadAllDashboardData(silent: false);
// // //     });
// // //   }
// // //
// // //   Future<void> _loadAllDashboardData({bool silent = false}) async {
// // //     if (!mounted) return;
// // //     final statsP = context.read<StatsProvider>();
// // //     final classP = context.read<ClassProvider>();
// // //     final courseP = context.read<CourseProvider>();
// // //
// // //     try {
// // //       await Future.wait([
// // //         statsP.fetchDashboardStats(silent: silent),
// // //         classP.fetchClasses(),
// // //         courseP.fetchCourses(),
// // //       ]);
// // //     } catch (e) {
// // //       debugPrint('Dashboard load error: $e');
// // //     }
// // //   }
// // //
// // //   Uri _buildMeetingUri(String? rawUrl) {
// // //     final trimmed = rawUrl?.trim() ?? '';
// // //     final normalized = trimmed.isEmpty
// // //         ? 'https://zoom.us'
// // //         : (trimmed.startsWith('http://') || trimmed.startsWith('https://'))
// // //         ? trimmed
// // //         : 'https://$trimmed';
// // //     return Uri.parse(normalized);
// // //   }
// // //
// // //   Future<void> _handleJoinClass(
// // //       BuildContext context,
// // //       LiveClass liveClass,
// // //       ) async {
// // //     final classP = context.read<ClassProvider>();
// // //     final statsP = context.read<StatsProvider>();
// // //     final messenger = ScaffoldMessenger.of(context);
// // //
// // //     String? meetingUrl;
// // //     try {
// // //       meetingUrl = await classP.joinClass(
// // //         liveClass.id,
// // //         fallbackUrl: liveClass.meetingUrl,
// // //       );
// // //       await statsP.fetchDashboardStats(silent: true);
// // //     } catch (e) {
// // //       debugPrint('Join class error: $e');
// // //     }
// // //
// // //     if (!context.mounted) return;
// // //
// // //     messenger.showSnackBar(
// // //       const SnackBar(
// // //         content: Text('✅ Attendance Recorded! +50 XP Awarded to your profile.'),
// // //         backgroundColor: Colors.green,
// // //       ),
// // //     );
// // //
// // //     final uri = _buildMeetingUri(
// // //       (meetingUrl != null && meetingUrl.isNotEmpty)
// // //           ? meetingUrl
// // //           : liveClass.meetingUrl,
// // //     );
// // //
// // //     try {
// // //       if (await canLaunchUrl(uri)) {
// // //         await launchUrl(uri, mode: LaunchMode.externalApplication);
// // //       } else if (context.mounted) {
// // //         messenger.showSnackBar(
// // //           const SnackBar(
// // //             content: Text(
// // //               'Could not open meeting link. Please check your browser/Zoom app.',
// // //             ),
// // //             backgroundColor: Colors.redAccent,
// // //           ),
// // //         );
// // //       }
// // //     } catch (e) {
// // //       debugPrint('Launch URL error: $e');
// // //     }
// // //   }
// // //
// // //   @override
// // //   Widget build(BuildContext context) {
// // //     final auth = context.watch<AuthProvider>();
// // //     final stats = context.watch<StatsProvider>();
// // //     final classProvider = context.watch<ClassProvider>();
// // //     final courseProvider = context.watch<CourseProvider>();
// // //
// // //     final user = auth.user;
// // //     final currentTierName =
// // //     stats.currentTier.isNotEmpty ? stats.currentTier : 'GENERAL';
// // //     final totalXp = stats.xpPoints;
// // //     final streakDays = stats.streakDays;
// // //     final rawProgress = stats.levelProgress;
// // //     final progressVal =
// // //     rawProgress.isNaN ? 0.0 : rawProgress.clamp(0.0, 1.0);
// // //     final revenue = stats.totalRevenue.toInt();
// // //     final certCount = stats.certificates.length;
// // //     final rankTitle = stats.stats?.rank ?? 'Artisan';
// // //
// // //     final upcomingClasses = classProvider.upcomingClasses;
// // //     final nextClass =
// // //     upcomingClasses.isNotEmpty ? upcomingClasses.first : null;
// // //
// // //     final enrolledCourses = courseProvider.courses;
// // //     final habitTitles = stats.habitTitles;
// // //     final habitCount = habitTitles.length;
// // //
// // //     final String userName = (user?.name.trim().isNotEmpty == true)
// // //         ? user!.name.trim()
// // //         : 'Student';
// // //     final String avatarInitial =
// // //     userName.isNotEmpty ? userName[0].toUpperCase() : 'S';
// // //
// // //     return Scaffold(
// // //       backgroundColor: AppColors.bgDark,
// // //       appBar: AppBar(
// // //         backgroundColor: AppColors.slate900,
// // //         elevation: 0,
// // //         titleSpacing: 16,
// // //         title: Row(
// // //           children: [
// // //             GestureDetector(
// // //               onTap: () {
// // //                 Navigator.push(
// // //                   context,
// // //                   MaterialPageRoute(
// // //                     builder: (_) => const StudentProfileScreen(),
// // //                   ),
// // //                 );
// // //               },
// // //               child: CircleAvatar(
// // //                 radius: 19,
// // //                 backgroundColor: AppColors.primary,
// // //                 child: Text(
// // //                   avatarInitial,
// // //                   style: const TextStyle(
// // //                     fontWeight: FontWeight.w900,
// // //                     color: Colors.white,
// // //                     fontSize: 16,
// // //                   ),
// // //                 ),
// // //               ),
// // //             ),
// // //             const SizedBox(width: 12),
// // //             Expanded(
// // //               child: Column(
// // //                 crossAxisAlignment: CrossAxisAlignment.start,
// // //                 children: [
// // //                   Text(
// // //                     userName,
// // //                     style: const TextStyle(
// // //                       fontSize: 15,
// // //                       fontWeight: FontWeight.w800,
// // //                       color: Colors.white,
// // //                     ),
// // //                     maxLines: 1,
// // //                     overflow: TextOverflow.ellipsis,
// // //                   ),
// // //                   const SizedBox(height: 1),
// // //                   Row(
// // //                     children: [
// // //                       Container(
// // //                         padding: const EdgeInsets.symmetric(
// // //                           horizontal: 6,
// // //                           vertical: 2,
// // //                         ),
// // //                         decoration: BoxDecoration(
// // //                           color: AppColors.primaryOrange.withValues(alpha: 0.2),
// // //                           borderRadius: BorderRadius.circular(6),
// // //                           border: Border.all(
// // //                             color: AppColors.primaryOrange.withValues(alpha: 0.5),
// // //                             width: 0.8,
// // //                           ),
// // //                         ),
// // //                         child: Text(
// // //                           currentTierName.toUpperCase(),
// // //                           style: const TextStyle(
// // //                             fontSize: 9.5,
// // //                             color: AppColors.primaryOrange,
// // //                             fontWeight: FontWeight.w900,
// // //                             letterSpacing: 0.3,
// // //                           ),
// // //                         ),
// // //                       ),
// // //                     ],
// // //                   ),
// // //                 ],
// // //               ),
// // //             ),
// // //           ],
// // //         ),
// // //         actions: [
// // //           IconButton(
// // //             icon: const Icon(
// // //               Icons.notifications_outlined,
// // //               color: Colors.white70,
// // //             ),
// // //             tooltip: 'Announcements',
// // //             onPressed: () {
// // //               Navigator.push(
// // //                 context,
// // //                 MaterialPageRoute(builder: (_) => const NotificationsScreen()),
// // //               );
// // //             },
// // //           ),
// // //           IconButton(
// // //             icon: const Icon(
// // //               Icons.person_outline_rounded,
// // //               color: Colors.white70,
// // //             ),
// // //             tooltip: 'Student Profile',
// // //             onPressed: () {
// // //               Navigator.push(
// // //                 context,
// // //                 MaterialPageRoute(builder: (_) => const StudentProfileScreen()),
// // //               );
// // //             },
// // //           ),
// // //         ],
// // //       ),
// // //       body: RefreshIndicator(
// // //         color: AppColors.primary,
// // //         backgroundColor: AppColors.slate900,
// // //         onRefresh: () => _loadAllDashboardData(silent: true),
// // //         child: stats.isLoading && stats.stats == null
// // //             ? const Center(
// // //           child: CircularProgressIndicator(color: AppColors.primary),
// // //         )
// // //             : SingleChildScrollView(
// // //           physics: const AlwaysScrollableScrollPhysics(),
// // //           padding: const EdgeInsets.symmetric(
// // //             horizontal: 16,
// // //             vertical: 14,
// // //           ),
// // //           child: Column(
// // //             crossAxisAlignment: CrossAxisAlignment.start,
// // //             children: [
// // //               // =========================================================
// // //               // 1. HERO XP & STREAK BANNER
// // //               // =========================================================
// // //               Container(
// // //                 padding: const EdgeInsets.all(20),
// // //                 decoration: BoxDecoration(
// // //                   gradient: const LinearGradient(
// // //                     colors: [
// // //                       Color(0xFF1E293B),
// // //                       Color(0xFF0F172A),
// // //                     ],
// // //                     begin: Alignment.topLeft,
// // //                     end: Alignment.bottomRight,
// // //                   ),
// // //                   borderRadius: BorderRadius.circular(22),
// // //                   border: Border.all(
// // //                     color: AppColors.primary.withValues(alpha: 0.35),
// // //                     width: 1.5,
// // //                   ),
// // //                   boxShadow: [
// // //                     BoxShadow(
// // //                       color: AppColors.primary.withValues(alpha: 0.12),
// // //                       blurRadius: 18,
// // //                       offset: const Offset(0, 6),
// // //                     ),
// // //                   ],
// // //                 ),
// // //                 child: Column(
// // //                   children: [
// // //                     Row(
// // //                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
// // //                       children: [
// // //                         Column(
// // //                           crossAxisAlignment: CrossAxisAlignment.start,
// // //                           children: [
// // //                             const Text(
// // //                               'LIFETIME ACQUIRED XP',
// // //                               style: TextStyle(
// // //                                 fontSize: 10.5,
// // //                                 fontWeight: FontWeight.w800,
// // //                                 color: Colors.white60,
// // //                                 letterSpacing: 0.6,
// // //                               ),
// // //                             ),
// // //                             const SizedBox(height: 4),
// // //                             Row(
// // //                               crossAxisAlignment:
// // //                               CrossAxisAlignment.baseline,
// // //                               textBaseline: TextBaseline.alphabetic,
// // //                               children: [
// // //                                 Text(
// // //                                   '$totalXp',
// // //                                   style: const TextStyle(
// // //                                     fontSize: 32,
// // //                                     fontWeight: FontWeight.w900,
// // //                                     color: AppColors.accentGold,
// // //                                     letterSpacing: -0.5,
// // //                                   ),
// // //                                 ),
// // //                                 const SizedBox(width: 6),
// // //                                 const Text(
// // //                                   'XP',
// // //                                   style: TextStyle(
// // //                                     fontSize: 14,
// // //                                     fontWeight: FontWeight.bold,
// // //                                     color: AppColors.accentGold,
// // //                                   ),
// // //                                 ),
// // //                               ],
// // //                             ),
// // //                           ],
// // //                         ),
// // //                         Container(
// // //                           padding: const EdgeInsets.symmetric(
// // //                             horizontal: 14,
// // //                             vertical: 8,
// // //                           ),
// // //                           decoration: BoxDecoration(
// // //                             color: Colors.orange.withValues(alpha: 0.18),
// // //                             borderRadius: BorderRadius.circular(30),
// // //                             border: Border.all(
// // //                               color: Colors.orange.withValues(alpha: 0.5),
// // //                               width: 1.2,
// // //                             ),
// // //                           ),
// // //                           child: Row(
// // //                             children: [
// // //                               const Text(
// // //                                 '🔥',
// // //                                 style: TextStyle(fontSize: 18),
// // //                               ),
// // //                               const SizedBox(width: 6),
// // //                               Text(
// // //                                 '$streakDays Day Streak',
// // //                                 style: const TextStyle(
// // //                                   color: Colors.orangeAccent,
// // //                                   fontWeight: FontWeight.w900,
// // //                                   fontSize: 13,
// // //                                 ),
// // //                               ),
// // //                             ],
// // //                           ),
// // //                         ),
// // //                       ],
// // //                     ),
// // //                     const SizedBox(height: 18),
// // //                     Row(
// // //                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
// // //                       children: [
// // //                         Text(
// // //                           'Tier Mastery Progress',
// // //                           style: TextStyle(
// // //                             fontSize: 12,
// // //                             color: Colors.grey[400],
// // //                           ),
// // //                         ),
// // //                         Text(
// // //                           '${(progressVal * 100).toInt()}%',
// // //                           style: const TextStyle(
// // //                             fontSize: 12,
// // //                             fontWeight: FontWeight.bold,
// // //                             color: AppColors.accentGreen,
// // //                           ),
// // //                         ),
// // //                       ],
// // //                     ),
// // //                     const SizedBox(height: 8),
// // //                     ClipRRect(
// // //                       borderRadius: BorderRadius.circular(10),
// // //                       child: LinearProgressIndicator(
// // //                         value: progressVal,
// // //                         minHeight: 8,
// // //                         backgroundColor:
// // //                         Colors.white.withValues(alpha: 0.08),
// // //                         valueColor: const AlwaysStoppedAnimation<Color>(
// // //                           AppColors.accentGreen,
// // //                         ),
// // //                       ),
// // //                     ),
// // //                   ],
// // //                 ),
// // //               ),
// // //               const SizedBox(height: 18),
// // //
// // //               // =========================================================
// // //               // 2. QUICK SHORTCUTS GRID
// // //               // =========================================================
// // //               Row(
// // //                 children: [
// // //                   Expanded(
// // //                     child: _buildShortcutTile(
// // //                       icon: Icons.monetization_on_rounded,
// // //                       color: AppColors.accentGreen,
// // //                       title: 'Sales Tracker',
// // //                       subtitle: '₹$revenue',
// // //                       onTap: () {
// // //                         Navigator.push(
// // //                           context,
// // //                           MaterialPageRoute(
// // //                             builder: (_) => const SalesTrackerScreen(),
// // //                           ),
// // //                         );
// // //                       },
// // //                     ),
// // //                   ),
// // //                   const SizedBox(width: 8),
// // //                   Expanded(
// // //                     child: _buildShortcutTile(
// // //                       icon: Icons.verified_rounded,
// // //                       color: AppColors.primary,
// // //                       title: 'Certificates',
// // //                       subtitle: '$certCount Issued',
// // //                       onTap: () {
// // //                         Navigator.push(
// // //                           context,
// // //                           MaterialPageRoute(
// // //                             builder: (_) => const CertificatesScreen(),
// // //                           ),
// // //                         );
// // //                       },
// // //                     ),
// // //                   ),
// // //                   const SizedBox(width: 8),
// // //                   Expanded(
// // //                     child: _buildShortcutTile(
// // //                       icon: Icons.leaderboard_rounded,
// // //                       color: AppColors.accentGold,
// // //                       title: 'Rankings',
// // //                       subtitle: rankTitle,
// // //                       onTap: () {
// // //                         Navigator.push(
// // //                           context,
// // //                           MaterialPageRoute(
// // //                             builder: (_) => const LeaderboardScreen(),
// // //                           ),
// // //                         );
// // //                       },
// // //                     ),
// // //                   ),
// // //                   const SizedBox(width: 8),
// // //                   Expanded(
// // //                     child: _buildShortcutTile(
// // //                       icon: Icons.palette_rounded,
// // //                       color: Colors.purpleAccent,
// // //                       title: 'Portfolio',
// // //                       subtitle: 'Artworks',
// // //                       onTap: () {
// // //                         Navigator.push(
// // //                           context,
// // //                           MaterialPageRoute(
// // //                             builder: (_) => const PortfolioScreen(),
// // //                           ),
// // //                         );
// // //                       },
// // //                     ),
// // //                   ),
// // //                 ],
// // //               ),
// // //               const SizedBox(height: 22),
// // //
// // //               // =========================================================
// // //               // 3. UPCOMING LIVE MASTERCLASS (REAL API HOOK)
// // //               // =========================================================
// // //               Row(
// // //                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
// // //                 children: [
// // //                   const Text(
// // //                     'Live Masterclasses',
// // //                     style: TextStyle(
// // //                       fontSize: 16,
// // //                       fontWeight: FontWeight.w800,
// // //                       color: Colors.white,
// // //                     ),
// // //                   ),
// // //                   TextButton(
// // //                     onPressed: () {
// // //                       Navigator.push(
// // //                         context,
// // //                         MaterialPageRoute(
// // //                           builder: (_) => const ClassesScreen(),
// // //                         ),
// // //                       );
// // //                     },
// // //                     child: const Text(
// // //                       'View All',
// // //                       style: TextStyle(
// // //                         color: AppColors.primary,
// // //                         fontSize: 12,
// // //                       ),
// // //                     ),
// // //                   ),
// // //                 ],
// // //               ),
// // //               const SizedBox(height: 6),
// // //               if (nextClass != null)
// // //                 Container(
// // //                   padding: const EdgeInsets.all(16),
// // //                   decoration: BoxDecoration(
// // //                     color: AppColors.navyCard,
// // //                     borderRadius: BorderRadius.circular(18),
// // //                     border: Border.all(
// // //                       color: Colors.redAccent.withValues(alpha: 0.35),
// // //                     ),
// // //                     boxShadow: [
// // //                       BoxShadow(
// // //                         color: Colors.redAccent.withValues(alpha: 0.08),
// // //                         blurRadius: 12,
// // //                         offset: const Offset(0, 4),
// // //                       ),
// // //                     ],
// // //                   ),
// // //                   child: Row(
// // //                     children: [
// // //                       Container(
// // //                         padding: const EdgeInsets.all(12),
// // //                         decoration: BoxDecoration(
// // //                           color: Colors.redAccent.withValues(alpha: 0.18),
// // //                           borderRadius: BorderRadius.circular(14),
// // //                         ),
// // //                         child: const Icon(
// // //                           Icons.live_tv_rounded,
// // //                           color: Colors.redAccent,
// // //                           size: 26,
// // //                         ),
// // //                       ),
// // //                       const SizedBox(width: 14),
// // //                       Expanded(
// // //                         child: Column(
// // //                           crossAxisAlignment: CrossAxisAlignment.start,
// // //                           children: [
// // //                             Row(
// // //                               children: [
// // //                                 Container(
// // //                                   width: 8,
// // //                                   height: 8,
// // //                                   decoration: const BoxDecoration(
// // //                                     color: Colors.redAccent,
// // //                                     shape: BoxShape.circle,
// // //                                   ),
// // //                                 ),
// // //                                 const SizedBox(width: 6),
// // //                                 const Text(
// // //                                   'UPCOMING LIVE SESSION',
// // //                                   style: TextStyle(
// // //                                     fontSize: 10,
// // //                                     fontWeight: FontWeight.w900,
// // //                                     color: Colors.redAccent,
// // //                                   ),
// // //                                 ),
// // //                               ],
// // //                             ),
// // //                             const SizedBox(height: 4),
// // //                             Text(
// // //                               nextClass.title,
// // //                               style: const TextStyle(
// // //                                 fontWeight: FontWeight.bold,
// // //                                 fontSize: 14,
// // //                                 color: Colors.white,
// // //                               ),
// // //                               maxLines: 1,
// // //                               overflow: TextOverflow.ellipsis,
// // //                             ),
// // //                             const SizedBox(height: 2),
// // //                             Text(
// // //                               '${nextClass.scheduledAt.split('T').first} • +50 Attendance XP',
// // //                               style: const TextStyle(
// // //                                 color: AppTheme.textMuted,
// // //                                 fontSize: 11,
// // //                               ),
// // //                             ),
// // //                           ],
// // //                         ),
// // //                       ),
// // //                       ElevatedButton(
// // //                         style: ElevatedButton.styleFrom(
// // //                           backgroundColor: Colors.redAccent,
// // //                           foregroundColor: Colors.white,
// // //                           padding: const EdgeInsets.symmetric(
// // //                             horizontal: 14,
// // //                             vertical: 8,
// // //                           ),
// // //                           shape: RoundedRectangleBorder(
// // //                             borderRadius: BorderRadius.circular(10),
// // //                           ),
// // //                         ),
// // //                         onPressed: () =>
// // //                             _handleJoinClass(context, nextClass),
// // //                         child: const Text(
// // //                           'Join',
// // //                           style: TextStyle(
// // //                             fontWeight: FontWeight.bold,
// // //                             fontSize: 12,
// // //                           ),
// // //                         ),
// // //                       ),
// // //                     ],
// // //                   ),
// // //                 )
// // //               else
// // //                 Container(
// // //                   padding: const EdgeInsets.all(16),
// // //                   decoration: BoxDecoration(
// // //                     color: AppColors.navyCard,
// // //                     borderRadius: BorderRadius.circular(16),
// // //                     border: Border.all(color: AppColors.borderDark),
// // //                   ),
// // //                   child: Row(
// // //                     children: [
// // //                       const Icon(
// // //                         Icons.calendar_today_rounded,
// // //                         color: Colors.white54,
// // //                         size: 22,
// // //                       ),
// // //                       const SizedBox(width: 12),
// // //                       const Expanded(
// // //                         child: Text(
// // //                           'No live class running right now. Tap to check schedule.',
// // //                           style: TextStyle(
// // //                             color: Colors.white70,
// // //                             fontSize: 12,
// // //                           ),
// // //                         ),
// // //                       ),
// // //                       TextButton(
// // //                         onPressed: () {
// // //                           Navigator.push(
// // //                             context,
// // //                             MaterialPageRoute(
// // //                               builder: (_) => const ClassesScreen(),
// // //                             ),
// // //                           );
// // //                         },
// // //                         child: const Text(
// // //                           'Schedule',
// // //                           style: TextStyle(
// // //                             color: AppColors.primary,
// // //                             fontSize: 12,
// // //                           ),
// // //                         ),
// // //                       ),
// // //                     ],
// // //                   ),
// // //                 ),
// // //               const SizedBox(height: 24),
// // //
// // //               // =========================================================
// // //               // 4. DAILY PRACTICE HABITS CHECKLIST (SYNCED TO API)
// // //               // =========================================================
// // //               Row(
// // //                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
// // //                 children: [
// // //                   const Text(
// // //                     'Daily Practice Habits',
// // //                     style: TextStyle(
// // //                       fontSize: 16,
// // //                       fontWeight: FontWeight.w800,
// // //                       color: Colors.white,
// // //                     ),
// // //                   ),
// // //                   Row(
// // //                     children: [
// // //                       Container(
// // //                         padding: const EdgeInsets.symmetric(
// // //                           horizontal: 8,
// // //                           vertical: 3,
// // //                         ),
// // //                         decoration: BoxDecoration(
// // //                           color: AppColors.accentGold
// // //                               .withValues(alpha: 0.15),
// // //                           borderRadius: BorderRadius.circular(6),
// // //                         ),
// // //                         child: const Text(
// // //                           '+50 XP Each',
// // //                           style: TextStyle(
// // //                             fontSize: 10.5,
// // //                             fontWeight: FontWeight.w900,
// // //                             color: AppColors.accentGold,
// // //                           ),
// // //                         ),
// // //                       ),
// // //                       const SizedBox(width: 8),
// // //                       InkWell(
// // //                         onTap: _isCompletingAllHabits
// // //                             ? null
// // //                             : () async {
// // //                           setState(
// // //                                 () => _isCompletingAllHabits = true,
// // //                           );
// // //                           final messenger =
// // //                           ScaffoldMessenger.of(context);
// // //                           try {
// // //                             final msg =
// // //                             await stats.completeAllHabits();
// // //                             if (!context.mounted) return;
// // //                             messenger.showSnackBar(
// // //                               SnackBar(
// // //                                 content: Text(
// // //                                   msg ??
// // //                                       '🎉 All habits completed! Streak synchronized.',
// // //                                 ),
// // //                                 backgroundColor: Colors.green,
// // //                               ),
// // //                             );
// // //                           } catch (e) {
// // //                             debugPrint('Complete all habits error: $e');
// // //                           } finally {
// // //                             if (mounted) {
// // //                               setState(
// // //                                     () => _isCompletingAllHabits = false,
// // //                               );
// // //                             }
// // //                           }
// // //                         },
// // //                         child: Text(
// // //                           'Check All',
// // //                           style: TextStyle(
// // //                             fontSize: 11.5,
// // //                             fontWeight: FontWeight.bold,
// // //                             color: _isCompletingAllHabits
// // //                                 ? Colors.grey
// // //                                 : AppColors.primary,
// // //                           ),
// // //                         ),
// // //                       ),
// // //                     ],
// // //                   ),
// // //                 ],
// // //               ),
// // //               const SizedBox(height: 4),
// // //               const Text(
// // //                 'Complete daily actions to preserve your practice streak and level up.',
// // //                 style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
// // //               ),
// // //               const SizedBox(height: 12),
// // //
// // //               if (habitCount == 0)
// // //                 Container(
// // //                   width: double.infinity,
// // //                   padding: const EdgeInsets.all(14),
// // //                   decoration: BoxDecoration(
// // //                     color: AppColors.navyCard,
// // //                     borderRadius: BorderRadius.circular(14),
// // //                     border: Border.all(color: AppColors.borderDark),
// // //                   ),
// // //                   child: const Text(
// // //                     'No daily habits available yet.',
// // //                     style: TextStyle(
// // //                       color: AppTheme.textMuted,
// // //                       fontSize: 12,
// // //                     ),
// // //                   ),
// // //                 )
// // //               else
// // //                 ListView.builder(
// // //                   shrinkWrap: true,
// // //                   physics: const NeverScrollableScrollPhysics(),
// // //                   itemCount: habitCount,
// // //                   itemBuilder: (context, index) {
// // //                     final isDone = index < stats.dailyHabits.length &&
// // //                         stats.dailyHabits[index];
// // //                     final isBusy = _togglingHabitIndices.contains(index);
// // //
// // //                     return Container(
// // //                       margin: const EdgeInsets.only(bottom: 8),
// // //                       decoration: BoxDecoration(
// // //                         color: isDone
// // //                             ? const Color(0xFF0F2520)
// // //                             : AppColors.navyCard,
// // //                         borderRadius: BorderRadius.circular(14),
// // //                         border: Border.all(
// // //                           color: isDone
// // //                               ? AppColors.accentGreen
// // //                               .withValues(alpha: 0.4)
// // //                               : AppColors.borderDark,
// // //                         ),
// // //                       ),
// // //                       child: CheckboxListTile(
// // //                         value: isDone,
// // //                         onChanged: isBusy
// // //                             ? null
// // //                             : (_) async {
// // //                           setState(
// // //                                 () => _togglingHabitIndices.add(index),
// // //                           );
// // //                           final messenger =
// // //                           ScaffoldMessenger.of(context);
// // //                           try {
// // //                             final res = await stats
// // //                                 .toggleHabitByIndex(index);
// // //                             if (res != null && context.mounted) {
// // //                               messenger.showSnackBar(
// // //                                 SnackBar(
// // //                                   content: Text(res),
// // //                                   backgroundColor: Colors.green,
// // //                                 ),
// // //                               );
// // //                             }
// // //                           } catch (e) {
// // //                             debugPrint('Toggle habit error: $e');
// // //                           } finally {
// // //                             if (mounted) {
// // //                               setState(
// // //                                     () => _togglingHabitIndices
// // //                                     .remove(index),
// // //                               );
// // //                             }
// // //                           }
// // //                         },
// // //                         activeColor: AppColors.accentGreen,
// // //                         checkColor: Colors.black,
// // //                         contentPadding: const EdgeInsets.symmetric(
// // //                           horizontal: 12,
// // //                           vertical: 2,
// // //                         ),
// // //                         title: Text(
// // //                           habitTitles[index],
// // //                           style: TextStyle(
// // //                             fontSize: 13,
// // //                             fontWeight: FontWeight.w600,
// // //                             decoration: isDone
// // //                                 ? TextDecoration.lineThrough
// // //                                 : null,
// // //                             color: isDone ? Colors.white60 : Colors.white,
// // //                           ),
// // //                         ),
// // //                       ),
// // //                     );
// // //                   },
// // //                 ),
// // //               const SizedBox(height: 24),
// // //
// // //               // =========================================================
// // //               // 5. ENROLLED COURSES CAROUSEL (REAL COURSES API)
// // //               // =========================================================
// // //               if (enrolledCourses.isNotEmpty) ...[
// // //                 Row(
// // //                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
// // //                   children: [
// // //                     const Text(
// // //                       'My Courses & Curriculum',
// // //                       style: TextStyle(
// // //                         fontSize: 16,
// // //                         fontWeight: FontWeight.w800,
// // //                         color: Colors.white,
// // //                       ),
// // //                     ),
// // //                     Text(
// // //                       '${enrolledCourses.length} Available',
// // //                       style: const TextStyle(
// // //                         fontSize: 11,
// // //                         color: AppTheme.textMuted,
// // //                       ),
// // //                     ),
// // //                   ],
// // //                 ),
// // //                 const SizedBox(height: 12),
// // //                 SizedBox(
// // //                   height: 210,
// // //                   child: ListView.separated(
// // //                     scrollDirection: Axis.horizontal,
// // //                     itemCount: enrolledCourses.length,
// // //                     separatorBuilder: (_, __) =>
// // //                     const SizedBox(width: 12),
// // //                     itemBuilder: (ctx, idx) {
// // //                       final course = enrolledCourses[idx];
// // //                       return _buildCourseCard(context, course);
// // //                     },
// // //                   ),
// // //                 ),
// // //                 const SizedBox(height: 28),
// // //               ],
// // //             ],
// // //           ),
// // //         ),
// // //       ),
// // //     );
// // //   }
// // //
// // //   Widget _buildShortcutTile({
// // //     required IconData icon,
// // //     required Color color,
// // //     required String title,
// // //     required String subtitle,
// // //     required VoidCallback onTap,
// // //   }) {
// // //     return GestureDetector(
// // //       onTap: onTap,
// // //       child: Container(
// // //         padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
// // //         decoration: BoxDecoration(
// // //           color: AppColors.navyCard,
// // //           borderRadius: BorderRadius.circular(16),
// // //           border: Border.all(color: AppColors.borderDark),
// // //         ),
// // //         child: Column(
// // //           children: [
// // //             Icon(icon, color: color, size: 22),
// // //             const SizedBox(height: 8),
// // //             Text(
// // //               title,
// // //               style: const TextStyle(
// // //                 fontSize: 10.5,
// // //                 fontWeight: FontWeight.w600,
// // //                 color: Colors.white70,
// // //               ),
// // //               maxLines: 1,
// // //               overflow: TextOverflow.ellipsis,
// // //             ),
// // //             const SizedBox(height: 2),
// // //             Text(
// // //               subtitle,
// // //               style: TextStyle(
// // //                 fontSize: 11.5,
// // //                 color: color,
// // //                 fontWeight: FontWeight.w900,
// // //               ),
// // //               maxLines: 1,
// // //               overflow: TextOverflow.ellipsis,
// // //             ),
// // //           ],
// // //         ),
// // //       ),
// // //     );
// // //   }
// // //
// // //   Widget _buildCourseCard(BuildContext context, Course course) {
// // //     final imgUrl = course.displayImageUrl;
// // //     return GestureDetector(
// // //       onTap: () {
// // //         Navigator.push(
// // //           context,
// // //           MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
// // //         );
// // //       },
// // //       child: Container(
// // //         width: 170,
// // //         decoration: BoxDecoration(
// // //           color: AppColors.navyCard,
// // //           borderRadius: BorderRadius.circular(16),
// // //           border: Border.all(color: AppColors.borderDark),
// // //         ),
// // //         clipBehavior: Clip.antiAlias,
// // //         child: Column(
// // //           crossAxisAlignment: CrossAxisAlignment.start,
// // //           children: [
// // //             Expanded(
// // //               child: Stack(
// // //                 fit: StackFit.expand,
// // //                 children: [
// // //                   if (imgUrl.isNotEmpty)
// // //                     Image.network(
// // //                       imgUrl,
// // //                       fit: BoxFit.cover,
// // //                       errorBuilder: (_, __, ___) => Container(
// // //                         color: AppColors.slate800,
// // //                         child: const Icon(
// // //                           Icons.art_track_rounded,
// // //                           color: Colors.white24,
// // //                           size: 36,
// // //                         ),
// // //                       ),
// // //                     )
// // //                   else
// // //                     Container(
// // //                       color: AppColors.slate800,
// // //                       child: const Icon(
// // //                         Icons.art_track_rounded,
// // //                         color: Colors.white24,
// // //                         size: 36,
// // //                       ),
// // //                     ),
// // //                   Positioned(
// // //                     top: 8,
// // //                     left: 8,
// // //                     child: Container(
// // //                       padding: const EdgeInsets.symmetric(
// // //                         horizontal: 6,
// // //                         vertical: 2,
// // //                       ),
// // //                       decoration: BoxDecoration(
// // //                         color: Colors.black.withValues(alpha: 0.7),
// // //                         borderRadius: BorderRadius.circular(6),
// // //                       ),
// // //                       child: Text(
// // //                         course.levelCode ?? 'L1',
// // //                         style: const TextStyle(
// // //                           fontSize: 9.5,
// // //                           color: Colors.amber,
// // //                           fontWeight: FontWeight.bold,
// // //                         ),
// // //                       ),
// // //                     ),
// // //                   ),
// // //                 ],
// // //               ),
// // //             ),
// // //             Padding(
// // //               padding: const EdgeInsets.all(10),
// // //               child: Column(
// // //                 crossAxisAlignment: CrossAxisAlignment.start,
// // //                 children: [
// // //                   Text(
// // //                     course.title,
// // //                     style: const TextStyle(
// // //                       fontWeight: FontWeight.bold,
// // //                       fontSize: 12,
// // //                       color: Colors.white,
// // //                     ),
// // //                     maxLines: 1,
// // //                     overflow: TextOverflow.ellipsis,
// // //                   ),
// // //                   const SizedBox(height: 4),
// // //                   Row(
// // //                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
// // //                     children: [
// // //                       Text(
// // //                         '${course.chapters.length} Modules',
// // //                         style: const TextStyle(
// // //                           fontSize: 10,
// // //                           color: AppTheme.textMuted,
// // //                         ),
// // //                       ),
// // //                       const Icon(
// // //                         Icons.play_circle_fill_rounded,
// // //                         size: 16,
// // //                         color: AppColors.primary,
// // //                       ),
// // //                     ],
// // //                   ),
// // //                 ],
// // //               ),
// // //             ),
// // //           ],
// // //         ),
// // //       ),
// // //     );
// // //   }
// // // }
// //
// //
// // import 'package:flutter/material.dart';
// // import 'package:provider/provider.dart';
// // import '../../core/api/api_client.dart';
// // import '../../core/api/endpoints.dart';
// // import '../../core/theme/app_colors.dart';
// // import '../../providers/auth_provider.dart';
// // import 'register_screen.dart';
// //
// // class LoginScreen extends StatefulWidget {
// //   const LoginScreen({super.key});
// //
// //   @override
// //   State<LoginScreen> createState() => _LoginScreenState();
// // }
// //
// // class _LoginScreenState extends State<LoginScreen> {
// //   final _emailController = TextEditingController();
// //   final _passwordController = TextEditingController();
// //   bool _obscurePassword = true;
// //
// //   // Website brand palette matching Ravishing Art Hub & the resin art background
// //
// //   @override
// //   void dispose() {
// //     _emailController.dispose();
// //     _passwordController.dispose();
// //     super.dispose();
// //   }
// //
// //   void _handleLogin() async {
// //     final email = _emailController.text.trim();
// //     final password = _passwordController.text;
// //
// //     if (email.isEmpty || password.isEmpty) {
// //       ScaffoldMessenger.of(context).showSnackBar(
// //         const SnackBar(content: Text('Please enter both email and password')),
// //       );
// //       return;
// //     }
// //
// //     final authProvider = Provider.of<AuthProvider>(context, listen: false);
// //     final success = await authProvider.login(email, password);
// //
// //     if (success && mounted) {
// //       if (Navigator.canPop(context)) {
// //         Navigator.pop(context);
// //       }
// //     } else if (mounted && authProvider.errorMessage != null) {
// //       ScaffoldMessenger.of(context).showSnackBar(
// //         SnackBar(
// //           content: Text(authProvider.errorMessage!),
// //           backgroundColor: Colors.redAccent,
// //         ),
// //       );
// //     }
// //   }
// //
// //   void _showServerConfigSheet() {
// //     final customController = TextEditingController(text: Endpoints.baseUrl);
// //     String testStatus = '';
// //     bool isTesting = false;
// //
// //     showModalBottomSheet(
// //       context: context,
// //       isScrollControlled: true,
// //       backgroundColor: Colors.transparent,
// //       builder: (ctx) => StatefulBuilder(
// //         builder: (context, setModalState) => Padding(
// //           padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
// //           child: Container(
// //             padding: const EdgeInsets.all(24),
// //             decoration: const BoxDecoration(
// //               color: Colors.white,
// //               borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
// //             ),
// //             child: Column(
// //               mainAxisSize: MainAxisSize.min,
// //               crossAxisAlignment: CrossAxisAlignment.start,
// //               children: [
// //                 Row(
// //                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //                   children: [
// //                     const Text(
// //                       'API Server Settings',
// //                       style: TextStyle(
// //                         fontSize: 18,
// //                         fontWeight: FontWeight.bold,
// //                         color: AppColors.espresso,
// //                       ),
// //                     ),
// //                     IconButton(
// //                       icon: const Icon(Icons.close_rounded, color: AppColors.cocoa),
// //                       onPressed: () => Navigator.pop(ctx),
// //                     ),
// //                   ],
// //                 ),
// //                 const SizedBox(height: 8),
// //                 const Text(
// //                   'Select your backend connection mode or enter your PC IP address:',
// //                   style: TextStyle(fontSize: 13, color: AppColors.cocoa),
// //                 ),
// //                 const SizedBox(height: 16),
// //                 Wrap(
// //                   spacing: 8,
// //                   runSpacing: 8,
// //                   children: [
// //                     ActionChip(
// //                       avatar: const Icon(Icons.usb, size: 16, color: AppColors.primary),
// //                       label: const Text('USB (localhost:5000)', style: TextStyle(fontSize: 12)),
// //                       backgroundColor: Endpoints.baseUrl.contains('localhost')
// //                           ? AppColors.primary.withOpacity(0.15)
// //                           : Colors.grey.shade100,
// //                       onPressed: () {
// //                         setModalState(() {
// //                           customController.text = 'http://localhost:5000/api';
// //                           testStatus = '';
// //                         });
// //                       },
// //                     ),
// //                     ActionChip(
// //                       avatar: const Icon(Icons.wifi, size: 16, color: Colors.blue),
// //                       label: const Text('Wi-Fi (192.168.1.3:5000)', style: TextStyle(fontSize: 12)),
// //                       backgroundColor: Endpoints.baseUrl.contains('192.168.1.3')
// //                           ? Colors.blue.withOpacity(0.15)
// //                           : Colors.grey.shade100,
// //                       onPressed: () {
// //                         setModalState(() {
// //                           customController.text = 'http://192.168.1.3:5000/api';
// //                           testStatus = '';
// //                         });
// //                       },
// //                     ),
// //                     ActionChip(
// //                       avatar: const Icon(Icons.cloud_done_rounded, size: 16, color: Colors.purple),
// //                       label: const Text('Live Production', style: TextStyle(fontSize: 12)),
// //                       onPressed: () {
// //                         setModalState(() {
// //                           customController.text = 'https://ravishingarthub.com/api';
// //                           testStatus = '';
// //                         });
// //                       },
// //                     ),
// //                   ],
// //                 ),
// //                 const SizedBox(height: 16),
// //                 TextField(
// //                   controller: customController,
// //                   decoration: InputDecoration(
// //                     labelText: 'Server Base URL',
// //                     prefixIcon: const Icon(Icons.link_rounded),
// //                     border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
// //                   ),
// //                 ),
// //                 if (testStatus.isNotEmpty) ...[
// //                   const SizedBox(height: 12),
// //                   Text(
// //                     testStatus,
// //                     style: TextStyle(
// //                       fontSize: 13,
// //                       fontWeight: FontWeight.w600,
// //                       color: testStatus.startsWith('✅') ? Colors.green : Colors.redAccent,
// //                     ),
// //                   ),
// //                 ],
// //                 const SizedBox(height: 20),
// //                 Row(
// //                   children: [
// //                     Expanded(
// //                       child: OutlinedButton.icon(
// //                         icon: isTesting
// //                             ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
// //                             : const Icon(Icons.network_check_rounded, size: 18),
// //                         label: const Text('Test Connection'),
// //                         onPressed: isTesting
// //                             ? null
// //                             : () async {
// //                           setModalState(() {
// //                             isTesting = true;
// //                             testStatus = 'Testing connection...';
// //                           });
// //                           final ok = await ApiClient.testConnection(customController.text.trim());
// //                           setModalState(() {
// //                             isTesting = false;
// //                             testStatus = ok
// //                                 ? '✅ Connected successfully! (Server alive)'
// //                                 : '❌ Cannot connect. Check Wi-Fi or ADB reverse.';
// //                           });
// //                         },
// //                       ),
// //                     ),
// //                     const SizedBox(width: 12),
// //                     Expanded(
// //                       child: ElevatedButton(
// //                         style: ElevatedButton.styleFrom(
// //                           backgroundColor: AppColors.primary,
// //                           foregroundColor: Colors.white,
// //                         ),
// //                         onPressed: () async {
// //                           final newUrl = customController.text.trim();
// //                           if (newUrl.isNotEmpty) {
// //                             await ApiClient.persistBaseUrl(newUrl);
// //                             if (mounted) {
// //                               setState(() {});
// //                               Navigator.pop(ctx);
// //                               ScaffoldMessenger.of(context).showSnackBar(
// //                                 SnackBar(
// //                                   content: Text('Server updated to: ${Endpoints.baseUrl}'),
// //                                   backgroundColor: Colors.green,
// //                                 ),
// //                               );
// //                             }
// //                           }
// //                         },
// //                         child: const Text('Save & Apply'),
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //               ],
// //             ),
// //           ),
// //         ),
// //       ),
// //     );
// //   }
// //
// //   void _showForgotPasswordModal() {
// //     final emailController =
// //     TextEditingController(text: _emailController.text.trim());
// //     final otpController = TextEditingController();
// //     final newPassController = TextEditingController();
// //     String? previewOtp;
// //     int step = 1; // 1: request, 2: verify
// //
// //     showModalBottomSheet(
// //       context: context,
// //       isScrollControlled: true,
// //       backgroundColor: Colors.transparent,
// //       builder: (ctx) => StatefulBuilder(
// //         builder: (context, setModalState) => Padding(
// //           padding:
// //           EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
// //           child: Container(
// //             padding: const EdgeInsets.all(24),
// //             decoration: const BoxDecoration(
// //               color: Colors.white,
// //               borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
// //             ),
// //             child: Column(
// //               mainAxisSize: MainAxisSize.min,
// //               crossAxisAlignment: CrossAxisAlignment.start,
// //               children: [
// //                 Row(
// //                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //                   children: [
// //                     Text(
// //                       step == 1
// //                           ? 'Forgot Password'
// //                           : 'Enter 6-Digit Reset Code',
// //                       style: const TextStyle(
// //                         color: AppColors.espresso,
// //                         fontSize: 18,
// //                         fontWeight: FontWeight.bold,
// //                       ),
// //                     ),
// //                     IconButton(
// //                       onPressed: () => Navigator.pop(ctx),
// //                       icon: const Icon(Icons.close, color: AppColors.primary),
// //                     ),
// //                   ],
// //                 ),
// //                 const SizedBox(height: 8),
// //                 Text(
// //                   step == 1
// //                       ? 'Enter your registered email address to receive a 6-digit password reset code.'
// //                       : 'We sent a verification code to ${emailController.text.trim()}. Enter it below with your new password.',
// //                   style: const TextStyle(color: AppColors.cocoa, fontSize: 13),
// //                 ),
// //                 const SizedBox(height: 18),
// //                 if (step == 1) ...[
// //                   TextField(
// //                     controller: emailController,
// //                     keyboardType: TextInputType.emailAddress,
// //                     cursorColor: AppColors.primary,
// //                     style: const TextStyle(color: AppColors.espresso),
// //                     decoration: InputDecoration(
// //                       filled: true,
// //                       fillColor: Colors.white,
// //                       labelText: 'Email Address',
// //                       labelStyle: const TextStyle(color: AppColors.cocoa),
// //                       border: OutlineInputBorder(
// //                         borderRadius: BorderRadius.circular(16),
// //                         borderSide: const BorderSide(color: AppColors.accentRose),
// //                       ),
// //                       enabledBorder: OutlineInputBorder(
// //                         borderRadius: BorderRadius.circular(16),
// //                         borderSide: const BorderSide(color: AppColors.accentRose),
// //                       ),
// //                       focusedBorder: OutlineInputBorder(
// //                         borderRadius: BorderRadius.circular(16),
// //                         borderSide:
// //                         const BorderSide(color: AppColors.primary, width: 1.5),
// //                       ),
// //                     ),
// //                   ),
// //                   const SizedBox(height: 20),
// //                   SizedBox(
// //                     width: double.infinity,
// //                     height: 48,
// //                     child: ElevatedButton(
// //                       onPressed: () async {
// //                         final email = emailController.text.trim();
// //                         if (email.isEmpty) return;
// //                         final res = await context
// //                             .read<AuthProvider>()
// //                             .requestPasswordReset(email);
// //                         if (res['success'] == true) {
// //                           setModalState(() {
// //                             step = 2;
// //                             previewOtp = res['previewOtp'];
// //                           });
// //                         } else {
// //                           ScaffoldMessenger.of(context).showSnackBar(
// //                             SnackBar(
// //                               content: Text(res['message'] ?? 'Failed to send OTP'),
// //                               backgroundColor: Colors.redAccent,
// //                             ),
// //                           );
// //                         }
// //                       },
// //                       style: ElevatedButton.styleFrom(
// //                         backgroundColor: AppColors.primary,
// //                         foregroundColor: Colors.white,
// //                         shape: RoundedRectangleBorder(
// //                           borderRadius: BorderRadius.circular(16),
// //                         ),
// //                       ),
// //                       child: const Text(
// //                         'Send Reset Code',
// //                         style: TextStyle(
// //                             fontWeight: FontWeight.bold, fontSize: 15),
// //                       ),
// //                     ),
// //                   ),
// //                 ] else ...[
// //                   if (previewOtp != null)
// //                     Container(
// //                       margin: const EdgeInsets.only(bottom: 12),
// //                       padding: const EdgeInsets.all(10),
// //                       decoration: BoxDecoration(
// //                         color: Colors.green.withOpacity(0.12),
// //                         borderRadius: BorderRadius.circular(10),
// //                       ),
// //                       child: Text(
// //                         'Demo OTP: $previewOtp',
// //                         style: const TextStyle(
// //                           color: Colors.green,
// //                           fontWeight: FontWeight.bold,
// //                         ),
// //                       ),
// //                     ),
// //                   TextField(
// //                     controller: otpController,
// //                     keyboardType: TextInputType.number,
// //                     cursorColor: AppColors.primary,
// //                     style: const TextStyle(color: AppColors.espresso),
// //                     decoration: InputDecoration(
// //                       filled: true,
// //                       fillColor: Colors.white,
// //                       labelText: '6-Digit Code',
// //                       labelStyle: const TextStyle(color: AppColors.cocoa),
// //                       border: OutlineInputBorder(
// //                         borderRadius: BorderRadius.circular(16),
// //                         borderSide: const BorderSide(color: AppColors.accentRose),
// //                       ),
// //                       enabledBorder: OutlineInputBorder(
// //                         borderRadius: BorderRadius.circular(16),
// //                         borderSide: const BorderSide(color: AppColors.accentRose),
// //                       ),
// //                       focusedBorder: OutlineInputBorder(
// //                         borderRadius: BorderRadius.circular(16),
// //                         borderSide:
// //                         const BorderSide(color: AppColors.primary, width: 1.5),
// //                       ),
// //                     ),
// //                   ),
// //                   const SizedBox(height: 12),
// //                   TextField(
// //                     controller: newPassController,
// //                     obscureText: true,
// //                     cursorColor: AppColors.primary,
// //                     style: const TextStyle(color: AppColors.espresso),
// //                     decoration: InputDecoration(
// //                       filled: true,
// //                       fillColor: Colors.white,
// //                       labelText: 'New Password (min 8 characters)',
// //                       labelStyle: const TextStyle(color: AppColors.cocoa),
// //                       border: OutlineInputBorder(
// //                         borderRadius: BorderRadius.circular(16),
// //                         borderSide: const BorderSide(color: AppColors.accentRose),
// //                       ),
// //                       enabledBorder: OutlineInputBorder(
// //                         borderRadius: BorderRadius.circular(16),
// //                         borderSide: const BorderSide(color: AppColors.accentRose),
// //                       ),
// //                       focusedBorder: OutlineInputBorder(
// //                         borderRadius: BorderRadius.circular(16),
// //                         borderSide:
// //                         const BorderSide(color: AppColors.primary, width: 1.5),
// //                       ),
// //                     ),
// //                   ),
// //                   const SizedBox(height: 20),
// //                   SizedBox(
// //                     width: double.infinity,
// //                     height: 48,
// //                     child: ElevatedButton(
// //                       onPressed: () async {
// //                         final otp = otpController.text.trim();
// //                         final newPass = newPassController.text;
// //                         if (otp.isEmpty || newPass.length < 8) {
// //                           ScaffoldMessenger.of(context).showSnackBar(
// //                             const SnackBar(
// //                               content:
// //                               Text('Password must be at least 8 characters'),
// //                               backgroundColor: Colors.redAccent,
// //                             ),
// //                           );
// //                           return;
// //                         }
// //
// //                         final res = await context
// //                             .read<AuthProvider>()
// //                             .verifyResetPassword(
// //                           email: emailController.text.trim(),
// //                           otp: otp,
// //                           newPassword: newPass,
// //                         );
// //
// //                         if (res['success'] == true) {
// //                           Navigator.pop(ctx);
// //                           ScaffoldMessenger.of(context).showSnackBar(
// //                             const SnackBar(
// //                               content: Text(
// //                                   'Password reset successfully! Please log in.'),
// //                               backgroundColor: Colors.green,
// //                             ),
// //                           );
// //                         } else {
// //                           ScaffoldMessenger.of(context).showSnackBar(
// //                             SnackBar(
// //                               content: Text(res['message'] ?? 'Reset failed'),
// //                               backgroundColor: Colors.redAccent,
// //                             ),
// //                           );
// //                         }
// //                       },
// //                       style: ElevatedButton.styleFrom(
// //                         backgroundColor: AppColors.primary,
// //                         foregroundColor: Colors.white,
// //                         shape: RoundedRectangleBorder(
// //                           borderRadius: BorderRadius.circular(16),
// //                         ),
// //                       ),
// //                       child: const Text(
// //                         'Confirm New Password',
// //                         style: TextStyle(
// //                             fontWeight: FontWeight.bold, fontSize: 15),
// //                       ),
// //                     ),
// //                   ),
// //                 ],
// //               ],
// //             ),
// //           ),
// //         ),
// //       ),
// //     );
// //   }
// //
// //   Widget _buildSocialButton({
// //     required VoidCallback onTap,
// //     required Widget child,
// //   }) {
// //     return GestureDetector(
// //       onTap: onTap,
// //       child: Container(
// //         width: 76,
// //         height: 50,
// //         decoration: BoxDecoration(
// //           color: Colors.white,
// //           borderRadius: BorderRadius.circular(25),
// //           border: Border.all(color: AppColors.borderLight, width: 1.2),
// //           boxShadow: [
// //             BoxShadow(
// //               color: AppColors.primary.withOpacity(0.08),
// //               blurRadius: 12,
// //               offset: const Offset(0, 4),
// //             ),
// //           ],
// //         ),
// //         child: Center(child: child),
// //       ),
// //     );
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     final auth = Provider.of<AuthProvider>(context);
// //
// //     return Scaffold(
// //       // Prevents the background wallpaper from shifting or jumping when keyboard opens
// //       resizeToAvoidBottomInset: false,
// //       body: Stack(
// //         fit: StackFit.expand,
// //         children: [
// //           // Background resin art image
// //           Positioned.fill(
// //             child: Image.asset(
// //               'assets/images/background_images/login_bg.png',
// //               fit: BoxFit.cover,
// //               errorBuilder: (_, __, ___) => Image.asset(
// //                 'assets/images/background_images/login_bg.jpg',
// //                 fit: BoxFit.cover,
// //                 errorBuilder: (_, __, ___) => Image.asset(
// //                   'assets/images/login_bg.jpg',
// //                   fit: BoxFit.cover,
// //                   errorBuilder: (_, __, ___) => Container(
// //                     color: AppColors.accentPeach,
// //                   ),
// //                 ),
// //               ),
// //             ),
// //           ),
// //
// //           // Delicate warm tint so the artwork is fully visible while maintaining high contrast
// //           Positioned.fill(
// //             child: Container(
// //               decoration: BoxDecoration(
// //                 gradient: LinearGradient(
// //                   begin: Alignment.topCenter,
// //                   end: Alignment.bottomCenter,
// //                   colors: [
// //                     AppColors.accentPeach.withOpacity(0.15),
// //                     AppColors.accentPeach.withOpacity(0.05),
// //                     AppColors.accentPeach.withOpacity(0.20),
// //                   ],
// //                 ),
// //               ),
// //             ),
// //           ),
// //
// //           // Server connection settings pill
// //           Positioned(
// //             top: MediaQuery.of(context).padding.top + 8,
// //             right: 16,
// //             child: GestureDetector(
// //               onTap: _showServerConfigSheet,
// //               child: Container(
// //                 padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
// //                 decoration: BoxDecoration(
// //                   color: Colors.white.withOpacity(0.92),
// //                   borderRadius: BorderRadius.circular(20),
// //                   boxShadow: [
// //                     BoxShadow(
// //                       color: Colors.black.withOpacity(0.08),
// //                       blurRadius: 6,
// //                       offset: const Offset(0, 2),
// //                     ),
// //                   ],
// //                   border: Border.all(color: AppColors.borderLight),
// //                 ),
// //                 child: Row(
// //                   mainAxisSize: MainAxisSize.min,
// //                   children: [
// //                     Icon(
// //                       Endpoints.baseUrl.contains('192.168')
// //                           ? Icons.wifi
// //                           : (Endpoints.baseUrl.contains('localhost') ? Icons.usb : Icons.cloud),
// //                       size: 13,
// //                       color: AppColors.primary,
// //                     ),
// //                     const SizedBox(width: 4),
// //                     Text(
// //                       Endpoints.baseUrl.replaceAll('http://', '').replaceAll('https://', '').replaceAll('/api', ''),
// //                       style: const TextStyle(
// //                         fontSize: 10.5,
// //                         fontWeight: FontWeight.w700,
// //                         color: AppColors.espresso,
// //                       ),
// //                     ),
// //                     const SizedBox(width: 3),
// //                     const Icon(Icons.settings, size: 11, color: AppColors.cocoa),
// //                   ],
// //                 ),
// //               ),
// //             ),
// //           ),
// //
// //           // Main interactive content
// //           SafeArea(
// //             child: Center(
// //               child: SingleChildScrollView(
// //                 padding:
// //                 const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
// //                 child: Column(
// //                   crossAxisAlignment: CrossAxisAlignment.stretch,
// //                   children: [
// //                     // Top Logo
// //                     Center(
// //                       child: Image.asset(
// //                         'assets/images/logo/logo-transparent.png',
// //                         height: 95,
// //                         fit: BoxFit.contain,
// //                         errorBuilder: (_, __, ___) => Image.asset(
// //                           'assets/images/logo/logo-transparent.png',
// //                           height: 95,
// //                           fit: BoxFit.contain,
// //                         ),
// //                       ),
// //                     ),
// //                     const SizedBox(height: 6),
// //                     const Text(
// //                       'Student Portal & Masterclass Academy',
// //                       textAlign: TextAlign.center,
// //                       style: TextStyle(
// //                         fontSize: 13,
// //                         fontWeight: FontWeight.w600,
// //                         color: AppColors.cocoa,
// //                         letterSpacing: 0.3,
// //                       ),
// //                     ),
// //                     const SizedBox(height: 24),
// //
// //                     // Pill Tab Switcher: [ Login | Sign Up ]
// //                     Container(
// //                       height: 50,
// //                       padding: const EdgeInsets.all(4),
// //                       decoration: BoxDecoration(
// //                         color: Colors.white.withOpacity(0.85),
// //                         borderRadius: BorderRadius.circular(30),
// //                         boxShadow: [
// //                           BoxShadow(
// //                             color: AppColors.primary.withOpacity(0.10),
// //                             blurRadius: 12,
// //                             offset: const Offset(0, 3),
// //                           ),
// //                         ],
// //                       ),
// //                       child: Row(
// //                         children: [
// //                           // Login tab (Active)
// //                           Expanded(
// //                             child: Container(
// //                               alignment: Alignment.center,
// //                               decoration: BoxDecoration(
// //                                 gradient: const LinearGradient(
// //                                   colors: [AppColors.primary, AppColors.terracotta],
// //                                   begin: Alignment.topLeft,
// //                                   end: Alignment.bottomRight,
// //                                 ),
// //                                 borderRadius: BorderRadius.circular(26),
// //                                 boxShadow: [
// //                                   BoxShadow(
// //                                     color: AppColors.primary.withOpacity(0.35),
// //                                     blurRadius: 8,
// //                                     offset: const Offset(0, 2),
// //                                   ),
// //                                 ],
// //                               ),
// //                               child: const Text(
// //                                 'Login',
// //                                 style: TextStyle(
// //                                   color: Colors.white,
// //                                   fontWeight: FontWeight.bold,
// //                                   fontSize: 14,
// //                                 ),
// //                               ),
// //                             ),
// //                           ),
// //                           // Sign Up tab (Navigates to register)
// //                           Expanded(
// //                             child: GestureDetector(
// //                               onTap: () {
// //                                 Navigator.push(
// //                                   context,
// //                                   MaterialPageRoute(
// //                                       builder: (_) => const RegisterScreen()),
// //                                 );
// //                               },
// //                               child: Container(
// //                                 color: Colors.transparent,
// //                                 alignment: Alignment.center,
// //                                 child: const Text(
// //                                   'Sign Up',
// //                                   style: TextStyle(
// //                                     color: AppColors.cocoa,
// //                                     fontWeight: FontWeight.w600,
// //                                     fontSize: 14,
// //                                   ),
// //                                 ),
// //                               ),
// //                             ),
// //                           ),
// //                         ],
// //                       ),
// //                     ),
// //                     const SizedBox(height: 22),
// //
// //                     // Email or Mobile Number field (Pill shaped clean white card)
// //                     Container(
// //                       clipBehavior: Clip.antiAlias,
// //                       decoration: BoxDecoration(
// //                         color: Colors.white,
// //                         borderRadius: BorderRadius.circular(30),
// //                         border: Border.all(color: AppColors.borderLight, width: 1.2),
// //                         boxShadow: [
// //                           BoxShadow(
// //                             color: AppColors.primary.withOpacity(0.08),
// //                             blurRadius: 16,
// //                             offset: const Offset(0, 4),
// //                           ),
// //                         ],
// //                       ),
// //                       child: TextField(
// //                         controller: _emailController,
// //                         keyboardType: TextInputType.emailAddress,
// //                         cursorColor: AppColors.primary,
// //                         style: const TextStyle(
// //                           color: AppColors.espresso,
// //                           fontSize: 14,
// //                           fontWeight: FontWeight.w500,
// //                         ),
// //                         decoration: InputDecoration(
// //                           filled: true,
// //                           fillColor: Colors.white,
// //                           border: OutlineInputBorder(
// //                             borderRadius: BorderRadius.circular(30),
// //                             borderSide: BorderSide.none,
// //                           ),
// //                           enabledBorder: OutlineInputBorder(
// //                             borderRadius: BorderRadius.circular(30),
// //                             borderSide: BorderSide.none,
// //                           ),
// //                           focusedBorder: OutlineInputBorder(
// //                             borderRadius: BorderRadius.circular(30),
// //                             borderSide: BorderSide.none,
// //                           ),
// //                           contentPadding: const EdgeInsets.symmetric(
// //                               horizontal: 20, vertical: 16),
// //                           prefixIcon: const Icon(
// //                             Icons.mail_outline_rounded,
// //                             color: AppColors.cocoa,
// //                             size: 20,
// //                           ),
// //                           hintText: 'Email or Mobile Number',
// //                           hintStyle: TextStyle(
// //                             color: AppColors.cocoa.withOpacity(0.7),
// //                             fontSize: 14,
// //                           ),
// //                         ),
// //                       ),
// //                     ),
// //                     const SizedBox(height: 14),
// //
// //                     // Password field (Pill shaped clean white card)
// //                     Container(
// //                       clipBehavior: Clip.antiAlias,
// //                       decoration: BoxDecoration(
// //                         color: Colors.white,
// //                         borderRadius: BorderRadius.circular(30),
// //                         border: Border.all(color: AppColors.borderLight, width: 1.2),
// //                         boxShadow: [
// //                           BoxShadow(
// //                             color: AppColors.primary.withOpacity(0.08),
// //                             blurRadius: 16,
// //                             offset: const Offset(0, 4),
// //                           ),
// //                         ],
// //                       ),
// //                       child: TextField(
// //                         controller: _passwordController,
// //                         obscureText: _obscurePassword,
// //                         cursorColor: AppColors.primary,
// //                         style: const TextStyle(
// //                           color: AppColors.espresso,
// //                           fontSize: 14,
// //                           fontWeight: FontWeight.w500,
// //                         ),
// //                         decoration: InputDecoration(
// //                           filled: true,
// //                           fillColor: Colors.white,
// //                           border: OutlineInputBorder(
// //                             borderRadius: BorderRadius.circular(30),
// //                             borderSide: BorderSide.none,
// //                           ),
// //                           enabledBorder: OutlineInputBorder(
// //                             borderRadius: BorderRadius.circular(30),
// //                             borderSide: BorderSide.none,
// //                           ),
// //                           focusedBorder: OutlineInputBorder(
// //                             borderRadius: BorderRadius.circular(30),
// //                             borderSide: BorderSide.none,
// //                           ),
// //                           contentPadding: const EdgeInsets.symmetric(
// //                               horizontal: 20, vertical: 16),
// //                           prefixIcon: const Icon(
// //                             Icons.lock_outline_rounded,
// //                             color: AppColors.cocoa,
// //                             size: 20,
// //                           ),
// //                           hintText: 'Password',
// //                           hintStyle: TextStyle(
// //                             color: AppColors.cocoa.withOpacity(0.7),
// //                             fontSize: 14,
// //                           ),
// //                           suffixIcon: IconButton(
// //                             icon: Icon(
// //                               _obscurePassword
// //                                   ? Icons.visibility_off_outlined
// //                                   : Icons.visibility_outlined,
// //                               color: AppColors.cocoa,
// //                               size: 20,
// //                             ),
// //                             onPressed: () => setState(
// //                                     () => _obscurePassword = !_obscurePassword),
// //                           ),
// //                         ),
// //                       ),
// //                     ),
// //                     const SizedBox(height: 12),
// //
// //                     // Forgot Password link
// //                     Align(
// //                       alignment: Alignment.centerRight,
// //                       child: GestureDetector(
// //                         onTap: _showForgotPasswordModal,
// //                         child: const Text(
// //                           'Forgot Password?',
// //                           style: TextStyle(
// //                             color: AppColors.primary,
// //                             fontSize: 13,
// //                             fontWeight: FontWeight.w700,
// //                           ),
// //                         ),
// //                       ),
// //                     ),
// //                     const SizedBox(height: 22),
// //
// //                     // Main Action Button (Pill button with amber/mahogany gradient)
// //                     Container(
// //                       height: 52,
// //                       decoration: BoxDecoration(
// //                         gradient: const LinearGradient(
// //                           colors: [AppColors.primary, AppColors.terracotta],
// //                           begin: Alignment.centerLeft,
// //                           end: Alignment.centerRight,
// //                         ),
// //                         borderRadius: BorderRadius.circular(30),
// //                         boxShadow: [
// //                           BoxShadow(
// //                             color: AppColors.primary.withOpacity(0.38),
// //                             blurRadius: 16,
// //                             offset: const Offset(0, 6),
// //                           ),
// //                         ],
// //                       ),
// //                       child: ElevatedButton(
// //                         onPressed: auth.isLoading ? null : _handleLogin,
// //                         style: ElevatedButton.styleFrom(
// //                           backgroundColor: Colors.transparent,
// //                           shadowColor: Colors.transparent,
// //                           shape: RoundedRectangleBorder(
// //                             borderRadius: BorderRadius.circular(30),
// //                           ),
// //                         ),
// //                         child: auth.isLoading
// //                             ? const SizedBox(
// //                           height: 22,
// //                           width: 22,
// //                           child: CircularProgressIndicator(
// //                             strokeWidth: 2.2,
// //                             color: Colors.white,
// //                           ),
// //                         )
// //                             : const Text(
// //                           'Login',
// //                           style: TextStyle(
// //                             color: Colors.white,
// //                             fontWeight: FontWeight.bold,
// //                             fontSize: 16,
// //                             letterSpacing: 0.3,
// //                           ),
// //                         ),
// //                       ),
// //                     ),
// //                     const SizedBox(height: 26),
// //
// //                     // "Or continue with" divider
// //                     Row(
// //                       children: [
// //                         const Expanded(
// //                           child: Divider(
// //                             color: AppColors.borderWarm,
// //                             thickness: 1,
// //                           ),
// //                         ),
// //                         Padding(
// //                           padding: const EdgeInsets.symmetric(horizontal: 14),
// //                           child: Text(
// //                             'Or continue with',
// //                             style: TextStyle(
// //                               color: AppColors.cocoa.withOpacity(0.85),
// //                               fontSize: 12,
// //                               fontWeight: FontWeight.w600,
// //                             ),
// //                           ),
// //                         ),
// //                         const Expanded(
// //                           child: Divider(
// //                             color: AppColors.borderWarm,
// //                             thickness: 1,
// //                           ),
// //                         ),
// //                       ],
// //                     ),
// //                     const SizedBox(height: 20),
// //
// //                     // Social login cards: Google & Apple
// //                     Row(
// //                       mainAxisAlignment: MainAxisAlignment.center,
// //                       children: [
// //                         _buildSocialButton(
// //                           onTap: () {
// //                             ScaffoldMessenger.of(context).showSnackBar(
// //                               const SnackBar(
// //                                 content: Text('Google Sign-In is coming soon'),
// //                               ),
// //                             );
// //                           },
// //                           child: const _GoogleIcon(size: 22),
// //                         ),
// //                         const SizedBox(width: 20),
// //                         _buildSocialButton(
// //                           onTap: () {
// //                             ScaffoldMessenger.of(context).showSnackBar(
// //                               const SnackBar(
// //                                 content: Text('Apple Sign-In is coming soon'),
// //                               ),
// //                             );
// //                           },
// //                           child: const Icon(
// //                             Icons.apple,
// //                             color: Colors.black,
// //                             size: 28,
// //                           ),
// //                         ),
// //                       ],
// //                     ),
// //                     const SizedBox(height: 26),
// //
// //                     // Don't have an account? Sign Up
// //                     Row(
// //                       mainAxisAlignment: MainAxisAlignment.center,
// //                       children: [
// //                         const Text(
// //                           "Don't have an account? ",
// //                           style: TextStyle(
// //                             color: AppColors.espresso,
// //                             fontSize: 14,
// //                             fontWeight: FontWeight.w500,
// //                           ),
// //                         ),
// //                         GestureDetector(
// //                           onTap: () {
// //                             Navigator.push(
// //                               context,
// //                               MaterialPageRoute(
// //                                   builder: (_) => const RegisterScreen()),
// //                             );
// //                           },
// //                           child: const Text(
// //                             'Sign Up',
// //                             style: TextStyle(
// //                               color: AppColors.primary,
// //                               fontWeight: FontWeight.bold,
// //                               fontSize: 14,
// //                             ),
// //                           ),
// //                         ),
// //                       ],
// //                     ),
// //                   ],
// //                 ),
// //               ),
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }
// //
// // // Crisp, self-contained 4-color Google G logo icon
// // class _GoogleIcon extends StatelessWidget {
// //   const _GoogleIcon({this.size = 22});
// //   final double size;
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return CustomPaint(
// //       size: Size(size, size),
// //       painter: _GoogleLogoPainter(),
// //     );
// //   }
// // }
// //
// // class _GoogleLogoPainter extends CustomPainter {
// //   @override
// //   void paint(Canvas canvas, Size size) {
// //     final double w = size.width;
// //     final double h = size.height;
// //     final center = Offset(w / 2, h / 2);
// //     final radius = w / 2;
// //     final strokeWidth = w * 0.22;
// //
// //     final rect =
// //     Rect.fromCircle(center: center, radius: radius - strokeWidth / 2);
// //
// //     final paintBlue = Paint()
// //       ..color = AppColors.googleBlue
// //       ..style = PaintingStyle.stroke
// //       ..strokeWidth = strokeWidth
// //       ..strokeCap = StrokeCap.butt;
// //
// //     final paintGreen = Paint()
// //       ..color = AppColors.googleGreen
// //       ..style = PaintingStyle.stroke
// //       ..strokeWidth = strokeWidth
// //       ..strokeCap = StrokeCap.butt;
// //
// //     final paintYellow = Paint()
// //       ..color = AppColors.googleYellow
// //       ..style = PaintingStyle.stroke
// //       ..strokeWidth = strokeWidth
// //       ..strokeCap = StrokeCap.butt;
// //
// //     final paintRed = Paint()
// //       ..color = AppColors.googleRed
// //       ..style = PaintingStyle.stroke
// //       ..strokeWidth = strokeWidth
// //       ..strokeCap = StrokeCap.butt;
// //
// //     // Top arc (Red)
// //     canvas.drawArc(rect, 3.4, 1.8, false, paintRed);
// //     // Left arc (Yellow)
// //     canvas.drawArc(rect, 2.35, 1.15, false, paintYellow);
// //     // Bottom arc (Green)
// //     canvas.drawArc(rect, 0.75, 1.65, false, paintGreen);
// //     // Right arc (Blue)
// //     canvas.drawArc(rect, -0.75, 1.55, false, paintBlue);
// //
// //     // Blue horizontal bar
// //     final barPaint = Paint()
// //       ..color = AppColors.googleBlue
// //       ..style = PaintingStyle.fill;
// //     final barRect = Rect.fromLTWH(w * 0.44, h * 0.39, w * 0.52, strokeWidth);
// //     canvas.drawRRect(
// //         RRect.fromRectAndRadius(barRect, const Radius.circular(2)), barPaint);
// //   }
// //
// //   @override
// //   bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
// // }
// //
//
//
// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import '../../core/theme/app_theme.dart';
// import '../../providers/auth_provider.dart';
//
// class RegisterScreen extends StatefulWidget {
//   const RegisterScreen({super.key});
//
//   @override
//   State<RegisterScreen> createState() => _RegisterScreenState();
// }
//
// class _RegisterScreenState extends State<RegisterScreen> {
//   final _nameController = TextEditingController();
//   final _emailController = TextEditingController();
//   final _phoneController = TextEditingController();
//   final _cityController = TextEditingController();
//   final _passwordController = TextEditingController();
//   bool _obscurePassword = true;
//
//   @override
//   void dispose() {
//     _nameController.dispose();
//     _emailController.dispose();
//     _phoneController.dispose();
//     _cityController.dispose();
//     _passwordController.dispose();
//     super.dispose();
//   }
//
//   void _handleRegister() async {
//     final name = _nameController.text.trim();
//     final email = _emailController.text.trim();
//     final password = _passwordController.text;
//     final phone = _phoneController.text.trim();
//     final city = _cityController.text.trim();
//
//     if (name.isEmpty || email.isEmpty || password.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: const Text('Please fill all required fields (*)'),
//           backgroundColor: AppColors.error,
//           behavior: SnackBarBehavior.floating,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//         ),
//       );
//       return;
//     }
//
//     final authProvider = Provider.of<AuthProvider>(context, listen: false);
//     final success = await authProvider.register(
//       name: name,
//       email: email,
//       password: password,
//       phone: phone,
//       city: city,
//     );
//
//     if (success && mounted) {
//       if (Navigator.canPop(context)) {
//         Navigator.pop(context);
//       }
//     } else if (mounted && authProvider.errorMessage != null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(authProvider.errorMessage!),
//           backgroundColor: AppColors.error,
//           behavior: SnackBarBehavior.floating,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//         ),
//       );
//     }
//   }
//
//   InputDecoration _buildInputDecoration({
//     required String hintText,
//     required IconData icon,
//     Widget? suffixIcon,
//   }) {
//     return InputDecoration(
//       hintText: hintText,
//       hintStyle: const TextStyle(color: AppColors.textPlaceholder, fontSize: 13.5),
//       filled: true,
//       fillColor: AppColors.inputBg,
//       prefixIcon: Icon(icon, size: 19, color: AppColors.textMuted),
//       suffixIcon: suffixIcon,
//       contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
//       border: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(14),
//         borderSide: const BorderSide(color: AppColors.inputBorder, width: 1.2),
//       ),
//       enabledBorder: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(14),
//         borderSide: const BorderSide(color: AppColors.inputBorder, width: 1.2),
//       ),
//       focusedBorder: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(14),
//         borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
//       ),
//     );
//   }
//
//   Widget _buildFieldLabel(String label) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 6),
//       child: Text(
//         label,
//         style: const TextStyle(
//           color: AppColors.textBody,
//           fontWeight: FontWeight.w700,
//           fontSize: 13,
//         ),
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final auth = Provider.of<AuthProvider>(context);
//
//     return Scaffold(
//       backgroundColor: AppColors.cream,
//       appBar: AppBar(
//         backgroundColor: AppColors.cream,
//         elevation: 0,
//         scrolledUnderElevation: 0,
//         leading: IconButton(
//           onPressed: () => Navigator.maybePop(context),
//           icon: Container(
//             padding: const EdgeInsets.all(6),
//             decoration: BoxDecoration(
//               color: AppColors.cardSurface,
//               borderRadius: BorderRadius.circular(10),
//               border: Border.all(color: AppColors.border),
//             ),
//             child: const Icon(
//               Icons.arrow_back_rounded,
//               color: AppColors.textPrimary,
//               size: 18,
//             ),
//           ),
//         ),
//         title: const Text(
//           'Student Registration',
//           style: TextStyle(
//             fontFamily: AppTheme.fontDisplay,
//             color: AppColors.textPrimary,
//             fontSize: 18,
//             fontWeight: FontWeight.w900,
//           ),
//         ),
//       ),
//       body: SafeArea(
//         child: SingleChildScrollView(
//           physics: const BouncingScrollPhysics(),
//           padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.stretch,
//             children: [
//               // Editorial Header
//               Row(
//                 children: [
//                   Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 10,
//                       vertical: 5,
//                     ),
//                     decoration: BoxDecoration(
//                       color: AppColors.accentPeach,
//                       borderRadius: BorderRadius.circular(999),
//                       border: Border.all(color: AppColors.badgeBorder),
//                     ),
//                     child: const Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Icon(
//                           Icons.auto_awesome_rounded,
//                           size: 13,
//                           color: AppColors.terracottaDark,
//                         ),
//                         SizedBox(width: 5),
//                         Text(
//                           'NEW ARTPRENEUR ACCOUNT',
//                           style: TextStyle(
//                             color: AppColors.terracottaDark,
//                             fontSize: 10,
//                             fontWeight: FontWeight.w900,
//                             letterSpacing: 0.6,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 12),
//               const Text(
//                 'Join the Academy',
//                 style: TextStyle(
//                   fontFamily: AppTheme.fontDisplay,
//                   color: AppColors.textPrimary,
//                   fontSize: 26,
//                   fontWeight: FontWeight.w900,
//                   letterSpacing: -0.4,
//                 ),
//               ),
//               const SizedBox(height: 6),
//               const Text(
//                 'Start your resin art learning journey, build your portfolio, and earn certification.',
//                 style: TextStyle(
//                   color: AppColors.textSecondary,
//                   fontSize: 13.5,
//                   height: 1.45,
//                 ),
//               ),
//               const SizedBox(height: 20),
//
//               // Main Registration Card
//               Container(
//                 padding: const EdgeInsets.all(20),
//                 decoration: BoxDecoration(
//                   color: AppColors.cardSurface,
//                   borderRadius: BorderRadius.circular(24),
//                   border: Border.all(color: AppColors.border, width: 1.2),
//                   boxShadow: AppColors.cardShadow,
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.stretch,
//                   children: [
//                     _buildFieldLabel('Full Name *'),
//                     TextField(
//                       controller: _nameController,
//                       textCapitalization: TextCapitalization.words,
//                       style: const TextStyle(
//                         color: AppColors.textPrimary,
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                       ),
//                       decoration: _buildInputDecoration(
//                         hintText: 'Sneha Patel',
//                         icon: Icons.person_outline_rounded,
//                       ),
//                     ),
//                     const SizedBox(height: 16),
//
//                     _buildFieldLabel('Email Address *'),
//                     TextField(
//                       controller: _emailController,
//                       keyboardType: TextInputType.emailAddress,
//                       style: const TextStyle(
//                         color: AppColors.textPrimary,
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                       ),
//                       decoration: _buildInputDecoration(
//                         hintText: 'sneha@example.com',
//                         icon: Icons.email_outlined,
//                       ),
//                     ),
//                     const SizedBox(height: 16),
//
//                     _buildFieldLabel('WhatsApp Mobile Number'),
//                     TextField(
//                       controller: _phoneController,
//                       keyboardType: TextInputType.phone,
//                       style: const TextStyle(
//                         color: AppColors.textPrimary,
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                       ),
//                       decoration: _buildInputDecoration(
//                         hintText: '+91 98765 43210',
//                         icon: Icons.phone_outlined,
//                       ),
//                     ),
//                     const SizedBox(height: 16),
//
//                     _buildFieldLabel('City / Location'),
//                     TextField(
//                       controller: _cityController,
//                       textCapitalization: TextCapitalization.words,
//                       style: const TextStyle(
//                         color: AppColors.textPrimary,
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                       ),
//                       decoration: _buildInputDecoration(
//                         hintText: 'Mumbai, Maharashtra',
//                         icon: Icons.location_on_outlined,
//                       ),
//                     ),
//                     const SizedBox(height: 16),
//
//                     _buildFieldLabel('Choose Password *'),
//                     TextField(
//                       controller: _passwordController,
//                       obscureText: _obscurePassword,
//                       style: const TextStyle(
//                         color: AppColors.textPrimary,
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                       ),
//                       decoration: _buildInputDecoration(
//                         hintText: '••••••••',
//                         icon: Icons.lock_outline_rounded,
//                         suffixIcon: IconButton(
//                           onPressed: () {
//                             setState(() {
//                               _obscurePassword = !_obscurePassword;
//                             });
//                           },
//                           icon: Icon(
//                             _obscurePassword
//                                 ? Icons.visibility_off_outlined
//                                 : Icons.visibility_outlined,
//                             color: AppColors.textMuted,
//                             size: 19,
//                           ),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(height: 24),
//
//                     // Gradient Primary CTA
//                     Container(
//                       height: 50,
//                       decoration: BoxDecoration(
//                         gradient: auth.isLoading ? null : AppColors.primaryGradient,
//                         color: auth.isLoading ? AppColors.borderWarm : null,
//                         borderRadius: BorderRadius.circular(14),
//                         boxShadow: auth.isLoading ? null : AppColors.smallShadow,
//                       ),
//                       child: Material(
//                         color: Colors.transparent,
//                         child: InkWell(
//                           borderRadius: BorderRadius.circular(14),
//                           onTap: auth.isLoading ? null : _handleRegister,
//                           child: Center(
//                             child: auth.isLoading
//                                 ? const SizedBox(
//                               height: 20,
//                               width: 20,
//                               child: CircularProgressIndicator(
//                                 strokeWidth: 2.2,
//                                 color: AppColors.white,
//                               ),
//                             )
//                                 : const Row(
//                               mainAxisAlignment: MainAxisAlignment.center,
//                               children: [
//                                 Text(
//                                   'Complete Registration & Enter',
//                                   style: TextStyle(
//                                     color: AppColors.white,
//                                     fontSize: 14.5,
//                                     fontWeight: FontWeight.w800,
//                                   ),
//                                 ),
//                                 SizedBox(width: 8),
//                                 Icon(
//                                   Icons.arrow_forward_rounded,
//                                   color: AppColors.white,
//                                   size: 18,
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(height: 18),
//
//               // Sign In Footer
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   const Text(
//                     'Already have an account?',
//                     style: TextStyle(
//                       color: AppColors.textSecondary,
//                       fontSize: 13,
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                   TextButton(
//                     onPressed: () => Navigator.maybePop(context),
//                     style: TextButton.styleFrom(
//                       foregroundColor: AppColors.primary,
//                       padding: const EdgeInsets.symmetric(horizontal: 6),
//                     ),
//                     child: const Text(
//                       'Sign In',
//                       style: TextStyle(
//                         fontSize: 13.5,
//                         fontWeight: FontWeight.w800,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
