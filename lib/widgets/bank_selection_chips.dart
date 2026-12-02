import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/banks.dart';
import '../providers/theme_provider.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'bank_logo.dart';
import 'bank_picker_sheet.dart';

class BankSelectionChips extends StatelessWidget {
  const BankSelectionChips({
    super.key,
    required this.selectedBank,
    required this.onSelected,
  });

  final BankInfo? selectedBank;
  final ValueChanged<BankInfo> onSelected;

  Future<void> _browseBanks(BuildContext context) async {
    final bank = await showModalBottomSheet<BankInfo>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BankPickerSheet(selectedBank: selectedBank),
    );
    if (bank != null && context.mounted) onSelected(bank);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final scheme = Theme.of(context).colorScheme;
    final selected = selectedBank;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Popular Banks',
          style: AppTypography.caption(color: theme.getSecondaryTextColor()),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final bank in Banks.popular) _buildBankChip(bank, scheme),
            if (selected != null && !selected.isPopular)
              _buildBankChip(selected, scheme),
            ActionChip(
              tooltip: 'Browse banks',
              label: const Icon(Icons.add_rounded, size: 18),
              onPressed: () => _browseBanks(context),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBankChip(BankInfo bank, ColorScheme scheme) {
    final isSelected = selectedBank?.id == bank.id;
    final selectedBackground = Color.alphaBlend(
      bank.primaryColor.withValues(
        alpha: scheme.brightness == Brightness.dark ? 0.28 : 0.14,
      ),
      scheme.surfaceContainerHighest,
    );

    return ChoiceChip(
      tooltip: bank.name,
      selected: isSelected,
      avatar: BankLogo(bank: bank, size: 18),
      label: Text(bank.isPopular ? bank.shortName : bank.name),
      backgroundColor: scheme.surfaceContainerHighest,
      selectedColor: selectedBackground,
      showCheckmark: false,
      side: BorderSide(
        color: isSelected ? bank.primaryColor : scheme.outlineVariant,
        width: isSelected ? 1.5 : 1,
      ),
      onSelected: (_) => onSelected(bank),
    );
  }
}
