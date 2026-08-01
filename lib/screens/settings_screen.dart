import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _messageController;
  bool _savingName = false;
  bool _savingMessage = false;
  String? _nameError;
  String? _messageError;

  static const _defaultPreview = '{Your name} is available to hang out!';

  @override
  void initState() {
    super.initState();
    final user = context.read<AppState>().currentUser;
    _nameController = TextEditingController(text: user?.name ?? '');
    _messageController = TextEditingController(text: user?.availabilityMessage ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Name can\'t be blank');
      return;
    }
    setState(() {
      _savingName = true;
      _nameError = null;
    });
    try {
      await context.read<AppState>().setName(name);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved')),
        );
      }
    } catch (e) {
      setState(() => _nameError = 'Failed to save: $e');
    } finally {
      if (mounted) setState(() => _savingName = false);
    }
  }

  Future<void> _saveMessage() async {
    setState(() {
      _savingMessage = true;
      _messageError = null;
    });
    try {
      final text = _messageController.text.trim();
      await context.read<AppState>().setAvailabilityMessage(text.isEmpty ? null : text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved')),
        );
      }
    } catch (e) {
      setState(() => _messageError = 'Failed to save: $e');
    } finally {
      if (mounted) setState(() => _savingMessage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Your name',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'This is what friends see for you throughout the app.',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            maxLength: 60,
            decoration: const InputDecoration(
              hintText: 'Your name',
              border: OutlineInputBorder(),
            ),
          ),
          if (_nameError != null) ...[
            const SizedBox(height: 8),
            Text(_nameError!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _savingName ? null : _saveName,
              child: _savingName
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save'),
            ),
          ),
          const SizedBox(height: 32),
          const Divider(),
          const SizedBox(height: 24),
          Text(
            'Your availability message',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            "This is what your friends see notified with when you turn your availability on. "
            "Leave it blank to use the default: \"$_defaultPreview\"",
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _messageController,
            maxLength: 200,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'e.g. Free to hang out, come by!',
              border: OutlineInputBorder(),
            ),
          ),
          if (_messageError != null) ...[
            const SizedBox(height: 8),
            Text(_messageError!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _savingMessage ? null : _saveMessage,
              child: _savingMessage
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save'),
            ),
          ),
          const SizedBox(height: 32),
          const Divider(),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.read<AppState>().signOut(),
              icon: const Icon(Icons.logout),
              label: const Text('Sign out'),
            ),
          ),
        ],
      ),
    );
  }
}
