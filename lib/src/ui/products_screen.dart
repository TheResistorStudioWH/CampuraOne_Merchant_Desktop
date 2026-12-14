import '../../l10n/ui_strings.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../domain/models.dart';
import '../state/app_state.dart';
import 'app_theme.dart';
import 'common.dart';
import 'product_editor.dart';
import 'workspace_resize_handle.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  final _editorKey = GlobalKey<ProductEditorState>();
  int? _categoryId;
  var _shopScope = 'all';
  var _sort = ProductSort.updatedDesc;
  int? _selectedId;
  var _editing = false;
  var _creating = false;
  double? _dragListWidth;

  double _listWidth(double contentWidth, double? preferredWidth) {
    final defaultWidth = contentWidth < 1020 ? 370.0 : 420.0;
    return (preferredWidth ?? defaultWidth).clamp(300.0, contentWidth - 360.0);
  }

  void _updateListWidth(double delta, double contentWidth) {
    final savedWidth = ref
        .read(appControllerProvider)
        .appearance
        .productListWidth;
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
        .setAppearance(settings.copyWith(productListWidth: width));
    setState(() => _dragListWidth = null);
    await save;
  }

  Future<void> _resetListWidth() async {
    final settings = ref.read(appControllerProvider).appearance;
    setState(() => _dragListWidth = null);
    await ref
        .read(appControllerProvider.notifier)
        .setAppearance(settings.copyWith(productListWidth: null));
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<bool> _discardIfNeeded() async {
    if (!ref.read(unsavedChangesProvider)) {
      return true;
    }
    final discard = await confirmDiscardChanges(context);
    if (discard) {
      ref.read(unsavedChangesProvider.notifier).setUnsaved(false);
    }
    return discard;
  }

  Future<void> _startNew(bool wide) async {
    if (!wide) {
      context.go('/products/new');
      return;
    }
    if (!await _discardIfNeeded() || !mounted) {
      return;
    }
    setState(() {
      _creating = true;
      _editing = false;
    });
  }

  Future<void> _selectProduct(Product product, bool wide) async {
    if (!wide) {
      context.go('/products/${product.productId}');
      return;
    }
    if (_selectedId == product.productId && !_creating) {
      return;
    }
    if (!await _discardIfNeeded() || !mounted) {
      return;
    }
    setState(() {
      _selectedId = product.productId;
      _editing = false;
      _creating = false;
    });
  }

  Future<Product?> _saveDraft(ProductDraft draft) async {
    final controller = ref.read(appControllerProvider.notifier);
    final saved = _creating
        ? await controller.createProduct(draft)
        : await controller.updateProduct(_selectedId!, draft);
    if (saved != null && mounted) {
      setState(() {
        _selectedId = saved.productId;
        _creating = false;
        _editing = false;
      });
    }
    return saved;
  }

  void _cancelEditor() {
    if (!mounted) {
      return;
    }
    setState(() {
      _creating = false;
      _editing = false;
    });
  }

  Future<void> _delete(Product product) async {
    final confirmed = await _confirmDelete(context, product);
    if (!confirmed) {
      return;
    }
    final deleted = await ref
        .read(appControllerProvider.notifier)
        .deleteProduct(product);
    if (deleted && mounted) {
      setState(() {
        _selectedId = null;
        _editing = false;
        _creating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(appControllerProvider);
    final catalog = appState.catalog;
    if (catalog == null) {
      return Center(child: Text(UiStrings.of(context)!.productDataUnavailable));
    }
    final permittedShops = appState.session?.shopIds.toSet() ?? <int>{};
    final managedMainShops = catalog.mainShops
        .where(
          (shop) =>
              permittedShops.isEmpty || permittedShops.contains(shop.shopId),
        )
        .toList(growable: false);
    final ownedProducts = catalog.products.where(
      (product) =>
          permittedShops.isEmpty || permittedShops.contains(product.mainShopId),
    );
    final selectedMainShopId = _shopScope.startsWith('main:')
        ? int.tryParse(_shopScope.substring(5))
        : null;
    final selectedSubShopId = _shopScope.startsWith('sub:')
        ? int.tryParse(_shopScope.substring(4))
        : null;
    final products = ProductQuery(
      search: _searchController.text,
      categoryId: _categoryId,
      mainShopId: selectedMainShopId,
      subShopId: selectedSubShopId,
      ownership: selectedMainShopId == null
          ? ProductOwnership.all
          : ProductOwnership.direct,
      sort: _sort,
    ).apply(ownedProducts);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 860;
        final listWidth = _listWidth(
          constraints.maxWidth,
          _dragListWidth ?? appState.appearance.productListWidth,
        );
        Product? selected;
        if (_selectedId != null) {
          selected = products
              .where((product) => product.productId == _selectedId)
              .firstOrNull;
        }
        selected ??= products.isEmpty ? null : products.first;
        _selectedId = selected?.productId;

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyN, control: true): () =>
                _startNew(wide),
            const SingleActivator(LogicalKeyboardKey.keyN, meta: true): () =>
                _startNew(wide),
            const SingleActivator(LogicalKeyboardKey.keyF, control: true):
                _searchFocus.requestFocus,
            const SingleActivator(LogicalKeyboardKey.keyF, meta: true):
                _searchFocus.requestFocus,
            const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
                _editorKey.currentState?.save(),
            const SingleActivator(LogicalKeyboardKey.keyS, meta: true): () =>
                _editorKey.currentState?.save(),
            const SingleActivator(LogicalKeyboardKey.escape): () {
              if (_editing || _creating) {
                _editorKey.currentState?.cancel();
              }
            },
          },
          child: Focus(
            autofocus: true,
            child: Column(
              children: [
                _ProductToolbar(
                  searchController: _searchController,
                  searchFocus: _searchFocus,
                  categories: catalog.categories,
                  categoryId: _categoryId,
                  mainShops: managedMainShops,
                  subShops: catalog.subShops,
                  shopScope: _shopScope,
                  sort: _sort,
                  resultCount: products.length,
                  onSearchChanged: (_) => setState(() {}),
                  onCategoryChanged: (value) =>
                      setState(() => _categoryId = value),
                  onShopScopeChanged: (value) => setState(() {
                    _shopScope = value;
                    _selectedId = null;
                    _editing = false;
                    _creating = false;
                  }),
                  onSortChanged: (value) => setState(() => _sort = value),
                  onAdd: () => _startNew(wide),
                ),
                const Divider(height: 1),
                Expanded(
                  child: wide
                      ? Row(
                          children: [
                            SizedBox(
                              key: const Key('product-list-pane'),
                              width: listWidth,
                              child: _ProductList(
                                products: products,
                                catalog: catalog,
                                selectedId: selected?.productId,
                                hasAnyProducts: catalog.products.isNotEmpty,
                                onSelected: (product) =>
                                    _selectProduct(product, true),
                                onClearFilters: _clearFilters,
                              ),
                            ),
                            WorkspaceResizeHandle(
                              key: const Key('product-resize-handle'),
                              tooltip: UiStrings.of(context)!
                                  .dragToResizeTheProductList,
                              onDrag: (delta) =>
                                  _updateListWidth(delta, constraints.maxWidth),
                              onDragEnd: () =>
                                  _finishListResize(constraints.maxWidth),
                              onDragCancel: () =>
                                  setState(() => _dragListWidth = null),
                              onDoubleTap: _resetListWidth,
                            ),
                            Expanded(
                              child: _creating || _editing
                                  ? ProductEditor(
                                      key: _editorKey,
                                      catalog: catalog,
                                      product: _creating ? null : selected,
                                      onSave: _saveDraft,
                                      onCancel: _cancelEditor,
                                    )
                                  : ProductDetailsPane(
                                      product: selected,
                                      catalog: catalog,
                                      onEdit: selected == null
                                          ? null
                                          : () => setState(() {
                                              _selectedId = selected!.productId;
                                              _editing = true;
                                            }),
                                      onDelete: selected == null
                                          ? null
                                          : () => _delete(selected!),
                                      onCreate: () => _startNew(true),
                                    ),
                            ),
                          ],
                        )
                      : _ProductList(
                          products: products,
                          catalog: catalog,
                          selectedId: null,
                          hasAnyProducts: catalog.products.isNotEmpty,
                          onSelected: (product) =>
                              _selectProduct(product, false),
                          onClearFilters: _clearFilters,
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _categoryId = null;
      _shopScope = 'all';
      _sort = ProductSort.updatedDesc;
    });
  }
}

class ProductRoutePage extends ConsumerStatefulWidget {
  const ProductRoutePage({super.key, this.productId});

  final int? productId;

  bool get creating => productId == null;

  @override
  ConsumerState<ProductRoutePage> createState() => _ProductRoutePageState();
}

class _ProductRoutePageState extends ConsumerState<ProductRoutePage> {
  final _editorKey = GlobalKey<ProductEditorState>();
  var _editing = false;

  Future<Product?> _save(ProductDraft draft) async {
    final controller = ref.read(appControllerProvider.notifier);
    final saved = widget.creating
        ? await controller.createProduct(draft)
        : await controller.updateProduct(widget.productId!, draft);
    if (saved != null && mounted) {
      context.go('/products/${saved.productId}');
    }
    return saved;
  }

  void _cancel() {
    if (widget.creating) {
      context.go('/products');
    } else {
      setState(() => _editing = false);
    }
  }

  Future<void> _delete(Product product) async {
    if (!await _confirmDelete(context, product)) {
      return;
    }
    final deleted = await ref
        .read(appControllerProvider.notifier)
        .deleteProduct(product);
    if (deleted && mounted) {
      context.go('/products');
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(appControllerProvider).catalog;
    if (catalog == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final product = widget.productId == null
        ? null
        : catalog.productById(widget.productId!);
    if (!widget.creating && product == null) {
      return _NotFound(
        message: UiStrings.of(context)!.thisProductNoLongerExists,
        onBack: () => context.go('/products'),
      );
    }
    if (widget.creating || _editing) {
      return ProductEditor(
        key: _editorKey,
        catalog: catalog,
        product: product,
        onSave: _save,
        onCancel: _cancel,
      );
    }
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () =>
            context.go('/products/new'),
        const SingleActivator(LogicalKeyboardKey.keyN, meta: true): () =>
            context.go('/products/new'),
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            context.go('/products'),
      },
      child: Focus(
        autofocus: true,
        child: ProductDetailsPane(
          product: product,
          catalog: catalog,
          showBack: true,
          onBack: () => context.go('/products'),
          onEdit: () => setState(() => _editing = true),
          onDelete: () => _delete(product!),
          onCreate: () => context.go('/products/new'),
        ),
      ),
    );
  }
}

class _ProductToolbar extends StatelessWidget {
  const _ProductToolbar({
    required this.searchController,
    required this.searchFocus,
    required this.categories,
    required this.categoryId,
    required this.mainShops,
    required this.subShops,
    required this.shopScope,
    required this.sort,
    required this.resultCount,
    required this.onSearchChanged,
    required this.onCategoryChanged,
    required this.onShopScopeChanged,
    required this.onSortChanged,
    required this.onAdd,
  });

  final TextEditingController searchController;
  final FocusNode searchFocus;
  final List<ProductCategory> categories;
  final int? categoryId;
  final List<MainShop> mainShops;
  final List<SubShop> subShops;
  final String shopScope;
  final ProductSort sort;
  final int resultCount;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<int?> onCategoryChanged;
  final ValueChanged<String> onShopScopeChanged;
  final ValueChanged<ProductSort> onSortChanged;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final categoryLabel = categoryId == null
        ? UiStrings.of(context)!.allCategories
        : categories
                  .where((category) => category.categoryId == categoryId)
                  .map((category) => category.categoryName)
                  .firstOrNull ??
              UiStrings.of(context)!.allCategories;
    final sortLabel = switch (sort) {
      ProductSort.updatedDesc => UiStrings.of(context)!.recentlyUpdated,
      ProductSort.updatedAsc => UiStrings.of(context)!.oldestUpdatesFirst,
      ProductSort.nameAsc => UiStrings.of(context)!.nameAZ,
      ProductSort.priceAsc => UiStrings.of(context)!.priceLowToHigh,
      ProductSort.priceDesc => UiStrings.of(context)!.priceHighToLow,
    };

    return Material(
      color: scheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('product-search'),
                    controller: searchController,
                    focusNode: searchFocus,
                    onChanged: onSearchChanged,
                    decoration: InputDecoration(
                      hintText: UiStrings.of(context)!
                          .searchProductNamesOrDescriptions,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: searchController.text.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.only(right: 14),
                              child: Center(
                                widthFactor: 1,
                                child: Text('Ctrl / Cmd + F'),
                              ),
                            )
                          : IconButton(
                              tooltip: UiStrings.of(context)!.clearSearch,
                              onPressed: () {
                                searchController.clear();
                                onSearchChanged('');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  key: const Key('product-add'),
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(UiStrings.of(context)!.newProduct),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _FilterMenu<int?>(
                    value: categoryId,
                    label: categoryLabel,
                    tooltip: UiStrings.of(context)!.filterByCategory,
                    icon: Icons.category_outlined,
                    active: categoryId != null,
                    options: [
                      _FilterOption(
                        value: null,
                        label: UiStrings.of(context)!.allCategories,
                      ),
                      for (final category in categories)
                        _FilterOption(
                          value: category.categoryId,
                          label: category.categoryName,
                        ),
                    ],
                    onChanged: onCategoryChanged,
                  ),
                  _ShopScopeMenu(
                    value: shopScope,
                    mainShops: mainShops,
                    subShops: subShops,
                    onChanged: onShopScopeChanged,
                  ),
                  _FilterMenu<ProductSort>(
                    value: sort,
                    label: sortLabel,
                    tooltip: UiStrings.of(context)!.changeSortOrder,
                    icon: Icons.swap_vert_rounded,
                    active: sort != ProductSort.updatedDesc,
                    options: [
                      _FilterOption(
                        value: ProductSort.updatedDesc,
                        label: UiStrings.of(context)!.recentlyUpdated,
                      ),
                      _FilterOption(
                        value: ProductSort.updatedAsc,
                        label: UiStrings.of(context)!.oldestUpdatesFirst,
                      ),
                      _FilterOption(
                        value: ProductSort.nameAsc,
                        label: UiStrings.of(context)!.nameAZ,
                      ),
                      _FilterOption(
                        value: ProductSort.priceAsc,
                        label: UiStrings.of(context)!.priceLowToHigh,
                      ),
                      _FilterOption(
                        value: ProductSort.priceDesc,
                        label: UiStrings.of(context)!.priceHighToLow,
                      ),
                    ],
                    onChanged: onSortChanged,
                  ),
                  Chip(
                    avatar: const Icon(Icons.inventory_2_outlined, size: 18),
                    label: Text(
                      UiStrings.of(context)!.itemOtherItems(resultCount),
                    ),
                    side: BorderSide.none,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShopScopeMenu extends StatelessWidget {
  const _ShopScopeMenu({
    required this.value,
    required this.mainShops,
    required this.subShops,
    required this.onChanged,
  });

  final String value;
  final List<MainShop> mainShops;
  final List<SubShop> subShops;
  final ValueChanged<String> onChanged;

  String get _selectedLabel {
    if (value.startsWith('main:')) {
      final id = int.tryParse(value.substring(5));
      final shop = mainShops.where((item) => item.shopId == id).firstOrNull;
      return shop == null
          ? uiStrings.allManagedProducts
          : uiStrings.direct((shop.shopName).toString());
    }
    if (value.startsWith('sub:')) {
      final id = int.tryParse(value.substring(4));
      final shop = subShops.where((item) => item.shopId == id).firstOrNull;
      return shop == null
          ? uiStrings.allManagedProducts
          : uiStrings.managed((shop.shopName).toString());
    }
    return uiStrings.allManagedProducts;
  }

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          key: const Key('product-scope-all'),
          onPressed: () => onChanged('all'),
          child: _ScopeMenuItemContent(
            icon: Icons.admin_panel_settings_outlined,
            title: UiStrings.of(context)!.allManagedProducts2,
            subtitle: UiStrings.of(context)!.allProductsAccessibleToThisAccount,
            selected: value == 'all',
          ),
        ),
        const Divider(height: 1),
        for (final mainShop in mainShops) ...[
          MenuItemButton(
            key: Key('product-scope-main-${mainShop.shopId}'),
            onPressed: () => onChanged('main:${mainShop.shopId}'),
            child: _ScopeMenuItemContent(
              icon: Icons.storefront_rounded,
              title: mainShop.shopName,
              subtitle: UiStrings.of(context)!.directCatalogParentAccount,
              selected: value == 'main:${mainShop.shopId}',
            ),
          ),
          for (final subShop in subShops.where(
            (item) => item.mainShopId == mainShop.shopId,
          ))
            MenuItemButton(
              key: Key('product-scope-sub-${subShop.shopId}'),
              onPressed: () => onChanged('sub:${subShop.shopId}'),
              child: _ScopeMenuItemContent(
                icon: Icons.subdirectory_arrow_right_rounded,
                title: subShop.shopName,
                subtitle: UiStrings.of(context)!
                    .separateBranchAccountManagedByThe,
                selected: value == 'sub:${subShop.shopId}',
                indented: true,
              ),
            ),
        ],
      ],
      builder: (context, controller, child) => Tooltip(
        message: UiStrings.of(context)!.filterByMerchantOwnership,
        child: FilterChip(
          key: const Key('product-scope-filter'),
          selected: value != 'all',
          showCheckmark: false,
          avatar: const Icon(Icons.account_tree_outlined, size: 18),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_selectedLabel),
              const SizedBox(width: 4),
              const Icon(Icons.arrow_drop_down_rounded, size: 20),
            ],
          ),
          onSelected: (_) {
            controller.isOpen ? controller.close() : controller.open();
          },
        ),
      ),
    );
  }
}

class _ScopeMenuItemContent extends StatelessWidget {
  const _ScopeMenuItemContent({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    this.indented = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool indented;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 286,
      height: 48,
      child: Padding(
        padding: EdgeInsets.only(left: indented ? 20 : 0),
        child: Row(
          children: [
            Icon(icon, size: 20, color: scheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 12),
              Icon(Icons.check_rounded, size: 18, color: scheme.primary),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterOption<T> {
  const _FilterOption({required this.value, required this.label});

  final T value;
  final String label;
}

class _FilterMenu<T> extends StatelessWidget {
  const _FilterMenu({
    required this.value,
    required this.label,
    required this.tooltip,
    required this.icon,
    required this.active,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final String label;
  final String tooltip;
  final IconData icon;
  final bool active;
  final List<_FilterOption<T>> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: [
        for (final option in options)
          MenuItemButton(
            onPressed: () => onChanged(option.value),
            leadingIcon: Icon(
              option.value == value
                  ? Icons.check_rounded
                  : Icons.circle_outlined,
              size: 18,
            ),
            child: Text(option.label),
          ),
      ],
      builder: (context, controller, child) => Tooltip(
        message: tooltip,
        child: FilterChip(
          selected: active,
          showCheckmark: false,
          avatar: Icon(icon, size: 18),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label),
              const SizedBox(width: 4),
              const Icon(Icons.arrow_drop_down_rounded, size: 20),
            ],
          ),
          onSelected: (_) {
            controller.isOpen ? controller.close() : controller.open();
          },
        ),
      ),
    );
  }
}

class _ProductList extends StatelessWidget {
  const _ProductList({
    required this.products,
    required this.catalog,
    required this.selectedId,
    required this.hasAnyProducts,
    required this.onSelected,
    required this.onClearFilters,
  });

  final List<Product> products;
  final CatalogSnapshot catalog;
  final int? selectedId;
  final bool hasAnyProducts;
  final ValueChanged<Product> onSelected;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return _EmptyProducts(
        filtered: hasAnyProducts,
        onClearFilters: onClearFilters,
      );
    }
    return ListView.separated(
      key: const Key('product-list'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      itemCount: products.length,
      separatorBuilder: (context, index) =>
          const Divider(height: 1, indent: 84, endIndent: 10),
      itemBuilder: (context, index) {
        final product = products[index];
        return _ProductListTile(
          product: product,
          catalog: catalog,
          selected: product.productId == selectedId,
          onTap: () => onSelected(product),
        );
      },
    );
  }
}

class _ProductListTile extends StatelessWidget {
  const _ProductListTile({
    required this.product,
    required this.catalog,
    required this.selected,
    required this.onTap,
  });

  final Product product;
  final CatalogSnapshot catalog;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final category = catalog.categoryById(product.categoryId);
    final subShop = catalog.subShopById(product.subShopId);
    return Material(
      color: selected ? scheme.secondaryContainer : scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('product-item-${product.productId}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        hoverColor: scheme.primary.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 64,
                child: ProductImage(
                  assetPath: product.productImg,
                  borderRadius: 14,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.productName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatCatalogPrice(product.price),
                          style: TextStyle(
                            color: selected
                                ? scheme.onSecondaryContainer
                                : scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${category?.categoryName ?? UiStrings.of(context)!.uncategorized}  ·  ${subShop == null ? UiStrings.of(context)!.directCatalog : UiStrings.of(context)!.managed2((subShop.shopName).toString())}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProductDetailsPane extends StatelessWidget {
  const ProductDetailsPane({
    required this.product,
    required this.catalog,
    required this.onEdit,
    required this.onDelete,
    required this.onCreate,
    super.key,
    this.showBack = false,
    this.onBack,
  });

  final Product? product;
  final CatalogSnapshot catalog;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback onCreate;
  final bool showBack;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    if (product == null) {
      return _NoSelection(onCreate: onCreate);
    }
    final value = product!;
    final scheme = Theme.of(context).colorScheme;
    final category = catalog.categoryById(value.categoryId);
    final mainShop = catalog.mainShopById(value.mainShopId);
    final subShop = catalog.subShopById(value.subShopId);
    final dateFormat = DateFormat.yMMMd(intlUiLocale).add_jm();

    return Column(
      children: [
        Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Row(
            children: [
              if (showBack) ...[
                IconButton(
                  tooltip: UiStrings.of(context)!.backToProductsEsc,
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  UiStrings.of(context)!.productDetails,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton.filledTonal(
                tooltip: UiStrings.of(context)!.deleteProduct,
                onPressed: onDelete,
                style: IconButton.styleFrom(
                  backgroundColor: scheme.errorContainer,
                  foregroundColor: scheme.onErrorContainer,
                ),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
              const SizedBox(width: 10),
              FilledButton.tonalIcon(
                key: const Key('product-edit'),
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: Text(UiStrings.of(context)!.edit2),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: AspectRatio(
                        aspectRatio: 2.2,
                        child: ProductImage(assetPath: value.productImg),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            value.productName,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          formatCatalogPrice(value.price),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MetadataChip(
                          icon: materialIconForCategory(category?.categoryIcon),
                          label:
                              category?.categoryName ??
                              UiStrings.of(context)!.uncategorized,
                          color: materialColorForCategory(
                            category?.categoryColor,
                            scheme,
                          ),
                        ),
                        _MetadataChip(
                          icon: value.subShopId == null
                              ? Icons.store_rounded
                              : Icons.account_tree_rounded,
                          label: subShop == null
                              ? UiStrings.of(context)!.directCatalog
                              : UiStrings.of(context)!.managedByParent(
                                  (subShop.shopName).toString(),
                                ),
                          color: scheme.secondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.notes_rounded,
                                  color: scheme.primary,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  UiStrings.of(context)!.description,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              value.productIntro?.trim().isNotEmpty == true
                                  ? value.productIntro!
                                  : UiStrings.of(context)!.noDescription,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    height: 1.6,
                                    color:
                                        value.productIntro?.trim().isNotEmpty ==
                                            true
                                        ? scheme.onSurface
                                        : scheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            _DetailRow(
                              label: UiStrings.of(context)!.parentMerchant,
                              value:
                                  mainShop?.shopName ??
                                  UiStrings.of(context)!.unknown,
                            ),
                            _DetailRow(
                              label: UiStrings.of(context)!.productCatalog,
                              value:
                                  subShop?.shopName ??
                                  UiStrings.of(context)!.directCatalog2,
                            ),
                            _DetailRow(
                              label: UiStrings.of(context)!.management,
                              value: subShop == null
                                  ? UiStrings.of(context)!
                                        .managedDirectlyByThisAccount
                                  : UiStrings.of(context)!
                                        .managedOnBehalfOfTheBranch,
                            ),
                            _DetailRow(
                              label: UiStrings.of(context)!.productId,
                              value: value.productId.toString(),
                            ),
                            _DetailRow(
                              label: UiStrings.of(context)!.created,
                              value: dateFormat.format(value.createdAt),
                            ),
                            _DetailRow(
                              label: UiStrings.of(context)!.updated,
                              value: dateFormat.format(value.updatedAt),
                              last: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MetadataChip extends StatelessWidget {
  const _MetadataChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18, color: color),
      label: Text(label),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide.none,
      shape: const StadiumBorder(),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.last = false,
  });

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 86,
                child: Text(
                  label,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(child: SelectableText(value)),
            ],
          ),
        ),
        if (!last) const Divider(height: 1),
      ],
    );
  }
}

class _NoSelection extends StatelessWidget {
  const _NoSelection({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 56,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 18),
            Text(
              UiStrings.of(context)!.selectAProductToSeeIts,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              UiStrings.of(context)!.youCanAlsoCreateYourFirst,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded),
              label: Text(UiStrings.of(context)!.newProduct),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyProducts extends StatelessWidget {
  const _EmptyProducts({required this.filtered, required this.onClearFilters});

  final bool filtered;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              filtered ? Icons.search_off_rounded : Icons.inventory_2_outlined,
              size: 54,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              filtered
                  ? UiStrings.of(context)!.noMatchingProducts
                  : UiStrings.of(context)!.noProductsYet,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (filtered) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onClearFilters,
                child: Text(UiStrings.of(context)!.clearSearchAndFilters),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.message, required this.onBack});

  final String message;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inventory_2_outlined, size: 52),
          const SizedBox(height: 16),
          Text(message),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onBack,
            child: Text(UiStrings.of(context)!.backToProducts),
          ),
        ],
      ),
    );
  }
}

Future<bool> _confirmDelete(BuildContext context, Product product) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(UiStrings.of(context)!.deleteProduct2),
          content: Text(
            UiStrings.of(context)!
                .willBeDeletedFromTheLocal((product.productName).toString()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(UiStrings.of(context)!.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(UiStrings.of(context)!.delete),
            ),
          ],
        ),
      ) ??
      false;
}
