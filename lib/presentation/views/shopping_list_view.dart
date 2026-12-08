import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/locked_content.dart';
import '../viewmodels/shopping_list_viewmodel.dart';
import '../widgets/message_state.dart';

/// Displays the per-user SQLite-backed Shopping List automatically populated
/// from Meal Planner schedules, plus manual entries and cleanup actions.
class ShoppingListView extends StatefulWidget {
  const ShoppingListView({super.key});

  @override
  State<ShoppingListView> createState() => _ShoppingListViewState();
}

class _ShoppingListViewState extends State<ShoppingListView> {
  late final ShoppingListViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = ShoppingListViewModel(
      userId: context.read<AuthProvider>().currentUserId,
    )..loadItems();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _viewModel.setUserId(context.watch<AuthProvider>().currentUserId);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _showAddManualDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final ingredientController = TextEditingController();
    final measureController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.shoppingAddDialogTitle),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ingredientController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.shoppingIngredientNameLabel,
                  hintText: l10n.shoppingIngredientNameHint,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: measureController,
                decoration: InputDecoration(
                  labelText: l10n.shoppingMeasureLabel,
                  hintText: l10n.shoppingMeasureHint,
                ),
                onSubmitted: (_) => Navigator.pop(dialogContext, true),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.addButton),
          ),
        ],
      ),
    );

    final name = ingredientController.text.trim();
    final measure = measureController.text.trim();
    ingredientController.dispose();
    measureController.dispose();

    if (confirmed == true) {
      if (name.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.errorInvalidInput)));
        return;
      }
      await _viewModel.addManualItem(name, measure);
    }
  }

  Future<void> _confirmClearAll() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.shoppingClearDialogTitle),
        content: Text(l10n.shoppingClearDialogMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.shoppingClearAllConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _viewModel.clearAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final auth = context.watch<AuthProvider>();
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              l10n.shoppingTitle,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            actions: [
              if (!auth.isGuest && _viewModel.checkedCount > 0)
                TextButton.icon(
                  onPressed: _viewModel.deleteCheckedItems,
                  icon: const Icon(Icons.delete_sweep, size: 18),
                  label: Text(l10n.shoppingDeleteChecked),
                ),
              if (!auth.isGuest && _viewModel.items.isNotEmpty)
                IconButton(
                  tooltip: l10n.shoppingClearAllTooltip,
                  onPressed: _confirmClearAll,
                  icon: const Icon(Icons.clear_all),
                ),
            ],
          ),
          floatingActionButton: auth.isGuest
              ? null
              : FloatingActionButton.extended(
                  onPressed: _showAddManualDialog,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.shoppingAddIngredient),
                ),
          body: LockedContent(
            locked: auth.isGuest,
            featureName: l10n.navShopping,
            child: _viewModel.loading
                ? const Center(child: CircularProgressIndicator())
                : _viewModel.items.isEmpty
                ? MessageState(
                    icon: Icons.shopping_basket_outlined,
                    message: l10n.shoppingEmptyMessage,
                  )
                : Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 840),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _viewModel.remainingCount == 0
                                          ? l10n.shoppingAllPurchased
                                          : l10n.shoppingRemainingCount(
                                              _viewModel.remainingCount,
                                            ),
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: colors.onSurface,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.shoppingCheckedSummary(
                                        _viewModel.checkedCount,
                                        _viewModel.totalCount,
                                      ),
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: LinearProgressIndicator(
                                        value: _viewModel.totalCount == 0
                                            ? 0
                                            : _viewModel.checkedCount /
                                                  _viewModel.totalCount,
                                        minHeight: 7,
                                        backgroundColor: colors.outline,
                                        color: colors.secondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                4,
                                16,
                                92,
                              ),
                              itemCount: _viewModel.items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (_, index) {
                                final item = _viewModel.items[index];
                                return Card(
                                  child: CheckboxListTile(
                                    activeColor: colors.secondary,
                                    value: item.isChecked,
                                    onChanged: (_) async {
                                      final wasReset =
                                          await _viewModel.toggleItem(item);
                                      if (wasReset && context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              l10n.shoppingAutoResetSnack,
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    title: Text(
                                      item.displayTitle,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: item.isChecked
                                            ? colors.onSurfaceVariant
                                            : colors.onSurface,
                                        decoration: item.isChecked
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    subtitle: item.usedInRecipes.isEmpty
                                        ? null
                                        : Text(
                                            l10n.shoppingForRecipe(
                                              item.usedInRecipes,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                    secondary: IconButton(
                                      tooltip: l10n.shoppingDeleteItemTooltip,
                                      icon: const Icon(Icons.close),
                                      onPressed: () =>
                                          _viewModel.deleteItem(item.id),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
