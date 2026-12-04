import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/community_provider.dart';
import '../main_navigation_screen.dart';

class PostWinScreen extends StatefulWidget {
  const PostWinScreen({super.key});

  @override
  State<PostWinScreen> createState() => _PostWinScreenState();
}

class _PostWinScreenState extends State<PostWinScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  bool _isSubmitting = false;
  VoidCallback? _restoreBottomBar;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _restoreBottomBar ??= MainNavigationScreen.hideBottomBar(context);
      }
    });
  }

  @override
  void dispose() {
    _restoreBottomBar?.call();
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _handlePost() async {
    if (_isSubmitting) return;

    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty || content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter both title and description')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final comm = context.read<CommunityProvider>();
    final navigator = Navigator.of(context);
    final rootMessenger = ScaffoldMessenger.of(context);

    try {
      await comm.postWin(title: title, achievement: content);
      if (!mounted) return;

      navigator.pop(true);

      rootMessenger.showSnackBar(
        const SnackBar(
          content: Text('Celebration win posted to student community wall! 🎉'),
          backgroundColor: AppTheme.accentGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not post win: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Post Community Win'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Celebrate Your Art Milestone',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Finished a difficult resin piece? Made your first client sale? Share it with the community to inspire your peers!',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 24),
            const Text('Win Headline', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              enabled: !_isSubmitting,
              decoration: const InputDecoration(hintText: 'e.g. Sold my first geode clock for ₹4,500! 🎉'),
            ),
            const SizedBox(height: 18),
            const Text('Story & Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 8),
            TextField(
              controller: _contentController,
              enabled: !_isSubmitting,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Share what you made, how long it took, what technique worked best, and advice for fellow students...',
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isSubmitting ? null : _handlePost,
              child: Text(_isSubmitting ? 'Sharing...' : 'Share Win on Community Feed'),
            ),
          ],
        ),
      ),
    );
  }
}