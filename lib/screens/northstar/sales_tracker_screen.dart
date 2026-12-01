// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:intl/intl.dart';
// import '../../core/theme/app_theme.dart';
// import '../../providers/stats_provider.dart';
//
// const Color _canvasBg = AppTheme.bglight;
// const Color _surfaceWhite = Color(0xFFFFFFFF);
// const Color _borderLight = Color(0xFFE2E8F0);
// const Color _inkPrimary = Color(0xFF0F172A);
// const Color _inkMuted = Color(0xFF64748B);
// const Color _brandAccent = AppTheme.primaryOrange;
// const Color _successColor = Color(0xFF059669);
//
// class SalesTrackerScreen extends StatefulWidget {
//   const SalesTrackerScreen({super.key});
//
//   @override
//   State<SalesTrackerScreen> createState() => _SalesTrackerScreenState();
// }
//
// class _SalesTrackerScreenState extends State<SalesTrackerScreen> {
//   final _customerController = TextEditingController();
//   final _productController = TextEditingController();
//   final _amountController = TextEditingController();
//   final _profitController = TextEditingController();
//
//   @override
//   void dispose() {
//     _customerController.dispose();
//     _productController.dispose();
//     _amountController.dispose();
//     _profitController.dispose();
//     super.dispose();
//   }
//
//   void _showAddSaleDialog() {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: _surfaceWhite,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
//       ),
//       builder: (ctx) => Padding(
//         padding: EdgeInsets.only(
//           left: 20,
//           right: 20,
//           top: 24,
//           bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
//         ),
//         child: SingleChildScrollView(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.stretch,
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   const Text(
//                     'Log New Art Sale',
//                     style: TextStyle(
//                       fontSize: 18,
//                       fontWeight: FontWeight.bold,
//                       color: _inkPrimary,
//                     ),
//                   ),
//                   Container(
//                     padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                     decoration: BoxDecoration(
//                       color: _successColor.withValues(alpha: 0.12),
//                       borderRadius: BorderRadius.circular(6),
//                     ),
//                     child: const Text(
//                       '+500 XP Reward',
//                       style: TextStyle(
//                         color: _successColor,
//                         fontSize: 11,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 16),
//
//               TextField(
//                 controller: _customerController,
//                 style: const TextStyle(color: _inkPrimary),
//                 decoration: const InputDecoration(
//                   labelText: 'Customer Name',
//                   hintText: 'Priya Sharma',
//                 ),
//               ),
//               const SizedBox(height: 12),
//
//               TextField(
//                 controller: _productController,
//                 style: const TextStyle(color: _inkPrimary),
//                 decoration: const InputDecoration(
//                   labelText: 'Art Product',
//                   hintText: '16-Inch Ocean Wave Clock',
//                 ),
//               ),
//               const SizedBox(height: 12),
//
//               Row(
//                 children: [
//                   Expanded(
//                     child: TextField(
//                       controller: _amountController,
//                       keyboardType: TextInputType.number,
//                       style: const TextStyle(color: _inkPrimary),
//                       decoration: const InputDecoration(
//                         labelText: 'Selling Price (₹)',
//                         hintText: '3500',
//                       ),
//                     ),
//                   ),
//                   const SizedBox(width: 12),
//                   Expanded(
//                     child: TextField(
//                       controller: _profitController,
//                       keyboardType: TextInputType.number,
//                       style: const TextStyle(color: _inkPrimary),
//                       decoration: const InputDecoration(
//                         labelText: 'Net Profit (₹)',
//                         hintText: '2400',
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 24),
//
//               ElevatedButton(
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: _brandAccent,
//                   foregroundColor: Colors.white,
//                 ),
//                 onPressed: () {
//                   final cust = _customerController.text.trim();
//                   final prod = _productController.text.trim();
//                   final amt = double.tryParse(_amountController.text) ?? 2500.0;
//
//                   if (cust.isNotEmpty && prod.isNotEmpty) {
//                     Provider.of<StatsProvider>(context, listen: false).addSale(
//                       amount: amt,
//                       productName: '$cust - $prod',
//                       date: DateTime.now().toIso8601String().split('T')[0],
//                     );
//                     Navigator.pop(ctx);
//                     ScaffoldMessenger.of(context).showSnackBar(
//                       const SnackBar(
//                         content: Text('Sale recorded! +500 XP Business Champion bonus awarded!'),
//                         backgroundColor: _successColor,
//                       ),
//                     );
//                   }
//                 },
//                 child: const Text('Save Sale & Claim +500 XP'),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final stats = Provider.of<StatsProvider>(context);
//
//     return Scaffold(
//       backgroundColor: _canvasBg,
//       appBar: AppBar(
//         backgroundColor: _surfaceWhite,
//         foregroundColor: _inkPrimary,
//         surfaceTintColor: Colors.transparent,
//         elevation: 0,
//         title: const Text(
//           'NorthStar Sales Tracker',
//           style: TextStyle(color: _inkPrimary, fontWeight: FontWeight.w800),
//         ),
//       ),
//       floatingActionButton: FloatingActionButton.extended(
//         backgroundColor: _brandAccent,
//         icon: const Icon(Icons.add_rounded, color: Colors.white),
//         label: const Text(
//           'Log Sale (+500 XP)',
//           style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
//         ),
//         onPressed: _showAddSaleDialog,
//       ),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Revenue & Profit Hero Cards
//             Row(
//               children: [
//                 Expanded(
//                   child: Container(
//                     padding: const EdgeInsets.all(16),
//                     decoration: BoxDecoration(
//                       color: _surfaceWhite,
//                       borderRadius: BorderRadius.circular(16),
//                       border: Border.all(color: _borderLight),
//                     ),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         const Text(
//                           'TOTAL REVENUE',
//                           style: TextStyle(
//                             fontSize: 10,
//                             fontWeight: FontWeight.bold,
//                             color: _inkMuted,
//                           ),
//                         ),
//                         const SizedBox(height: 6),
//                         Text(
//                           '₹${NumberFormat('#,##,###').format(stats.totalRevenue.toInt())}',
//                           style: const TextStyle(
//                             fontSize: 22,
//                             fontWeight: FontWeight.w900,
//                             color: _inkPrimary,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: Container(
//                     padding: const EdgeInsets.all(16),
//                     decoration: BoxDecoration(
//                       color: _surfaceWhite,
//                       borderRadius: BorderRadius.circular(16),
//                       border: Border.all(color: _successColor.withValues(alpha: 0.3)),
//                     ),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         const Text(
//                           'NET PROFIT',
//                           style: TextStyle(
//                             fontSize: 10,
//                             fontWeight: FontWeight.bold,
//                             color: _successColor,
//                           ),
//                         ),
//                         const SizedBox(height: 6),
//                         Text(
//                           '₹${NumberFormat('#,##,###').format(stats.totalProfit.toInt())}',
//                           style: const TextStyle(
//                             fontSize: 22,
//                             fontWeight: FontWeight.w900,
//                             color: _successColor,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 24),
//
//             // Sales Log Header
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 const Text(
//                   'Logged Customer Sales',
//                   style: TextStyle(
//                     fontSize: 16,
//                     fontWeight: FontWeight.bold,
//                     color: _inkPrimary,
//                   ),
//                 ),
//                 Text(
//                   '${stats.sales.length} Orders',
//                   style: const TextStyle(fontSize: 12, color: _inkMuted),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 12),
//
//             // Orders list
//             ListView.builder(
//               shrinkWrap: true,
//               physics: const NeverScrollableScrollPhysics(),
//               itemCount: stats.sales.length,
//               itemBuilder: (context, index) {
//                 final sale = stats.sales[index] as Map<String, dynamic>? ?? {};
//                 return Container(
//                   margin: const EdgeInsets.only(bottom: 10),
//                   padding: const EdgeInsets.all(14),
//                   decoration: BoxDecoration(
//                     color: _surfaceWhite,
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(color: _borderLight),
//                   ),
//                   child: Row(
//                     children: [
//                       Container(
//                         padding: const EdgeInsets.all(10),
//                         decoration: BoxDecoration(
//                           color: _successColor.withValues(alpha: 0.12),
//                           borderRadius: BorderRadius.circular(10),
//                         ),
//                         child: const Icon(
//                           Icons.check_circle_outline_rounded,
//                           color: _successColor,
//                           size: 20,
//                         ),
//                       ),
//                       const SizedBox(width: 12),
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               sale['productName']?.toString() ?? 'Art Piece',
//                               style: const TextStyle(
//                                 fontWeight: FontWeight.bold,
//                                 fontSize: 13,
//                                 color: _inkPrimary,
//                               ),
//                             ),
//                             const SizedBox(height: 2),
//                             Text(
//                               'Date: ${sale['date']?.toString() ?? ''}',
//                               style: const TextStyle(fontSize: 11, color: _inkMuted),
//                             ),
//                           ],
//                         ),
//                       ),
//                       Text(
//                         '₹${(sale['amount'] ?? 0)}',
//                         style: const TextStyle(
//                           fontWeight: FontWeight.bold,
//                           fontSize: 14,
//                           color: _inkPrimary,
//                         ),
//                       ),
//                     ],
//                   ),
//                 );
//               },
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }