import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/layout/app_footer.dart';
import 'package:sahayak_mobile/components/layout/brand_mark.dart';
import 'package:sahayak_mobile/components/layout/theme_menu.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/screens/login/login_constants.dart';
import 'package:sahayak_mobile/screens/login/login_form.dart';
import 'package:sahayak_mobile/screens/login/login_map.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/open_link.dart';

/// The website's two halves on top of each other: the map panel, and the form on a card.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: SystemUiOverlayStyle.light, // the map is dark in both themes
    child: Scaffold(
      backgroundColor: kBlue800,
      // The keyboard moves only the form; the map must not jump
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const LoginMap(),
          Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: Center(
                    child: _Content(minHeight: constraints.maxHeight),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Brand at the top, credits at the bottom, the form between them.
class _Content extends StatelessWidget {
  final double minHeight;

  const _Content({required this.minHeight});

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(
      minHeight: minHeight,
      maxWidth: kLoginContentWidth + 2 * kLoginSidePadding,
    ),
    padding: const EdgeInsets.fromLTRB(
      kLoginSidePadding,
      12,
      kLoginSidePadding,
      0,
    ),
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 24,
      children: [
        _BrandRow(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 24,
          children: [_Title(), _FormCard()],
        ),
        _Credits(),
      ],
    ),
  );
}

class _BrandRow extends StatelessWidget {
  const _BrandRow();

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      const BrandMark(
        size: 40,
        fill: kPanelBrandFill,
        iconColor: kPanelText,
        ring: kPanelBrandRing,
      ),
      Expanded(child: Text(kAppName, style: kPanelBrandStyle)),
      const ThemeMenu(iconColor: kPanelText),
    ],
  );
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Semantics(
        header: true,
        child: const Text(kAppFullName, style: kPanelTitleStyle),
      ),
      Text(
        kLoginTagline,
        style: kTextLg.colored(kBlue50).copyWith(shadows: kPanelTextShadow),
      ),
    ],
  );
}

class _FormCard extends StatelessWidget {
  const _FormCard();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(kLoginCardPadding),
    decoration: BoxDecoration(
      color: context.colors.background,
      borderRadius: BorderRadius.circular(kRadiusLg),
      boxShadow: kShadowLg,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Welcome back', style: kText2xl.semibold),
        ),
        const SizedBox(height: 4),
        Text(
          'Log in with your email and password.',
          style: kTextSm.colored(context.colors.mutedForeground),
        ),
        const SizedBox(height: 24),
        const LoginForm(),
      ],
    ),
  );
}

class _Credits extends StatelessWidget {
  const _Credits();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CompanyCredit(
        style: kTextSm.colored(kBlue100),
        linkStyle: kTextSm.medium.colored(kPanelText),
      ),
      const Align(alignment: Alignment.centerRight, child: _MapCredit()),
    ],
  );
}

class _MapCredit extends StatelessWidget {
  const _MapCredit();

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openLink(kMapCreditUrl),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14), // room for a finger
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: kBlue950.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(kMapCreditRadius),
          ),
          child: Text(kMapCredit, style: kText2xs.colored(kPanelText)),
        ),
      ),
    ),
  );
}
