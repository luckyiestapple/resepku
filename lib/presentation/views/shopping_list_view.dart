import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../viewmodels/shopping_list_viewmodel.dart';
import '../widgets/message_state.dart';

/// Displays the SQLite-backed Shopping List with strikethrough checkboxes,
/// manual ingredient entry, checked-item cleanup, and smart grouping.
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
    _viewModel = ShoppingListViewModel()..loadItems();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _showAddManualDialog() async {
    final ingredientController = TextEditingController();
    final measureController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('Tambah Bahan Manual'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ingredientController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama bahan',
                  hintText: 'Contoh: Minyak goreng',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: measureController,
                decoration: const InputDecoration(
                  labelText: 'Takaran / jumlah (opsional)',
                  hintText: 'Contoh: 1 liter',
                ),
                onSubmitted: (_) => Navigator.pop(dialogContext, true),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );

    final name = ingredientController.text.trim();
    final measure = measureController.text.trim();
    ingredientController.dispose();
    measureController.dispose();

    if (confirmed == true && name.isNotEmpty) {
      await _viewModel.addManualItem(name, measure);
    }
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('Kosongkan daftar belanja?'),
        content: const Text(
          'Semua bahan yang ada di daftar belanja akan dihapus dari SQLite.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus semua'),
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
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) {
        final grouped = _viewModel.groupSimilar
            ? _viewModel.groupedItems
            : const <GroupedShoppingItem>[];

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Daftar Belanja Otomatis',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            actions: [
              if (_viewModel.checkedCount > 0)
                TextButton.icon(
                  onPressed: _viewModel.deleteCheckedItems,
                  icon: const Icon(Icons.delete_sweep, size: 18),
                  label: const Text('Hapus dibeli'),
                ),
              if (_viewModel.items.isNotEmpty)
                IconButton(
                  tooltip: 'Kosongkan semua',
                  onPressed: _confirmClearAll,
                  icon: const Icon(Icons.clear_all),
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _showAddManualDialog,
            icon: const Icon(Icons.add),
            label: const Text('Tambah Bahan'),
          ),
          body: _viewModel.loading
              ? const Center(child: CircularProgressIndicator())
              : _viewModel.items.isEmpty
              ? const MessageState(
                  icon: Icons.shopping_basket_outlined,
                  message:
                      'Daftar belanja masih kosong. Ekstrak bahan otomatis dari Detail Resep atau Meal Planner, atau tekan "Tambah Bahan".',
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
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 8,
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _viewModel.remainingCount == 0
                                                ? 'Semua bahan sudah dibeli!'
                                                : '${_viewModel.remainingCount} bahan belum dibeli',
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.textPrimary,
                                                ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${_viewModel.checkedCount} dari ${_viewModel.totalCount} item sudah dicentang',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                          ),
                                        ],
                                      ),
                                      FilterChip(
                                        label: const Text('Gabung bahan'),
                                        selected: _viewModel.groupSimilar,
                                        onSelected: _viewModel.setGroupSimilar,
                                      ),
                                    ],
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
                                      backgroundColor: AppColors.border,
                                      color: AppColors.accentSage,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                            itemCount: _viewModel.groupSimilar
                                ? grouped.length
                                : _viewModel.items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, index) {
                              if (_viewModel.groupSimilar) {
                                final group = grouped[index];
                                final measuresText = group.measures.join(' + ');
                                final recipesText = group.recipes.join(', ');
                                return Card(
                                  child: CheckboxListTile(
                                    activeColor: AppColors.accentSage,
                                    value: group.allChecked,
                                    onChanged: (value) => _viewModel
                                        .toggleGroup(group, value ?? false),
                                    title: Text(
                                      measuresText.isEmpty
                                          ? group.displayName
                                          : '${group.displayName}  •  $measuresText',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: group.allChecked
                                            ? AppColors.textSecondary
                                            : AppColors.textPrimary,
                                        decoration: group.allChecked
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    subtitle: Text(
                                      'Untuk: $recipesText',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    secondary: IconButton(
                                      tooltip: 'Hapus bahan',
                                      icon: const Icon(Icons.close),
                                      onPressed: () =>
                                          _viewModel.deleteGroup(group),
                                    ),
                                  ),
                                );
                              }

                              final item = _viewModel.items[index];
                              return Card(
                                child: CheckboxListTile(
                                  activeColor: AppColors.accentSage,
                                  value: item.isChecked,
                                  onChanged: (_) => _viewModel.toggleItem(item),
                                  title: Text(
                                    '${item.ingredient}  ${item.measure}'
                                        .trim(),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: item.isChecked
                                          ? AppColors.textSecondary
                                          : AppColors.textPrimary,
                                      decoration: item.isChecked
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Untuk: ${item.recipeName}',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  secondary: IconButton(
                                    tooltip: 'Hapus item',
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
        );
      },
    );
  }
}
