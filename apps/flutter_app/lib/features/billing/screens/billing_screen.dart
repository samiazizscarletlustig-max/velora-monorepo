import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/tier_repository.dart';

class BillingScreen extends StatelessWidget {
  const BillingScreen({super.key});

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // LEMON SQUEEZY CHECKOUT LINKS
  // Pro = LIVE (real link pasted below)
  //
  // Where to find them:
  // Lemon Squeezy â†’ Store â†’ Products â†’ Velora Pro â†’ Share â†’ Copy link
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  static const String proCheckoutUrl =
      'https://velora-hq.lemonsqueezy.com/checkout/buy/8a124f44-1375-4fca-bc07-a76d9b6229c8';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E1A),
        title: const Text('Plans & Pricing / Ø§Ù„Ø®Ø·Ø· ÙˆØ§Ù„Ø£Ø³Ø¹Ø§Ø±'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFF222938)),
        ),
      ),
      body: FutureBuilder<String>(
        future: TierRepository.getCurrentUserTier(),
        builder: (context, snapshot) {
          final currentTier = snapshot.data ?? 'free';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(48),
            child: Column(
              children: [
                const Text(
                  'Unlock Your Competitive Edge\nØ§ÙØªØ­ Ø¢ÙØ§Ù‚Ùƒ Ø§Ù„ØªÙ†Ø§ÙØ³ÙŠØ©',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Your current plan: ${currentTier.toUpperCase()}\nØ®Ø·Ø·ØªÙƒ Ø§Ù„Ø­Ø§Ù„ÙŠØ©',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, color: Colors.white54),
                ),
                const SizedBox(height: 64),

                // â•â•â• 2 plan cards â•â•â•
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _PricingCard(
                        title: 'Free',
                        titleAr: 'Ù…Ø¬Ø§Ù†ÙŠ',
                        price: '\$0',
                        subtitle: 'Perfect to start',
                        features: const [
                          '3 Competitors',
                          'Scan every 24 hours',
                          '6 Strategic Insights / scan',
                          'Executive Summary',
                          'Community Support',
                        ],
                        buttonText: currentTier == 'free'
                            ? 'Current Plan'
                            : 'Downgrade',
                        isPopular: false,
                        isCurrent: currentTier == 'free',
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Transform.translate(
                        offset: const Offset(0, -12),
                        child: _PricingCard(
                          title: 'Pro',
                          titleAr: 'Ø§Ø­ØªØ±Ø§ÙÙŠ',
                          price: '\$49',
                          period: '/mo',
                          subtitle: 'For growing brands',
                          features: const [
                            '10 Competitors',
                            'Scan every 6 hours',
                            '12 Executive Insights / scan',
                            'Competitive Scorecard',
                            'Quick Wins & Risk Alerts',
                            'Priority Email Support',
                          ],
                          buttonText: currentTier == 'pro'
                              ? 'Current Plan'
                              : 'Upgrade to Pro',
                          isPopular: true,
                          isCurrent: currentTier == 'pro',
                          checkoutUrl: proCheckoutUrl,
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                  ],
                ),
                const SizedBox(height: 64),
                _buildComparisonTable(context, currentTier),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildComparisonTable(BuildContext context, String currentTier) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 1200),
      decoration: BoxDecoration(
        color: const Color(0xFF161B26),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF222938)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF222938))),
            ),
            child: const Text(
              'Feature Comparison / Ù…Ù‚Ø§Ø±Ù†Ø© Ø§Ù„Ù…ÙŠØ²Ø§Øª',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingTextStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white70,
              ),
              dataTextStyle: const TextStyle(color: Colors.white70),
              columns: const [
                DataColumn(label: Text('Feature')),
                DataColumn(label: Text('Free')),
                DataColumn(label: Text('Pro')),
              ],
              rows: [
                _buildTableRow('Competitors', '3', '10'),
                _buildTableRow('Scan Frequency', '24h', '6h'),
                _buildTableRow('Strategic Insights', '6', '12'),
                _buildTableRow('Executive Summary', 'Yes', 'Yes'),
                _buildTableRow('Scorecard & Quick Wins', 'No', 'Yes'),
                _buildTableRow('Price History', 'No', 'Yes'),
                _buildTableRow('PDF Export', 'No', 'Yes'),
                _buildTableRow('Email Alerts', 'No', 'Yes'),
                _buildTableRow('API Access', 'No', 'No'),
                _buildTableRow('Support', 'Community', 'Email 48h'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  DataRow _buildTableRow(
    String feature,
    String free,
    String pro,
  ) {
    return DataRow(
      cells: [
        DataCell(
          Text(
            feature,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        DataCell(Text(free)),
        DataCell(Text(pro)),
      ],
    );
  }
}

class _PricingCard extends StatelessWidget {
  final String title;
  final String titleAr;
  final String price;
  final String? period;
  final String subtitle;
  final List<String> features;
  final String buttonText;
  final bool isPopular;
  final bool isCurrent;
  final String? checkoutUrl;

  const _PricingCard({
    required this.title,
    required this.titleAr,
    required this.price,
    this.period,
    required this.subtitle,
    required this.features,
    required this.buttonText,
    required this.isPopular,
    required this.isCurrent,
    this.checkoutUrl,
  });

  Future<void> _handleClick(BuildContext context) async {
    if (isCurrent) return;

    final url = checkoutUrl;

    if (url == null || url.isEmpty) {
      _showMessage(context, 'Checkout link is not configured yet.');
      return;
    }

    if (url.contains('yourstore.lemonsqueezy.com')) {
      _showMessage(
        context,
        'Replace the placeholder Lemon Squeezy checkout link first.',
      );
      return;
    }

    final uri = Uri.tryParse(url);

    if (uri == null) {
      _showMessage(context, 'Invalid checkout URL.');
      return;
    }

    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      _showMessage(context, 'Could not open checkout page.');
    }
  }

  void _showMessage(BuildContext context, String message) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF161B26).withOpacity(0.8),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isPopular
              ? primaryColor
              : isCurrent
                  ? const Color(0xFF4ADE80)
                  : const Color(0xFF222938),
          width: isPopular || isCurrent ? 2 : 1,
        ),
        boxShadow: isPopular
            ? [
                BoxShadow(
                  color: primaryColor.withOpacity(0.15),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ]
            : [],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isPopular)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: primaryColor.withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      'MOST POPULAR',
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  )
                else if (isCurrent)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4ADE80).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF4ADE80).withOpacity(0.3),
                      ),
                    ),
                    child: const Text(
                      'YOUR PLAN',
                      style: TextStyle(
                        color: Color(0xFF4ADE80),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 28),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  titleAr,
                  style: const TextStyle(fontSize: 14, color: Colors.white38),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      price,
                      style: const TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.bold,
                        height: 1.0,
                        color: Colors.white,
                      ),
                    ),
                    if (period != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8, left: 4),
                        child: Text(
                          period!,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 16,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: isCurrent ? null : () => _handleClick(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isPopular
                        ? primaryColor
                        : isCurrent
                            ? const Color(0xFF222938)
                            : const Color(0xFF2A3142),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    buttonText,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: isCurrent ? Colors.white38 : Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const Divider(color: Color(0xFF222938), height: 1),
                const SizedBox(height: 24),
                ...features.map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: primaryColor,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            f,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              height: 1.4,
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
      ),
    );
  }
}
