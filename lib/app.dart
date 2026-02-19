import 'package:flutter/material.dart';

// onboarding
import 'features/onboarding/splash_page.dart';
import 'features/onboarding/legal_page.dart';

// auth
import 'features/auth/welcome_page.dart';
import 'features/auth/login_page.dart';
// import 'features/auth/otp_page.dart';

// profile
import 'features/profile/profile_setup_page.dart';
import 'features/profile/avatar_page.dart';
import 'features/profile/preferred_branch_page.dart';
import 'features/promotion/my_rewards_page.dart';
import 'features/promotion/reward_ticket_page.dart';

// home
import 'features/home/main_navigation.dart';

class YeahIWashApp extends StatelessWidget {
  const YeahIWashApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Yeah I Wash',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.cyan),

      // หน้าแรกของแอป
      initialRoute: SplashPage.routeName,

      routes: {
        // onboarding
        SplashPage.routeName: (context) => const SplashPage(),
        TermsPage.routeName: (context) => const TermsPage(),
        PrivacyPage.routeName: (context) => const PrivacyPage(),

        // auth
        WelcomePage.routeName: (context) => const WelcomePage(),
        LoginPage.routeName: (context) => const LoginPage(),
        // OtpPage.routeName: (context) => const OtpPage(),

        // profile
        ProfileSetupPage.routeName: (context) => const ProfileSetupPage(),
        AvatarPage.routeName: (context) => const AvatarPage(),
        PreferredBranchPage.routeName: (context) => const PreferredBranchPage(),
        MyRewardsPage.routeName: (context) => const MyRewardsPage(),
        RewardTicketPage.routeName: (context) {
          final args = ModalRoute.of(context)?.settings.arguments
              as RewardTicketArgs?;
          return RewardTicketPage(
            title: args?.title ?? '',
            redemption: args?.redemption,
            userId: args?.userId ?? '',
          );
        },

        // home
        MainNavigation.routeName: (context) => const MainNavigation(),
      },
    );
  }
}
