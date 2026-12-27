import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'content_repository.dart';
import 'site_content_models.dart';

/// Completes when `Firebase.initializeApp` has finished. The public site
/// overrides this in main.dart so it can draw before Firebase has loaded; the
/// admin portal initialises Firebase before starting, so the default is fine.
final firebaseReadyProvider = Provider<Future<void>>((ref) => Future.value());

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => ContentRepository(ref.watch(firebaseReadyProvider)),
);

/// Live streams from Firestore. Screens should read them with
/// `.valueOrNull ?? SiteDefaults.x` so the page always renders something.
final contactInfoProvider = StreamProvider<ContactInfo>(
  (ref) => ref.watch(contentRepositoryProvider).watchContact(),
);

final homeStatsProvider = StreamProvider<List<StatItem>?>(
  (ref) => ref.watch(contentRepositoryProvider).watchHomeStats(),
);

final machinesProvider = StreamProvider<List<MachineLocation>>(
  (ref) => ref.watch(contentRepositoryProvider).watchMachines(),
);

final enquiriesProvider = StreamProvider<List<FranchiseEnquiry>>(
  (ref) => ref.watch(contentRepositoryProvider).watchEnquiries(),
);

final contactEnquiriesProvider = StreamProvider<List<ContactEnquiry>>(
  (ref) => ref.watch(contentRepositoryProvider).watchContactEnquiries(),
);

// Convenience providers for the public site: always return usable data.

final contactProvider = Provider<ContactInfo>(
  (ref) => ref.watch(contactInfoProvider).valueOrNull ?? SiteDefaults.contact,
);

final publicHomeStatsProvider = Provider<List<StatItem>>(
  (ref) => ref.watch(homeStatsProvider).valueOrNull ?? SiteDefaults.homeStats,
);
