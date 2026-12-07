import 'package:flutter/material.dart';

import '../utils/card_network_utils.dart';
import 'card_network_logo.dart';
import 'wallet_card.dart';

/// Unknown is the sheet's Automatic result. A dismissed sheet returns null.
Future<CardNetwork?> showCardNetworkPicker(
  BuildContext context, {
  required CardNetwork? selection,
  required CardNetwork detected,
}) {
  return showModalBottomSheet<CardNetwork>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) {
      final theme = Theme.of(context);
      final networks = [
        CardNetwork.unknown,
        ...CardNetwork.values.where(
          (n) => CardNetworkLogo.assetPath(n) != null,
        ),
      ];
      return SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.76,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text('Card network', style: theme.textTheme.titleLarge),
              ),
              for (final network in networks)
                ListTile(
                  leading: SizedBox(
                    width: 44,
                    child: Center(
                      child: CardNetworkLogo(
                        cardNumber: '',
                        forceNetwork: network == CardNetwork.unknown
                            ? detected
                            : network,
                        height: 32,
                        maxWidth: 44,
                        backgroundColor: theme.colorScheme.surfaceContainerLow,
                        showPlaceholder: true,
                      ),
                    ),
                  ),
                  title: Text(
                    network == CardNetwork.unknown
                        ? 'Automatic'
                        : CardNetworkUtils.getNetworkName(network),
                  ),
                  subtitle:
                      network == CardNetwork.unknown &&
                          detected != CardNetwork.unknown
                      ? Text(CardNetworkUtils.getNetworkName(detected))
                      : null,
                  selected: network == (selection ?? CardNetwork.unknown),
                  trailing: network == (selection ?? CardNetwork.unknown)
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.pop(context, network),
                ),
            ],
          ),
        ),
      );
    },
  );
}
