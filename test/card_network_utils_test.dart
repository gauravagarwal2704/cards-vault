import 'package:flutter_test/flutter_test.dart';
import 'package:cards_wallet/utils/card_network_utils.dart';
import 'package:cards_wallet/widgets/wallet_card.dart';

void main() {
  group('networkFromCardType', () {
    test('accepts every label variant older builds persisted', () {
      const cases = {
        'Amex': CardNetwork.amex,
        'amex': CardNetwork.amex,
        'American Express': CardNetwork.amex,
        'Visa': CardNetwork.visa,
        'Mastercard': CardNetwork.mastercard,
        'RuPay': CardNetwork.rupay,
        'Diners Club': CardNetwork.dinersClub,
        'UnionPay': CardNetwork.unionPay,
        'Maestro': CardNetwork.maestro,
        'Unknown': CardNetwork.unknown,
        '': CardNetwork.unknown,
      };

      cases.forEach((label, expected) {
        expect(
          CardNetworkUtils.networkFromCardType(label),
          expected,
          reason: 'label "$label"',
        );
      });
    });

    test('round-trips the canonical label written on save', () {
      for (final number in [
        '4111111111111111',
        '371449635398431',
        '6521999999999999',
      ]) {
        final label = CardNetworkUtils.cardTypeFromNumber(number);
        expect(
          CardNetworkUtils.networkFromCardType(label),
          CardNetworkUtils.detectNetwork(number),
          reason: 'number starting ${number.substring(0, 4)}',
        );
      }
    });
  });

  group('detectNetwork', () {
    test('matches six-digit RuPay BIN range boundaries', () {
      for (final bin in [
        '508500',
        '508999',
        '606985',
        '607984',
        '608001',
        '608500',
        '652150',
        '652999',
        '653000',
        '653149',
        '817200',
        '820199',
      ]) {
        expect(
          CardNetworkUtils.detectNetwork(bin),
          CardNetwork.rupay,
          reason: bin,
        );
      }
    });

    test('preserves Discover immediately outside the RuPay range', () {
      for (final bin in ['601100', '644000', '652149', '653150', '653499']) {
        expect(
          CardNetworkUtils.detectNetwork(bin),
          CardNetwork.discover,
          reason: bin,
        );
      }
      expect(CardNetworkUtils.detectNetwork('65'), CardNetwork.unknown);
      expect(CardNetworkUtils.detectNetwork('6521'), CardNetwork.unknown);
      expect(CardNetworkUtils.detectNetwork('6522'), CardNetwork.rupay);
      expect(CardNetworkUtils.detectNetwork('608000'), CardNetwork.unknown);
    });

    test('detects the common networks', () {
      expect(
        CardNetworkUtils.detectNetwork('4111 1111 1111 1111'),
        CardNetwork.visa,
      );
      expect(
        CardNetworkUtils.detectNetwork('5500 0000 0000 0004'),
        CardNetwork.mastercard,
      );
      expect(
        CardNetworkUtils.detectNetwork('3714 496353 98431'),
        CardNetwork.amex,
      );
      expect(
        CardNetworkUtils.detectNetwork('6070 9999 9999 9999'),
        CardNetwork.rupay,
      );
      expect(
        CardNetworkUtils.detectNetwork('6212 9999 9999 9999'),
        CardNetwork.unionPay,
      );
      expect(
        CardNetworkUtils.detectNetwork('3600 0000 0000 08'),
        CardNetwork.dinersClub,
      );
      expect(CardNetworkUtils.detectNetwork(''), CardNetwork.unknown);
    });
  });
}
