import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/components/states.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// One page of a server list on a card, with its loading, empty and error states and the
/// page buttons below.
class PagedCard extends StatelessWidget {
  /// The rows and total to show; null while the first page loads.
  final ApiPage? data;
  final Object? error;
  final VoidCallback onRetry;
  final Widget empty;
  final Widget Function(Map<String, dynamic> row) rowBuilder;
  final int page;
  final int pageSize;
  final void Function(int page, int pageSize) onPageChanged;

  const PagedCard({
    super.key,
    required this.data,
    required this.error,
    required this.onRetry,
    required this.empty,
    required this.rowBuilder,
    required this.page,
    required this.pageSize,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final data = this.data;
    if (error != null) {
      return AppCard(
        padding: EdgeInsets.zero,
        child: ErrorState(message: errorText(error!), onRetry: onRetry),
      );
    }
    if (data == null) {
      return const AppCard(padding: EdgeInsets.zero, child: _LoadingCards());
    }
    if (data.total == 0) return AppCard(padding: EdgeInsets.zero, child: empty);

    return Column(
      children: [
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, row) in data.rows.indexed) ...[
                if (index > 0) const Divider(),
                rowBuilder(row),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _PageButtons(
          page: page,
          pageSize: pageSize,
          total: data.total,
          onChanged: onPageChanged,
        ),
      ],
    );
  }
}

class _PageButtons extends StatelessWidget {
  final int page;
  final int pageSize;
  final int total;
  final void Function(int page, int pageSize) onChanged;

  const _PageButtons({
    required this.page,
    required this.pageSize,
    required this.total,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final first = (page - 1) * pageSize + 1;
    final last = page * pageSize < total ? page * pageSize : total;
    return Column(
      spacing: 12,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            SizedBox(
              width: 72,
              child: AppSelect(
                height: kControlHeightSm,
                value: '$pageSize',
                options: [
                  for (final size in kPageSizes) Option('$size', '$size'),
                ],
                onChanged: (size) => onChanged(1, int.parse(size)),
              ),
            ),
            AppButton(
              'Previous',
              icon: LucideIcons.chevronLeft,
              kind: ButtonKind.outline,
              size: ButtonSize.small,
              onPressed: page > 1 ? () => onChanged(page - 1, pageSize) : null,
            ),
            AppButton(
              'Next',
              trailingIcon: LucideIcons.chevronRight,
              kind: ButtonKind.outline,
              size: ButtonSize.small,
              onPressed: last < total
                  ? () => onChanged(page + 1, pageSize)
                  : null,
            ),
          ],
        ),
        MutedText('Showing $first–$last of $total', style: kTextSm.tabular),
      ],
    );
  }
}

class _LoadingCards extends StatelessWidget {
  const _LoadingCards();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < 5; i++) ...[
        if (i > 0) const Divider(),
        const Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Skeleton(height: 16, widthFactor: 0.5),
              Skeleton(height: 12, widthFactor: 0.75),
              Skeleton(height: 12, widthFactor: 2 / 3),
            ],
          ),
        ),
      ],
    ],
  );
}
