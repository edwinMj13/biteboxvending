import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/content/content_providers.dart';
import '../../core/content/site_content_models.dart';
import '../admin_theme.dart';
import '../widgets/admin_ui.dart';
import '../../shared/widgets/brand_icons.dart';

/// Lists messages submitted from the public Get In Touch (Contact Us) page.
class ContactEnquiriesSection extends ConsumerStatefulWidget {
  const ContactEnquiriesSection({super.key});

  @override
  ConsumerState<ContactEnquiriesSection> createState() =>
      _ContactEnquiriesSectionState();
}

class _ContactEnquiriesSectionState
    extends ConsumerState<ContactEnquiriesSection> {
  String _query = '';
  EnquiryChannel? _channelFilter;

  Future<void> _delete(ContactEnquiry e) async {
    final confirmed = await confirmAdminAction(
      context,
      title: 'Delete enquiry?',
      message: 'The message from ${e.name} will be permanently removed.',
    );
    if (!confirmed) return;
    try {
      await ref.read(contentRepositoryProvider).deleteContactEnquiry(e.id!);
      if (mounted) showAdminSnack(context, 'Enquiry deleted');
    } catch (err) {
      if (mounted) showAdminSnack(context, 'Delete failed: $err', error: true);
    }
  }

  List<ContactEnquiry> _filter(List<ContactEnquiry> list) {
    final q = _query.toLowerCase();
    return list.where((e) {
      if (_channelFilter != null && e.channel != _channelFilter) return false;
      if (q.isEmpty) return true;
      return e.name.toLowerCase().contains(q) ||
          e.email.toLowerCase().contains(q) ||
          e.subject.toLowerCase().contains(q) ||
          e.message.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final enquiries = ref.watch(contactEnquiriesProvider);

    return enquiries.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => AdminCard(
        child: AdminEmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load enquiries',
          message: '$e',
        ),
      ),
      data: (list) {
        final weekAgo = DateTime.now().subtract(const Duration(days: 7));
        final thisWeek = list
            .where((e) => e.createdAt?.isAfter(weekAgo) ?? true)
            .length;
        int via(EnquiryChannel c) => list.where((e) => e.channel == c).length;
        final filtered = _filter(list);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminMetricRow(
              tiles: [
                AdminMetricTile(
                  label: 'Total enquiries',
                  value: '${list.length}',
                  icon: Icons.mark_email_unread_outlined,
                  color: AdminColors.primaryDark,
                ),
                AdminMetricTile(
                  label: 'Last 7 days',
                  value: '$thisWeek',
                  icon: Icons.calendar_today_outlined,
                  color: AdminColors.accent,
                ),
                AdminMetricTile(
                  label: 'Via WhatsApp',
                  value: '${via(EnquiryChannel.whatsapp)}',
                  leading: const BrandLogo(Brand.whatsapp, size: 20),
                  color: _channelColor(EnquiryChannel.whatsapp),
                ),
                AdminMetricTile(
                  label: 'Via Email / Form',
                  value:
                      '${via(EnquiryChannel.email) + via(EnquiryChannel.direct)}',
                  icon: Icons.email_outlined,
                  color: _channelColor(EnquiryChannel.email),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 300,
                        child: AdminSearchField(
                          hint: 'Search name, email, subject, message…',
                          onChanged: (v) => setState(() => _query = v),
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _channelFilter == null,
                        onSelected: (_) =>
                            setState(() => _channelFilter = null),
                      ),
                      for (final c in EnquiryChannel.values)
                        ChoiceChip(
                          label: Text(c.label),
                          selected: _channelFilter == c,
                          onSelected: (_) => setState(() => _channelFilter = c),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (list.isEmpty)
                    const AdminEmptyState(
                      icon: Icons.mark_email_unread_outlined,
                      title: 'No enquiries yet',
                      message:
                          'Messages sent from the Contact Us page '
                          'will appear here.',
                    )
                  else if (filtered.isEmpty)
                    const AdminEmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No matching enquiries',
                      message: 'Try a different search or filter.',
                    )
                  else
                    for (final e in filtered)
                      _ContactEnquiryCard(
                        enquiry: e,
                        onDelete: () => _delete(e),
                      ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

Color _channelColor(EnquiryChannel c) => switch (c) {
  EnquiryChannel.whatsapp => const Color(0xFF16A34A),
  EnquiryChannel.email => const Color(0xFF2563EB),
  EnquiryChannel.direct => AdminColors.accent,
};

Widget _channelLogo(EnquiryChannel c, {double size = 12}) => switch (c) {
  EnquiryChannel.whatsapp => BrandLogo(Brand.whatsapp, size: size),
  EnquiryChannel.email => Icon(
    Icons.email_outlined,
    size: size,
    color: _channelColor(c),
  ),
  EnquiryChannel.direct => Icon(
    Icons.language_rounded,
    size: size,
    color: _channelColor(c),
  ),
};

class _ContactEnquiryCard extends StatelessWidget {
  final ContactEnquiry enquiry;
  final VoidCallback onDelete;

  const _ContactEnquiryCard({required this.enquiry, required this.onDelete});

  String _formatDate(DateTime? d) {
    if (d == null) return 'Just now';
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}, ${two(d.hour)}:${two(d.minute)}';
  }

  String get _replyUrl => Uri(
    scheme: 'mailto',
    path: enquiry.email,
    query: 'subject=${Uri.encodeComponent('Re: ${enquiry.subject}')}',
  ).toString();

  @override
  Widget build(BuildContext context) {
    final e = enquiry;
    final initial = e.name.isNotEmpty ? e.name[0].toUpperCase() : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AdminColors.primary.withValues(alpha: 0.15),
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AdminColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AdminColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatDate(e.createdAt),
                      style: const TextStyle(
                        color: AdminColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              AdminPill(
                label: e.channel.label,
                color: _channelColor(e.channel),
                leading: _channelLogo(e.channel),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(
                  Icons.delete_outline,
                  color: AdminColors.danger,
                  size: 20,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            e.subject,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AdminColors.text,
            ),
          ),
          if (e.message.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AdminColors.border),
              ),
              child: Text(
                e.message,
                style: const TextStyle(color: AdminColors.text, height: 1.4),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(
                  Icons.reply_rounded,
                  size: 16,
                  color: AdminColors.primaryDark,
                ),
                label: Text('Reply to ${e.email}'),
                backgroundColor: Colors.white,
                side: const BorderSide(color: AdminColors.border),
                onPressed: () => launchUrl(
                  Uri.parse(_replyUrl),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
