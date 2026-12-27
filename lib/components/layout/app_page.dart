import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/layout/app_footer.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The scrolling body of every page inside the shell: page padding and the footer at the end.
/// Use [children] for a normal page and [slivers] for long lists that must be built lazily;
/// slivers come after the children and get the same side padding.
class AppPage extends StatelessWidget {
  /// Above the children, without side padding, e.g. the tabs of Masters.
  final Widget? banner;
  final List<Widget> children;
  final List<Widget> slivers;
  final ScrollController? controller;

  const AppPage({
    super.key,
    this.banner,
    this.children = const [],
    this.slivers = const [],
    this.controller,
  });

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    bottom: false,
    child: CustomScrollView(
      controller: controller,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        // The content scrolls under the see-through header
        SliverPadding(
          padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top + kPagePadding.top,
          ),
          sliver: SliverToBoxAdapter(child: banner),
        ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: kPagePadding.left),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
        for (final sliver in slivers)
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: kPagePadding.left),
            sliver: sliver,
          ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: EdgeInsets.only(top: kPagePadding.bottom),
            child: const Align(
              alignment: Alignment.bottomCenter,
              child: AppFooter(),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Title, one line about the page, and its buttons: under them, on a wide screen beside them.
class PageHeader extends StatelessWidget {
  final String title;
  final String? description;
  final List<Widget> actions;

  const PageHeader({
    super.key,
    required this.title,
    this.description,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final titles = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Semantics(header: true, child: Text(title, style: kText2xl.semibold)),
        if (description != null) MutedText(description!),
      ],
    );
    final buttons = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: actions,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: width >= kWideWidth
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 12,
              children: [
                Expanded(child: titles),
                // Many buttons wrap instead of squeezing the title
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: width / 2),
                  child: buttons,
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [titles, if (actions.isNotEmpty) buttons],
            ),
    );
  }
}
