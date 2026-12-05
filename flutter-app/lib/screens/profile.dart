import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../state/auth.dart';
import '../theme.dart';
import '../util.dart';
import 'login.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editName(BuildContext context, AuthState auth) async {
    final controller = TextEditingController(text: auth.user?.name ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Name'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty || !context.mounted) return;
    try {
      await auth.updateName(name);
      if (context.mounted) toast(context, 'Name updated');
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    }
  }

  Future<void> _delete(BuildContext context, AuthState auth) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
        title: const Text('Delete your account?'),
        content: const Text(
          'This permanently deletes your account, saved places, saved trips, reviews and posts. It cannot be undone.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    try {
      await auth.deleteAccount();
      if (context.mounted) toast(context, 'Your account has been deleted.');
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final user = auth.user;
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Brand.green.withAlpha(36),
                    child: Text(
                      user == null
                          ? '?'
                          : user.displayName.characters.first.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Brand.green),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user?.displayName ?? 'Guest',
                            style: t.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(user?.phone ?? user?.email ?? 'Not signed in',
                            style: t.bodyMedium?.copyWith(color: Brand.muted)),
                      ],
                    ),
                  ),
                  if (user != null)
                    IconButton(
                      tooltip: 'Edit name',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _editName(context, auth),
                    ),
                ],
              ),
            ),
          ),
          if (user == null) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => requireSignIn(context,
                  reason: 'Sign in or create an account.'),
              child: const Text('Sign in or create account'),
            ),
          ],
          const SizedBox(height: 20),
          _Group(children: [
            _Row(
                icon: Icons.privacy_tip_outlined,
                label: 'Privacy policy',
                onTap: () => openUrl(context, kPrivacyUrl)),
            _Row(
                icon: Icons.description_outlined,
                label: 'Terms of service',
                onTap: () => openUrl(context, kTermsUrl)),
            _Row(
              icon: Icons.mail_outline_rounded,
              label: 'Contact support',
              onTap: () => openUrl(
                  context, 'mailto:$kSupportEmail?subject=Saafera%20app'),
            ),
            _Row(
                icon: Icons.language_rounded,
                label: 'Open saafera.com',
                onTap: () => openUrl(context, kSiteUrl)),
          ]),
          if (user != null) ...[
            const SizedBox(height: 16),
            _Group(children: [
              _Row(
                  icon: Icons.logout_rounded,
                  label: 'Log out',
                  onTap: () => auth.logout()),
              _Row(
                icon: Icons.delete_forever_outlined,
                label: 'Delete account',
                danger: true,
                onTap: () => _delete(context, auth),
              ),
            ]),
          ] else if (auth.guest) ...[
            const SizedBox(height: 16),
            _Group(children: [
              _Row(
                  icon: Icons.logout_rounded,
                  label: 'Leave guest mode',
                  onTap: () => auth.logout()),
            ]),
          ],
          const SizedBox(height: 24),
          Center(
              child: Text('Saafera · Made by Rexovi Technologies',
                  style: t.bodySmall?.copyWith(color: Brand.muted))),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 56),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.danger = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? Colors.redAccent : null;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label,
          style: TextStyle(color: color, fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
