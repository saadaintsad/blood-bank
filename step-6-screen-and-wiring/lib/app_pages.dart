import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/repositories/article_repository.dart';
import 'data/repositories/donation_repository.dart';
import 'data/repositories/donor_repository.dart';
import 'data/repositories/interest_repository.dart';
import 'data/repositories/request_repository.dart';
import 'models/user.dart';
import 'providers/add_donation_provider.dart';
import 'providers/articles_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/donation_history_provider.dart';
import 'providers/donor_search_provider.dart';
import 'providers/edit_profile_provider.dart';
import 'providers/my_requests_provider.dart';
import 'providers/open_requests_provider.dart';
import 'providers/post_request_provider.dart';
import 'providers/request_details_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/articles/articles_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/donor/add_donation_screen.dart';
import 'screens/donor/donation_history_screen.dart';
import 'screens/profile/edit_profile_screen.dart';
import 'screens/profile/settings_screen.dart';
import 'screens/requests/post_request_screen.dart';
import 'screens/requests/request_details_screen.dart';
import 'screens/requests/requests_tab_screen.dart';
import 'screens/search/find_blood_screen.dart';

// Builders for the screens that need their own provider.
//
// Each one wraps a screen in a fresh ChangeNotifierProvider, so the
// screen's state starts new on every visit and is thrown away when it
// closes. `..load()` (a cascade) starts loading straight after creating
// the provider.
//
// They live here, not in app.dart, because both the route table
// (app.dart) and the bottom navigation tabs (MainShell) use them. The
// tabs (Find Blood, Requests, Dashboard) have no route of their own:
// switch to them with showTab (utils/navigation.dart).

/// Builds [page] for the logged-in user. If nobody is logged in (e.g.
/// someone typed the address in Chrome), shows Login instead.
Widget _forLoggedInUser(
  BuildContext context,
  Widget Function(AppUser user) page,
) {
  final user = context.read<AuthProvider>().currentUser;
  if (user == null) return const LoginScreen();
  return page(user);
}

Widget buildFindBloodPage(BuildContext context) {
  return ChangeNotifierProvider(
    create: (context) => DonorSearchProvider(
      context.read<DonorRepository>(),
      context.read<RequestRepository>(),
      viewerId: context.read<AuthProvider>().currentUser?.id ?? '',
    )..load(),
    child: const FindBloodScreen(),
  );
}

Widget buildPostRequestPage(BuildContext context) {
  return _forLoggedInUser(
    context,
    (user) => ChangeNotifierProvider(
      create: (context) =>
          PostRequestProvider(context.read<RequestRepository>(), owner: user)
            ..load(),
      child: const PostRequestScreen(),
    ),
  );
}

MyRequestsProvider _myRequestsProvider(BuildContext context, AppUser user) {
  return MyRequestsProvider(context.read<RequestRepository>(), userId: user.id)
    ..load();
}

OpenRequestsProvider _openRequestsProvider(BuildContext context, AppUser user) {
  return OpenRequestsProvider(
    context.read<RequestRepository>(),
    context.read<DonorRepository>(),
    viewerId: user.id,
  )..load();
}

/// The Requests tab: My Requests for everyone, plus Open Requests for
/// donors. MultiProvider puts both providers above the one screen.
Widget buildRequestsTabPage(BuildContext context) {
  return _forLoggedInUser(context, (user) {
    if (!user.isDonor) {
      return ChangeNotifierProvider(
        create: (context) => _myRequestsProvider(context, user),
        child: const RequestsTabScreen(),
      );
    }
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => _myRequestsProvider(context, user),
        ),
        ChangeNotifierProvider(
          create: (context) => _openRequestsProvider(context, user),
        ),
      ],
      child: const RequestsTabScreen(),
    );
  });
}

/// The request id comes in as route arguments (a String).
Widget buildRequestDetailsPage(BuildContext context) {
  return _forLoggedInUser(context, (user) {
    final requestId = ModalRoute.of(context)!.settings.arguments as String;
    return ChangeNotifierProvider(
      create: (context) => RequestDetailsProvider(
        context.read<RequestRepository>(),
        context.read<InterestRepository>(),
        context.read<DonorRepository>(),
        requestId: requestId,
        viewer: user,
      )..load(),
      child: const RequestDetailsScreen(),
    );
  });
}

Widget buildDashboardPage(BuildContext context) {
  return _forLoggedInUser(
    context,
    (user) => ChangeNotifierProvider(
      create: (context) => DashboardProvider(
        context.read<RequestRepository>(),
        context.read<DonorRepository>(),
        context.read<DonationRepository>(),
        context.read<InterestRepository>(),
        user: user,
      )..load(),
      child: const DashboardScreen(),
    ),
  );
}

Widget buildDonationHistoryPage(BuildContext context) {
  return _forLoggedInUser(
    context,
    (user) => ChangeNotifierProvider(
      create: (context) => DonationHistoryProvider(
        context.read<DonationRepository>(),
        donorId: user.id,
      )..load(),
      child: const DonationHistoryScreen(),
    ),
  );
}

Widget buildAddDonationPage(BuildContext context) {
  return _forLoggedInUser(
    context,
    (user) => ChangeNotifierProvider(
      create: (context) => AddDonationProvider(
        context.read<DonationRepository>(),
        donorId: user.id,
      ),
      child: const AddDonationScreen(),
    ),
  );
}

/// Edit profile starts from the user's current details.
Widget buildEditProfilePage(BuildContext context) {
  return _forLoggedInUser(
    context,
    (user) => ChangeNotifierProvider(
      create: (context) => EditProfileProvider(
        user: user,
        profile: context.read<AuthProvider>().donorProfile,
      ),
      child: const EditProfileScreen(),
    ),
  );
}

Widget buildSettingsPage(BuildContext context) {
  return _forLoggedInUser(
    context,
    (user) => ChangeNotifierProvider(
      create: (context) =>
          SettingsProvider(context.read<DonorRepository>(), userId: user.id)
            ..load(),
      child: const SettingsScreen(),
    ),
  );
}

/// Articles: news, blood bank links and the donation guide. Anyone can
/// open it, so there is no login check here.
Widget buildArticlesPage(BuildContext context) {
  return ChangeNotifierProvider(
    create: (context) =>
        ArticlesProvider(context.read<ArticleRepository>())..load(),
    child: const ArticlesScreen(),
  );
}
