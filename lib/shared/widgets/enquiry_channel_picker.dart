import 'package:flutter/material.dart';
import '../../core/content/site_content_models.dart';
import '../../core/theme/app_theme.dart';
import 'brand_icons.dart';

/// Asks the visitor how to send an enquiry: WhatsApp, Email or straight to
/// the team. Bottom sheet on mobile, dialog on desktop. Returns `null` when
/// dismissed. Used by the Franchise and Get In Touch pages.
Future<EnquiryChannel?> showEnquiryChannelPicker(BuildContext context) {
  final isDesktop = MediaQuery.of(context).size.width >= 768;

  // Pop with the popup's own context: the dialog lives on the root
  // navigator, while the calling screen sits inside a nested tab navigator.
  // Popping with the screen's context would remove the tab's only page.
  Widget options(BuildContext popupContext) => _EnquiryChannelOptions(
    onSelected: (channel) => Navigator.of(popupContext).pop(channel),
  );

  if (!isDesktop) {
    return showModalBottomSheet<EnquiryChannel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Send your enquiry',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'Choose how you would like to reach us.',
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 20),
              options(context),
            ],
          ),
        ),
      ),
    );
  }

  return showDialog<EnquiryChannel>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('How would you like to send your enquiry?'),
      content: SizedBox(width: 440, child: options(context)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}

/// The three ways to send an enquiry.
class _EnquiryChannelOptions extends StatelessWidget {
  final ValueChanged<EnquiryChannel> onSelected;
  const _EnquiryChannelOptions({required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.primary(context);

    Widget option({
      required EnquiryChannel channel,
      required Widget logo,
      required Color color,
      required String title,
      required String subtitle,
    }) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onSelected(channel),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: color.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: logo,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: color),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        option(
          channel: EnquiryChannel.whatsapp,
          logo: const BrandLogo(Brand.whatsapp, size: 24),
          color: Brand.whatsapp.color,
          title: 'Send via WhatsApp',
          subtitle: 'Opens WhatsApp with your details filled in',
        ),
        option(
          channel: EnquiryChannel.email,
          logo: Icon(Icons.email_rounded, color: Colors.blue.shade600),
          color: Colors.blue.shade600,
          title: 'Send via Email',
          subtitle: 'Opens your email app with your details filled in',
        ),
        option(
          channel: EnquiryChannel.direct,
          logo: Icon(Icons.send_rounded, color: primary),
          color: primary,
          title: 'Submit Enquiry',
          subtitle: 'Send it straight to our team, we will contact you',
        ),
      ],
    );
  }
}
