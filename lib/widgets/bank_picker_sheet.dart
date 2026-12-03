import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/banks.dart';
import '../providers/theme_provider.dart';
import '../theme/app_typography.dart';
import 'bank_logo.dart';

class BankPickerSheet extends StatefulWidget {
  const BankPickerSheet({super.key, required this.selectedBank});

  final BankInfo? selectedBank;

  @override
  State<BankPickerSheet> createState() => _BankPickerSheetState();
}

class _BankPickerSheetState extends State<BankPickerSheet> {
  static const double _tileHeight = 60;
  late List<BankInfo> _banks;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _banks = Banks.allSorted;
    final selectedIndex = _banks.indexWhere(
      (bank) => bank.id == widget.selectedBank?.id,
    );
    _scrollController = ScrollController(
      initialScrollOffset: selectedIndex > 0 ? selectedIndex * _tileHeight : 0,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final primaryText = theme.getPrimaryTextColor();
    final secondaryText = theme.getSecondaryTextColor();
    final outline = theme.getOutlineColor();
    final accent = theme.getPrimaryColor();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.75,
        child: Material(
          color: theme.getCardColor(),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Select Bank',
                          style: AppTypography.sectionTitle(color: primaryText),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        icon: Icon(Icons.close, color: primaryText),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: outline),
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemExtent: _tileHeight,
                    itemCount: _banks.length,
                    itemBuilder: (context, index) {
                      final bank = _banks[index];
                      final selected = widget.selectedBank?.id == bank.id;
                      return ListTile(
                        leading: BankLogo(bank: bank, size: 32),
                        title: Text(
                          bank.name,
                          style: AppTypography.body(color: primaryText),
                        ),
                        trailing: selected
                            ? Icon(Icons.check, color: accent)
                            : null,
                        selected: selected,
                        selectedTileColor: theme.getPrimaryContainerColor(),
                        onTap: () => Navigator.pop(context, bank),
                      );
                    },
                  ),
                ),
                Divider(height: 1, color: outline),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    style: AppTypography.body(color: primaryText),
                    decoration: InputDecoration(
                      hintText: 'Search banks...',
                      hintStyle: AppTypography.body(color: secondaryText),
                      prefixIcon: Icon(Icons.search, color: secondaryText),
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainerHighest,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: accent, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (value) {
                      _scrollController.jumpTo(0);
                      setState(() => _banks = Banks.search(value));
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
