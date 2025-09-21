// lib/widgets/settings_section.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';

class SettingsSection extends StatelessWidget {
  const SettingsSection({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Settings',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          ListenableBuilder(
            listenable: Provider.of<ThemeProvider>(context),
            builder: (BuildContext context, Widget? child) {
              final themeProvider = context.read<ThemeProvider>();
              final isDark = themeProvider.themeMode == ThemeMode.dark;
              
              return SwitchListTile(
                title: Text(
                  'Dark Mode',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                value: isDark,
                onChanged: (_) => themeProvider.toggleTheme(),
                secondary: Icon(
                  isDark ? Icons.dark_mode : Icons.light_mode,
                  color: Theme.of(context).primaryColor,
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text('Notifications'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Handle notifications settings
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.privacy_tip),
            title: const Text('Privacy'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Handle privacy settings
            },
          ),
        ],
      ),
    );
  }
}