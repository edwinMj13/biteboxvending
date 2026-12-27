import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/content/content_providers.dart';
import '../../../../core/content/site_content_models.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/custom_button.dart';
import '../../../../shared/widgets/custom_text_field.dart';
import '../../../../shared/widgets/footer_section.dart';
import '../../../../shared/widgets/screen_title.dart';
import '../../../../shared/widgets/brand_icons.dart';
import '../../../../shared/widgets/enquiry_channel_picker.dart';
import '../../../../shared/validators/form_validators.dart';

class GetInTouchScreen extends ConsumerStatefulWidget {
  const GetInTouchScreen({super.key});

  @override
  ConsumerState<GetInTouchScreen> createState() => _GetInTouchScreenState();
}

class _GetInTouchScreenState extends ConsumerState<GetInTouchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();

  bool _isSubmitting = false;
  bool _submitSuccess = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  String? _encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map(
          (MapEntry<String, String> e) =>
              '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}',
        )
        .join('&');
  }

  EnquiryChannel _sentVia = EnquiryChannel.direct;

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    final channel = await showEnquiryChannelPicker(context);
    if (channel == null) return;
    await _sendEnquiry(channel);
  }

  Future<void> _sendEnquiry(EnquiryChannel channel) async {
    setState(() => _isSubmitting = true);

    final contact = ref.read(contactProvider);
    final enquiry = ContactEnquiry(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      subject: _subjectController.text.trim(),
      message: _messageController.text.trim(),
      channel: channel,
    );

    // Open WhatsApp / email first, while the browser still treats this as
    // a user action (pop-up blockers reject delayed window opens).
    var launched = true;
    if (channel == EnquiryChannel.whatsapp) {
      launched = await _tryLaunch(
        Uri.parse(contact.whatsappUrl(enquiry.toMessageText())),
      );
    } else if (channel == EnquiryChannel.email) {
      launched = await _tryLaunch(
        Uri(
          scheme: 'mailto',
          path: contact.email,
          query: _encodeQueryParameters({
            'subject': enquiry.subject.isNotEmpty
                ? enquiry.subject
                : 'BiteBox Enquiry from ${enquiry.name}',
            'body': enquiry.toMessageText(),
          }),
        ),
      );
    }

    // Always store the enquiry so it shows up in the admin portal.
    var saved = true;
    try {
      await ref
          .read(contentRepositoryProvider)
          .submitContactEnquiry(enquiry)
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      saved = false;
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final succeeded = channel == EnquiryChannel.direct ? saved : launched;
    if (!succeeded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            channel == EnquiryChannel.direct
                ? 'Could not submit your message. Please try WhatsApp or Email.'
                : 'Could not open ${channel.label}. Please try another option.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _sentVia = channel;
      _submitSuccess = true;
    });

    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() => _submitSuccess = false);
        _nameController.clear();
        _emailController.clear();
        _subjectController.clear();
        _messageController.clear();
      }
    });
  }

  Future<bool> _tryLaunch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 768;
    final contact = ref.watch(contactProvider);

    return SingleChildScrollView(
      child: Column(
        children: [
          // Banner
          _buildBannerSection(isDesktop),

          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 64 : 20,
              vertical: 60,
            ),
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Flex(
                  direction: isDesktop ? Axis.horizontal : Axis.vertical,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Contact Info & Direct Actions
                    Expanded(
                      flex: isDesktop ? 5 : 0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const ScreenTitle(
                            title: 'Contact Us',
                            subtitle:
                                'Have a question about our vending machines, refunds, or operations? Reach out directly.',
                          ),
                          const SizedBox(height: 32),
                          _buildContactInfoTile(
                            context,
                            icon: Icons.location_on_rounded,
                            title: 'Headquarters',
                            content: contact.address,
                          ),
                          _buildContactInfoTile(
                            context,
                            icon: Icons.phone_rounded,
                            title: 'Call Support',
                            content: contact.phone,
                            onTap: () => _launchUrl('tel:${contact.phoneDial}'),
                          ),
                          _buildContactInfoTile(
                            context,
                            icon: Icons.email_rounded,
                            title: 'Email Address',
                            content: contact.email,
                            onTap: () => _launchUrl('mailto:${contact.email}'),
                          ),
                          const SizedBox(height: 32),
                          const Text(
                            'Quick Chat Channels',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Full-width stacked buttons on mobile, side by side on desktop.
                          Wrap(
                            spacing: 16,
                            runSpacing: 12,
                            children: [
                              BrandButton(
                                brand: Brand.whatsapp,
                                text: 'Chat on WhatsApp',
                                expand: !isDesktop,
                                onPressed: () =>
                                    _launchUrl(contact.whatsappUrl()),
                              ),
                              if (contact.instagramUrl.isNotEmpty)
                                BrandButton(
                                  brand: Brand.instagram,
                                  text: 'Follow on Instagram',
                                  expand: !isDesktop,
                                  onPressed: () =>
                                      _launchUrl(contact.instagramUrl),
                                ),
                              if (contact.facebookUrl.isNotEmpty)
                                BrandButton(
                                  brand: Brand.facebook,
                                  text: 'Follow on Facebook',
                                  expand: !isDesktop,
                                  onPressed: () =>
                                      _launchUrl(contact.facebookUrl),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (isDesktop) const SizedBox(width: 64),
                    if (!isDesktop) const SizedBox(height: 40),

                    // Contact Form Card
                    Expanded(
                      flex: isDesktop ? 6 : 0,
                      child: Container(
                        decoration: AppTheme.cardDecoration(context).copyWith(
                          border: Border.all(
                            color: AppTheme.primary(
                              context,
                            ).withValues(alpha: 0.18),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary(
                                context,
                              ).withValues(alpha: 0.05),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(isDesktop ? 32.0 : 20.0),
                          child: _submitSuccess
                              ? _buildSuccessWidget()
                              : Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Send a Message',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Fill in the contact form below and we will get back to you.',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.black54,
                                        ),
                                      ),
                                      const Divider(height: 32),
                                      CustomTextField(
                                        controller: _nameController,
                                        label: 'Your Name',
                                        hint: 'Enter your name',
                                        prefixIcon: Icons.person_outline,
                                        validator: FormValidators.name,
                                        inputFormatters:
                                            FormValidators.nameFormatters,
                                        textCapitalization:
                                            TextCapitalization.words,
                                        textInputAction: TextInputAction.next,
                                        autofillHints: const [
                                          AutofillHints.name,
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      CustomTextField(
                                        controller: _emailController,
                                        label: 'Email Address',
                                        hint: 'Enter your email address',
                                        prefixIcon: Icons.email_outlined,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        validator: FormValidators.email,
                                        inputFormatters:
                                            FormValidators.emailFormatters,
                                        textInputAction: TextInputAction.next,
                                        autofillHints: const [
                                          AutofillHints.email,
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      CustomTextField(
                                        controller: _subjectController,
                                        label: 'Subject',
                                        hint: 'Enter subject of message',
                                        prefixIcon: Icons.topic_outlined,
                                        validator: FormValidators.text(
                                          emptyMessage:
                                              'Please enter a subject',
                                          fieldName: 'Subject',
                                          min: 3,
                                          max: FormValidators.subjectMax,
                                        ),
                                        maxLength: FormValidators.subjectMax,
                                        textCapitalization:
                                            TextCapitalization.sentences,
                                        textInputAction: TextInputAction.next,
                                      ),
                                      const SizedBox(height: 16),
                                      CustomTextField(
                                        controller: _messageController,
                                        label: 'Message',
                                        hint:
                                            'Write your message details here...',
                                        prefixIcon: Icons.chat_outlined,
                                        maxLines: 4,
                                        maxLength: FormValidators.messageMax,
                                        textCapitalization:
                                            TextCapitalization.sentences,
                                        validator: FormValidators.text(
                                          emptyMessage:
                                              'Please enter a message',
                                          fieldName: 'Message',
                                          min: 10,
                                          max: FormValidators.messageMax,
                                        ),
                                      ),
                                      const SizedBox(height: 32),
                                      CustomButton(
                                        text: 'Send Message',
                                        isLoading: _isSubmitting,
                                        onPressed: _submitForm,
                                        width: double.infinity,
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Footer
          const FooterSection(),
        ],
      ),
    );
  }

  Widget _buildBannerSection(bool isDesktop) {
    return Container(
      width: double.infinity,
      color: AppTheme.darkColor(context),
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 64 : 20,
        vertical: 40,
      ),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1200),
          alignment: Alignment.centerLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'GET IN TOUCH',
                style: TextStyle(
                  color: AppTheme.primary(context),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Connect With Us 24/7',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactInfoTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String content,
    VoidCallback? onTap,
  }) {
    final primaryColor = AppTheme.primary(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Container(
        decoration: AppTheme.cardDecoration(context).copyWith(
          border: Border.all(
            color: primaryColor.withValues(alpha: 0.12),
            width: 1.2,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: primaryColor, size: 20),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        content,
                        style: TextStyle(
                          fontSize: 13,
                          color: onTap != null ? primaryColor : Colors.black54,
                          fontWeight: onTap != null
                              ? FontWeight.w600
                              : FontWeight.normal,
                          decoration: onTap != null
                              ? TextDecoration.underline
                              : TextDecoration.none,
                          decorationColor: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessWidget() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Colors.green,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check, color: Colors.white, size: 48),
        ),
        const SizedBox(height: 24),
        const Text(
          'Message Sent Successfully!',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _sentVia == EnquiryChannel.direct
              ? 'Thank you for contacting BiteBox 24/7. We will get in touch with you shortly.'
              : 'Thank you! Please press send in ${_sentVia.label} to deliver your message. We will get in touch with you shortly.',
          style: TextStyle(color: Colors.black54, height: 1.4),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
