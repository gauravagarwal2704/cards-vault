import 'package:flutter/material.dart';

class BankInfo {
  final String id;
  final String name;
  final String shortName;
  final Color primaryColor;
  final Color secondaryColor;
  final bool isPopular;
  final String? logoPath;
  final String? logoPathSmall;
  final String? logoPathLarge;
  final double? logoAspectRatio;

  const BankInfo({
    required this.id,
    required this.name,
    required this.shortName,
    required this.primaryColor,
    required this.secondaryColor,
    this.isPopular = false,
    this.logoPath,
    this.logoPathSmall,
    this.logoPathLarge,
    this.logoAspectRatio,
  });

  const BankInfo._officialLogo({
    required this.id,
    required this.name,
    required this.shortName,
    required this.logoAspectRatio,
    this.primaryColor = const Color(0xFF475569),
    this.secondaryColor = const Color(0xFF334155),
    bool hasCompactLogo = true,
  }) : isPopular = false,
       logoPath = null,
       logoPathSmall = hasCompactLogo
           ? 'assets/banks-logo-small/$id.webp'
           : 'assets/banks-logo-large/$id.webp',
       logoPathLarge = 'assets/banks-logo-large/$id.webp';
}

class Banks {
  static const List<BankInfo> all = [
    // Popular Private Banks
    BankInfo(
      id: 'hdfc',
      name: 'HDFC Bank',
      shortName: 'HDFC',
      primaryColor: Color(0xFF004C8F),
      secondaryColor: Color(0xFF003366),
      isPopular: true,
      logoPathSmall: 'assets/banks-logo-small/hdfc.svg',
      logoPathLarge: 'assets/banks-logo-large/hdfc.svg',
    ),
    BankInfo(
      id: 'icici',
      name: 'ICICI Bank',
      shortName: 'ICICI',
      primaryColor: Color(0xFFB02A30),
      secondaryColor: Color(0xFF8B1E23),
      isPopular: true,
      logoPathSmall: 'assets/banks-logo-small/icici.svg',
      logoPathLarge: 'assets/banks-logo-large/icici.svg',
    ),
    BankInfo(
      id: 'axis',
      name: 'Axis Bank',
      shortName: 'AXIS',
      primaryColor: Color(0xFF97144D),
      secondaryColor: Color(0xFF6B0F37),
      isPopular: true,
      logoPathSmall: 'assets/banks-logo-small/axis.svg',
      logoPathLarge: 'assets/banks-logo-large/axis.svg',
    ),
    BankInfo(
      id: 'sbi',
      name: 'State Bank of India',
      shortName: 'SBI',
      primaryColor: Color(0xFF22409A),
      secondaryColor: Color(0xFF1A3278),
      isPopular: true,
      logoPathSmall: 'assets/banks-logo-small/sbi.svg',
      logoPathLarge: 'assets/banks-logo-large/sbi.svg',
    ),
    BankInfo(
      id: 'kotak',
      name: 'Kotak Mahindra Bank',
      shortName: 'KOTAK',
      primaryColor: Color(0xFFED1C24),
      secondaryColor: Color(0xFFB81419),
      isPopular: true,
      logoPathSmall: 'assets/banks-logo-small/kotak.svg',
      logoPathLarge: 'assets/banks-logo-large/kotak.svg',
    ),
    BankInfo(
      id: 'indusind',
      name: 'IndusInd Bank',
      shortName: 'INDUSIND',
      primaryColor: Color(0xFF7B2D26),
      secondaryColor: Color(0xFF5C221C),
      isPopular: true,
      logoPathSmall: 'assets/banks-logo-small/indusind.svg',
      logoPathLarge: 'assets/banks-logo-large/indusind.svg',
    ),
    BankInfo(
      id: 'yes',
      name: 'Yes Bank',
      shortName: 'YES',
      primaryColor: Color(0xFF0066B3),
      secondaryColor: Color(0xFF004D87),
      isPopular: true,
      logoPathSmall: 'assets/banks-logo-small/yes.svg',
      logoPathLarge: 'assets/banks-logo-large/yes.svg',
    ),
    BankInfo(
      id: 'rbl',
      name: 'RBL Bank',
      shortName: 'RBL',
      primaryColor: Color(0xFFE31837),
      secondaryColor: Color(0xFFAD122A),
      isPopular: true,
      logoPathSmall: 'assets/banks-logo-small/rbl.svg',
      logoPathLarge: 'assets/banks-logo-large/rbl.svg',
    ),
    BankInfo(
      id: 'idfc',
      name: 'IDFC First Bank',
      shortName: 'IDFC',
      primaryColor: Color(0xFF9C1D26),
      secondaryColor: Color(0xFF74161C),
      isPopular: true,
      logoPathSmall: 'assets/banks-logo-small/idfc.svg',
      logoPathLarge: 'assets/banks-logo-large/idfc.svg',
    ),
    BankInfo(
      id: 'federal',
      name: 'Federal Bank',
      shortName: 'FEDERAL',
      primaryColor: Color(0xFF00529B),
      secondaryColor: Color(0xFF003E75),
      isPopular: true,
      logoPathSmall: 'assets/banks-logo-small/Federal Bank.svg',
      logoPathLarge: 'assets/banks-logo-large/Federal Bank.svg',
    ),
    // Other Private Banks
    BankInfo(
      id: 'bandhan',
      name: 'Bandhan Bank',
      shortName: 'BANDHAN',
      primaryColor: Color(0xFFE31E25),
      secondaryColor: Color(0xFFAD171C),
      logoPathSmall: 'assets/banks-logo-small/bandhan.svg',
      logoPathLarge: 'assets/banks-logo-large/Bandhan Bank.svg',
    ),
    BankInfo(
      id: 'csb',
      name: 'CSB Bank',
      shortName: 'CSB',
      primaryColor: Color(0xFF0072BC),
      secondaryColor: Color(0xFF00568D),
      logoPathSmall: 'assets/banks-logo-small/csb.svg',
      logoPathLarge: 'assets/banks-logo-large/CSB Bank.svg',
    ),
    BankInfo(
      id: 'cityunion',
      name: 'City Union Bank',
      shortName: 'CUB',
      primaryColor: Color(0xFF003087),
      secondaryColor: Color(0xFF002465),
      logoPathSmall: 'assets/banks-logo-small/cityunion.svg',
      logoPathLarge: 'assets/banks-logo-large/City Union Bank.svg',
    ),
    BankInfo(
      id: 'dcb',
      name: 'DCB Bank',
      shortName: 'DCB',
      primaryColor: Color(0xFF00457C),
      secondaryColor: Color(0xFF00345D),
      logoPathSmall: 'assets/banks-logo-small/dcb.svg',
      logoPathLarge: 'assets/banks-logo-large/DCB Bank.svg',
    ),
    BankInfo(
      id: 'dhanlaxmi',
      name: 'Dhanlaxmi Bank',
      shortName: 'DHANLAXMI',
      primaryColor: Color(0xFF0066A1),
      secondaryColor: Color(0xFF004D79),
      logoPathSmall: 'assets/banks-logo-small/dhanlaxmi.svg',
      logoPathLarge: 'assets/banks-logo-large/Dhanlaxmi Bank.svg',
    ),
    BankInfo(
      id: 'karnataka',
      name: 'Karnataka Bank',
      shortName: 'KBL',
      primaryColor: Color(0xFF6B1F34),
      secondaryColor: Color(0xFF501727),
      logoPathSmall: 'assets/banks-logo-small/karnataka.svg',
      logoPathLarge: 'assets/banks-logo-large/karnataka.svg',
    ),
    BankInfo._officialLogo(
      id: 'karurvysya',
      name: 'Karur Vysya Bank',
      shortName: 'KVB',
      logoAspectRatio: 81 / 83,
      primaryColor: Color(0xFF7B2D84),
      secondaryColor: Color(0xFF5C2263),
    ),
    BankInfo(
      id: 'southindian',
      name: 'South Indian Bank',
      shortName: 'SIB',
      primaryColor: Color(0xFF003B71),
      secondaryColor: Color(0xFF002D55),
      logoPathSmall: 'assets/banks-logo-small/southindian.svg',
      logoPathLarge: 'assets/banks-logo-large/southindian.svg',
    ),
    BankInfo(
      id: 'tamilnad',
      name: 'Tamilnad Mercantile Bank',
      shortName: 'TMB',
      primaryColor: Color(0xFF00599C),
      secondaryColor: Color(0xFF004375),
      logoPathSmall: 'assets/banks-logo-small/tamilnad.svg',
      logoPathLarge: 'assets/banks-logo-large/tamilnad.svg',
    ),
    BankInfo(
      id: 'jk',
      name: 'Jammu & Kashmir Bank',
      shortName: 'J&K',
      primaryColor: Color(0xFF1E4D8C),
      secondaryColor: Color(0xFF163A69),
      logoPathSmall: 'assets/banks-logo-small/jk.svg',
      logoPathLarge: 'assets/banks-logo-large/jk.svg',
    ),
    BankInfo._officialLogo(
      id: 'nainital',
      name: 'Nainital Bank',
      shortName: 'NAINITAL',
      logoAspectRatio: 512 / 65,
      primaryColor: Color(0xFF00539F),
      secondaryColor: Color(0xFF003F77),
    ),
    BankInfo(
      id: 'idbi',
      name: 'IDBI Bank',
      shortName: 'IDBI',
      primaryColor: Color(0xFF0066B2),
      secondaryColor: Color(0xFF004D86),
      logoPathSmall: 'assets/banks-logo-small/idbi.svg',
      logoPathLarge: 'assets/banks-logo-large/idbi.svg',
    ),
    // Public Sector Banks
    BankInfo(
      id: 'bob',
      name: 'Bank of Baroda',
      shortName: 'BOB',
      primaryColor: Color(0xFFED6B2D),
      secondaryColor: Color(0xFFB45022),
      logoPathSmall: 'assets/banks-logo-small/bob.svg',
      logoPathLarge: 'assets/banks-logo-large/bob.svg',
    ),
    BankInfo(
      id: 'boi',
      name: 'Bank of India',
      shortName: 'BOI',
      primaryColor: Color(0xFFED8B00),
      secondaryColor: Color(0xFFB46800),
      logoPathSmall: 'assets/banks-logo-small/boi.svg',
      logoPathLarge: 'assets/banks-logo-large/boi.svg',
    ),
    BankInfo(
      id: 'bom',
      name: 'Bank of Maharashtra',
      shortName: 'BOM',
      primaryColor: Color(0xFF6B0F1A),
      secondaryColor: Color(0xFF500B13),
      logoPathSmall: 'assets/banks-logo-small/bom.svg',
      logoPathLarge: 'assets/banks-logo-large/bom.svg',
    ),
    BankInfo(
      id: 'canara',
      name: 'Canara Bank',
      shortName: 'CANARA',
      primaryColor: Color(0xFFFFD100),
      secondaryColor: Color(0xFFCCA600),
      logoPathSmall: 'assets/banks-logo-small/canara.svg',
      logoPathLarge: 'assets/banks-logo-large/canara.svg',
    ),
    BankInfo(
      id: 'central',
      name: 'Central Bank of India',
      shortName: 'CBI',
      primaryColor: Color(0xFFE21836),
      secondaryColor: Color(0xFFAC1229),
      logoPathSmall: 'assets/banks-logo-small/central.svg',
      logoPathLarge: 'assets/banks-logo-large/central.svg',
    ),
    BankInfo(
      id: 'indian',
      name: 'Indian Bank',
      shortName: 'INDIAN',
      primaryColor: Color(0xFF00549F),
      secondaryColor: Color(0xFF003F77),
      logoPathSmall: 'assets/banks-logo-small/indian.svg',
      logoPathLarge: 'assets/banks-logo-large/indian.svg',
    ),
    BankInfo(
      id: 'iob',
      name: 'Indian Overseas Bank',
      shortName: 'IOB',
      primaryColor: Color(0xFF0046AD),
      secondaryColor: Color(0xFF003582),
      logoPathSmall: 'assets/banks-logo-small/iob.svg',
      logoPathLarge: 'assets/banks-logo-large/iob.svg',
    ),
    BankInfo(
      id: 'pnb',
      name: 'Punjab National Bank',
      shortName: 'PNB',
      primaryColor: Color(0xFFD71920),
      secondaryColor: Color(0xFFA31318),
      logoPathSmall: 'assets/banks-logo-small/pnb.svg',
      logoPathLarge: 'assets/banks-logo-large/pnb.svg',
    ),
    BankInfo(
      id: 'psb',
      name: 'Punjab & Sind Bank',
      shortName: 'PSB',
      primaryColor: Color(0xFF0070BA),
      secondaryColor: Color(0xFF00548C),
      logoPathSmall: 'assets/banks-logo-small/psb.svg',
      logoPathLarge: 'assets/banks-logo-large/psb.svg',
    ),
    BankInfo(
      id: 'uco',
      name: 'UCO Bank',
      shortName: 'UCO',
      primaryColor: Color(0xFF7D1416),
      secondaryColor: Color(0xFF5E0F10),
      logoPathSmall: 'assets/banks-logo-small/uco.svg',
      logoPathLarge: 'assets/banks-logo-large/uco.svg',
    ),
    BankInfo(
      id: 'union',
      name: 'Union Bank of India',
      shortName: 'UNION',
      primaryColor: Color(0xFFE8512F),
      secondaryColor: Color(0xFFAE3D23),
      logoPathSmall: 'assets/banks-logo-small/union.svg',
      logoPathLarge: 'assets/banks-logo-large/union.svg',
    ),
    // Small Finance Banks
    BankInfo(
      id: 'ausfb',
      name: 'AU Small Finance Bank',
      shortName: 'AU SFB',
      primaryColor: Color(0xFFF26522),
      secondaryColor: Color(0xFFB64C19),
      logoPathSmall: 'assets/banks-logo-small/ausfb.svg',
      logoPathLarge: 'assets/banks-logo-large/ausfb.svg',
    ),
    BankInfo(
      id: 'esaf',
      name: 'ESAF Small Finance Bank',
      shortName: 'ESAF',
      primaryColor: Color(0xFF00A650),
      secondaryColor: Color(0xFF007D3C),
      logoPathSmall: 'assets/banks-logo-small/esaf.svg',
      logoPathLarge: 'assets/banks-logo-large/esaf.svg',
    ),
    BankInfo(
      id: 'ujjivan',
      name: 'Ujjivan Small Finance Bank',
      shortName: 'UJJIVAN',
      primaryColor: Color(0xFFF7931E),
      secondaryColor: Color(0xFFBA6E16),
      logoPathSmall: 'assets/banks-logo-small/ujjivan.svg',
      logoPathLarge: 'assets/banks-logo-large/ujjivan.svg',
    ),
    BankInfo._officialLogo(
      id: 'capital_sfb',
      name: 'Capital Small Finance Bank',
      shortName: 'CAPITAL',
      logoAspectRatio: 400 / 56,
    ),
    BankInfo._officialLogo(
      id: 'equitas',
      name: 'Equitas Small Finance Bank',
      shortName: 'EQUITAS',
      logoAspectRatio: 186 / 65,
      hasCompactLogo: false,
    ),
    BankInfo._officialLogo(
      id: 'jana',
      name: 'Jana Small Finance Bank',
      shortName: 'JANA',
      logoAspectRatio: 259 / 73,
    ),
    BankInfo._officialLogo(
      id: 'shivalik',
      name: 'Shivalik Small Finance Bank',
      shortName: 'SHIVALIK',
      logoAspectRatio: 380 / 89,
    ),
    BankInfo._officialLogo(
      id: 'suryoday',
      name: 'Suryoday Small Finance Bank',
      shortName: 'SURYODAY',
      logoAspectRatio: 395 / 90,
    ),
    BankInfo._officialLogo(
      id: 'unity',
      name: 'Unity Small Finance Bank',
      shortName: 'UNITY',
      logoAspectRatio: 512 / 171,
    ),
    BankInfo._officialLogo(
      id: 'utkarsh',
      name: 'Utkarsh Small Finance Bank',
      shortName: 'UTKARSH',
      logoAspectRatio: 234 / 48,
    ),
    BankInfo._officialLogo(
      id: 'slice',
      name: 'Slice Small Finance Bank',
      shortName: 'SLICE',
      logoAspectRatio: 370 / 180,
      primaryColor: Color(0xFF6339D1),
      secondaryColor: Color(0xFF43248F),
    ),
    // Payments Banks
    BankInfo(
      id: 'airtel',
      name: 'Airtel Payments Bank',
      shortName: 'AIRTEL',
      primaryColor: Color(0xFFED1C24),
      secondaryColor: Color(0xFFB31519),
      logoPathSmall: 'assets/banks-logo-small/airtel.svg',
      logoPathLarge: 'assets/banks-logo-large/airtel.svg',
    ),
    // Keep this issuer available for previously saved cards.
    BankInfo(
      id: 'paytm',
      name: 'Paytm Payments Bank',
      shortName: 'PAYTM',
      primaryColor: Color(0xFF00BAF2),
      secondaryColor: Color(0xFF008CB6),
      logoPathSmall: 'assets/banks-logo-small/paytm.svg',
      logoPathLarge: 'assets/banks-logo-large/paytm.svg',
    ),
    BankInfo(
      id: 'fino',
      name: 'FINO Payments Bank',
      shortName: 'FINO',
      primaryColor: Color(0xFFE31837),
      secondaryColor: Color(0xFFAD122A),
      logoPathSmall: 'assets/banks-logo-small/fino.svg',
      logoPathLarge: 'assets/banks-logo-large/fino.svg',
    ),
    BankInfo(
      id: 'jio',
      name: 'Jio Payments Bank',
      shortName: 'JIO',
      primaryColor: Color(0xFF0A3A7D),
      secondaryColor: Color(0xFF072B5E),
      logoPathSmall: 'assets/banks-logo-small/jio.svg',
      logoPathLarge: 'assets/banks-logo-large/jio.svg',
    ),
    BankInfo(
      id: 'ippb',
      name: 'India Post Payments Bank',
      shortName: 'IPPB',
      primaryColor: Color(0xFFE21836),
      secondaryColor: Color(0xFFAC1229),
      logoPathSmall: 'assets/banks-logo-small/ippb.svg',
      logoPathLarge: 'assets/banks-logo-large/ippb.svg',
    ),
    BankInfo._officialLogo(
      id: 'nsdl_payments',
      name: 'NSDL Payments Bank',
      shortName: 'NSDL',
      logoAspectRatio: 254 / 26,
    ),
    // Non-bank card providers
    BankInfo._officialLogo(
      id: 'sbi_card',
      name: 'SBI Card',
      shortName: 'SBI CARD',
      logoAspectRatio: 512 / 99,
    ),
    BankInfo._officialLogo(
      id: 'bobcard',
      name: 'BOBCARD',
      shortName: 'BOBCARD',
      logoAspectRatio: 512 / 91,
    ),
    BankInfo._officialLogo(
      id: 'bajaj_finance',
      name: 'Bajaj Finance',
      shortName: 'BAJAJ',
      logoAspectRatio: 429 / 180,
    ),
    // Foreign Banks
    BankInfo(
      id: 'citi',
      name: 'Citi Bank',
      shortName: 'CITI',
      primaryColor: Color(0xFF003B70),
      secondaryColor: Color(0xFF002D54),
      logoPathSmall: 'assets/banks-logo-small/citi.svg',
      logoPathLarge: 'assets/banks-logo-large/citi.svg',
    ),
    BankInfo(
      id: 'hsbc',
      name: 'HSBC Bank',
      shortName: 'HSBC',
      primaryColor: Color(0xFFDB0011),
      secondaryColor: Color(0xFFA5000D),
      logoPathSmall: 'assets/banks-logo-small/hsbc.svg',
      logoPathLarge: 'assets/banks-logo-large/hsbc.svg',
    ),
    BankInfo(
      id: 'scb',
      name: 'Standard Chartered Bank',
      shortName: 'SCB',
      primaryColor: Color(0xFF0072AA),
      secondaryColor: Color(0xFF00567F),
      logoPathSmall: 'assets/banks-logo-small/scb.svg',
      logoPathLarge: 'assets/banks-logo-large/scb.svg',
    ),
    BankInfo(
      id: 'dbs',
      name: 'DBS Bank',
      shortName: 'DBS',
      primaryColor: Color(0xFFE31837),
      secondaryColor: Color(0xFFAD122A),
      logoPathSmall: 'assets/banks-logo-small/dbs.svg',
      logoPathLarge: 'assets/banks-logo-large/dbs.svg',
    ),
    BankInfo(
      id: 'amex',
      name: 'American Express',
      shortName: 'AMEX',
      primaryColor: Color(0xFF006FCF),
      secondaryColor: Color(0xFF00539B),
      logoPathSmall: 'assets/banks-logo-small/amex.svg',
      logoPathLarge: 'assets/banks-logo-large/amex.svg',
    ),
    BankInfo(
      id: 'deutsche',
      name: 'Deutsche Bank',
      shortName: 'DEUTSCHE',
      primaryColor: Color(0xFF0018A8),
      secondaryColor: Color(0xFF00127E),
      logoPathSmall: 'assets/banks-logo-small/deutsche.svg',
      logoPathLarge: 'assets/banks-logo-large/deutsche.svg',
    ),
    BankInfo(
      id: 'barclays',
      name: 'Barclays Bank',
      shortName: 'BARCLAYS',
      primaryColor: Color(0xFF00AEEF),
      secondaryColor: Color(0xFF0082B3),
      logoPathSmall: 'assets/banks-logo-small/barclays.svg',
      logoPathLarge: 'assets/banks-logo-large/barclays.svg',
    ),
    // Meal card issuers
    BankInfo._officialLogo(
      id: 'pluxee',
      name: 'Pluxee',
      shortName: 'Pluxee',
      logoAspectRatio: 320 / 61,
      primaryColor: Color(0xFF211B49),
      secondaryColor: Color(0xFF342B6E),
      hasCompactLogo: false,
    ),
    BankInfo._officialLogo(
      id: 'sodexo',
      name: 'Sodexo Meal Pass',
      shortName: 'Sodexo',
      logoAspectRatio: 131 / 42,
      primaryColor: Color(0xFF211F5D),
      secondaryColor: Color(0xFF373384),
      hasCompactLogo: false,
    ),
    BankInfo._officialLogo(
      id: 'edenred',
      name: 'Edenred Ticket Restaurant',
      shortName: 'Edenred',
      logoAspectRatio: 256 / 165,
      primaryColor: Color(0xFFE3133D),
      secondaryColor: Color(0xFFA60929),
      hasCompactLogo: false,
    ),
    // Other/Generic
    BankInfo(
      id: 'other',
      name: 'Other Bank',
      shortName: 'OTHER',
      primaryColor: Color(0xFF6B7280),
      secondaryColor: Color(0xFF4B5563),
      logoPathSmall: 'assets/banks-logo-small/dummy.svg',
      logoPathLarge: 'assets/banks-logo-small/dummy.svg',
    ),
  ];

  static List<BankInfo> get popular => all.where((b) => b.isPopular).toList();

  static List<BankInfo> get allSorted =>
      List.from(all)..sort((a, b) => a.name.compareTo(b.name));

  static List<BankInfo> search(String query) {
    final words = query.toLowerCase().trim().split(RegExp(r'\s+'));
    return allSorted.where((bank) {
      final bankName = '${bank.name} ${bank.shortName}'.toLowerCase();
      return words.every(bankName.contains);
    }).toList();
  }

  static BankInfo? getById(String id) {
    try {
      return all.firstWhere((b) => b.id == id);
    } catch (_) {
      return null;
    }
  }

  static BankInfo? getByName(String name) {
    try {
      return all.firstWhere(
        (b) =>
            b.name.toLowerCase() == name.toLowerCase() ||
            b.shortName.toLowerCase() == name.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }
}
