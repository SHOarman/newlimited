import 'package:flutter/material.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy',
            style:
                TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xfff50083)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Privacy Policy',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87),
            ),
            const SizedBox(height: 16),
            Text(
              'Last Updated: July 2026',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
            const SizedBox(height: 24),
            const Text(
              'Your privacy is important to us. This privacy policy describes how Limlat collects, uses, and shares your personal information.',
              style:
                  TextStyle(fontSize: 16, height: 1.5, color: Colors.black87),
            ),
            const SizedBox(height: 24),
            _buildSectionTitle('1. Information We Collect'),
            _buildSectionText(
                'We collect information you provide directly to us, such as when you create or modify your account, request support, or communicate with us.'),
            _buildSectionTitle('2. How We Use Your Information'),
            _buildSectionText(
                'We use the information we collect to provide, maintain, and improve our services, to develop new features, and to protect Limlat and our users.'),
            _buildSectionTitle('3. Sharing of Information'),
            _buildSectionText(
                'We do not share your personal information with third parties except as described in this privacy policy or with your explicit consent.'),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20.0, bottom: 8.0),
      child: Text(title,
          style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xfff50083))),
    );
  }

  Widget _buildSectionText(String text) {
    return Text(text,
        style:
            const TextStyle(fontSize: 15, height: 1.5, color: Colors.black87));
  }
}

class TermsOfServicePage extends StatelessWidget {
  const TermsOfServicePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms of Service',
            style:
                TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xfff50083)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Terms of Service',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87),
            ),
            const SizedBox(height: 16),
            Text(
              'Last Updated: July 2026',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
            const SizedBox(height: 24),
            const Text(
              'Welcome to Limlat. By accessing or using our services, you agree to be bound by these Terms of Service.',
              style:
                  TextStyle(fontSize: 16, height: 1.5, color: Colors.black87),
            ),
            const SizedBox(height: 24),
            _buildSectionTitle('1. Acceptance of Terms'),
            _buildSectionText(
                'By using our platform, you confirm that you accept these terms and agree to comply with them. If you do not agree, you must not use our services.'),
            _buildSectionTitle('2. User Accounts'),
            _buildSectionText(
                'When you create an account with us, you must provide information that is accurate, complete, and current at all times. Failure to do so constitutes a breach of the terms.'),
            _buildSectionTitle('3. Limitation of Liability'),
            _buildSectionText(
                'In no event shall Limlat, nor its directors, employees, partners, agents, suppliers, or affiliates, be liable for any indirect, incidental, special, consequential, or punitive damages.'),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20.0, bottom: 8.0),
      child: Text(title,
          style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xfff50083))),
    );
  }

  Widget _buildSectionText(String text) {
    return Text(text,
        style:
            const TextStyle(fontSize: 15, height: 1.5, color: Colors.black87));
  }
}

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Support',
            style:
                TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xfff50083)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Support Center',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87),
            ),
            const SizedBox(height: 16),
            Text(
              'How can we help you today?',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
            const SizedBox(height: 32),
            _buildSupportOption(
              icon: Icons.email_outlined,
              title: 'Email Support',
              description:
                  'Send us an email at support@limlat.com. We usually respond within 24 hours.',
            ),
            const SizedBox(height: 20),
            _buildSupportOption(
              icon: Icons.help_outline,
              title: 'Frequently Asked Questions',
              description:
                  'Browse our help documentation and guides to resolve issues quickly.',
            ),
            const SizedBox(height: 20),
            _buildSupportOption(
              icon: Icons.chat_bubble_outline,
              title: 'Community Forums',
              description:
                  'Ask questions and share solutions with other Limlat users.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupportOption(
      {required IconData icon,
      required String title,
      required String description}) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xfff50083), size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87)),
                  const SizedBox(height: 6),
                  Text(description,
                      style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                          height: 1.4)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
