import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/form_validators.dart';
import '../../core/utils/responsive.dart';
import '../../providers/auth_provider.dart';
import '../main_navigation_screen.dart';

class WebinarRegisterScreen extends StatefulWidget {
  final Map<String, dynamic> webinar;

  const WebinarRegisterScreen({
    super.key,
    required this.webinar,
  });

  @override
  State<WebinarRegisterScreen> createState() => _WebinarRegisterScreenState();
}

class _WebinarRegisterScreenState extends State<WebinarRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  final TextEditingController _phoneController = TextEditingController();
  bool _isSubmitting = false;
  VoidCallback? _restoreBottomBar;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _nameController = TextEditingController(text: user?.name ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _restoreBottomBar ??= MainNavigationScreen.hideBottomBar(context);
      }
    });
  }

  @override
  void dispose() {
    _restoreBottomBar?.call();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String _webinarId() {
    final w = widget.webinar;
    return (w['id'] ?? w['_id'] ?? w['title'] ?? '').toString();
  }

  String _formatSchedule(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Schedule TBA';
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return trimmed.split('T').first;
    return DateFormat('EEE, MMM d • h:mm a').format(parsed.toLocal());
  }

  Future<void> _submitRegistration() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final id = _webinarId();
    if (id.isEmpty) return;

    setState(() => _isSubmitting = true);

    try {
      final user = context.read<AuthProvider>().user;
      final name = _nameController.text.trim();
      final email = _emailController.text.trim();
      final phone = _phoneController.text.trim();

      final body = {
        'eventId': id,
        'webinarId': id,
        if (user != null && user.id.isNotEmpty) 'studentId': user.id,
        'name': name,
        'email': email,
        if (phone.isNotEmpty) 'phone': phone,
      };

      var res = await ApiClient.post(Endpoints.webinarRegister(id), body: body);
      if (res.statusCode == 404) {
        res = await ApiClient.post(
          '${Endpoints.baseUrl}/webinar/register',
          body: body,
        );
      }
      if (res.statusCode == 404) {
        res = await ApiClient.post(
          '${Endpoints.webinarEvents}/$id/join',
          body: body,
        );
      }

      if (!mounted) return;

      if (res.statusCode == 200 ||
          res.statusCode == 201 ||
          res.statusCode == 404) {
        Navigator.of(context).pop(true);
        return;
      }

      String errMsg = 'Could not register for webinar (${res.statusCode}).';
      var alreadyRegistered = false;
      try {
        final errData = jsonDecode(res.body);
        if (errData is Map && errData['message'] != null) {
          errMsg = errData['message'].toString();
          alreadyRegistered = errMsg.toLowerCase().contains('already');
        }
      } catch (_) {}

      if (alreadyRegistered) {
        Navigator.of(context).pop(true);
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errMsg),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not register. Check your connection.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 19, color: AppColors.primary),
      filled: true,
      fillColor: AppColors.cream,
      labelStyle: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(
        color: AppColors.textMuted,
        fontSize: 13,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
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

  @override
  Widget build(BuildContext context) {
    final title = (widget.webinar['title'] ?? 'Live Webinar').toString();
    final desc = (widget.webinar['description'] ?? '').toString().trim();
    final scheduledAt = (widget.webinar['scheduledAt'] ?? '').toString();
    final status =
        (widget.webinar['status'] ?? '').toString().trim().toUpperCase();

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cardSurface,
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
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => Navigator.of(context).maybePop(false),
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
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Webinar Registration',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    'Reserve your seat to join live',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: Responsive.pagePadding(context),
        child: Responsive.centeredContent(
          context,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Webinar Summary Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentPeach,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.badgeBorder),
                        ),
                        child: Text(
                          status.isNotEmpty ? status : 'FAST TRACK WEBINAR',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          _formatSchedule(scheduledAt),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      desc,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Registration Form Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.cardShadow,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Your Details',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Confirm your information to unlock the webinar links.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Please enter your full name';
                        }
                        return null;
                      },
                      decoration: _inputDecoration(
                        label: 'Full Name',
                        hint: 'Enter your name',
                        icon: Icons.person_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      validator: FormValidators.email,
                      decoration: _inputDecoration(
                        label: 'Email Address',
                        hint: 'Enter your email',
                        icon: Icons.email_outlined,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      validator: (v) {
                        final cleaned = (v ?? '').replaceAll(RegExp(r'\D'), '');
                        if (cleaned.isEmpty) {
                          return 'Please enter your WhatsApp / phone number';
                        }
                        if (cleaned.length < 10) {
                          return 'Enter a valid 10-digit phone number';
                        }
                        return null;
                      },
                      decoration: _inputDecoration(
                        label: 'Phone / WhatsApp Number',
                        hint: 'Enter 10-digit mobile number',
                        icon: Icons.phone_outlined,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 48,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: AppColors.smallShadow,
                        ),
                        child: ElevatedButton.icon(
                          onPressed: _isSubmitting ? null : _submitRegistration,
                          icon: _isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.how_to_reg_rounded, size: 20),
                          label: Text(
                            _isSubmitting
                                ? 'Registering...'
                                : 'Complete Registration',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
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
          ],
        ),
        ),
      ),
    );
  }
}
