import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/form_validators.dart';
import '../../core/utils/level_helper.dart';
import '../../core/utils/responsive.dart';
import '../../providers/auth_provider.dart';
import '../../providers/stats_provider.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientController;
  int? _expandedTierIndex;
  bool _isRefreshing = false;
  bool _avatarLoadFailed = false;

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
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshProfileData(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _ambientController.dispose();
    super.dispose();
  }

  Future<void> _refreshProfileData({bool silent = false}) async {
    if (_isRefreshing) return;
    if (!silent && mounted) {
      setState(() => _isRefreshing = true);
    }

    final auth = context.read<AuthProvider>();
    final stats = context.read<StatsProvider>();

    try {
      await Future.wait<void>([
        auth.refreshUser(),
        stats.fetchStudentDashboard(silent: silent),
      ]);

      if (mounted) {
        setState(() {
          _avatarLoadFailed = false;
        });
      }
    } catch (e) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to refresh profile: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<bool> _submitProfilePut(
    AuthProvider auth,
    Map<String, dynamic> payload,
  ) async {
    final ok = await auth.updateProfile(
      name: (payload['name'] ?? '').toString(),
      phone: payload['phone']?.toString(),
      city: payload['city']?.toString(),
      avatarUrl: payload['avatarUrl']?.toString(),
      bio: payload['bio']?.toString(),
      password: payload['password']?.toString(),
    );
    if (!ok) {
      throw Exception(auth.errorMessage ?? 'Could not update profile.');
    }
    return true;
  }

  int _resolveLevelOrder(String normalizedCode) {
    return LevelHelper.getLevelOrder(normalizedCode);
  }

  double _calculateTierProgress(String levelCode, int points) {
    switch (levelCode) {
      case 'L0':
        return (points / 500).clamp(0.08, 1.0);
      case 'L1':
        return ((points - 500) / 4500).clamp(0.08, 1.0);
      case 'L2':
        return ((points - 5000) / 5000).clamp(0.08, 1.0);
      case 'L3':
        return ((points - 10000) / 40000).clamp(0.08, 1.0);
      case 'L3+':
        return 1.0;
      default:
        return (points / 500).clamp(0.08, 1.0);
    }
  }

  void _openEditProfileModal(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final user = auth.user;

    final nameController = TextEditingController(text: user?.name ?? '');
    final emailController = TextEditingController(text: user?.email ?? '');
    final cityController = TextEditingController(text: user?.city ?? '');
    final phoneController = TextEditingController(text: user?.phone ?? '');
    final bioController = TextEditingController(text: user?.bio ?? '');
    final passwordController = TextEditingController();

    final formKey = GlobalKey<FormState>();
    String selectedAvatar = (user?.avatarUrl ?? '').trim();
    bool isSaving = false;
    bool obscurePassword = true;
    bool hasSubmitted = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final initialLetter = nameController.text.trim().isNotEmpty
                ? nameController.text.trim()[0].toUpperCase()
                : (user?.name.isNotEmpty == true
                ? user!.name[0].toUpperCase()
                : 'A');
            final hasAvatar = selectedAvatar.startsWith('http://') ||
                selectedAvatar.startsWith('https://');

            return Padding(
              padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.9,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceIvory,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 24,
                      offset: Offset(0, -6),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 42,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 18, 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color:
                              AppColors.accentRoseGold.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: AppColors.roseGold.withValues(alpha: 0.45),
                              ),
                            ),
                            child: const Icon(
                              Icons.person_outline_rounded,
                              color: AppColors.terracottaDark,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Edit Profile & Photo',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Update your personal details, profile picture, and account settings',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: Colors.white,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: isSaving ? null : () => Navigator.pop(ctx),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.borderLight),
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.borderLight),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Avatar & Preset Card
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: AppColors.roseGold.withValues(alpha: 0.45),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.textPrimary
                                        .withValues(alpha: 0.03),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(2.5),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.45),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Container(
                                      width: 72,
                                      height: 72,
                                      decoration: const BoxDecoration(
                                        color: AppColors.accentPeach,
                                        shape: BoxShape.circle,
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: hasAvatar
                                          ? Image.network(
                                        selectedAvatar,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            Center(
                                              child: Text(
                                                initialLetter,
                                                style: const TextStyle(
                                                  fontSize: 27,
                                                  fontWeight: FontWeight.w900,
                                                  color:
                                                  AppColors.terracottaDark,
                                                ),
                                              ),
                                            ),
                                      )
                                          : Center(
                                        child: Text(
                                          initialLetter,
                                          style: const TextStyle(
                                            fontSize: 27,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.terracottaDark,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        ElevatedButton.icon(
                                          onPressed: isSaving
                                              ? null
                                              : () {
                                            ScaffoldMessenger.of(context)
                                              ..hideCurrentSnackBar()
                                              ..showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Select an avatar below or attach image_picker for PNG, JPG, WEBP up to 4MB.',
                                                  ),
                                                  behavior:
                                                  SnackBarBehavior
                                                      .floating,
                                                ),
                                              );
                                          },
                                          icon: const Icon(
                                            Icons.file_upload_outlined,
                                            size: 16,
                                          ),
                                          label: const Text(
                                            'Upload Photo',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.primary,
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 13,
                                              vertical: 9,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                              BorderRadius.circular(12),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        const Text(
                                          'PNG, JPG, WEBP up to 4MB',
                                          style: TextStyle(
                                            color: AppColors.textMuted,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(height: 9),
                                        const Text(
                                          'Or choose an artistic avatar:',
                                          style: TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 7,
                                          runSpacing: 7,
                                          children:
                                          _artisticAvatars.map((url) {
                                            final picked = selectedAvatar == url;
                                            return GestureDetector(
                                              onTap: isSaving
                                                  ? null
                                                  : () => setModalState(
                                                    () => selectedAvatar =
                                                    url,
                                              ),
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                    milliseconds: 180),
                                                width: 33,
                                                height: 33,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: picked
                                                        ? AppColors.primary
                                                        : AppColors.border,
                                                    width: picked ? 2.2 : 1,
                                                  ),
                                                ),
                                                clipBehavior: Clip.antiAlias,
                                                child: Image.network(
                                                  url,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                  const Icon(
                                                    Icons.person_rounded,
                                                    size: 16,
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
                            const SizedBox(height: 14),

                            // Personal Details Group Card
                            Form(
                              key: formKey,
                              autovalidateMode: hasSubmitted
                                  ? AutovalidateMode.onUserInteraction
                                  : AutovalidateMode.disabled,
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border:
                                      Border.all(color: AppColors.borderLight),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _buildLabeledField(
                                            label: 'Full Name *',
                                            child: TextFormField(
                                              controller: nameController,
                                              onChanged: (_) =>
                                                  setModalState(() {}),
                                              validator: (v) {
                                                final req =
                                                    FormValidators.requiredField(
                                                  v,
                                                  fieldName: 'Full name',
                                                );
                                                if (req != null) return req;
                                                if (v!.trim().length < 2) {
                                                  return 'Min 2 characters';
                                                }
                                                return null;
                                              },
                                              style: const TextStyle(
                                                color: AppColors.textPrimary,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              decoration: _boxInputDecoration(
                                                hintText: 'Your name',
                                                icon: Icons
                                                    .person_outline_rounded,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: _buildLabeledField(
                                            label: 'Email Address',
                                            child: TextFormField(
                                              controller: emailController,
                                              readOnly: true,
                                              style: const TextStyle(
                                                color: AppColors.textMuted,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              decoration: _boxInputDecoration(
                                                hintText: 'Email',
                                                icon:
                                                    Icons.mail_outline_rounded,
                                                fillColor:
                                                    AppColors.surfaceMuted,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _buildLabeledField(
                                            label: 'City / Location',
                                            child: TextFormField(
                                              controller: cityController,
                                              validator: (v) {
                                                final t = v?.trim() ?? '';
                                                if (t.length > 60) {
                                                  return 'Max 60 characters';
                                                }
                                                return null;
                                              },
                                              style: const TextStyle(
                                                color: AppColors.textPrimary,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              decoration: _boxInputDecoration(
                                                hintText: 'e.g. Mumbai, Delhi',
                                                icon:
                                                    Icons.location_on_outlined,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: _buildLabeledField(
                                            label: 'Phone Number',
                                            child: TextFormField(
                                              controller: phoneController,
                                              keyboardType: TextInputType.phone,
                                              validator:
                                                  FormValidators.optionalPhone,
                                              style: const TextStyle(
                                                color: AppColors.textPrimary,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              decoration: _boxInputDecoration(
                                                hintText: '+91 1234567890',
                                                icon: Icons.phone_outlined,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    _buildLabeledField(
                                      label: 'Bio / Artist Statement',
                                      child: TextFormField(
                                        controller: bioController,
                                        maxLines: 3,
                                        maxLength: 300,
                                        validator: (v) {
                                          if ((v?.trim().length ?? 0) > 300) {
                                            return 'Bio cannot exceed 300 characters.';
                                          }
                                          return null;
                                        },
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        decoration: _boxInputDecoration(
                                          hintText:
                                              'Share your resin art journey, business goals, or artistic specialty...',
                                          icon: Icons.description_outlined,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    _buildLabeledField(
                                      label: 'Change Password',
                                      hintSuffix:
                                          '(Leave blank to keep current)',
                                      child: TextFormField(
                                        controller: passwordController,
                                        obscureText: obscurePassword,
                                        validator: (v) =>
                                            FormValidators.optionalPassword(
                                          v,
                                          minLength: 6,
                                        ),
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        decoration: _boxInputDecoration(
                                          hintText:
                                              'New password (min 6 chars)',
                                          icon: Icons.lock_outline_rounded,
                                          suffixIcon: IconButton(
                                            onPressed: () => setModalState(
                                              () => obscurePassword =
                                                  !obscurePassword,
                                            ),
                                            icon: Icon(
                                              obscurePassword
                                                  ? Icons
                                                      .visibility_off_outlined
                                                  : Icons.visibility_outlined,
                                              size: 18,
                                              color: AppColors.textMuted,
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
                    const Divider(height: 1, color: AppColors.borderLight),
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                      child: Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: isSaving
                                ? null
                                : () async {
                              Navigator.pop(ctx);
                              try {
                                await auth.logout();
                                if (!context.mounted) return;
                                Navigator.of(context).pushAndRemoveUntil(
                                  MaterialPageRoute(
                                    builder: (_) => const LoginScreen(),
                                  ),
                                      (route) => false,
                                );
                              } catch (_) {}
                            },
                            icon: const Icon(
                              Icons.logout_rounded,
                              size: 16,
                              color: Colors.redAccent,
                            ),
                            label: const Text(
                              'Logout',
                              style: TextStyle(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.redAccent,
                              side: BorderSide(
                                color: Colors.redAccent.withValues(alpha: 0.35),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: isSaving ? null : () => Navigator.pop(ctx),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    FocusScope.of(ctx).unfocus();
                                    if (!hasSubmitted) {
                                      setModalState(() => hasSubmitted = true);
                                    }
                                    if (!(formKey.currentState?.validate() ??
                                        false)) {
                                      return;
                                    }
                                    final trimmedName =
                                        nameController.text.trim();
                                    final trimmedPass =
                                        passwordController.text.trim();

                                    setModalState(() => isSaving = true);

                              final payload = <String, dynamic>{
                                'name': trimmedName,
                                'phone': phoneController.text.trim(),
                                'city': cityController.text.trim(),
                                'bio': bioController.text.trim(),
                                if (selectedAvatar.isNotEmpty)
                                  'avatarUrl': selectedAvatar,
                                if (trimmedPass.isNotEmpty)
                                  'password': trimmedPass,
                              };

                              try {
                                final ok = await _submitProfilePut(
                                  auth,
                                  payload,
                                );
                                if (!ctx.mounted || !mounted) return;
                                Navigator.pop(ctx);

                                if (ok) {
                                  setState(() => _avatarLoadFailed = false);
                                  await _refreshProfileData(silent: true);
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: const Row(
                                          children: [
                                            Icon(
                                              Icons.check_circle_rounded,
                                              color: Colors.white,
                                              size: 18,
                                            ),
                                            SizedBox(width: 8),
                                            Text(
                                              'Profile updated successfully!',
                                              style: TextStyle(
                                                fontWeight:
                                                FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                        backgroundColor: AppColors.success,
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(14),
                                        ),
                                      ),
                                    );
                                }
                              } catch (e) {
                                if (!ctx.mounted) return;
                                setModalState(() => isSaving = false);
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        e
                                            .toString()
                                            .replaceFirst('Exception: ', ''),
                                      ),
                                      backgroundColor: Colors.redAccent,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: isSaving
                                ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : const Text(
                              'Save Changes',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      Future<void>.delayed(const Duration(milliseconds: 400), () {
        nameController.dispose();
        emailController.dispose();
        cityController.dispose();
        phoneController.dispose();
        bioController.dispose();
        passwordController.dispose();
      });
    });
  }

  Widget _buildLabeledField({
    required String label,
    String? hintSuffix,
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
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (hintSuffix != null) ...[
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  hintSuffix,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }

  InputDecoration _boxInputDecoration({
    required String hintText,
    required IconData icon,
    Color fillColor = AppColors.surfaceIvory,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
      prefixIcon: Icon(icon, size: 18, color: AppColors.terracottaDark),
      suffixIcon: suffixIcon,
      errorMaxLines: 2,
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border, width: 1.15),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final statsProvider = context.watch<StatsProvider>();
    final user = auth.user;
    final stats = statsProvider.stats;

    final points = stats?.points ?? user?.points ?? 0;
    final streak = stats?.streak ?? 0;
    final effectiveLevel = LevelHelper.resolveEffectiveLevel(
      stats: stats,
      userLevel: user?.membershipLevel,
      userRank: user?.rank,
    );
    final studentLevelCode = LevelHelper.getLevelCode(effectiveLevel);
    final studentRankNum = _resolveLevelOrder(studentLevelCode);
    final tierProgress = _calculateTierProgress(studentLevelCode, points);

    final defaultTiers = [
      {
        'code': 'L0',
        'name': 'Fast Start',
        'range': '0 - 499 XP',
        'desc': 'Resin fundamentals, safety & first 5 art pieces',
        'icon': '⚡',
      },
      {
        'code': 'L1',
        'name': 'Silver Member',
        'range': '500 - 4,999 XP',
        'desc': 'Core art techniques, custom orders & first client sale',
        'icon': '🥈',
      },
      {
        'code': 'L2',
        'name': 'Gold Member',
        'range': '5,000 - 9,999 XP',
        'desc': 'Consistent ₹25K-₹50K monthly revenue & luxury wall clocks',
        'icon': '🏆',
      },
      {
        'code': 'L3',
        'name': 'Diamond Club',
        'range': '10,000 - 49,999 XP',
        'desc': 'Scale beyond ₹50K/month & bulk corporate art contracts',
        'icon': '💎',
      },
      {
        'code': 'L3+',
        'name': 'Masters Club',
        'range': '50,000+ XP',
        'desc': 'Offline city workshops & signature resin empire brand',
        'icon': '👑',
      },
    ];

    final liveTiers = statsProvider.liveTiers;
    final curriculumTiers = liveTiers.isNotEmpty
        ? liveTiers.map((t) {
            final fallback = defaultTiers.firstWhere(
              (d) => d['code'] == t.code,
              orElse: () => const {
                'code': 'L0',
                'name': 'Tier',
                'range': '',
                'desc': '',
                'icon': '✨',
              },
            );
            return <String, String>{
              'code': t.code,
              'name': t.name.isNotEmpty ? t.name : fallback['name']!,
              'range': fallback['range']!.isNotEmpty
                  ? fallback['range']!
                  : t.price,
              'desc': t.description.isNotEmpty
                  ? t.description
                  : (fallback['desc'] ?? ''),
              'icon': t.icon.isNotEmpty ? t.icon : fallback['icon']!,
            };
          }).toList()
        : defaultTiers;

    final avatarUrl = user?.avatarUrl?.trim() ?? '';
    final hasAvatar = avatarUrl.isNotEmpty &&
        !_avatarLoadFailed &&
        (avatarUrl.startsWith('http://') || avatarUrl.startsWith('https://'));
    final initial =
    (user?.name.isNotEmpty == true ? user!.name[0] : 'A').toUpperCase();

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        bottom: false,
        child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.cream, AppColors.surfaceWarm],
          ),
        ),
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _refreshProfileData(silent: false),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: Responsive.pagePadding(context),
            children: [
              _StaggeredEntrance(
                index: 0,
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.cardSurface,
                        AppColors.navPillBg,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: AppColors.roseGold.withValues(alpha: 0.65),
                      width: 1.3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                      BoxShadow(
                        color: AppColors.textPrimary.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: -36,
                        right: -36,
                        child: AnimatedBuilder(
                          animation: _ambientController,
                          builder: (context, _) {
                            final scale = 1.0 + (_ambientController.value * 0.12);
                            return Transform.scale(
                              scale: scale,
                              child: Container(
                                width: 130,
                                height: 130,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      AppColors.accentRoseGold
                                          .withValues(alpha: 0.45),
                                      AppColors.accentRoseGold
                                          .withValues(alpha: 0.0),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      Positioned(
                        bottom: -44,
                        left: -30,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.primary.withValues(alpha: 0.12),
                                AppColors.primary.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.cream.withValues(alpha: 0.9),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.roseGold
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.verified_rounded,
                                        size: 14,
                                        color: AppColors.terracottaDark,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        studentLevelCode == 'GENERAL'
                                            ? 'General Member'
                                            : '$studentLevelCode Tier Member',
                                        style: const TextStyle(
                                          color: AppColors.terracottaDark,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            AnimatedBuilder(
                              animation: _ambientController,
                              builder: (context, child) {
                                final glowBlur =
                                    12.0 + (_ambientController.value * 8.0);
                                final glowAlpha =
                                    0.20 + (_ambientController.value * 0.14);
                                return Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary
                                            .withValues(alpha: glowAlpha),
                                        blurRadius: glowBlur,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: child,
                                );
                              },
                              child: SizedBox(
                                width: 92,
                                height: 92,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    TweenAnimationBuilder<double>(
                                      tween: Tween<double>(
                                        begin: 0.0,
                                        end: tierProgress,
                                      ),
                                      duration:
                                      const Duration(milliseconds: 1100),
                                      curve: Curves.easeOutCubic,
                                      builder: (context, val, _) {
                                        return SizedBox(
                                          width: 92,
                                          height: 92,
                                          child: CircularProgressIndicator(
                                            value: val,
                                            strokeWidth: 3.5,
                                            backgroundColor: AppColors.roseGold
                                                .withValues(alpha: 0.25),
                                            valueColor:
                                            const AlwaysStoppedAnimation<
                                                Color>(AppColors.primary),
                                          ),
                                        );
                                      },
                                    ),
                                    Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(
                                          colors: [
                                            AppColors.primaryLight,
                                            AppTheme.primary,
                                            AppColors.roseGold,
                                          ],
                                        ),
                                      ),
                                      child: CircleAvatar(
                                        radius: 37,
                                        backgroundColor: AppColors.accentRoseGold,
                                        backgroundImage: hasAvatar
                                            ? NetworkImage(avatarUrl)
                                            : null,
                                        onBackgroundImageError: hasAvatar
                                            ? (_, __) {
                                          if (mounted) {
                                            setState(() =>
                                            _avatarLoadFailed = true);
                                          }
                                        }
                                            : null,
                                        child: !hasAvatar
                                            ? Text(
                                          initial,
                                          style: const TextStyle(
                                            fontSize: 27,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.terracottaDark,
                                          ),
                                        )
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              user?.name ?? 'Art Student',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.35,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              user?.email ?? '',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (user?.city != null &&
                                user!.city!.trim().isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.location_on_rounded,
                                    size: 13,
                                    color: AppColors.terracottaDark,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    user.city!.trim(),
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (user?.bio != null &&
                                user!.bio!.trim().isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.cream.withValues(alpha: 0.7),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color:
                                    AppColors.border.withValues(alpha: 0.8),
                                  ),
                                ),
                                child: Text(
                                  user.bio!.trim(),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildAnimatedStatCard(
                                    label: 'Points',
                                    targetValue: points,
                                    suffix: ' XP',
                                    icon: Icons.emoji_events_rounded,
                                    color: AppColors.amber,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildAnimatedStatCard(
                                    label: 'Streak',
                                    targetValue: streak,
                                    suffix: ' Days',
                                    icon: Icons.local_fire_department_rounded,
                                    color: AppColors.terracottaDark,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _PressScaleWrapper(
                              borderRadius: BorderRadius.circular(15),
                              onTap: () => _openEditProfileModal(context),
                              child: Container(
                                width: double.infinity,
                                height: 46,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppColors.primaryLight,
                                      AppColors.primary,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(15),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.28),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.edit_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Edit Profile Details',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _StaggeredEntrance(
                index: 1,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Curriculum Tier Progression',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                        color: AppColors.accentRoseGold.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${(tierProgress * 100).round()}% Tier',
                        style: const TextStyle(
                          color: AppColors.terracottaDark,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ...curriculumTiers.asMap().entries.map((entry) {
                final idx = entry.key;
                final t = entry.value;
                final code = t['code']!;
                final order = _resolveLevelOrder(code);

                final isCurrent = studentRankNum == order;
                final isCompleted = studentRankNum > order;
                final isLast = idx == curriculumTiers.length - 1;
                final isExpanded = _expandedTierIndex == idx || isCurrent;

                return _StaggeredEntrance(
                  index: idx + 2,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: 30,
                          child: Column(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 350),
                                width: isCurrent ? 24 : 20,
                                height: isCurrent ? 24 : 20,
                                margin: const EdgeInsets.only(top: 18),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isCompleted
                                      ? AppColors.success
                                      : isCurrent
                                      ? AppColors.primary
                                      : AppColors.cardSurface,
                                  border: Border.all(
                                    color: isCompleted
                                        ? AppColors.success
                                        : isCurrent
                                        ? AppColors.primary
                                        : AppColors.border,
                                    width: 2,
                                  ),
                                  boxShadow: isCurrent
                                      ? [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.35),
                                      blurRadius: 8,
                                    ),
                                  ]
                                      : null,
                                ),
                                child: Icon(
                                  isCompleted
                                      ? Icons.check_rounded
                                      : isCurrent
                                      ? Icons.star_rounded
                                      : Icons.lock_outline_rounded,
                                  size: 12,
                                  color: (isCompleted || isCurrent)
                                      ? Colors.white
                                      : AppColors.textMuted,
                                ),
                              ),
                              if (!isLast)
                                Expanded(
                                  child: Container(
                                    width: 2.5,
                                    margin: const EdgeInsets.symmetric(
                                        vertical: 4),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(2),
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: isCompleted
                                            ? [
                                          AppColors.success,
                                          AppColors.success
                                              .withValues(alpha: 0.6),
                                        ]
                                            : isCurrent
                                            ? [
                                          AppColors.primary,
                                          AppColors.border,
                                        ]
                                            : [
                                          AppColors.border,
                                          AppColors.border
                                              .withValues(alpha: 0.5),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _PressScaleWrapper(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              setState(() {
                                _expandedTierIndex =
                                _expandedTierIndex == idx ? null : idx;
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutCubic,
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                gradient: isCurrent
                                    ? LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.cardSurface,
                                    AppColors.accentRoseGold
                                        .withValues(alpha: 0.55),
                                  ],
                                )
                                    : null,
                                color: isCurrent ? null : AppColors.cardSurface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isCurrent
                                      ? AppColors.primary
                                      : AppColors.border,
                                  width: isCurrent ? 1.5 : 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (isCurrent
                                        ? AppColors.primary
                                        : AppColors.textPrimary)
                                        .withValues(
                                        alpha: isCurrent ? 0.12 : 0.04),
                                    blurRadius: 14,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: isCurrent
                                              ? AppColors.accentRoseGold
                                              .withValues(alpha: 0.8)
                                              : AppColors.surfaceMuted,
                                          borderRadius:
                                          BorderRadius.circular(13),
                                          border: Border.all(
                                            color: AppColors.border
                                                .withValues(alpha: 0.75),
                                          ),
                                        ),
                                        child: Text(
                                          t['icon']!,
                                          style: const TextStyle(fontSize: 21),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    t['name']!,
                                                    maxLines: 1,
                                                    overflow:
                                                    TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color:
                                                      AppColors.textPrimary,
                                                      fontWeight:
                                                      FontWeight.w800,
                                                      fontSize: 13.5,
                                                    ),
                                                  ),
                                                ),
                                                if (isCurrent) ...[
                                                  const SizedBox(width: 7),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 7,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.primary,
                                                      borderRadius:
                                                      BorderRadius.circular(
                                                          6),
                                                    ),
                                                    child: const Text(
                                                      'CURRENT',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 9,
                                                        fontWeight:
                                                        FontWeight.w900,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              t['range']!,
                                              style: const TextStyle(
                                                color: AppColors.terracottaDark,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      AnimatedRotation(
                                        turns: isExpanded ? 0.5 : 0.0,
                                        duration:
                                        const Duration(milliseconds: 250),
                                        child: Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: AppColors.textMuted,
                                          size: 20,
                                        ),
                                      ),
                                    ],
                                  ),
                                  AnimatedSize(
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeOutCubic,
                                    child: isExpanded
                                        ? Padding(
                                      padding: const EdgeInsets.only(
                                        top: 10,
                                        left: 2,
                                      ),
                                      child: Text(
                                        t['desc']!,
                                        style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 11.5,
                                          height: 1.35,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildAnimatedStatCard({
    required String label,
    required int targetValue,
    required String suffix,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.15),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 9),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: targetValue),
                duration: const Duration(milliseconds: 950),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return Text(
                    '$value$suffix',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StaggeredEntrance extends StatelessWidget {
  final int index;
  final Widget child;

  const _StaggeredEntrance({
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final ms = (360 + (index * 70)).clamp(360, 880);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
      builder: (context, value, childWidget) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1.0 - value) * 18),
            child: Transform.scale(
              scale: 0.97 + (0.03 * value),
              child: childWidget,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class _PressScaleWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;

  const _PressScaleWrapper({
    required this.child,
    this.onTap,
    required this.borderRadius,
  });

  @override
  State<_PressScaleWrapper> createState() => _PressScaleWrapperState();
}

class _PressScaleWrapperState extends State<_PressScaleWrapper> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown:
      widget.onTap != null ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.onTap != null
          ? (_) {
        setState(() => _pressed = false);
        widget.onTap?.call();
      }
          : null,
      onTapCancel:
      widget.onTap != null ? () => setState(() => _pressed = false) : null,
      child: AnimatedScale(
        scale: _pressed ? 0.965 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}