import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/localization/app_text.dart';
import '../../../../core/widgets/gs_app_bar.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  String query = '';
  static const supportEmail = 'support@blightscan.example';
  static const faqs = [
    (
      'How do I scan a tomato leaf?',
      'Tap the scan button, capture or upload a clear tomato leaf image, and keep the leaf in good light for better analysis.',
    ),
    (
      'What disease is supported?',
      'BlightScan focuses on Tomato Late Blight and healthy tomato leaves. Demo results are examples, not diagnoses.',
    ),
    (
      'Can I rely on a demo result?',
      'No. Demo mode shows sample results only. Consult a local agricultural expert before making treatment decisions.',
    ),
    (
      'How do I change my profile picture?',
      'Open Profile, tap your picture, choose a photo, crop it and confirm the preview.',
    ),
    (
      'How do I change the app language?',
      'Open App Settings and choose English or Urdu. Your choice is saved automatically.',
    ),
  ];
  Future<void> email() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText('Email Support'),
        content: const AppText(
          'The support address is a placeholder. You can preview an email draft; official support will be available later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const AppText('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const AppText('Preview email'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final ok = await launchUrl(
        Uri(
          scheme: 'mailto',
          path: supportEmail,
          query: 'subject=BlightScan%20Support',
        ),
        mode: LaunchMode.externalApplication,
      );
      if (!ok) throw StateError('No email app');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText('No email app is available on this device.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final matches = faqs
        .where(
          (f) => ('${f.$1} ${f.$2} ${tr(context, f.$1)} ${tr(context, f.$2)}')
              .toLowerCase()
              .contains(query.toLowerCase()),
        )
        .toList();
    return Scaffold(
      appBar: const GSAppBar(title: 'Help & Support'),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            onChanged: (s) => setState(() => query = s),
            decoration: InputDecoration(
              hintText: tr(context, 'Search for help...'),
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 28),
          const AppText(
            'Common Questions',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (matches.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: AppText('No matching questions'),
            ),
          for (final faq in matches)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ExpansionTile(
                title: AppText(faq.$1),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    child: AppText(faq.$2),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          const AppText(
            'Contact Us',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              onTap: email,
              leading: const Icon(Icons.mail_outline),
              title: const AppText('Email Support'),
              subtitle: const AppText(
                'Placeholder — official email coming soon',
              ),
              trailing: const Icon(Icons.open_in_new),
            ),
          ),
        ],
      ),
    );
  }
}
