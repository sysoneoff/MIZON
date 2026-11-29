# MIZON UI/UX system

## Identity and tokens

MIZON uses a flat geometric white M on cobalt. The app icon is an original SVG path, with 1024 px raster, adaptive Android foreground/background/monochrome resources, iOS sizes and static native splash assets. No generated raster texture or reference-shot asset is bundled.

| Token | Value |
|---|---|
| Primary | `#315CF5` |
| Light canvas | `#F5F7FB` |
| Dark canvas | `#10141F` |
| Dark surface | `#1A2030` |
| Income text on light | `#15803D` |
| Expense text on light | `#DC2626` |
| Warning text on light | `#B45309` |
| Transaction income/expense on dark | `#4ADE80` / `#F87171` |
| Font | Local Inter regular, semibold and bold; tabular financial numerals |
| Spacing | 4/8 dp grid; primary page/card padding 16–24 dp |
| Card radius | 24 dp; fields/buttons typically 16 dp |
| Touch target | At least 48 dp; compact calendar scrolls horizontally when necessary |
| Chart transitions | 200 ms; reduced/system-disabled animation preference respected |

`MIcon` resolves the shipped 52 local outline SVGs and aliases. No network font or icon provider is used. The primary M mark is deliberately separate from the interface outline family.

## Navigation and screen organization

The bottom bar contains Home, Transactions, central Quick Add, Analytics and Menu. GoRouter preserves branch state. Managers are reached through Menu: wallets, categories, budgets, goals, debt, loans, subscriptions, recurrence, calendar, currency, profiles/members, reports/import/export, habits/education, reminders, backup, security and settings.

A normal expense uses the custom numeric keypad, the current/default wallet and category selection. More fields are progressive disclosures: note, tags, owner, category splits and participant allocations. The text parser is an optional rule-based draft entry path and always requires review. Future entries become pending plans rather than affecting today's balance.

## Common component states

`PageLayout`, `Panel`, `SectionTitle`, `AmountText`, `Metric`, `EmptyState`, `DataView`, `recordForm`, `askConfirm` and `runAction` provide shared layouts and state behavior. Data views wait for their current future and do not render a previous profile's snapshot during a reload. Empty screens invite a real add action; errors expose a local error and retry where supplied; mutation feedback uses success/error snackbars; destructive financial actions require confirmation. Busy submission controls are disabled. No navigation route is a coming-soon page.

All financial statistics are loaded from the local repository. Test screenshot fixtures are excluded from `flutter.assets` and are not demo content for a release.

## Accessibility and localization

Buttons and navigation have textual labels/tooltips. Financial signs and labels supplement color. Small screens use wrapping/flexible text, and the wallet strip/nav accommodate increased font scaling. Calendar days retain 48 dp targets through horizontal overflow rather than shrinking below the minimum.

Host widgets exercise 320 dp at 1.6 text scale, four locales, light/dark, route rendering and the Android tap-target guideline on the primary screen. This does not constitute a complete screen-reader, contrast or device accessibility certification. Physical TalkBack/VoiceOver, keyboard interactions on all forms and all localized long labels remain release checks.

Uzbek Latin, Russian and English strings are local. Uzbek Cyrillic is produced locally from the Uzbek copy. It is not separately linguistically proofread. Some system diagnostics and exported report headings are English. These limitations are explicit release-localization work, not evidence of completed professional translation review.

## Chart behavior

Cash flow supports area, line and bar renderings; category spending supports donut and pie. At most 120 plotted flow points are shown. Tap actions lead to corresponding filtered transaction views, and largest-expense rows open their journals. The exact underlying table values, reports and totals retain integer precision; chart coordinates are visual approximations.
