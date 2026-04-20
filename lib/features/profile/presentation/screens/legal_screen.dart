import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';

/// Generic legal document screen (Terms of Service / Privacy Policy).
class LegalScreen extends StatelessWidget {
  const LegalScreen({
    super.key,
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  /// Terms of Service.
  factory LegalScreen.termsOfService() {
    return const LegalScreen(
      title: 'Terms of Service',
      body: _termsOfService,
    );
  }

  /// Privacy Policy.
  factory LegalScreen.privacyPolicy() {
    return const LegalScreen(
      title: 'Privacy Policy',
      body: _privacyPolicy,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        LucideIcons.arrowLeft,
                        color: colors.textSecondary,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    title,
                    style: GoogleFonts.bricolageGrotesque(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            // Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Text(
                  body,
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    height: 1.6,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _termsOfService = '''
Last updated: February 2026

1. ACCEPTANCE OF TERMS

By downloading, installing, or using SquadUp ("the App"), you agree to be bound by these Terms of Service ("Terms"). If you do not agree to these Terms, do not use the App.

2. ELIGIBILITY

You must be at least 18 years old to use SquadUp. By using the App, you represent and warrant that you are at least 18 years of age.

3. ACCOUNT REGISTRATION

You are responsible for maintaining the confidentiality of your account credentials and for all activities that occur under your account. You agree to provide accurate and complete information during registration.

4. USER CONDUCT

You agree not to:
- Use the App for any unlawful purpose
- Harass, threaten, or intimidate other users
- Post offensive, abusive, or inappropriate content
- Create fake profiles or misrepresent your identity
- Use automated systems to access the App
- Interfere with the proper functioning of the App

5. BLITZ SESSIONS AND MATCHING

SquadUp facilitates group-to-group discovery through time-limited Blitz sessions. We do not guarantee matches or the quality of interactions. Users participate in meetups at their own risk.

6. SAFETY

When meeting other groups in person, exercise caution. Meet in public places, inform someone of your plans, and trust your instincts. SquadUp is not responsible for the actions of its users.

7. CONTENT AND INTELLECTUAL PROPERTY

You retain ownership of content you upload. By posting content, you grant SquadUp a non-exclusive, royalty-free license to use, display, and distribute that content within the App.

8. PRIVACY

Your use of the App is also governed by our Privacy Policy. By using SquadUp, you consent to the collection and use of your information as described therein.

9. TERMINATION

We reserve the right to suspend or terminate your account at any time for violation of these Terms or for any other reason at our discretion.

10. DISCLAIMER OF WARRANTIES

The App is provided "as is" without warranties of any kind, whether express or implied.

11. LIMITATION OF LIABILITY

SquadUp shall not be liable for any indirect, incidental, special, consequential, or punitive damages arising from your use of the App.

12. CHANGES TO TERMS

We may update these Terms from time to time. Continued use of the App after changes constitutes acceptance of the new Terms.

13. CONTACT

For questions about these Terms, contact us at support@squadup.app.
''';

  static const _privacyPolicy = '''
Last updated: February 2026

1. INFORMATION WE COLLECT

Personal Information:
- Name, email address, and profile photo
- Location data (when you start a Blitz session)
- Group membership and activity preferences
- Chat messages and interaction history

Device Information:
- Device type and operating system
- Unique device identifiers
- Push notification tokens

2. HOW WE USE YOUR INFORMATION

We use your information to:
- Provide and improve the SquadUp service
- Match groups based on interests, location, and activity preferences
- Send push notifications about matches, messages, and session updates
- Generate aggregated heat map data (anonymized)
- Prevent fraud and ensure user safety

3. LOCATION DATA

SquadUp collects location data only during active Blitz sessions and for heat map functionality. Location data is:
- Collected only with your explicit permission
- Used to match nearby groups and display heat map zones
- Aggregated and anonymized for zone statistics
- Never sold to third parties

4. DATA SHARING

We do not sell your personal information. We may share data with:
- Other users (profile information visible during Blitz sessions)
- Service providers (Firebase, hosting infrastructure)
- Law enforcement (when required by law)

5. DATA RETENTION

- Active account data: Retained while your account is active
- Chat messages: Retained for the lifetime of the match
- Location logs: Retained for 30 days, then automatically deleted
- Account deletion: All personal data deleted within 30 days of request

6. YOUR RIGHTS

You have the right to:
- Access your personal data
- Correct inaccurate data
- Delete your account and data
- Export your data
- Opt out of location tracking

7. DATA SECURITY

We implement industry-standard security measures including encrypted data transmission (HTTPS/TLS), secure authentication (Firebase Auth), and access controls.

8. CHILDREN'S PRIVACY

SquadUp is not intended for users under 18. We do not knowingly collect information from minors.

9. CHANGES TO THIS POLICY

We may update this Privacy Policy from time to time. We will notify you of significant changes through the App.

10. CONTACT

For privacy-related questions or data deletion requests, contact us at privacy@squadup.app.
''';
}
