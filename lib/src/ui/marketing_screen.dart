import '../../l10n/ui_strings.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../domain/marketing_models.dart';
import '../domain/models.dart';
import '../state/app_state.dart';
import 'common.dart';
import 'workspace_resize_handle.dart';

final _dateFormat = DateFormat('yyyy-MM-dd HH:mm');

DateTime? _parseDate(String text) {
  final value = text.trim();
  if (value.isEmpty) return null;
  try {
    return _dateFormat.parseStrict(value);
  } on FormatException {
    return null;
  }
}

const _smallImages = [
  'assets/demo/images/01-americano-S.png',
  'assets/demo/images/04-sausage-S.png',
];
const _largeImages = [
  'assets/demo/images/02-breakfast-L.png',
  'assets/demo/images/03-latte-L.png',
];

class MarketingScreen extends ConsumerStatefulWidget {
  const MarketingScreen({super.key});

  @override
  ConsumerState<MarketingScreen> createState() => _MarketingScreenState();
}

class _MarketingScreenState extends ConsumerState<MarketingScreen> {
  int? _selectedSaleId;
  double? _dragListWidth;

  double _listWidth(double contentWidth, double? preferredWidth) {
    return (preferredWidth ?? 320.0).clamp(
      260.0,
      (contentWidth - 488.0).clamp(260.0, 600.0),
    );
  }

  void _updateListWidth(double delta, double contentWidth) {
    final savedWidth = ref
        .read(appControllerProvider)
        .appearance
        .promotionListWidth;
    setState(() {
      _dragListWidth =
          (_dragListWidth ?? _listWidth(contentWidth, savedWidth)) + delta;
    });
  }

  Future<void> _finishListResize(double contentWidth) async {
    final draggedWidth = _dragListWidth;
    if (draggedWidth == null) {
      return;
    }
    final settings = ref.read(appControllerProvider).appearance;
    final width = _listWidth(contentWidth, draggedWidth);
    final save = ref
        .read(appControllerProvider.notifier)
        .setAppearance(settings.copyWith(promotionListWidth: width));
    setState(() => _dragListWidth = null);
    await save;
  }

  Future<void> _resetListWidth() async {
    final settings = ref.read(appControllerProvider).appearance;
    setState(() => _dragListWidth = null);
    await ref
        .read(appControllerProvider.notifier)
        .setAppearance(settings.copyWith(promotionListWidth: null));
  }

  Future<void> _editPromotion([PromotionEvent? event]) async {
    final result = await showDialog<PromotionEvent>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _PromotionDialog(event: event),
    );
    if (result != null && mounted) {
      setState(() => _selectedSaleId = result.saleId);
    }
  }

  Future<void> _deletePromotion(PromotionEvent event, int adCount) async {
    if (adCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(uiStrings.deleteTheLinkedAdsBeforeDeleting)),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(UiStrings.of(context)!.deletePromotion),
        content: Text(
          UiStrings.of(context)!
              .willBeDeletedFromTheLocal2((event.displayTitle).toString()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(UiStrings.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(UiStrings.of(context)!.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final deleted = await ref
          .read(appControllerProvider.notifier)
          .deletePromotion(event.saleId);
      if (deleted && mounted) setState(() => _selectedSaleId = null);
    }
  }

  Future<void> _editAd(PromotionEvent event, [Advertisement? ad]) async {
    await showDialog<Advertisement>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _AdvertisementDialog(event: event, ad: ad),
    );
  }

  Future<void> _deleteAd(Advertisement ad) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(UiStrings.of(context)!.deleteAdPreview),
        content: Text(UiStrings.of(context)!.thisDeletesTheDemoAdOn),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(UiStrings.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(UiStrings.of(context)!.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(appControllerProvider.notifier)
          .deleteAdvertisement(ad.adId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final marketing = state.marketing;
    final catalog = state.catalog;
    if (marketing == null || catalog == null) {
      return Center(
        child: Text(UiStrings.of(context)!.marketingDataUnavailable),
      );
    }
    final promotions = [...marketing.promotions]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final selectedId = marketing.promotionById(_selectedSaleId ?? -1) != null
        ? _selectedSaleId
        : promotions.firstOrNull?.saleId;
    final selected = selectedId == null
        ? null
        : marketing.promotionById(selectedId);
    final ads = selected == null
        ? <Advertisement>[]
        : marketing.adsFor(selected.saleId);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 940;
        final listWidth = _listWidth(
          constraints.maxWidth,
          _dragListWidth ?? state.appearance.promotionListWidth,
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                UiStrings.of(context)!.marketingWorkspace,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                UiStrings.of(context)!.createAPromotionThenAddAds,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              _WorkflowNote(hasPromotion: selected != null),
              const SizedBox(height: 20),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      key: const Key('promotion-list-pane'),
                      width: listWidth,
                      child: _PromotionList(
                        promotions: promotions,
                        catalog: catalog,
                        selectedId: selectedId,
                        onSelected: (id) =>
                            setState(() => _selectedSaleId = id),
                        onAdd: () => _editPromotion(),
                      ),
                    ),
                    WorkspaceResizeHandle(
                      key: const Key('promotion-resize-handle'),
                      tooltip: UiStrings.of(context)!
                          .dragToResizeThePromotionList,
                      height: 360,
                      onDrag: (delta) =>
                          _updateListWidth(delta, constraints.maxWidth),
                      onDragEnd: () => _finishListResize(constraints.maxWidth),
                      onDragCancel: () => setState(() => _dragListWidth = null),
                      onDoubleTap: _resetListWidth,
                    ),
                    Expanded(child: _detail(selected, ads, catalog)),
                  ],
                )
              else ...[
                _PromotionList(
                  promotions: promotions,
                  catalog: catalog,
                  selectedId: selectedId,
                  onSelected: (id) => setState(() => _selectedSaleId = id),
                  onAdd: () => _editPromotion(),
                ),
                const SizedBox(height: 16),
                _detail(selected, ads, catalog),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _detail(
    PromotionEvent? event,
    List<Advertisement> ads,
    CatalogSnapshot catalog,
  ) {
    if (event == null) {
      return _Panel(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 46),
          child: Column(
            children: [
              Icon(
                Icons.campaign_outlined,
                size: 42,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                uiStrings.startWithAPromotion,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(uiStrings.afterCreatingAPromotionYouCan),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _editPromotion(),
                icon: const Icon(Icons.add_rounded),
                label: Text(uiStrings.newPromotion),
              ),
            ],
          ),
        ),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final product = event.productId == null
        ? null
        : catalog.productById(event.productId!);
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            uiStrings.promotionDetails,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Text(
            event.displayTitle,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            '${product?.productName ?? (event.productId == null ? uiStrings.storewidePromotion : uiStrings.theLinkedProductWasRemoved)}  ·  ${event.statusAt(DateTime.now())}',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Text(
            uiStrings.starts((_dateFormat.format(event.startTime)).toString()),
          ),
          Text(
            uiStrings.ends(
              (event.endTime == null
                      ? uiStrings.noEndDate
                      : _dateFormat.format(event.endTime!))
                  .toString(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _editPromotion(event),
                icon: const Icon(Icons.edit_outlined),
                label: Text(uiStrings.editPromotion),
              ),
              TextButton.icon(
                onPressed: () => _deletePromotion(event, ads.length),
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(uiStrings.deletePromotion2),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  uiStrings.linkedAds,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              FilledButton.tonalIcon(
                key: const Key('marketing-add-ad'),
                onPressed: () => _editAd(event),
                icon: const Icon(Icons.add_rounded),
                label: Text(uiStrings.addAd),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            uiStrings.previewBuiltInAdCreativesFor,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          if (ads.isEmpty)
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(child: Text(uiStrings.noLinkedAdsYetAddA)),
            )
          else
            for (final ad in ads) ...[
              _AdCard(
                ad: ad,
                onEdit: () => _editAd(event, ad),
                onDelete: () => _deleteAd(ad),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _WorkflowNote extends StatelessWidget {
  const _WorkflowNote({required this.hasPromotion});
  final bool hasPromotion;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(Icons.route_rounded, color: scheme.onPrimaryContainer),
          Text(
            UiStrings.of(context)!.createPromotion,
            style: TextStyle(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
          Icon(
            Icons.arrow_forward_rounded,
            size: 18,
            color: scheme.onPrimaryContainer,
          ),
          Text(
            hasPromotion
                ? UiStrings.of(context)!.manageAdsForThisPromotion
                : UiStrings.of(context)!.selectAPromotionToManageAds,
            style: TextStyle(color: scheme.onPrimaryContainer),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );
}

class _PromotionList extends StatelessWidget {
  const _PromotionList({
    required this.promotions,
    required this.catalog,
    required this.selectedId,
    required this.onSelected,
    required this.onAdd,
  });
  final List<PromotionEvent> promotions;
  final CatalogSnapshot catalog;
  final int? selectedId;
  final ValueChanged<int> onSelected;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  UiStrings.of(context)!.promotions,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton.filledTonal(
                key: const Key('marketing-add-promotion'),
                tooltip: UiStrings.of(context)!.newPromotion,
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            UiStrings.of(context)!
                .localPromotionOtherLocalPromotions(promotions.length),
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          if (promotions.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(UiStrings.of(context)!.noPromotionsYet),
              ),
            )
          else
            for (final event in promotions) ...[
              Material(
                color: event.saleId == selectedId
                    ? scheme.secondaryContainer
                    : scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  key: Key('promotion-item-${event.saleId}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onSelected(event.saleId),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.displayTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${event.productId == null ? UiStrings.of(context)!.storewide : catalog.productById(event.productId!)?.productName ?? UiStrings.of(context)!.productRemoved} · ${event.statusAt(DateTime.now())}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _AdCard extends StatelessWidget {
  const _AdCard({
    required this.ad,
    required this.onEdit,
    required this.onDelete,
  });
  final Advertisement ad;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: Key('advertisement-item-${ad.adId}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          SizedBox(
            width: ad.type == 'S' ? 68 : 114,
            height: 68,
            child: ProductImage(assetPath: ad.img, borderRadius: 10),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ad.type == 'S'
                      ? UiStrings.of(context)!.smallAd
                      : UiStrings.of(context)!.bannerAd,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  UiStrings.of(context)!
                      .localPreview((ad.statusAt(DateTime.now())).toString()),
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: UiStrings.of(context)!.editAd,
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: UiStrings.of(context)!.deleteAd,
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
    );
  }
}

class _PromotionDialog extends ConsumerStatefulWidget {
  const _PromotionDialog({this.event});
  final PromotionEvent? event;

  @override
  ConsumerState<_PromotionDialog> createState() => _PromotionDialogState();
}

class _PromotionDialogState extends ConsumerState<_PromotionDialog> {
  late final TextEditingController _rule;
  late final TextEditingController _start;
  late final TextEditingController _end;
  int? _productId;
  String? _error;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    _rule = TextEditingController(text: event?.saleRule ?? '');
    _start = TextEditingController(
      text: _dateFormat.format(event?.startTime ?? DateTime.now()),
    );
    _end = TextEditingController(
      text: event?.endTime == null ? '' : _dateFormat.format(event!.endTime!),
    );
    _productId = event?.productId;
  }

  @override
  void dispose() {
    _rule.dispose();
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final start = _parseDate(_start.text);
    final end = _end.text.trim().isEmpty ? null : _parseDate(_end.text);
    if (start == null || (_end.text.trim().isNotEmpty && end == null)) {
      setState(() => _error = uiStrings.enterAValidDateAndTime);
      return;
    }
    final draft = PromotionDraft(
      saleRule: _rule.text,
      productId: _productId,
      startTime: start,
      endTime: end,
    );
    final errors = draft.validationErrors(
      ref.read(appControllerProvider).catalog!,
    );
    if (errors.isNotEmpty) {
      setState(() => _error = errors.values.join('；'));
      return;
    }
    final saved = await ref
        .read(appControllerProvider.notifier)
        .savePromotion(draft, saleId: widget.event?.saleId);
    if (saved != null && mounted) Navigator.pop(context, saved);
    if (saved == null && mounted) {
      setState(() => _error = ref.read(appControllerProvider).error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(appControllerProvider).catalog!;
    return AlertDialog(
      title: Text(
        widget.event == null
            ? UiStrings.of(context)!.newPromotion2
            : UiStrings.of(context)!.editPromotion2,
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(UiStrings.of(context)!.saveThisPromotionToAddAds),
              const SizedBox(height: 18),
              TextField(
                key: const Key('promotion-rule'),
                controller: _rule,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: UiStrings.of(context)!.promotionTerms,
                  hintText: UiStrings.of(context)!.eGSaveCnOnA,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                key: const Key('promotion-product'),
                initialValue: catalog.productById(_productId ?? -1) == null
                    ? null
                    : _productId,
                decoration: InputDecoration(
                  labelText: UiStrings.of(context)!.linkedProduct,
                ),
                items: [
                  DropdownMenuItem<int?>(
                    value: null,
                    child: Text(UiStrings.of(context)!.storewidePromotion),
                  ),
                  for (final product in catalog.products)
                    DropdownMenuItem<int?>(
                      value: product.productId,
                      child: Text(product.productName),
                    ),
                ],
                onChanged: (value) => setState(() => _productId = value),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('promotion-start'),
                controller: _start,
                decoration: InputDecoration(
                  labelText: UiStrings.of(context)!.startTime,
                  hintText: 'YYYY-MM-DD HH:mm',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('promotion-end'),
                controller: _end,
                decoration: InputDecoration(
                  labelText: UiStrings.of(context)!.endTimeBlankForNoEnd,
                  hintText: 'YYYY-MM-DD HH:mm',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(UiStrings.of(context)!.cancel),
        ),
        FilledButton(
          key: const Key('promotion-save'),
          onPressed: _save,
          child: Text(UiStrings.of(context)!.savePromotion),
        ),
      ],
    );
  }
}

class _AdvertisementDialog extends ConsumerStatefulWidget {
  const _AdvertisementDialog({required this.event, this.ad});
  final PromotionEvent event;
  final Advertisement? ad;

  @override
  ConsumerState<_AdvertisementDialog> createState() =>
      _AdvertisementDialogState();
}

class _AdvertisementDialogState extends ConsumerState<_AdvertisementDialog> {
  late final TextEditingController _start;
  late final TextEditingController _end;
  late String _type;
  late String _img;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ad = widget.ad;
    _type = ad?.type ?? 'S';
    _img = ad?.img ?? _smallImages.first;
    _start = TextEditingController(
      text: _dateFormat.format(ad?.startTime ?? widget.event.startTime),
    );
    _end = TextEditingController(
      text: (ad?.endTime ?? widget.event.endTime) == null
          ? ''
          : _dateFormat.format((ad?.endTime ?? widget.event.endTime)!),
    );
  }

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final start = _parseDate(_start.text);
    final end = _end.text.trim().isEmpty ? null : _parseDate(_end.text);
    if (start == null || (_end.text.trim().isNotEmpty && end == null)) {
      setState(() => _error = uiStrings.enterAValidDateAndTime);
      return;
    }
    final draft = AdvertisementDraft(
      saleId: widget.event.saleId,
      startTime: start,
      endTime: end,
      type: _type,
      img: _img,
    );
    final errors = draft.validationErrors(
      ref.read(appControllerProvider).marketing!,
    );
    if (errors.isNotEmpty) {
      setState(() => _error = errors.values.join('；'));
      return;
    }
    final saved = await ref
        .read(appControllerProvider.notifier)
        .saveAdvertisement(draft, adId: widget.ad?.adId);
    if (saved != null && mounted) Navigator.pop(context, saved);
    if (saved == null && mounted) {
      setState(() => _error = ref.read(appControllerProvider).error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final images = _type == 'S' ? _smallImages : _largeImages;
    return AlertDialog(
      title: Text(
        widget.ad == null
            ? UiStrings.of(context)!.addLinkedAd
            : UiStrings.of(context)!.editLinkedAd,
      ),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                UiStrings.of(context)!
                    .linkedPromotion((widget.event.displayTitle).toString()),
              ),
              const SizedBox(height: 4),
              Text(UiStrings.of(context)!.thisAdIsALocalPreview),
              const SizedBox(height: 18),
              SegmentedButton<String>(
                key: const Key('ad-type'),
                segments: [
                  ButtonSegment(
                    value: 'S',
                    label: Text(UiStrings.of(context)!.smallAd2),
                  ),
                  ButtonSegment(
                    value: 'L',
                    label: Text(UiStrings.of(context)!.banner),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (value) => setState(() {
                  _type = value.first;
                  _img = (_type == 'S' ? _smallImages : _largeImages).first;
                }),
              ),
              const SizedBox(height: 14),
              Text(
                UiStrings.of(context)!.builtInDemoCreatives,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final image in images)
                    InkWell(
                      key: Key('ad-image-${image.split('/').last}'),
                      onTap: () => setState(() => _img = image),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: _type == 'S' ? 104 : 180,
                        height: _type == 'S' ? 104 : 64,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _img == image
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.outlineVariant,
                            width: _img == image ? 2 : 1,
                          ),
                        ),
                        child: ProductImage(assetPath: image, borderRadius: 8),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('ad-start'),
                controller: _start,
                decoration: InputDecoration(
                  labelText: UiStrings.of(context)!.startTime,
                  hintText: 'YYYY-MM-DD HH:mm',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('ad-end'),
                controller: _end,
                decoration: InputDecoration(
                  labelText: UiStrings.of(context)!.endTimeOptional,
                  hintText: 'YYYY-MM-DD HH:mm',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(UiStrings.of(context)!.cancel),
        ),
        FilledButton(
          key: const Key('ad-save'),
          onPressed: _save,
          child: Text(UiStrings.of(context)!.saveAdPreview),
        ),
      ],
    );
  }
}
