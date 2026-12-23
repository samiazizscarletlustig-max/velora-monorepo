import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_colors.dart';
import '../../data/tier_repository.dart';

class BillingScreen extends StatelessWidget {
  const BillingScreen({super.key});

  static const String proCheckoutUrl =
      'https://velora-hq.lemonsqueezy.com/checkout/buy/8a124f44-1375-4fca-bc07-a76d9b6229c8';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const primaryColor = AppColors.darkAccent;

    return Scaffold(
      backgroundColor: AppColors.getBackground(isDark),
      appBar: AppBar(
        backgroundColor: AppColors.getBackground(isDark),
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Plans & Pricing',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.getBorder(isDark)),
        ),
      ),
      body: FutureBuilder<String>(
        future: TierRepository.getCurrentUserTier(),
        builder: (context, snapshot) {
          final currentTier = snapshot.data ?? 'free';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  'Unlock Your Competitive Edge',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your current plan: ${currentTier.toUpperCase()}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.getSecondaryText(isDark),
                      ),
                ),
                const SizedBox(height: 48),

                // ═══ 2 Plan Cards ═══
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth > 800;
                    if (isWide) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _PricingCard(
                              title: 'Free',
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
                              isDark: isDark,
                              primaryColor: primaryColor,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _PricingCard(
                              title: 'Pro',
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
                              isDark: isDark,
                              primaryColor: primaryColor,
                            ),
                          ),
                        ],
                      );
                    } else {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _PricingCard(
                            title: 'Free',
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
                            isDark: isDark,
                            primaryColor: primaryColor,
                          ),
                          const SizedBox(height: 16),
                          _PricingCard(
                            title: 'Pro',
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
                            isDark: isDark,
                            primaryColor: primaryColor,
                          ),
                        ],
                      );
                    }
                  },
                ),
                const SizedBox(height: 48),
                _buildComparisonTable(context, currentTier, isDark),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildComparisonTable(BuildContext context, String currentTier, bool isDark) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 1000),
      decoration: BoxDecoration(
        color: AppColors.getSurface(isDark),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.getBorder(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Feature Comparison',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          const Divider(height: 1, thickness: 1),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingTextStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.getSecondaryText(isDark),
                  ),
              dataTextStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.getSecondaryText(isDark),
                  ),
              dividerThickness: 1,
              headingRowColor: WidgetStateProperty.all(
                isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
              ),
              columns: const [
                DataColumn(label: Text('Feature')),
                DataColumn(label: Text('Free')),
                DataColumn(label: Text('Pro')),
              ],
              rows: [
                _buildTableRow(context, 'Competitors', '3', '10', isDark),
                _buildTableRow(context, 'Scan Frequency', '24h', '6h', isDark),
                _buildTableRow(context, 'Strategic Insights', '6', '12', isDark),
                _buildTableRow(context, 'Executive Summary', 'Yes', 'Yes', isDark),
                _buildTableRow(context, 'Scorecard & Quick Wins', 'No', 'Yes', isDark),
                _buildTableRow(context, 'Price History', 'No', 'Yes', isDark),
                _buildTableRow(context, 'PDF Export', 'No', 'Yes', isDark),
                _buildTableRow(context, 'Email Alerts', 'No', 'Yes', isDark),
                _buildTableRow(context, 'API Access', 'No', 'No', isDark),
                _buildTableRow(context, 'Support', 'Community', 'Email 48h', isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  DataRow _buildTableRow(BuildContext context, String feature, String free, String pro, bool isDark) {
    bool isProBetter(String val) => val == 'Yes' || val == '10' || val == '6h' || val == '12' || val == 'Email 48h';

    return DataRow(
      cells: [
        DataCell(
          Text(
            feature,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppColors.getPrimaryText(isDark),
                ),
          ),
        ),
        DataCell(
          Text(
            free,
            style: TextStyle(
              color: isProBetter(free) ? AppColors.success : AppColors.getSecondaryText(isDark),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        DataCell(
          Text(
            pro,
            style: TextStyle(
              color: isProBetter(pro) ? AppColors.success : AppColors.getSecondaryText(isDark),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════
// PRICING CARD
// ═══════════════════════════════════════════
class _PricingCard extends StatelessWidget {
  final String title;
  final String price;
  final String? period;
  final String subtitle;
  final List<String> features;
  final String buttonText;
  final bool isPopular;
  final bool isCurrent;
  final String? checkoutUrl;
  final bool isDark;
  final Color primaryColor;

  const _PricingCard({
    required this.title,
    required this.price,
    this.period,
    required this.subtitle,
    required this.features,
    required this.buttonText,
    required this.isPopular,
    required this.isCurrent,
    this.checkoutUrl,
    required this.isDark,
    required this.primaryColor,
  });

  Future<void> _handleClick(BuildContext context) async {
    if (isCurrent) return;

    final url = checkoutUrl;
    if (url == null || url.isEmpty) {
      _showMessage(context, 'Checkout link is not configured yet.');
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
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.getSurface(isDark),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.getSurface(isDark),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isPopular
              ? primaryColor.withOpacity(0.5)
              : isCurrent
                  ? AppColors.success.withOpacity(0.5)
                  : AppColors.getBorder(isDark),
          width: isPopular || isCurrent ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isPopular)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: primaryColor.withOpacity(0.25)),
                ),
                child: Text(
                  'MOST POPULAR',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              )
            else if (isCurrent)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.success.withOpacity(0.25)),
                ),
                child: const Text(
                  'YOUR PLAN',
                  style: TextStyle(
                    color: AppColors.success,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              )
            else
              const SizedBox(height: 24),
            
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.getSecondaryText(isDark),
                  ),
            ),
            const SizedBox(height: 20),
            
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1,
                      ),
                ),
                if (period != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4, left: 4),
                    child: Text(
                      period!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.getSecondaryText(isDark),
                          ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            
            ElevatedButton(
              onPressed: isCurrent ? null : () => _handleClick(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: isPopular
                    ? primaryColor
                    : AppColors.getSurface(isDark),
                foregroundColor: isPopular
                    ? Colors.white
                    : AppColors.getPrimaryText(isDark),
                minimumSize: const Size(double.infinity, 40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: isCurrent || !isPopular
                      ? BorderSide(color: AppColors.getBorder(isDark))
                      : BorderSide.none,
                ),
                elevation: 0,
              ),
              child: Text(
                buttonText,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Divider(height: 1, thickness: 1),
            const SizedBox(height: 20),
            
            ...features.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: primaryColor,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        f,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.getSecondaryText(isDark),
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
    );
  }
}
