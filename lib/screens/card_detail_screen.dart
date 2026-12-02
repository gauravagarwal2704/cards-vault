import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:provider/provider.dart';

import '../models/card_data.dart';
import '../models/card_overlay_visibility.dart';
import '../data/banks.dart';
import '../data/card_designs.dart';
import '../services/auth_service.dart';
import '../services/card_snapshot_share.dart';
import '../services/app_log_service.dart';
import '../services/secure_card_storage.dart';
import '../providers/theme_provider.dart';
import '../widgets/backup_password_dialog.dart';
import '../widgets/card_attachments.dart';
import '../widgets/wallet_card_face.dart';
import '../widgets/wallet_card_hero.dart';
import '../widgets/card_background_surface.dart';
import '../widgets/wallet_card.dart';
import '../utils/card_contrast.dart';
import '../utils/card_network_utils.dart';
import 'card_edit_screen.dart';
import '../theme/app_typography.dart';
import '../theme/app_motion.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_shapes.dart';

enum _CardDetailField {
  number('Card Number', 'Card number'),
  expiry('Expiry Date', 'Expiry date'),
  cvv('Security code', 'CVV');

  const _CardDetailField(this.label, this.copyLabel);
  final String label;
  final String copyLabel;

  Future<String?> read(CardData card) => switch (this) {
    number => card.getDecryptedCardNumber(),
    expiry => card.getDecryptedExpiryDate(),
    cvv => card.getDecryptedCvv(),
  };

  String? displayValue(String? value) => this == number && value != null
      ? CardData.formatCardNumber(value)
      : value;
}

class CardDetailScreen extends StatefulWidget {
  final CardData card;
  final int cardIndex;

  const CardDetailScreen({
    super.key,
    required this.card,
    required this.cardIndex,
  });

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  final SecureCardStorage _cardStorage = SecureCardStorage();
  final _revealedDetails = <_CardDetailField, String?>{};
  int _visibilityRevision = 0;
  late CardData _card;

  /// Held in state rather than resolved with a FutureBuilder so the card face
  /// does not flash placeholder text on every rebuild.
  String? _cardholderName;
  CardNetwork _network = CardNetwork.unknown;
  Timer? _hideSensitiveTimer;
  int? _cardDragPointer;
  Offset? _cardDragStart;
  VelocityTracker? _cardDragVelocityTracker;
  double _cardDragExtent = 0;
  bool _isDraggingCard = false;
  bool _isDismissingCard = false;

  static const double _cardDragSlop = 10;
  static const double _cardDismissDistance = 88;
  static const double _cardDismissVelocity = 800;

  @override
  void initState() {
    super.initState();
    AppLogService.instance.action('Navigation', 'Opened card details');
    _card = widget.card;
    _loadCardFaceDetails();
  }

  @override
  void dispose() {
    _hideSensitiveTimer?.cancel();
    super.dispose();
  }

  void _scheduleSensitiveHide() {
    _hideSensitiveTimer?.cancel();
    _hideSensitiveTimer = Timer(const Duration(seconds: 30), () {
      if (mounted) _hideDetails(_CardDetailField.values);
    });
  }

  Future<void> _loadCardFaceDetails() async {
    final name = await _card.getDecryptedCardholderName();
    final network = await _resolveNetwork();
    if (!mounted) return;
    setState(() {
      _cardholderName = name;
      _network = network;
    });
  }

  /// Older builds stored inconsistent `cardType` labels, and some cards were
  /// saved as "Unknown" by detectors that missed their BIN range. Falling back
  /// to the card number recovers the network, and the corrected label is written
  /// back so list views pick it up too.
  Future<CardNetwork> _resolveNetwork() async {
    final fromType = CardNetworkUtils.networkFromCardType(_card.cardType);
    if (fromType != CardNetwork.unknown) return fromType;

    final number = await _card.getDecryptedCardNumber();
    final fromNumber = CardNetworkUtils.detectNetwork(number);
    if (fromNumber == CardNetwork.unknown) return fromNumber;

    final cardId = _card.id;
    if (cardId != null) {
      try {
        final repaired = await _cardStorage.updateCardById(
          cardId,
          (current) => current.copyWith(
            cardType: CardNetworkUtils.getNetworkName(fromNumber),
          ),
        );
        if (repaired != null) _card = repaired;
      } catch (_) {
        // A failed metadata repair must not expose storage paths or card data.
      }
    }
    return fromNumber;
  }

  Future<bool> _ensureAuthenticated({
    required ProtectedAction action,
    required String reason,
  }) async {
    final authentication =
        context.read<AuthenticationCoordinator?>() ??
        AuthenticationCoordinator();
    final authenticated = await authentication.authorize(
      action,
      reason: reason,
    );
    if (!authenticated && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authentication.lastErrorMessage ?? 'Authentication required',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
    return authenticated;
  }

  bool get _allDetailsVisible =>
      _revealedDetails.length == _CardDetailField.values.length;

  void _hideDetails(Iterable<_CardDetailField> fields) {
    setState(() {
      _visibilityRevision++;
      for (final field in fields) {
        _revealedDetails.remove(field);
      }
    });
    if (_revealedDetails.isEmpty) _hideSensitiveTimer?.cancel();
  }

  Future<void> _toggleAllDetails() async {
    if (_allDetailsVisible) {
      _hideDetails(_CardDetailField.values);
      return;
    }
    await _revealDetails(
      _CardDetailField.values,
      reason: 'Authenticate to view all card details',
    );
  }

  Future<void> _toggleDetail(_CardDetailField field) async {
    if (_revealedDetails.containsKey(field)) {
      _hideDetails([field]);
      return;
    }
    await _revealDetails([
      field,
    ], reason: 'Authenticate to view ${field.label.toLowerCase()}');
  }

  Future<void> _revealDetails(
    List<_CardDetailField> fields, {
    required String reason,
  }) async {
    final revision = _visibilityRevision;
    final authenticated = await _ensureAuthenticated(
      action: ProtectedAction.revealCardDetails,
      reason: reason,
    );
    if (!authenticated || !mounted || revision != _visibilityRevision) return;

    try {
      final details = await _readDetails(fields);
      if (!mounted || revision != _visibilityRevision) return;
      HapticFeedback.selectionClick();
      setState(() => _revealedDetails.addAll(details));
      _scheduleSensitiveHide();
      AppLogService.instance.action(
        'Card details',
        'Revealed protected fields',
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The card details could not be revealed.'),
        ),
      );
    }
  }

  Future<Map<_CardDetailField, String?>> _readDetails(
    List<_CardDetailField> fields,
  ) async {
    final values = await Future.wait(
      fields.map((field) async => field.displayValue(await field.read(_card))),
    );
    return Map.fromIterables(fields, values);
  }

  Future<void> _copyToClipboard(
    String text,
    String label, {
    bool sensitive = false,
  }) async {
    if (sensitive &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      await const MethodChannel('cards_wallet/security')
          .invokeMethod<void>('copySensitiveText', text);
    } else {
      await Clipboard.setData(ClipboardData(text: text));
    }
    AppLogService.instance.action(
      'Card details',
      'Copied protected field',
      details: {'field': label},
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$label copied'),
          duration: const Duration(seconds: 2),
          backgroundColor: AppSemanticColors.of(context).success,
        ),
      );
    }
  }

  Future<void> _copyDetail(_CardDetailField field) async {
    final label = field.copyLabel;
    final authenticated = await _ensureAuthenticated(
      action: ProtectedAction.copyCardDetails,
      reason: 'Authenticate to copy $label',
    );
    if (!authenticated || !mounted) return;

    try {
      final value = await field.read(_card);
      if (!mounted) return;
      if (value == null || value.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No $label saved for this card'),
            backgroundColor: AppSemanticColors.of(context).warning,
          ),
        );
        return;
      }
      await _copyToClipboard(value, label, sensitive: true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$label could not be copied.')));
    }
  }

  Future<void> _deleteCard() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Card'),
        content: Text('Delete card ending in ${_card.lastFourDigits}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && _card.id != null) {
      try {
        await _cardStorage.deleteCard(_card.id!);
        AppLogService.instance.action('Cards', 'Deleted card');
        if (mounted) {
          Navigator.pop(context, true);
        }
      } catch (_) {
        AppLogService.instance.record('Cards', 'Card deletion failed');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('The card could not be deleted.'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _editCard({
    CardEditInitialSection initialSection = CardEditInitialSection.cardDetails,
  }) async {
    final authenticated = await _ensureAuthenticated(
      action: ProtectedAction.editCardDetails,
      reason: 'Authenticate to edit protected card details',
    );
    if (!authenticated || !mounted) return;

    AppLogService.instance.action(
      'Card details',
      'Opened card editor',
      details: {'section': initialSection.name},
    );

    final result = await Navigator.push<CardData>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CardEditScreen(card: _card, initialSection: initialSection),
      ),
    );
    if (result != null && mounted) {
      AppLogService.instance.action('Card details', 'Card edit completed');
      setState(() => _card = result);
      Navigator.pop(context, true);
    }
  }

  void _handleCardPointerDown(PointerDownEvent event) {
    if (_cardDragPointer != null || _isDismissingCard) return;
    _cardDragPointer = event.pointer;
    _cardDragStart = event.position;
    _cardDragVelocityTracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
  }

  void _handleCardPointerMove(PointerMoveEvent event) {
    if (event.pointer != _cardDragPointer || _cardDragStart == null) return;
    _cardDragVelocityTracker?.addPosition(event.timeStamp, event.position);

    final delta = event.position - _cardDragStart!;
    // Listening to pointer events instead of claiming the vertical gesture
    // keeps upward drags available to the surrounding scroll view.
    if (delta.dy <= _cardDragSlop || delta.dy < delta.dx.abs()) {
      if (_isDraggingCard) _resetCardDrag();
      return;
    }

    final extent = delta.dy - _cardDragSlop;
    if ((_cardDragExtent - extent).abs() < 0.5) return;
    setState(() {
      _isDraggingCard = true;
      _cardDragExtent = extent;
    });
  }

  void _handleCardPointerUp(PointerUpEvent event) {
    if (event.pointer != _cardDragPointer) return;
    _cardDragVelocityTracker?.addPosition(event.timeStamp, event.position);
    final velocity =
        _cardDragVelocityTracker?.getVelocity().pixelsPerSecond.dy ?? 0;
    final shouldDismiss =
        _cardDragExtent >= _cardDismissDistance ||
        (_cardDragExtent >= 24 && velocity >= _cardDismissVelocity);

    _clearCardPointerTracking();
    if (shouldDismiss) {
      _dismissCardFromSwipe();
    } else {
      _settleCardBack();
    }
  }

  void _handleCardPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _cardDragPointer) return;
    _clearCardPointerTracking();
    _settleCardBack();
  }

  void _clearCardPointerTracking() {
    _cardDragPointer = null;
    _cardDragStart = null;
    _cardDragVelocityTracker = null;
  }

  void _resetCardDrag() {
    if (!mounted || (!_isDraggingCard && _cardDragExtent == 0)) return;
    setState(() {
      _isDraggingCard = false;
      _cardDragExtent = 0;
    });
  }

  void _settleCardBack() {
    if (!mounted) return;
    setState(() {
      _isDraggingCard = false;
      _cardDragExtent = 0;
    });
  }

  Future<void> _dismissCardFromSwipe() async {
    if (_isDismissingCard || !mounted) return;
    _isDismissingCard = true;
    HapticFeedback.lightImpact();
    final popped = await Navigator.of(context).maybePop();
    if (!popped && mounted) {
      _isDismissingCard = false;
      _settleCardBack();
    }
  }

  Future<void> _showShareBottomSheet() async {
    final authenticated = await _ensureAuthenticated(
      action: ProtectedAction.shareCardDetails,
      reason: 'Authenticate to choose protected card details to share',
    );
    if (!authenticated || !mounted) return;
    AppLogService.instance.action('Card sharing', 'Opened share options');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppShapes.radiusExtraLarge),
        ),
      ),
      builder: (context) =>
          _ShareBottomSheet(card: _card, showSnapshot: _showCardSnapshot),
    );
  }

  Future<void> _showCardSnapshot(BuildContext sheetContext) async {
    final details = await _readDetails(_CardDetailField.values);
    final cardholderName = await _card.getDecryptedCardholderName();
    if (!mounted || !sheetContext.mounted) return;

    await showDialog<void>(
      context: sheetContext,
      builder: (context) => _CardSnapshotDialog(
        securityCode: details[_CardDetailField.cvv],
        card: _buildCardFace(
          context,
          details: details,
          cardholderName: cardholderName,
          sharing: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: _allDetailsVisible
                ? 'Hide all card details'
                : 'Show all card details',
            icon: Icon(
              _allDetailsVisible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
            onPressed: _toggleAllDetails,
          ),
          IconButton(
            tooltip: 'Share card',
            icon: const Icon(Icons.share_outlined),
            onPressed: _showShareBottomSheet,
          ),
          PopupMenuButton<String>(
            tooltip: 'More actions',
            onSelected: (value) {
              if (value == 'edit') _editCard();
              if (value == 'delete') _deleteCard();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Edit card'),
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.delete_outline, color: scheme.error),
                  title: Text(
                    'Delete card',
                    style: TextStyle(color: scheme.error),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 900) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 460,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: _buildCardWidget(),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: _buildDetailsSection(),
                    ),
                  ),
                ),
              ],
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCardWidget(),
                    const SizedBox(height: AppSpacing.xxl),
                    _buildDetailsSection(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCardFace(
    BuildContext context, {
    required Map<_CardDetailField, String?> details,
    required String? cardholderName,
    bool sharing = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final bank = Banks.getById(_card.bankId ?? '');
    final design = CardDesigns.getById(_card.designId ?? '');
    final primaryColor = _card.customGradientStartColor != null
        ? Color(_card.customGradientStartColor!)
        : design?.primaryColor ?? bank?.primaryColor ?? scheme.primary;
    final secondaryColor = _card.customGradientEndColor != null
        ? Color(_card.customGradientEndColor!)
        : design?.secondaryColor ??
              bank?.secondaryColor ??
              scheme.primaryContainer;
    final number = details[_CardDetailField.number];
    final expiry = details[_CardDetailField.expiry];
    var overlays = _card.effectiveOverlayVisibility;
    if (details.containsKey(_CardDetailField.number)) {
      overlays = overlays.withVisible(CardOverlay.cardNumber, true);
    }
    if (details.containsKey(_CardDetailField.expiry)) {
      overlays = overlays.withVisible(CardOverlay.expiryDate, true);
    }
    if (sharing) {
      overlays = overlays.withVisible(CardOverlay.cardholderName, true);
    }

    final textColor =
        design?.foregroundColor ??
        (_card.customBackgroundImagePath?.isNotEmpty == true
            ? CardContrast.ivory
            : CardContrast.bestForeground([primaryColor, secondaryColor]));

    return AspectRatio(
      aspectRatio: 1.586,
      child: CardBackgroundSurface(
        design: design,
        customGradientStartColor: _card.customGradientStartColor,
        customGradientEndColor: _card.customGradientEndColor,
        customGradientAngle: _card.customGradientAngle,
        customBackgroundImagePath: _card.customBackgroundImagePath,
        backgroundImageBlur: _card.backgroundImageBlur,
        backgroundImagePlacement: _card.backgroundImagePlacement,
        fallbackPrimaryColor: primaryColor,
        fallbackSecondaryColor: secondaryColor,
        borderRadius: BorderRadius.circular(20),
        showShadow: !sharing,
        child: WalletCardFace(
          overlayVisibility: overlays,
          bank: bank,
          network: _network,
          categoryName: _card.categoryName,
          nickname: _card.cardNickname ?? '',
          cardNumber: number ?? _card.maskedCardNumber,
          cardholderName: cardholderName ?? '—',
          expiryDate: expiry ?? CardData.hiddenExpiryDate,
          backgroundColor: primaryColor,
          foregroundColor: textColor,
        ),
      ),
    );
  }

  Widget _buildCardWidget() {
    final card = _buildCardFace(
      context,
      details: _revealedDetails,
      cardholderName: _cardholderName,
    );
    final cardWithHero = _card.id == null || AppMotion.reduceMotion(context)
        ? card
        : WalletCardHero(tag: 'wallet-card-${_card.id}', child: card);
    final dragProgress = (_cardDragExtent / 360).clamp(0.0, 1.0);

    return Listener(
      key: const ValueKey('card-detail-swipe-target'),
      behavior: HitTestBehavior.opaque,
      onPointerDown: _handleCardPointerDown,
      onPointerMove: _handleCardPointerMove,
      onPointerUp: _handleCardPointerUp,
      onPointerCancel: _handleCardPointerCancel,
      child: AnimatedContainer(
        duration: _isDraggingCard
            ? Duration.zero
            : AppMotion.resolve(context, AppMotion.quick),
        curve: AppMotion.standardCurve,
        transformAlignment: Alignment.center,
        transform: Matrix4.identity()
          ..translateByDouble(0, _cardDragExtent, 0, 1)
          ..scaleByDouble(
            1 - (0.035 * dragProgress),
            1 - (0.035 * dragProgress),
            1,
            1,
          ),
        child: cardWithHero,
      ),
    );
  }

  Widget _buildDetailsSection() {
    final themeProvider = context.watch<ThemeProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildEditableSectionHeader(
          title: 'Card Details',
          iconKey: const ValueKey('edit-card-details'),
          onEdit: () => _editCard(),
          textStyle: AppTypography.appBarTitle(
            color: themeProvider.getPrimaryTextColor(),
          ),
        ),
        const SizedBox(height: 16),
        _buildDetailCard([
          _buildDetailRow(
            icon: Icons.credit_card,
            field: _CardDetailField.number,
            maskedValue: _card.maskedCardNumber,
          ),
          const Divider(height: 1),
          _buildDetailRow(
            icon: Icons.calendar_today,
            field: _CardDetailField.expiry,
            maskedValue: CardData.hiddenExpiryDate,
          ),
          const Divider(height: 1),
          _buildDetailRow(
            icon: Icons.lock_outline,
            field: _CardDetailField.cvv,
            maskedValue: CardData.hiddenCvv,
          ),
        ]),
        _buildAdditionalInfoSection(),
      ],
    );
  }

  Widget _buildAdditionalInfoSection() {
    final themeProvider = context.watch<ThemeProvider>();
    final hasPhotos = _card.id != null && _card.attachmentIds.isNotEmpty;

    return FutureBuilder<List<String?>>(
      future: Future.wait([
        _card.getDecryptedAccountNumber(),
        _card.getDecryptedIfscCode(),
        _card.getDecryptedUpiId(),
      ]),
      builder: (context, snapshot) {
        final accountNumber = snapshot.data?[0];
        final ifscCode = snapshot.data?[1];
        final upiId = snapshot.data?[2];
        final notes = _card.notes;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            _buildEditableSectionHeader(
              title: 'Additional Information',
              iconKey: const ValueKey('edit-additional-information'),
              onEdit: () => _editCard(
                initialSection: CardEditInitialSection.additionalInformation,
              ),
              textStyle: AppTypography.sectionTitle(
                color: themeProvider.getPrimaryTextColor(),
              ),
            ),
            const SizedBox(height: 12),
            _buildDetailCard([
              _buildInfoRowWithCopy(
                Icons.account_balance_wallet,
                'Account Number',
                (accountNumber == null || accountNumber.isEmpty)
                    ? 'Not set'
                    : accountNumber,
                allowCopy: accountNumber != null && accountNumber.isNotEmpty,
              ),
              const Divider(height: 24),
              _buildInfoRowWithCopy(
                Icons.code,
                'IFSC Code',
                (ifscCode == null || ifscCode.isEmpty) ? 'Not set' : ifscCode,
                allowCopy: ifscCode != null && ifscCode.isNotEmpty,
              ),
              const Divider(height: 24),
              _buildInfoRowWithCopy(
                Icons.qr_code,
                'UPI ID',
                (upiId == null || upiId.isEmpty) ? 'Not set' : upiId,
                allowCopy: upiId != null && upiId.isNotEmpty,
              ),
              const Divider(height: 24),
              _buildInfoRowWithCopy(
                Icons.note,
                'Notes',
                (notes == null || notes.isEmpty) ? 'Not set' : notes,
                allowCopy: notes != null && notes.isNotEmpty,
              ),
            ]),
            if (hasPhotos)
              CardAttachmentsGallery(
                cardId: _card.id!,
                attachmentIds: _card.attachmentIds,
              ),
          ],
        );
      },
    );
  }

  Widget _buildEditableSectionHeader({
    required String title,
    required Key iconKey,
    required TextStyle textStyle,
    required VoidCallback onEdit,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(title, style: textStyle)),
        const SizedBox(width: 4),
        IconButton(
          key: iconKey,
          tooltip: 'Edit card',
          visualDensity: VisualDensity.compact,
          iconSize: 19,
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined),
        ),
      ],
    );
  }

  Widget _buildInfoRowWithCopy(
    IconData icon,
    String label,
    String value, {
    bool allowCopy = true,
  }) {
    final themeProvider = context.watch<ThemeProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 20,
            color: themeProvider.getSecondaryTextColor(),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTypography.caption(
                  color: themeProvider.getSecondaryTextColor(),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: AppTypography.title(
                  color: themeProvider.getPrimaryTextColor(),
                ),
              ),
            ],
          ),
        ),
        _buildCompactIconButton(
          icon: Icons.copy,
          tooltip: 'Copy $label',
          onPressed: allowCopy ? () => _copyToClipboard(value, label) : null,
        ),
      ],
    );
  }

  Widget _buildDetailCard(List<Widget> children) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required _CardDetailField field,
    required String maskedValue,
  }) {
    final label = field.label;
    final isVisible = _revealedDetails.containsKey(field);
    final revealedValue = _revealedDetails[field];
    final value = isVisible
        ? (revealedValue?.isNotEmpty == true ? revealedValue! : 'Not set')
        : maskedValue;
    final themeProvider = context.watch<ThemeProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 20,
              color: themeProvider.getSecondaryTextColor(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.caption(
                    color: themeProvider.getSecondaryTextColor(),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTypography.title(
                    color: themeProvider.getPrimaryTextColor(),
                  ),
                ),
              ],
            ),
          ),
          _buildCompactIconButton(
            icon: isVisible ? Icons.visibility_off : Icons.visibility,
            tooltip: isVisible ? 'Hide $label' : 'Show $label',
            onPressed: () => _toggleDetail(field),
          ),
          _buildCompactIconButton(
            icon: Icons.copy,
            tooltip: 'Copy $label',
            onPressed: () => _copyDetail(field),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    final themeProvider = context.watch<ThemeProvider>();

    return IconButton(
      icon: Icon(icon, size: 18),
      color: themeProvider.getSecondaryTextColor(),
      disabledColor: Theme.of(context).disabledColor,
      tooltip: tooltip,
      onPressed: onPressed,
      padding: const EdgeInsets.all(4),
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    );
  }
}

class _CardSnapshotDialog extends StatefulWidget {
  const _CardSnapshotDialog({required this.card, required this.securityCode});

  final Widget card;
  final String? securityCode;

  @override
  State<_CardSnapshotDialog> createState() => _CardSnapshotDialogState();
}

class _CardSnapshotDialogState extends State<_CardSnapshotDialog> {
  final _snapshotKey = GlobalKey();
  bool _isSharing = false;

  Future<void> _shareSnapshot() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);

    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final boundary =
          _snapshotKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final origin = boundary.localToGlobal(Offset.zero) & boundary.size;
      final image = await boundary.toImage(pixelRatio: 3);
      final ByteData? png;
      try {
        png = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      if (png == null) throw StateError('Card snapshot did not render');
      if (!mounted) return;

      await CardSnapshotShare.sharePng(
        png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
        origin: origin,
      );
      AppLogService.instance.action(
        'Card sharing',
        'Card snapshot share sheet opened',
      );
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The card snapshot could not be shared.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final securityCode = widget.securityCode?.trim();

    return PopScope(
      canPop: !_isSharing,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: Text(
                    'Share card snapshot',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                RepaintBoundary(
                  key: _snapshotKey,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: AppShapes.largeRadius,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        widget.card,
                        if (securityCode != null && securityCode.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            child: Text(
                              'CVV $securityCode',
                              style: AppTypography.mono(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Text(
                    'The image includes your full card details. Anyone with a copy can read them.',
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: OverflowBar(
                    alignment: MainAxisAlignment.end,
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: _isSharing
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: _isSharing ? null : _shareSnapshot,
                        child: Text(
                          _isSharing ? 'Preparing image…' : 'Share image',
                        ),
                      ),
                    ],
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

class _ShareBottomSheet extends StatefulWidget {
  final CardData card;
  final Future<void> Function(BuildContext) showSnapshot;

  const _ShareBottomSheet({required this.card, required this.showSnapshot});

  @override
  State<_ShareBottomSheet> createState() => _ShareBottomSheetState();
}

class _ShareBottomSheetState extends State<_ShareBottomSheet> {
  bool _shareCardNumber = false;
  bool _shareExpiry = false;
  bool _shareCvv = false;
  bool _shareCardholder = false;
  bool _shareAccountNumber = false;
  bool _shareIfscCode = false;
  bool _shareUpiId = false;
  bool _isLoading = false;
  bool _isExportingFile = false;
  bool _isPreparingSnapshot = false;

  late final _availableBankFields = Future.wait([
    _hasSavedValue(widget.card.getDecryptedAccountNumber()),
    _hasSavedValue(widget.card.getDecryptedIfscCode()),
    _hasSavedValue(widget.card.getDecryptedUpiId()),
  ]);

  bool get _hasSelectedDetails =>
      _shareCardNumber ||
      _shareExpiry ||
      _shareCvv ||
      _shareCardholder ||
      _shareAccountNumber ||
      _shareIfscCode ||
      _shareUpiId;

  bool get _isBusy => _isLoading || _isExportingFile || _isPreparingSnapshot;

  Future<bool> _hasSavedValue(Future<String?> value) => value.then(
    (text) => text?.isNotEmpty == true,
    onError: (Object _) => false,
  );

  Future<bool> _authorize(ProtectedAction action, String reason) async {
    final authentication =
        context.read<AuthenticationCoordinator?>() ??
        AuthenticationCoordinator();
    final authenticated = await authentication.authorize(
      action,
      reason: reason,
    );
    if (!authenticated && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authentication.lastErrorMessage ?? 'Authentication required',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
    return authenticated;
  }

  Future<void> _previewSnapshot() async {
    setState(() => _isPreparingSnapshot = true);
    try {
      final allowed = await _authorize(
        ProtectedAction.shareCardDetails,
        'Authenticate to share an unmasked card snapshot',
      );
      if (allowed && mounted) await widget.showSnapshot(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The card snapshot could not be prepared.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPreparingSnapshot = false);
    }
  }

  /// Shares the whole card as an encrypted `.cwbak` file: every field, the
  /// notes and the photos, so the recipient can import it as a real card.
  Future<void> _shareCardFile() async {
    final authenticated = await _authorize(
      ProtectedAction.exportCard,
      'Authenticate to export this card as an encrypted file',
    );
    if (!authenticated || !mounted) return;

    final password = await promptBackupPassword(
      context,
      title: 'Share Card File',
      confirmLabel: 'Share',
      requireConfirm: true,
      description:
          'This file carries every detail of the card, including notes and photos. '
          'Choose a password and share it separately — the other person needs it to import the card.',
    );
    if (password == null || !mounted) return;

    setState(() => _isExportingFile = true);

    try {
      final filePath = await SecureCardStorage().exportSingleCard(
        widget.card,
        password,
      );

      if (mounted) {
        Navigator.pop(context);
        await Share.shareXFiles(
          [XFile(filePath)],
          subject: 'Card from CardVault',
          text: 'Import this file in CardVault under Settings > Import Backup.',
        );
        AppLogService.instance.action(
          'Card sharing',
          'Encrypted card share sheet opened',
        );
      }
    } catch (error) {
      AppLogService.instance.record(
        'Card sharing',
        'Encrypted card export failed: $error',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('The encrypted card file could not be shared.'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExportingFile = false);
    }
  }

  Future<void> _shareDetails() async {
    final authenticated = await _authorize(
      ProtectedAction.shareCardDetails,
      'Authenticate to share the selected protected card details',
    );
    if (!authenticated || !mounted) return;

    setState(() => _isLoading = true);

    try {
      final List<String> details = [];
      final bank = widget.card.bankId != null
          ? Banks.getById(widget.card.bankId!)
          : null;

      if (bank != null) {
        details.add('Bank: ${bank.name}');
      }

      if (_shareCardholder) {
        final name = await widget.card.getDecryptedCardholderName();
        if (name != null) details.add('Name: $name');
      }

      if (_shareCardNumber) {
        final formatted = await widget.card.getFormattedCardNumber();
        details.add('Card Number: $formatted');
      }

      if (_shareExpiry) {
        final expiry = await widget.card.getDecryptedExpiryDate();
        details.add('Expiry: $expiry');
      }

      if (_shareCvv) {
        final cvv = await widget.card.getDecryptedCvv();
        if (cvv != null) details.add('CVV: $cvv');
      }

      if (_shareAccountNumber) {
        final account = await widget.card.getDecryptedAccountNumber();
        if (account != null) details.add('Account Number: $account');
      }

      if (_shareIfscCode) {
        final ifsc = await widget.card.getDecryptedIfscCode();
        if (ifsc != null) details.add('IFSC Code: $ifsc');
      }

      if (_shareUpiId) {
        final upi = await widget.card.getDecryptedUpiId();
        if (upi != null) details.add('UPI ID: $upi');
      }

      final shareText = details.join('\n');

      if (mounted) {
        Navigator.pop(context);
        await Share.share(shareText, subject: 'Card Details');
        AppLogService.instance.action(
          'Card sharing',
          'Protected-details share sheet opened',
          details: {'fieldCount': details.length},
        );
      }
    } catch (error) {
      AppLogService.instance.record(
        'Card sharing',
        'Protected-details sharing failed: $error',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'The selected card details could not be shared.',
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Share Card Details',
                style: AppTypography.pageTitle(color: scheme.onSurface)
                    .copyWith(fontSize: 22),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Choose what to share',
                style: AppTypography.subtitle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.md),
              _buildFieldChoices(),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: _isBusy || !_hasSelectedDetails
                    ? null
                    : _shareDetails,
                icon: _isLoading
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.share_outlined),
                label: const Text('Share selected details'),
              ),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.lg),
              _buildOtherActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldChoices() {
    return FutureBuilder<List<bool>>(
      future: _availableBankFields,
      builder: (context, snapshot) {
        final available = snapshot.data;
        final choices = [
          _buildShareOption(
            'Card number',
            Icons.credit_card_outlined,
            _shareCardNumber,
            (value) => setState(() => _shareCardNumber = value),
          ),
          _buildShareOption(
            'Expiry',
            Icons.calendar_today_outlined,
            _shareExpiry,
            (value) => setState(() => _shareExpiry = value),
          ),
          _buildShareOption(
            'CVV',
            Icons.lock_outline,
            _shareCvv,
            (value) => setState(() => _shareCvv = value),
          ),
          _buildShareOption(
            'Name',
            Icons.person_outline,
            _shareCardholder,
            (value) => setState(() => _shareCardholder = value),
          ),
          if (available?[0] == true)
            _buildShareOption(
              'Account number',
              Icons.account_balance_outlined,
              _shareAccountNumber,
              (value) => setState(() => _shareAccountNumber = value),
            ),
          if (available?[1] == true)
            _buildShareOption(
              'IFSC code',
              Icons.tag,
              _shareIfscCode,
              (value) => setState(() => _shareIfscCode = value),
            ),
          if (available?[2] == true)
            _buildShareOption(
              'UPI ID',
              Icons.qr_code,
              _shareUpiId,
              (value) => setState(() => _shareUpiId = value),
            ),
        ];

        return Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xxs,
          children: choices,
        );
      },
    );
  }

  Widget _buildShareOption(
    String label,
    IconData icon,
    bool selected,
    ValueChanged<bool> onSelected,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = _isBusy
        ? scheme.onSurface.withValues(alpha: 0.38)
        : selected
        ? scheme.onPrimary
        : scheme.onSurface;
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: foreground),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      labelStyle: AppTypography.label(color: foreground),
      selected: selected,
      selectedColor: scheme.primary,
      side: BorderSide(
        color: selected ? scheme.primary : scheme.outlineVariant,
      ),
      onSelected: _isBusy ? null : onSelected,
      showCheckmark: false,
      shape: AppShapes.pill,
      labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
    );
  }

  bool _useSingleColumn(BuildContext context, double width) =>
      width < 250 || MediaQuery.textScalerOf(context).scale(14) > 22;

  Widget _buildOtherActions() {
    final snapshot = _buildShareAction(
      title: 'Share snapshot',
      description: 'Preview an image with full card details',
      icon: Icons.image_outlined,
      busy: _isPreparingSnapshot,
      onPressed: _previewSnapshot,
    );
    final encryptedFile = _buildShareAction(
      title: 'Share encrypted file',
      description: 'Send a password-protected CardVault backup',
      icon: Icons.lock_outline,
      busy: _isExportingFile,
      onPressed: _shareCardFile,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (_useSingleColumn(context, constraints.maxWidth)) {
          return Column(
            spacing: AppSpacing.sm,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [snapshot, encryptedFile],
          );
        }
        return IntrinsicHeight(
          child: Row(
            spacing: AppSpacing.sm,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: snapshot),
              Expanded(child: encryptedFile),
            ],
          ),
        );
      },
    );
  }

  Widget _buildShareAction({
    required String title,
    required String description,
    required IconData icon,
    required bool busy,
    required VoidCallback onPressed,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton(
      onPressed: _isBusy ? null : onPressed,
      style: OutlinedButton.styleFrom(
        shape: AppShapes.medium,
        alignment: Alignment.topCenter,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(busy ? Icons.hourglass_empty_rounded : icon),
          const SizedBox(height: AppSpacing.xs),
          Text(title, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            description,
            textAlign: TextAlign.center,
            style: AppTypography.caption(
              color: _isBusy
                  ? scheme.onSurface.withValues(alpha: 0.38)
                  : scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
