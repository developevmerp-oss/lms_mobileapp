import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/stats_provider.dart';
import '../auth/login_screen.dart';

class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _cityController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bioController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSyncing = false;
  bool _isSaving = false;
  bool _isLoggingOut = false;
  bool _controllersInitialized = false;
  String? _selectedAvatarUrl;
  String? _errorMessage;

  static const List<String> _artisticAvatars = [
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=200&q=80',
    'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=200&q=80',
    'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?auto=format&fit=crop&w=200&q=80',
    'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?auto=format&fit=crop&w=200&q=80',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _syncProfileFromApi(forceFormPopulate: true);
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _populateControllersFromProviders({bool force = false}) {
    if (_controllersInitialized && !force) return;
    final auth = context.read<AuthProvider>();
    final user = _readNestedObject(auth, 'user');

    _nameController.text = _readStringProperty(user, ['name']) ?? '';
    _emailController.text = _readStringProperty(user, ['email']) ?? '';
    _cityController.text = _readStringProperty(user, ['city', 'location']) ?? '';
    _phoneController.text = _readStringProperty(user, ['phone']) ?? '';
    _bioController.text = _readStringProperty(user, ['bio']) ?? '';

    final existingAvatar = _readStringProperty(user, ['avatarUrl', 'avatar']);
    if (existingAvatar != null && existingAvatar.isNotEmpty) {
      _selectedAvatarUrl = existingAvatar;
    }
    _controllersInitialized = true;
  }

  Future<void> _syncProfileFromApi({bool forceFormPopulate = false}) async {
    if (_isSyncing) return;

    setState(() {
      _isSyncing = true;
      _errorMessage = null;
    });

    final auth = context.read<AuthProvider>();
    final stats = context.read<StatsProvider>();
    final errors = <String>[];

    try {
      final authError = await _invokeFirstAvailable(
        auth,
        ['fetchProfile', 'getProfile', 'refreshUser', 'loadUser'],
      );
      if (authError != null) errors.add(authError);

      final statsError = await _invokeFirstAvailable(
        stats,
        ['fetchStats', 'fetchStudentDashboard', 'refreshStats', 'loadStats'],
      );
      if (statsError != null) errors.add(statsError);

      if (!mounted) return;
      _populateControllersFromProviders(force: forceFormPopulate);
      setState(() {
        _errorMessage = errors.isNotEmpty ? errors.join(' • ') : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to sync profile: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<String?> _invokeFirstAvailable(
      Object target,
      List<String> methodNames,
      ) async {
    final dynamic dyn = target;
    for (final name in methodNames) {
      try {
        final Future<dynamic> Function()? fn = switch (name) {
          'fetchProfile' => () async => await dyn.fetchProfile(),
          'getProfile' => () async => await dyn.getProfile(),
          'refreshUser' => () async => await dyn.refreshUser(),
          'loadUser' => () async => await dyn.loadUser(),
          'fetchStats' => () async => await dyn.fetchStats(),
          'fetchStudentDashboard' => () async => await dyn.fetchStudentDashboard(),
          'refreshStats' => () async => await dyn.refreshStats(),
          'loadStats' => () async => await dyn.loadStats(),
          _ => null,
        };

        if (fn != null) {
          await fn();
          return null;
        }
      } on NoSuchMethodError {
        continue;
      } catch (e) {
        return e.toString();
      }
    }
    return null;
  }

  String _resolvePutEndpoint() {
    try {
      final dynamic ep = Endpoints;
      final candidate = ep.authProfile ?? ep.profile ?? ep.updateProfile;
      if (candidate != null && candidate.toString().trim().isNotEmpty) {
        return candidate.toString().trim();
      }
    } catch (_) {}
    return '/auth/profile';
  }

  Future<void> _handleSaveChanges() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final payload = <String, dynamic>{
      'name': _nameController.text.trim(),
      'city': _cityController.text.trim(),
      'phone': _phoneController.text.trim(),
      'bio': _bioController.text.trim(),
      if (_selectedAvatarUrl != null && _selectedAvatarUrl!.isNotEmpty)
        'avatarUrl': _selectedAvatarUrl,
      if (_passwordController.text.trim().isNotEmpty)
        'password': _passwordController.text.trim(),
    };

    try {
      bool updatedViaProvider = false;
      final auth = context.read<AuthProvider>();
      final dynamic dynAuth = auth;

      try {
        await dynAuth.updateProfile(payload);
        updatedViaProvider = true;
      } on NoSuchMethodError {
        updatedViaProvider = false;
      }

      if (!updatedViaProvider) {
        final endpoint = _resolvePutEndpoint();
        final res = await ApiClient.put(endpoint, body: payload);
        if (res.statusCode < 200 || res.statusCode >= 300) {
          String errMsg = 'Failed to update profile (${res.statusCode})';
          if (res.body.isNotEmpty) {
            try {
              final decoded = jsonDecode(res.body);
              if (decoded is Map && decoded['message'] != null) {
                errMsg = decoded['message'].toString();
              }
            } catch (_) {}
          }
          throw Exception(errMsg);
        }

        await _invokeFirstAvailable(
          auth,
          ['fetchProfile', 'getProfile', 'refreshUser', 'loadUser'],
        );
      }

      if (!mounted) return;
      _passwordController.clear();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Profile changes saved successfully!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.toString().replaceFirst('Exception: ', ''));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showUploadPhotoHint() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Choose an avatar below or connect image_picker to upload PNG, JPG, WEBP up to 4MB.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String? _readStringProperty(Object? source, List<String> keys) {
    if (source == null) return null;
    final dynamic dyn = source;
    for (final key in keys) {
      try {
        final val = switch (key) {
          'error' => dyn.error,
          'errorMessage' => dyn.errorMessage,
          'name' => dyn.name,
          'email' => dyn.email,
          'phone' => dyn.phone,
          'city' => dyn.city,
          'location' => dyn.location,
          'bio' => dyn.bio,
          'avatarUrl' => dyn.avatarUrl,
          'avatar' => dyn.avatar,
          'membershipLevel' => dyn.membershipLevel,
          'currentTier' => dyn.currentTier,
          'tier' => dyn.tier,
          _ => null,
        };
        if (val != null) {
          final str = val.toString().trim();
          if (str.isNotEmpty && str.toLowerCase() != 'null') {
            return str;
          }
        }
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  Object? _readNestedObject(Object? source, String propName) {
    if (source == null) return null;
    final dynamic dyn = source;
    try {
      return switch (propName) {
        'user' => dyn.user,
        'stats' => dyn.stats,
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }

  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);

    try {
      await context.read<AuthProvider>().logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = _readNestedObject(auth, 'user');

    if (!_controllersInitialized && user != null) {
      _populateControllersFromProviders(force: true);
    }

    final fallbackName = _readStringProperty(user, ['name']) ?? 'Student';
    final initialLetter = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()[0].toUpperCase()
        : (fallbackName.isNotEmpty ? fallbackName[0].toUpperCase() : 'S');

    final hasAvatar = _selectedAvatarUrl != null &&
        _selectedAvatarUrl!.isNotEmpty &&
        (_selectedAvatarUrl!.startsWith('http://') ||
            _selectedAvatarUrl!.startsWith('https://'));

    return Scaffold(
      backgroundColor: AppColors.cardSurface,
      appBar: AppBar(
        backgroundColor: AppColors.cardSurface,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 74,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
        title: Row(
          children: [
            const Icon(
              Icons.person_outline_rounded,
              color: AppColors.primary,
              size: 24,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Edit Profile & Photo',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Update your personal details, profile picture, and account settings',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Material(
              color: AppColors.surfaceMuted,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(context).maybePop(),
                child: const SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_isSyncing || _isSaving)
            const LinearProgressIndicator(
              minHeight: 2.5,
              color: AppColors.primary,
            ),
          if (_errorMessage != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.errorBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.errorBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Photo Upload & Artistic Avatar Box
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceIvory,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 82,
                            height: 82,
                            decoration: BoxDecoration(
                              color: AppColors.accentPeach,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.25),
                                width: 1.5,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: hasAvatar
                                ? Image.network(
                              _selectedAvatarUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Center(
                                child: Text(
                                  initialLetter,
                                  style: const TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.terracottaDark,
                                  ),
                                ),
                              ),
                            )
                                : Center(
                              child: Text(
                                initialLetter,
                                style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.terracottaDark,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: _showUploadPhotoHint,
                                  icon: const Icon(
                                    Icons.file_upload_outlined,
                                    size: 17,
                                  ),
                                  label: const Text(
                                    'Upload Photo',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'PNG, JPG, WEBP up to 4MB',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 11.5,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Or choose an artistic avatar:',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _artisticAvatars.map((url) {
                                    final isSelected = _selectedAvatarUrl == url;
                                    return GestureDetector(
                                      onTap: () => setState(
                                            () => _selectedAvatarUrl = url,
                                      ),
                                      child: Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: isSelected
                                                ? AppColors.primary
                                                : AppColors.border,
                                            width: isSelected ? 2.5 : 1.2,
                                          ),
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: Image.network(
                                          url,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                          const Icon(
                                            Icons.person_rounded,
                                            size: 18,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Full Name & Email Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildFieldBlock(
                            label: 'Full Name *',
                            child: TextFormField(
                              controller: _nameController,
                              onChanged: (_) => setState(() {}),
                              validator: (v) =>
                              (v == null || v.trim().isEmpty)
                                  ? 'Full name is required'
                                  : null,
                              decoration: _inputDecoration(
                                hintText: 'Your full name',
                                prefixIcon: Icons.person_outline_rounded,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildFieldBlock(
                            label: 'Email Address',
                            child: TextFormField(
                              controller: _emailController,
                              readOnly: true,
                              style: const TextStyle(color: AppColors.textMuted),
                              decoration: _inputDecoration(
                                hintText: 'email@example.com',
                                prefixIcon: Icons.mail_outline_rounded,
                                fillColor: AppColors.surfaceMuted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // City / Location & Phone Number Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildFieldBlock(
                            label: 'City / Location',
                            child: TextFormField(
                              controller: _cityController,
                              decoration: _inputDecoration(
                                hintText: 'e.g. Mumbai, Surat',
                                prefixIcon: Icons.location_on_outlined,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildFieldBlock(
                            label: 'Phone Number',
                            child: TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: _inputDecoration(
                                hintText: '+91 1234567890',
                                prefixIcon: Icons.phone_outlined,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Bio / Artist Statement
                    _buildFieldBlock(
                      label: 'Bio / Artist Statement',
                      child: TextFormField(
                        controller: _bioController,
                        maxLines: 3,
                        decoration: _inputDecoration(
                          hintText:
                          'Share your resin art journey, business goals, or artistic specialty...',
                          prefixIcon: Icons.description_outlined,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Change Password
                    _buildFieldBlock(
                      label: 'Change Password',
                      trailingLabel: '(Leave blank to keep current)',
                      child: TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        validator: (v) {
                          if (v != null &&
                              v.trim().isNotEmpty &&
                              v.trim().length < 6) {
                            return 'Min 6 characters';
                          }
                          return null;
                        },
                        decoration: _inputDecoration(
                          hintText: 'New password (min 6 chars)',
                          prefixIcon: Icons.lock_outline_rounded,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Action Bar (Logout | Cancel | Save Changes)
          Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            decoration: const BoxDecoration(
              color: AppColors.cardSurface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _isLoggingOut ? null : _handleLogout,
                  icon: _isLoggingOut
                      ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.logout_rounded, size: 17),
                  label: const Text(
                    'Logout',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _isSaving
                      ? null
                      : () {
                    _populateControllersFromProviders(force: true);
                    _passwordController.clear();
                    Navigator.of(context).maybePop();
                  },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _isSaving ? null : _handleSaveChanges,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text(
                    'Save Changes',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldBlock({
    required String label,
    String? trailingLabel,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (trailingLabel != null) ...[
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  trailingLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Color fillColor = AppColors.cardSurface,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      prefixIcon: Icon(prefixIcon, size: 18, color: AppColors.textMuted),
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }
}