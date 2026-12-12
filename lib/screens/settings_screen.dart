/// Settings screen for configuring reviewer names and app preferences.
///
/// Allows customizing the two reviewer profiles and viewing app info.
library;

import 'package:material_ui/material_ui.dart';

import '../models/reviewer.dart';
import '../services/database_service.dart';
import '../services/review_service.dart';

/// Settings screen for the app.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final ReviewerService _reviewerService = ReviewerService.shared();
  final _reviewer1Controller = TextEditingController();
  final _reviewer2Controller = TextEditingController();

  List<Reviewer> _reviewers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReviewers();
  }

  @override
  void dispose() {
    _reviewer1Controller.dispose();
    _reviewer2Controller.dispose();
    super.dispose();
  }

  Future<void> _loadReviewers() async {
    setState(() => _isLoading = true);
    try {
      final reviewers = await _reviewerService.getAllReviewers();
      if (mounted) {
        setState(() {
          _reviewers = reviewers;
          _isLoading = false;
          if (reviewers.length >= 2) {
            _reviewer1Controller.text = reviewers[0].name;
            _reviewer2Controller.text = reviewers[1].name;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to load reviewers: $e')));
      }
    }
  }

  Future<void> _saveReviewerNames() async {
    if (_reviewers.length < 2) return;

    final name1 = _reviewer1Controller.text.trim();
    final name2 = _reviewer2Controller.text.trim();
    if (name1.isEmpty || name2.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reviewer names cannot be empty')),
      );
      return;
    }

    try {
      final reviewer1 = _reviewers[0].copyWith(name: name1);
      final reviewer2 = _reviewers[1].copyWith(name: name2);

      await _reviewerService.updateReviewer(reviewer1);
      await _reviewerService.updateReviewer(reviewer2);

      if (mounted) {
        setState(() {
          _reviewers[0] = reviewer1;
          _reviewers[1] = reviewer2;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reviewer names saved'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to save names: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Reviewer profiles section
                _SectionHeader(title: 'Reviewer Profiles'),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Configure the names for the two reviewers. These names are used when adding or viewing reviews.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colourScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _ReviewerNameField(
                          label: 'Reviewer 1',
                          controller: _reviewer1Controller,
                          iconColor: colourScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        _ReviewerNameField(
                          label: 'Reviewer 2',
                          controller: _reviewer2Controller,
                          iconColor: colourScheme.secondary,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _saveReviewerNames,
                            child: const Text('Save Names'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // App info section
                _SectionHeader(title: 'About'),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      _SettingsTile(
                        leading: const Icon(Icons.info_outline),
                        title: 'App Version',
                        subtitle: '1.0.0',
                        onTap: null,
                      ),
                      const Divider(height: 1, indent: 72),
                      _SettingsTile(
                        leading: const Icon(Icons.description_outlined),
                        title: 'License',
                        subtitle: 'View open source licenses',
                        onTap: () => _showLicenses(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Data section
                _SectionHeader(title: 'Data'),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      _SettingsTile(
                        leading: const Icon(Icons.storage_outlined),
                        title: 'Local Storage',
                        subtitle: 'All data is stored locally on your device using SQLite',
                        onTap: null,
                      ),
                      const Divider(height: 1, indent: 72),
                      _SettingsTile(
                        leading: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        title: 'Reset All Data',
                        subtitle: 'Permanently delete all drinks, reviews, and settings',
                        titleStyle: TextStyle(color: colourScheme.error),
                        onTap: _showResetConfirmation,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  void _showLicenses(BuildContext context) {
    showLicensePage(
      context: context,
      applicationName: 'Drinks Catalogue',
      applicationVersion: '1.0.0',
    );
  }

  void _showResetConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset All Data?'),
        content: const Text(
          'This will permanently delete all drinks, reviews, and reviewer names. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _resetData();
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  Future<void> _resetData() async {
    try {
      await databaseService.deleteDatabase();
      await ReviewerService.shared().initializeDefaults();

      if (mounted) {
        setState(() {
          _reviewers = [];
          _reviewer1Controller.text = Reviewer.defaultReviewer1.name;
          _reviewer2Controller.text = Reviewer.defaultReviewer2.name;
        });
        _loadReviewers();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All data has been reset')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to reset data: $e')));
      }
    }
  }
}

/// Section header widget.
class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        title,
        style: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Text field for reviewer name.
class _ReviewerNameField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final Color iconColor;

  const _ReviewerNameField({
    required this.label,
    required this.controller,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: CircleAvatar(
          radius: 16,
          backgroundColor: iconColor.withValues(alpha: 0.2),
          child: Text(
            label.contains('1') ? '1' : '2',
            style: TextStyle(
              color: iconColor,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ),
        border: const OutlineInputBorder(),
      ),
      textCapitalization: TextCapitalization.words,
    );
  }
}

/// Settings tile widget.
class _SettingsTile extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final TextStyle? titleStyle;

  const _SettingsTile({
    required this.leading,
    required this.title,
    this.subtitle,
    this.onTap,
    this.titleStyle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return ListTile(
      leading: leading,
      title: Text(title, style: titleStyle ?? textTheme.titleMedium),
      subtitle: subtitle != null
          ? Text(subtitle!, style: textTheme.bodySmall)
          : null,
      trailing: onTap != null ? const Icon(Icons.chevron_right) : null,
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}
