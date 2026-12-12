# ScanOnce — App Store Connect listing pack (PREPARED, not submitted)

Copy mirrors the LIVE Google Play listing for the same app (source:
`/home/hatch/workspace/google-play-apps/card-collector/release/listing/listing-text.md`,
Play listing verified live 2026-11-24 incl. the sample-data disclosure
line), with store wording adapted for the App Store and the v1.1
document-mode section REMOVED (the iOS port ships the filed/shipped
v1.0.0 core — document mode exists only in the unshipped Android v1.1
candidate; it joins the listing when that version ships).

## Pricing — READ FIRST (deviation from the fleet $0.99 pattern)
ScanOnce is NOT a $0.99 `pro_unlock` app. Per BUILD-RECORD.md (ruled
2026-11-19 under Jim's blanket delegation) and the LIVE Play listing
(products Active in Play Console, verified 2026-11-24):
- **Free** app, **25 free scans** (lifetime), then scan packs.
- **Pro subscription `pro_monthly` — $4.99/month** (unlimited scanning).
- **Scan packs (consumable):** `scan_pack_25` $3.99 · `scan_pack_100`
  $9.99 · `scan_pack_300` $19.99.
StoreKit product IDs to create in App Store Connect (fleet-prefixed,
the RowOnce/CardOnce pattern; the app maps them internally):
`scanonce_pro_monthly` (auto-renewable subscription, $4.99/mo),
`scanonce_scan_pack_25` ($3.99 consumable), `scanonce_scan_pack_100`
($9.99 consumable), `scanonce_scan_pack_300` ($19.99 consumable) — all
submitted with the version, paywall review screenshot attached.

## Identity
- **Name:** `ScanOnce: Card Scanner` (22 — exact Play title parity)
- **Subtitle:** `Card values from sold listings` (30)
- **Bundle ID:** com.mergifystudios.scanonce
- **SKU:** scanonce-ios
- **Categories:** Utilities (primary) / Shopping (secondary) — Play: Tools
- **Price:** Free app + the subscription + consumable packs above.
- **Age rating:** expected 4+ (questionnaire at submission; no objectionable content).

## Promotional text (170 chars)
Scan a card. Know what it actually sold for. Values built from recently SOLD listings — with the sales shown — plus a variant check so the wrong printing never prices your card.

## Description
Scan a card. Know what it actually sold for.

ScanOnce identifies your trading cards from a photo and shows you a market value built from recently SOLD listings — never asking prices — with the sales themselves listed right under the number: what sold, where, when, and for how much. No black-box number you have to take on faith.

This version identifies cards from a sample catalog with sample sold data, clearly labelled in the app, while the live data service is being connected.

THE VARIANT CHECK
The same card as a base, a parallel, a foil or a refractor can differ in price by ten times or more — and picking the wrong printing is how scanner apps lie to people. ScanOnce makes you confirm the exact printing and the grade or condition before it prices your card. On purpose.

WHAT IT DOES
• Photo identification for baseball first-class, plus basketball, football, hockey, Pokémon, Magic: The Gathering and Yu-Gi-Oh!
• Values from sold listings, each with its source and date shown
• The actual recent sales behind every value, on the card's own page
• A personal collection with a running total value, search, filters and sorting
• Quantity tracking, what-you-paid, and notes per card
• CSV export and full backup/restore — free on every tier, forever. Your collection is yours; it is never held hostage behind a paywall.

YOUR COLLECTION STAYS YOURS
Your collection is stored only on your phone. No account, no sign-up. A card photo is used for identification when you scan. Export everything any time, in open formats.

FREE, PACKS AND PRO — HONESTLY
Identifying a card costs real money per scan on our side, so scanning is metered: 25 scans are included free. After that, one-time scan packs (never expire, never start a subscription) or ScanOnce Pro.

Pro is a subscription at $4.99/month: unlimited scanning and priority value refreshes. Payment will be charged to your Apple ID account at the confirmation of purchase. The subscription automatically renews unless it is cancelled at least 24 hours before the end of the current period. Your account will be charged for renewal within 24 hours prior to the end of the current period. You can manage and cancel subscriptions in your App Store account settings. Viewing your collection, totals, CSV export and backup are free on every tier — Pro buys scanning, never your own data back.

Values are estimates from sold-listing data, not a guarantee of what any single copy will sell for.

## Keywords (100 chars)
card scanner,trading cards,sports cards,card values,collection tracker,baseball cards,pokemon

## URLs
- **Privacy Policy URL:** https://mergifystudios.com/scanonce/privacy.html
- **Support URL:** https://mergifystudios.com/ (fleet site; app page where published)
- **Terms of Use (EULA) URL:** https://www.apple.com/legal/internet-services/itunes/dev/stdeula/ (Apple standard EULA; required for the auto-renewable subscription)

## App Privacy label
Data Not Collected — in this version card identification runs on-device
against the bundled sample catalog; photos are not uploaded, the
collection is on-device only (localStorage), no accounts, no analytics,
no tracking. The only network call is a small configuration fetch from
mergifystudios.com that carries no user data. Declare "Data Not Collected"
at submission. (Re-file before any version that enables the live
identification provider — photos then leave the device for identification.)

## App Review Information
- **Sign-in required:** No.
- **Notes:** see the app's BUILD-RECORD-IOS.md for the bridge surface, the
  product set and the iOS cuts applied to the core (promo-code entry
  removed on iOS per the fleet ruling; the app ships with a sample catalog
  and sample sold data, labelled SAMPLE DATA in the app and disclosed
  above; document/PDF mode is not in this version).
