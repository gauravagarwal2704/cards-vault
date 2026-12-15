class AppRelease {
  final String version;
  final int buildNumber;
  final String date;
  final List<String> changes;

  const AppRelease({
    required this.version,
    required this.buildNumber,
    required this.date,
    required this.changes,
  });

  static const history = [
    AppRelease(
      version: '1.16.1',
      buildNumber: 63,
      date: '15 December 2026',
      changes: [
        'Added high-contrast light outline icons for improved visibility.',
        'Updated native Android launcher icons, including the new 3D icon.',
        'Updated CardVault application version to 1.16.1 (build 63).',
      ],
    ),
    AppRelease(
      version: '1.16.0',
      buildNumber: 62,
      date: '7 December 2026',
      changes: [
        'Improved Android scanning for vertical cards, including the portrait outline and recognition of printed numbers.',
        'Tap the network logo when adding or editing a card to choose its network. Filter Home by network, and keep manual choices in backups.',
        'Added Pluxee, Sodexo Meal Pass, and Edenred Ticket Restaurant logos. Removed Google Pay from the network picker.',
        'Improved issuer and network logo contrast, kept Mastercard artwork outline-free, and aligned rectangular logos. Fixed missing RuPay logos on Home and reduced their size in previews.',
        'Added the selected CardVault logo to the Home header.',
        'Restored the default vertical carousel while customization is paused. Cards are opaque, and swiping left shows larger outlined action buttons while fading the cards behind them.',
        'Moved Background blur directly below Zoom when editing custom card images.',
        'Added an Android Developer options switch to allow screenshots and screen recording.',
        'Expanded the Indian bank and issuer picker with more providers, logos, and an inline browse button.',
        'Improved RuPay recognition and updated card details and sharing controls. Copied details stay masked, and shared snapshots can include a saved CVV beside expiry.',
        'Added app sharing, Google Play ratings, feedback, and support to Settings.',
        'Made Orchid and the burgundy CardVault icon the defaults for new installations, with updated launcher, widget, and Play Store artwork.',
        'Fixed Android startup branding, duplicate launcher icons in debug and profile builds, the welcome screen when the keyboard is open, and the Custom stack hint replaying while idle.',
        'Published CardVault under the MIT license and renewed the review of the pinned offline Android scanner.',
      ],
    ),
    AppRelease(
      version: '1.15.7',
      buildNumber: 61,
      date: '3 December 2026',
      changes: [
        'Removed the old purple Android startup image so the selected app icon appears as the only branded splash.',
      ],
    ),
    AppRelease(
      version: '1.15.6',
      buildNumber: 60,
      date: '3 December 2026',
      changes: [
        'Showed a single Android launcher icon in debug and profile builds.',
        'Stopped the Custom stack hint after one demonstration to avoid drawing frames while idle.',
      ],
    ),
    AppRelease(
      version: '1.15.5',
      buildNumber: 59,
      date: '3 December 2026',
      changes: [
        'Expanded the Indian bank and issuer picker with more providers, logos, and an inline plus button.',
        'Added home carousel settings for swipe behavior, card spacing, and card size.',
        'Updated card detail visibility and sharing, including CVV on shared snapshots.',
        'Adjusted the Android launcher icon so the artwork fits inside the icon mask.',
        'Fixed the welcome screen layout when the keyboard is open.',
        'Improved scanning for vertical cards and recognition of RuPay cards.',
        'Added app sharing, Google Play rating, feedback, and support to Settings.',
      ],
    ),
    AppRelease(
      version: '1.14.6',
      buildNumber: 53,
      date: '29 November 2026',
      changes: [
        'Reduced the burgundy icon download size while keeping its artwork sharp.',
      ],
    ),
    AppRelease(
      version: '1.14.5',
      buildNumber: 52,
      date: '26 November 2026',
      changes: [
        'New installations now start with the Orchid theme and burgundy app icon.',
        'Added a sharper burgundy app icon with a golden vault dial.',
      ],
    ),
    AppRelease(
      version: '1.14.4',
      buildNumber: 51,
      date: '25 November 2026',
      changes: [
        'CardVault is now available under the MIT open-source license.',
      ],
    ),
    AppRelease(
      version: '1.14.2',
      buildNumber: 49,
      date: '25 November 2026',
      changes: [
        'Replaced Custom amount with More amounts and selectable Google Play prices.',
        'Cancelling Google Play checkout now restores the tip buttons and refreshes prices without restarting the app.',
      ],
    ),
    AppRelease(
      version: '1.14.1',
      buildNumber: 48,
      date: '19 November 2026',
      changes: [
        'Updated card scanning, image cropping, and file selection libraries.',
        'Updated app information, card artwork, and Android compatibility libraries.',
      ],
    ),
    AppRelease(
      version: '1.14.0',
      buildNumber: 47,
      date: '28 October 2026',
      changes: [
        'Added a compact 2×2 Android card widget with four smaller cards in a square layout.',
        'The compact widget adapts to other shapes when resized and keeps its own card selection.',
      ],
    ),
    AppRelease(
      version: '1.13.0',
      buildNumber: 46,
      date: '28 October 2026',
      changes: [
        'Android now offers separate grid and vertical card widgets, each with its own card selection.',
        'The grid widget starts square, while the tall widget stacks equal-sized cards in one column.',
      ],
    ),
    AppRelease(
      version: '1.12.3',
      buildNumber: 45,
      date: '28 October 2026',
      changes: [
        'Tall Android widgets now arrange selected cards in a vertical list when a grid would leave a large empty area below.',
      ],
    ),
    AppRelease(
      version: '1.12.2',
      buildNumber: 44,
      date: '28 October 2026',
      changes: [
        'Android widgets now show “Card Vault” with your selected app icon in the header.',
      ],
    ),
    AppRelease(
      version: '1.12.1',
      buildNumber: 43,
      date: '28 October 2026',
      changes: [
        'Android widget cards have a little more space between them and the widget edge.',
        'Resizing keeps cards close to the widget header instead of leaving a large empty band above them.',
      ],
    ),
    AppRelease(
      version: '1.12.0',
      buildNumber: 42,
      date: '28 October 2026',
      changes: [
        'Android widget cards now show bank logos when available and card nicknames at the top right.',
        'Resized widgets fill their bounds, with a little more space between cards.',
        'Widget customization now saves from the top right and always shows selected card details and backgrounds on the home screen.',
      ],
    ),
    AppRelease(
      version: '1.11.0',
      buildNumber: 41,
      date: '28 October 2026',
      changes: [
        'Widget cards now use their saved in-app backgrounds, with closely packed rows and smaller side margins while keeping every selected card visible.',
        'Widget cards show network logos at the bottom right, with tighter masked-number spacing and no credit/debit labels, chip or contactless symbols.',
        'Custom image backgrounds can be included through a separate widget setting; these images remain hidden by default.',
      ],
    ),
    AppRelease(
      version: '1.10.0',
      buildNumber: 40,
      date: '28 October 2026',
      changes: [
        'Android widget cards now keep their credit-card proportions, with bank-colored gradients and all selected cards staying visible as square, tall and wide widgets are resized.',
        'Widget previews can show the cardholder name, bank, last four digits, card network and credit/debit type after approving the updated preview setting.',
      ],
    ),
    AppRelease(
      version: '1.9.0',
      buildNumber: 39,
      date: '28 October 2026',
      changes: [
        'Added resizable Android home-screen widgets with up to four selected favorite cards and separate settings for each widget.',
        'Widget taps open the selected card after any required app unlock. Widget previews hide identifying details by default, with optional bank names and last four digits.',
        'App lock now covers every screen while preserving your place in the app.',
      ],
    ),
    AppRelease(
      version: '1.8.19',
      buildNumber: 38,
      date: '28 October 2026',
      changes: [
        'Cards appear sooner when opening your wallet, with fewer secure-storage calls and search and filter details loaded in the background.',
      ],
    ),
    AppRelease(
      version: '1.8.18',
      buildNumber: 37,
      date: '22 October 2026',
      changes: [
        'Prepared a fresh Google Play closed-testing build with the latest CardVault improvements. App features are unchanged from the previous version.',
      ],
    ),
    AppRelease(
      version: '1.8.17',
      buildNumber: 36,
      date: '22 October 2026',
      changes: [
        'Homepage carousel cards now show the contactless symbol in the same position as the card preview, respecting the Show on card setting.',
      ],
    ),
    AppRelease(
      version: '1.8.16',
      buildNumber: 35,
      date: '22 October 2026',
      changes: [
        'Custom-image alignment now uses the main card preview for dragging, pinching, zooming, and reset, without a duplicate preview in the image selection section.',
      ],
    ),
    AppRelease(
      version: '1.8.15',
      buildNumber: 34,
      date: '22 October 2026',
      changes: [
        'Moved the vertical Credit Card and Debit Card labels to the left edge of homepage carousel cards to match the card details preview.',
      ],
    ),
    AppRelease(
      version: '1.8.14',
      buildNumber: 33,
      date: '22 October 2026',
      changes: [
        'Additional Information always shows copy buttons, with empty fields disabled until a value is saved.',
      ],
    ),
    AppRelease(
      version: '1.8.13',
      buildNumber: 32,
      date: '22 October 2026',
      changes: [
        'Copy saved notes from Additional Information, with consistent labeled copy buttons for account numbers, IFSC codes, UPI IDs, and notes.',
      ],
    ),
    AppRelease(
      version: '1.8.12',
      buildNumber: 31,
      date: '22 October 2026',
      changes: [
        'Card background reveals now finish in 400 milliseconds, and timing adjustments apply to previews that are already open.',
      ],
    ),
    AppRelease(
      version: '1.8.11',
      buildNumber: 30,
      date: '22 October 2026',
      changes: [
        'Sped up the entire card background reveal while preserving its smooth motion.',
      ],
    ),
    AppRelease(
      version: '1.8.10',
      buildNumber: 29,
      date: '22 October 2026',
      changes: [
        'Card background reveals start a little faster while keeping their smooth finish.',
      ],
    ),
    AppRelease(
      version: '1.8.9',
      buildNumber: 28,
      date: '22 October 2026',
      changes: [
        'Smoothed card background reveals with gentler timing, images loaded before the animation, and uninterrupted transitions when selecting designs quickly.',
      ],
    ),
    AppRelease(
      version: '1.8.8',
      buildNumber: 27,
      date: '22 October 2026',
      changes: [
        'Selected card designs and background images reveal with an expanding circle from a random point on the add and edit previews.',
      ],
    ),
    AppRelease(
      version: '1.8.7',
      buildNumber: 26,
      date: '22 October 2026',
      changes: [
        'Reduced the gap below the sticky card preview on add and edit pages for a more compact scrolling layout.',
      ],
    ),
    AppRelease(
      version: '1.8.6',
      buildNumber: 25,
      date: '22 October 2026',
      changes: [
        'The card preview stays visible while scrolling on add and edit pages, with a subtle lift animation and live design updates.',
      ],
    ),
    AppRelease(
      version: '1.8.5',
      buildNumber: 24,
      date: '10 October 2026',
      changes: [
        'Restyled Buy me a Chai to match the Coffee button more closely with smaller corners and a chai cup icon.',
      ],
    ),
    AppRelease(
      version: '1.8.4',
      buildNumber: 23,
      date: '10 October 2026',
      changes: [
        'Updated the Chai support shortcut label to Buy me a Chai while keeping both external support buttons on one line.',
      ],
    ),
    AppRelease(
      version: '1.8.3',
      buildNumber: 22,
      date: '10 October 2026',
      changes: [
        'Replaced the custom Coffee shortcut with the supplied official Buy me a coffee artwork and kept Coffee and Chai together on one line.',
      ],
    ),
    AppRelease(
      version: '1.8.2',
      buildNumber: 21,
      date: '10 October 2026',
      changes: [
        'Updated the Buy Me a Coffee shortcut to use the requested Buy me a pizza label, pizza emoji, and coral styling.',
      ],
    ),
    AppRelease(
      version: '1.8.1',
      buildNumber: 20,
      date: '10 October 2026',
      changes: [
        'Added Coffee and Chai as external support options on the supporter page alongside Google Play.',
      ],
    ),
    AppRelease(
      version: '1.8.0',
      buildNumber: 19,
      date: '10 October 2026',
      changes: [
        'Added optional Google Play Supporter Stars with quick and custom configured amounts.',
        'Tap the CardVault icon or Support in Settings to open the new supporter page.',
        'Updated the privacy policy to explain how optional Google Play payments and the local Supporter Star count are handled.',
      ],
    ),
    AppRelease(
      version: '1.7.4',
      buildNumber: 18,
      date: '10 October 2026',
      changes: [
        'Added more space between color theme tiles for a clearer three-column layout.',
      ],
    ),
    AppRelease(
      version: '1.7.3',
      buildNumber: 17,
      date: '10 October 2026',
      changes: [
        'Fixed development builds failing to launch after changing the app icon. Debug and profile builds now use a stable launcher activity.',
      ],
    ),
    AppRelease(
      version: '1.7.2',
      buildNumber: 16,
      date: '10 October 2026',
      changes: [
        'Palette style tiles show distinct Tonal Spot and Expressive examples using the same base color, including when Device colors is selected.',
        'Device colors and color theme tiles are more compact with reduced spacing.',
        'All three color circles now display fully inside each color theme tile.',
      ],
    ),
    AppRelease(
      version: '1.7.1',
      buildNumber: 15,
      date: '10 October 2026',
      changes: [
        'Palette styles now appear side by side with labeled button and surface color previews.',
        'Color themes use three columns and filled selection highlights without colored borders.',
        'The Settings appearance indicator and device palette previews now show active colors instead of the previous custom color.',
      ],
    ),
    AppRelease(
      version: '1.7.0',
      buildNumber: 14,
      date: '10 October 2026',
      changes: [
        'New installations use the softer Tonal Spot palette style by default.',
        'Device colors now use the Android wallpaper palette and refresh when returning to the app.',
        'Added Lavender, Sage, Dusty rose, Sand, Powder blue, Peach, Mist, and Olive Material color themes.',
      ],
    ),
    AppRelease(
      version: '1.6.0',
      buildNumber: 13,
      date: '10 October 2026',
      changes: [
        'Added Edit to the card swipe actions, with authentication before opening the card editor.',
        'Share, Delete, and Edit now use outlined buttons, with red for Delete and blue for Edit.',
      ],
    ),
    AppRelease(
      version: '1.5.2',
      buildNumber: 12,
      date: '10 October 2026',
      changes: [
        'Card swipe actions now use the app theme color with matching icon and label contrast.',
      ],
    ),
    AppRelease(
      version: '1.5.1',
      buildNumber: 11,
      date: '10 October 2026',
      changes: [
        'Custom-image overlay controls are filled when selected and outlined when deselected.',
        'Hiding a card logo or detail now preserves the positions of the remaining overlays in previews and wallet views.',
        'Card numbers scale to fit narrow previews without wrapping.',
      ],
    ),
    AppRelease(
      version: '1.5.0',
      buildNumber: 10,
      date: '10 October 2026',
      changes: [
        'Choose which logos, symbols, and card details appear over a custom card image, with live preview updates.',
        'Overlay visibility is saved with each card and preserved in wallet views and backups.',
      ],
    ),
    AppRelease(
      version: '1.4.0',
      buildNumber: 9,
      date: '10 October 2026',
      changes: [
        'Custom card images now fill the card without a bank-colored border or shadow.',
        'Zoom and move custom card images in a live alignment preview with the card number visible.',
        'Image alignment is saved with the card and preserved in wallet views and backups.',
      ],
    ),
    AppRelease(
      version: '1.3.0',
      buildNumber: 8,
      date: '10 October 2026',
      changes: [
        'Added change history in Settings so you can see what changed in each version.',
        'Returning to the home page within the app no longer asks you to unlock again. App lock now has a two-minute grace period when you leave the app.',
        'Camera scanning keeps your session unlocked and returns to the card editor so you can review and save the scanned card.',
      ],
    ),
  ];
}
