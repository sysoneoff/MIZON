# Feature completion matrix

Status date: **2026-11-29**. This inventory names the requested functions individually. **It does not declare the production definition of done satisfied.** APK/AAB, native iOS compile, physical-device results and complete per-control acceptance remain pending.

## Status meaning

| Status | Meaning |
|---|---|
| SOURCE | A concrete code path exists. The proof column states the tests available and their limits; this is not a blanket pass for this exact UI control. |
| NATIVE PENDING | Platform code is present, but its real native/device operation has not been executed. |
| PARTIAL | A stated capability or professional qualification is still incomplete, as explained. |

Financial algorithm and repository assertions in the final test logs are host passes only. Common module navigation/rendering tests establish route existence, not every add/edit/error/permission flow. Refer to `TEST_REPORT.md` for actual executed totals, and `DEVICE_AUDIT_PROTOCOL.md` for the unexecuted checks.

## 01 — Onboarding & local profiles

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Til tanlash | **SOURCE** | `lib/features/onboarding/onboarding_page.dart`; `test/repository_test.dart`: profile isolation/opening balance; `test/ui_test.dart`: onboarding/locales. Editing controls need dedicated acceptance. |
| Asosiy valyuta | **SOURCE** | `lib/features/onboarding/onboarding_page.dart`; `test/repository_test.dart`: profile isolation/opening balance; `test/ui_test.dart`: onboarding/locales. Editing controls need dedicated acceptance. |
| Birinchi hamyon | **SOURCE** | `lib/features/onboarding/onboarding_page.dart`; `test/repository_test.dart`: profile isolation/opening balance; `test/ui_test.dart`: onboarding/locales. Editing controls need dedicated acceptance. |
| Boshlang‘ich balans | **SOURCE** | `lib/features/onboarding/onboarding_page.dart`; `test/repository_test.dart`: profile isolation/opening balance; `test/ui_test.dart`: onboarding/locales. Editing controls need dedicated acceptance. |
| Lokal profil | **SOURCE** | `lib/features/onboarding/onboarding_page.dart`; `test/repository_test.dart`: profile isolation/opening balance; `test/ui_test.dart`: onboarding/locales. Editing controls need dedicated acceptance. |
| Shaxsiy/oilaviy/biznes profil | **SOURCE** | `lib/features/onboarding/onboarding_page.dart`; `test/repository_test.dart`: profile isolation/opening balance; `test/ui_test.dart`: onboarding/locales. Editing controls need dedicated acceptance. |
| Bir nechta mustaqil profil | **SOURCE** | `lib/features/onboarding/onboarding_page.dart`; `test/repository_test.dart`: profile isolation/opening balance; `test/ui_test.dart`: onboarding/locales. Editing controls need dedicated acceptance. |
| Profil almashish | **SOURCE** | `lib/features/onboarding/onboarding_page.dart`; `test/repository_test.dart`: profile isolation/opening balance; `test/ui_test.dart`: onboarding/locales. Editing controls need dedicated acceptance. |
| Profil nomini tahrirlash | **SOURCE** | `lib/features/onboarding/onboarding_page.dart`; `test/repository_test.dart`: profile isolation/opening balance; `test/ui_test.dart`: onboarding/locales. Editing controls need dedicated acceptance. |
| Ma’lumotlar izolyatsiyasi | **SOURCE** | `lib/features/onboarding/onboarding_page.dart`; `test/repository_test.dart`: profile isolation/opening balance; `test/ui_test.dart`: onboarding/locales. Editing controls need dedicated acceptance. |
| Ro‘yxatdan o‘tmasdan ishlash | **SOURCE** | `lib/features/onboarding/onboarding_page.dart`; `test/repository_test.dart`: profile isolation/opening balance; `test/ui_test.dart`: onboarding/locales. Editing controls need dedicated acceptance. |
| Brendli splash | **NATIVE PENDING** | `lib/features/onboarding/onboarding_page.dart`; `test/repository_test.dart`: profile isolation/opening balance; `test/ui_test.dart`: onboarding/locales. Editing controls need dedicated acceptance. |

## 02 — Dashboard

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Umumiy balans | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Jami daromad | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Jami xarajat | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Sof pul oqimi | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Balansni yashirish | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Hamyon kartalari | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| So‘nggi tranzaksiyalar | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Dinamika diagrammasi | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Budjet holati | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Jamg‘arma holati | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Yaqin to‘lovlar | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Qarzlar holati | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Tezkor amallar | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Kunlik limit | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Moliyaviy salomatlik | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Davr va maxsus sana filtri | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |
| Komponentlarni ko‘rsatish/yashirish | **SOURCE** | `lib/features/dashboard/dashboard_page.dart`; `test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance. |

## 03 — Wallet manager

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Naqd/karta/virtual/jamg‘arma hamyonlari | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised. |
| Ko‘p hamyon | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised. |
| Ko‘p valyuta | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised. |
| Boshlang‘ich balans | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised. |
| Nom/rang/ikonka | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised. |
| Hamyonlararo transfer | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised. |
| Transfer komissiyasi | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised. |
| Hamyon tartibi | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised. |
| Arxivlash | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised. |
| Tranzaksiya tarixi | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised. |
| Ledger orqali balans tekshiruvi | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised. |
| Umumiy balansga qo‘shish/chiqarish | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised. |
| Karta nomi faqat lokal belgi | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised. |

## 04 — Transaction manager

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Daromad | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Xarajat | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Transfer | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Balansni tuzatish | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Qaytarilgan xarajat | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Yaratish | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Tahrir va saqlangan versiyalar | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Bekor qilish | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Nusxalash | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Tiklash | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Ommaviy bekor qilish/tiklash | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Kategoriyalarga xarajat bo‘lish | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Sana va vaqt | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Hamyon va kategoriya | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Izoh | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Teglar | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Chek biriktirish | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Mahsulotlarni qo‘lda kiritish | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Shablonlar | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Sevimlilar | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Qidiruv | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Filtr va saralash | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Dublikat ogohlantirishi | **NATIVE PENDING** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |
| Audit/o‘zgarishlar tarixi | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review. |

## 05 — Smart text parser

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| O‘zbek lotin | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| O‘zbek kirill | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Rus tili | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Ingliz tili | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Raqam va guruhlash | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Ming/million/milliard | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| 50k va 1.5 mln | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Valyuta belgilari | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Bugun/kecha/aniq sana | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Bir nechta operatsiya | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Imlo/fuzzy variantlar | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Daromad/xarajat yo‘nalishi | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Kategoriya tavsiyasi | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Shaxsiy qoidalar | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Noaniq summani saqlamaslik | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Noaniq sanani tasdiqlatish | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |
| Har bir natijani ko‘rib saqlash | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered. |

## 06 — Category manager

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Daromad/xarajat kategoriyalari | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |
| Subkategoriyalar | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |
| Shaxsiy kategoriya | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |
| Lokal ikonka/rang tanlash | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |
| Ikonka tavsiyasi | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |
| Tahrirlash | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |
| Arxivlash | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |
| Tartibini o‘zgartirish | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |
| Birlashtirish | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |
| Aniq kalit so‘zlar | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |
| Shaxsiy qoidalar ustuvorligi | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |
| Tasdiqlangan tuzatishlardan qoida | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |
| Fuzzy tavsiyalar | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |
| Kategoriya statistikasi | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance. |

## 07 — Budget manager

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Kunlik/haftalik/oylik/yillik davr | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |
| Maxsus davr | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |
| Umumiy budjet | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |
| Kategoriya doirasi | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |
| Hamyon doirasi | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |
| A’zo doirasi | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |
| Takrorlash | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |
| Qoldiqni o‘tkazish | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |
| Sarflangan/qolgan mablag‘ | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |
| Kunlik xavfsiz limit | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |
| 80/90/100 va maxsus chegaralar | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |
| Ogohlantirish | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |
| Davrlar tarixi | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |
| Samaradorlik tahlili | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance. |

## 08 — Savings & goals

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Maqsad yaratish | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Maqsad summasi | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Boshlang‘ich jamg‘arma | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Muddat | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Progress | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Kunlik/haftalik/oylik reja | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Mablag‘ qo‘shish | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Mablag‘ yechish | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Jamg‘arma hamyoni | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Favqulodda zaxira belgisi | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Erishish sanasi taxmini | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Ko‘p maqsad | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Tarix | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Eslatmalar | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |
| Xarajatni ikki marta hisoblamaslik | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings. |

## 09 — Debt manager

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Olingan qarz | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| Berilgan qarz | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| Shaxs/kontakt ma’lumoti | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| Asosiy summa va valyuta | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| Boshlanish/qaytarish sanasi | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| Qisman to‘lov | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| To‘liq to‘lov | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| Qoldiq | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| To‘lovlar tarixi | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| Muddati o‘tgan holat | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| Eslatmalar | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| Foizli/foizsiz hisob | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| Holatlar | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| Umumiy statistika | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |
| Asosiy summa oddiy daromad/xarajat emas | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds. |

## 10 — Credit & installments

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Kredit summasi/muddati | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| Yillik foiz | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| Annuitet | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| Differensial | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| Muddatli aktiv xaridi | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| Boshlang‘ich to‘lov | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| Oylik jadval | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| To‘langan/qolgan qarz | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| Asosiy qarz/foiz ajratish | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| Muddatidan oldin to‘lov | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| Alohida komissiya | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| Lokal kalkulyator | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| Eslatmalar | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| Kredit hisoboti | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |
| Bank shartlarini avtomatik olmaslik | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases. |

## 11 — Subscriptions

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Internet/aloqa/dastur/o‘yin/ijara va boshqa xizmat | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: month-end anchor; `test/extended_features_test.dart`: interval totals and stale-bill idempotency. Price-history editor needs acceptance. |
| Haftalik/oylik/yillik | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: month-end anchor; `test/extended_features_test.dart`: interval totals and stale-bill idempotency. Price-history editor needs acceptance. |
| Keyingi sana | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: month-end anchor; `test/extended_features_test.dart`: interval totals and stale-bill idempotency. Price-history editor needs acceptance. |
| Narx | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: month-end anchor; `test/extended_features_test.dart`: interval totals and stale-bill idempotency. Price-history editor needs acceptance. |
| Umumiy qiymat valyuta va davr bo‘yicha | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: month-end anchor; `test/extended_features_test.dart`: interval totals and stale-bill idempotency. Price-history editor needs acceptance. |
| Faol/bekor qilingan | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: month-end anchor; `test/extended_features_test.dart`: interval totals and stale-bill idempotency. Price-history editor needs acceptance. |
| Narx tarixi | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: month-end anchor; `test/extended_features_test.dart`: interval totals and stale-bill idempotency. Price-history editor needs acceptance. |
| To‘lov oldi eslatma | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: month-end anchor; `test/extended_features_test.dart`: interval totals and stale-bill idempotency. Price-history editor needs acceptance. |
| Davrni ikki marta to‘lamaslik | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: month-end anchor; `test/extended_features_test.dart`: interval totals and stale-bill idempotency. Price-history editor needs acceptance. |
| Faqat lokal hisob | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/repository_test.dart`: month-end anchor; `test/extended_features_test.dart`: interval totals and stale-bill idempotency. Price-history editor needs acceptance. |

## 12 — Recurring engine

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Takroriy daromad | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Takroriy xarajat | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Kun/hafta/oy/yil | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Maxsus interval | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Boshlanish/tugash | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Qo‘lda tasdiqlash | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Avtomatik tasdiqlash | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| O‘tkazilgan sanalar | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Occurrence tarixi | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Pauza/qayta faollashtirish | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Noyob ID/dublikat himoyasi | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Oy oxiri | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Kabisa yili | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Civil sana/timezone barqarorligi | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Muvaffaqiyatsiz yozuvni qayta urinish | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |
| Reja balansdan alohida | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time. |

## 13 — Financial calendar

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Oylik ko‘rinish | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/ui_test.dart`: calendar route; repository test for future planned calendar entry. Each entity/date/grid interaction still needs dedicated acceptance. |
| Haftalik ko‘rinish | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/ui_test.dart`: calendar route; repository test for future planned calendar entry. Each entity/date/grid interaction still needs dedicated acceptance. |
| Kunlik operatsiyalar | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/ui_test.dart`: calendar route; repository test for future planned calendar entry. Each entity/date/grid interaction still needs dedicated acceptance. |
| Daromad sanalari | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/ui_test.dart`: calendar route; repository test for future planned calendar entry. Each entity/date/grid interaction still needs dedicated acceptance. |
| Rejalashtirilgan xarajatlar | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/ui_test.dart`: calendar route; repository test for future planned calendar entry. Each entity/date/grid interaction still needs dedicated acceptance. |
| Kredit muddatlari | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/ui_test.dart`: calendar route; repository test for future planned calendar entry. Each entity/date/grid interaction still needs dedicated acceptance. |
| Qarz muddatlari | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/ui_test.dart`: calendar route; repository test for future planned calendar entry. Each entity/date/grid interaction still needs dedicated acceptance. |
| Obuna sanalari | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/ui_test.dart`: calendar route; repository test for future planned calendar entry. Each entity/date/grid interaction still needs dedicated acceptance. |
| Jamg‘arma muddatlari | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/ui_test.dart`: calendar route; repository test for future planned calendar entry. Each entity/date/grid interaction still needs dedicated acceptance. |
| Sana orqali operatsiya yaratish | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/ui_test.dart`: calendar route; repository test for future planned calendar entry. Each entity/date/grid interaction still needs dedicated acceptance. |
| O‘tgan muddatlar | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/ui_test.dart`: calendar route; repository test for future planned calendar entry. Each entity/date/grid interaction still needs dedicated acceptance. |
| Rangli indikatorlar | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/ui_test.dart`: calendar route; repository test for future planned calendar entry. Each entity/date/grid interaction still needs dedicated acceptance. |

## 14 — Currency manager

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| UZS/USD/EUR/RUB | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure money/FX precision cases; repository historical snapshots/missing-rate/source-denomination cases; foreign-asset carrying test. |
| Boshqa valyuta va kasr xonalari | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure money/FX precision cases; repository historical snapshots/missing-rate/source-denomination cases; foreign-asset carrying test. |
| Asosiy hisobot valyutasi | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure money/FX precision cases; repository historical snapshots/missing-rate/source-denomination cases; foreign-asset carrying test. |
| Qo‘lda kurs | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure money/FX precision cases; repository historical snapshots/missing-rate/source-denomination cases; foreign-asset carrying test. |
| Lokal kurs tarixi | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure money/FX precision cases; repository historical snapshots/missing-rate/source-denomination cases; foreign-asset carrying test. |
| Ko‘p valyutali hamyon | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure money/FX precision cases; repository historical snapshots/missing-rate/source-denomination cases; foreign-asset carrying test. |
| Valyutalararo transfer | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure money/FX precision cases; repository historical snapshots/missing-rate/source-denomination cases; foreign-asset carrying test. |
| Konvertatsiya kalkulyatori | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure money/FX precision cases; repository historical snapshots/missing-rate/source-denomination cases; foreign-asset carrying test. |
| Tarixiy kurs snapshoti | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure money/FX precision cases; repository historical snapshots/missing-rate/source-denomination cases; foreign-asset carrying test. |
| Kurs sanasi | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure money/FX precision cases; repository historical snapshots/missing-rate/source-denomination cases; foreign-asset carrying test. |
| Kurs yo‘q bo‘lsa so‘rash | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure money/FX precision cases; repository historical snapshots/missing-rate/source-denomination cases; foreign-asset carrying test. |
| Internetdan kurs olmaslik | **SOURCE** | `lib/features/planning/module_pages.dart`; Pure money/FX precision cases; repository historical snapshots/missing-rate/source-denomination cases; foreign-asset carrying test. |

## 15 — Smart finance

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Daromad dinamikasi | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Xarajat dinamikasi | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Pul oqimi | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Oy oxiri balans trendi | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Xarajat trendi | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Ortiqcha xarajat | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| IQR noodatiy xarajat | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Takroriy xarajat tavsiyasi | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Moliyaviy salomatlik | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Tejash koeffitsiyenti | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Daromad/xarajat nisbati | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Budjet kunlik limiti | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Sababli tavsiyalar | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Davr taqqoslash | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Eng katta xarajatlar | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Kategoriya bo‘yicha sarf | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Jamg‘arma reja samaradorligi | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Pul tugashi sanasi taxmini | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Zarur/ixtiyoriy/tasniflanmagan | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Net worth | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Moving average | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Weighted moving average | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Linear regression | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Standard deviation | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Frequency analysis | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |
| Yetarli tarix bo‘lmasa prognoz yo‘q | **SOURCE** | `lib/features/analytics/analytics_page.dart`; Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice. |

## 16 — Analytics & statistics

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Pie/donut | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |
| Bar | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |
| Line | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |
| Area | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |
| Cash-flow | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |
| Kategoriya statistikasi | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |
| Hamyon statistikasi | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |
| Daromad manbalari | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |
| Xarajat taqsimoti | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |
| Kun/hafta/oy/yil | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |
| Maxsus davr | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |
| Davrlarni taqqoslash | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |
| Interaktiv diagrammalar | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |
| Tranzaksiyalarga o‘tish | **SOURCE** | `lib/features/analytics/analytics_page.dart`; `test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion. |

## 17 — Local family & business

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Oilaviy profil | **SOURCE** | `lib/features/planning/module_pages.dart`; Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app. |
| A’zolarni qo‘lda yaratish | **SOURCE** | `lib/features/planning/module_pages.dart`; Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app. |
| A’zoga xarajat biriktirish | **SOURCE** | `lib/features/planning/module_pages.dart`; Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app. |
| Umumiy budjet | **SOURCE** | `lib/features/planning/module_pages.dart`; Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app. |
| Shaxsiy/umumiy hamyon | **SOURCE** | `lib/features/planning/module_pages.dart`; Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app. |
| A’zo limiti va ogohlantirish | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app. |
| Odamlar o‘rtasida taqsimlash | **SOURCE** | `lib/features/planning/module_pages.dart`; Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app. |
| Oilaviy jamg‘arma | **SOURCE** | `lib/features/planning/module_pages.dart`; Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app. |
| Farzand hamyoni/cho‘ntak puli hisobi | **SOURCE** | `lib/features/planning/module_pages.dart`; Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app. |
| Profil PIN cheklovi | **SOURCE** | `lib/features/planning/module_pages.dart`; Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app. |
| Shaxsiy/biznes ajratish | **SOURCE** | `lib/features/planning/module_pages.dart`; Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app. |
| Profil hisobotlari | **SOURCE** | `lib/features/planning/module_pages.dart`; Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app. |
| Bitta qurilma/offline | **SOURCE** | `lib/features/planning/module_pages.dart`; Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app. |

## 18 — Import & export

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| CSV import | **SOURCE** | Flat import supports income/expense/refund; linked transfer/debt/split restoration uses full MIZON backup. `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| XLSX import | **SOURCE** | Flat import supports income/expense/refund; linked transfer/debt/split restoration uses full MIZON backup. `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| MIZON backup import | **SOURCE** | `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| Mos bank faylini qo‘lda import | **SOURCE** | Flat import supports income/expense/refund; linked transfer/debt/split restoration uses full MIZON backup. `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| CSV eksport | **SOURCE** | `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| XLSX eksport | **SOURCE** | `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| PDF eksport | **SOURCE** | `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| Shifrlangan backup eksport | **SOURCE** | `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| Ustun moslashtirish | **SOURCE** | `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| Preview | **SOURCE** | `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| Xatolarni aniqlash | **SOURCE** | `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| Dublikat tekshiruvi | **SOURCE** | `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| Tasdiqlash | **SOURCE** | `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| Paketni bekor qilish | **SOURCE** | `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| Profil eksporti | **SOURCE** | `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |
| Sana/hamyon/kategoriya filtri | **SOURCE** | `lib/features/tools/tool_pages.dart`; Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun. |

## 19 — Report center

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Kunlik/haftalik/oylik/yillik interval | **SOURCE** | Supported by explicit date-range selection; separate period-preset buttons are not supplied. `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |
| Maxsus davr | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |
| Daromad hisoboti | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |
| Xarajat hisoboti | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |
| Hamyon qoldiqlari | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |
| Budjet yopilish snapshotlari | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |
| Qarz hisoboti | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |
| Kredit hisoboti | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |
| Jamg‘arma hisoboti | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |
| Pul oqimi hisoboti | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |
| Sof kapital/balans hisoboti | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |
| Lokal shriftli PDF | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |
| Excel jadvallari | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |
| Qurilmada shakllantirish | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review. |

## 20 — Search & filters

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Profil bo‘yicha umumiy tranzaksiya qidiruvi | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Nomi | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Izoh | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Summa filtri | **SOURCE** | Filters original native amounts. Select one wallet for comparable currency units. `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Sana | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Kategoriya | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Hamyon | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Teg | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Tur | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Birlashtirilgan filtrlar | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Saqlangan filtrlar | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Qidiruv tarixi | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Lokal debounced qidiruv | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Cursor pagination | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |
| Saralash/sevimli filtri | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance. |

## 21 — Attachments & receipts

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Kamera | **NATIVE PENDING** | `lib/features/transactions/transaction_pages.dart`; `test/security_backup_test.dart`: authenticated attachment/full restore/AAD. Camera, gallery, file picker and QR workflows need device/native acceptance. |
| Galereya/fayl | **NATIVE PENDING** | `lib/features/transactions/transaction_pages.dart`; `test/security_backup_test.dart`: authenticated attachment/full restore/AAD. Camera, gallery, file picker and QR workflows need device/native acceptance. |
| Bir nechta rasm | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/security_backup_test.dart`: authenticated attachment/full restore/AAD. Camera, gallery, file picker and QR workflows need device/native acceptance. |
| PDF hujjat | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/security_backup_test.dart`: authenticated attachment/full restore/AAD. Camera, gallery, file picker and QR workflows need device/native acceptance. |
| Lokal rasm preview | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/security_backup_test.dart`: authenticated attachment/full restore/AAD. Camera, gallery, file picker and QR workflows need device/native acceptance. |
| Optimallashtirish | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/security_backup_test.dart`: authenticated attachment/full restore/AAD. Camera, gallery, file picker and QR workflows need device/native acceptance. |
| Shifrlangan saqlash | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/security_backup_test.dart`: authenticated attachment/full restore/AAD. Camera, gallery, file picker and QR workflows need device/native acceptance. |
| O‘chirish | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/security_backup_test.dart`: authenticated attachment/full restore/AAD. Camera, gallery, file picker and QR workflows need device/native acceptance. |
| Qo‘lda mahsulotlar | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/security_backup_test.dart`: authenticated attachment/full restore/AAD. Camera, gallery, file picker and QR workflows need device/native acceptance. |
| Lokal QR dekod | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/security_backup_test.dart`: authenticated attachment/full restore/AAD. Camera, gallery, file picker and QR workflows need device/native acceptance. |
| OCR/tashqi servis yo‘q | **SOURCE** | `lib/features/transactions/transaction_pages.dart`; `test/security_backup_test.dart`: authenticated attachment/full restore/AAD. Camera, gallery, file picker and QR workflows need device/native acceptance. |
| Vaqtinchalik picker keshini tozalash | **NATIVE PENDING** | `lib/features/transactions/transaction_pages.dart`; `test/security_backup_test.dart`: authenticated attachment/full restore/AAD. Camera, gallery, file picker and QR workflows need device/native acceptance. |

## 22 — Notifications & automation

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Budjet ogohlantirishi | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |
| Qarz eslatmasi | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |
| Kredit eslatmasi | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |
| Jamg‘arma eslatmasi | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |
| Obuna eslatmasi | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |
| Kunlik kiritish eslatmasi | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |
| Haftalik tahlil eslatmasi | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |
| Oylik hisobot eslatmasi | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |
| Shaxsiy eslatma | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |
| Takroriy shablon qoidalari | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |
| Bildirishnoma turi sozlamasi | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |
| Maxfiy kontent standarti | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |
| Android background cheklovlari | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |
| Qayta ochilganda catch-up | **NATIVE PENDING** | `lib/features/planning/module_pages.dart`; Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN. |

## 23 — Security center

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| PIN | **SOURCE** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| Barmoq izi | **NATIVE PENDING** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| OS qo‘llagan yuz biometrikasi | **NATIVE PENDING** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| Avtomatik blok | **SOURCE** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| Noto‘g‘ri PIN cheklovi | **SOURCE** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| Balansni yashirish | **SOURCE** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| Shifrlangan SQLite | **SOURCE** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| Xavfsiz random kalit | **SOURCE** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| OS Keystore/Keychain | **NATIVE PENDING** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| Shifrlangan fayllar | **SOURCE** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| Screenshot sozlamasi | **NATIVE PENDING** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| Recent preview | **NATIVE PENDING** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| Profil darajasidagi kirish | **SOURCE** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| Barcha profil backup/tiklash/o‘chirish ruxsati | **SOURCE** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| Maxfiylik sozlamasi | **SOURCE** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| To‘liq o‘chirish | **NATIVE PENDING** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |
| Xavfsizlik tarixi | **SOURCE** | `lib/features/settings/settings_pages.dart`; Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending. |

## 24 — Backup & restore

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Qo‘lda lokal backup | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Avtomatik lokal backup | **SOURCE** | Runs on foreground daily reconciliation, retains seven local files; no guaranteed process-dead background job. `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Parolli shifrlash | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Yaxlitlik tekshiruvi | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Metadata | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Format versiyalari | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Schema mosligi | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Qurilmaga qo‘lda ko‘chirish | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Restore preview | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| To‘liq DB/settings/fayllar | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Tarix | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Buzilgan fayldan himoya | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Noto‘g‘ri parol | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Restore rollback | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Yangi qurilma kaliti | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |
| Boshqa himoyalangan profilni chetlab o‘tmaslik | **SOURCE** | `lib/features/tools/tool_pages.dart`; `test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization. |

## 25 — Habits & education

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| Moliyaviy qayd darajalari | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |
| Yutuqlar | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |
| Medal belgisi | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |
| Moliyaviy rekordlar | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |
| Jamg‘arma yutuqlari | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |
| Budjetga rioya statistikasi | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |
| Tasdiqlangan xarajatsiz kunlar | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |
| 7 kun marafon | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |
| 30 kun marafon | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |
| Shaxsiy vazifalar | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |
| Lokal saboqlar | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |
| Odat/progress | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |
| Modulni o‘chirish | **SOURCE** | Stops generating new awards; stored history remains reviewable. `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |
| Zarur xarajatdan voz kechishga undamaslik | **SOURCE** | `lib/features/planning/module_pages.dart`; `test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance. |

## 26 — Settings

| Requested function | Status | Code/evidence and boundary |
|---|---|---|
| O‘zbek lotin | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| O‘zbek kirill | **PARTIAL** | Local transliteration is implemented; separately proofread Cyrillic copy is not supplied. `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Rus tili | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Ingliz tili | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Light/Dark/System | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Asosiy valyuta ma’lumoti | **PARTIAL** | The base currency is chosen at profile creation. Historical ledger rebasing to another base currency is not implemented. `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Sana formati | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Raqam formati | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Hafta boshlanishi | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Moliyaviy davr | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Bildirishnomalar | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Animatsiyani kamaytirish | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Accessibility | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Ma’lumotlarni boshqarish | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Ilova haqida | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Offline yordam | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Versiya | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Maxfiylik siyosati | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |
| Litsenziyalar | **SOURCE** | `lib/features/settings/settings_pages.dart`; `test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending. |

## Inventory totals

Functions listed: **396**. **SOURCE: 364**, **NATIVE PENDING: 30**, **PARTIAL: 2**. These are implementation/evidence categories, not a claimed completion percentage.

## Production blockers

1. Select/push a GitHub repository and obtain actual successful Android APK/AAB artifacts.
2. Run iOS compilation and native/device security, offline, crash, battery and accessibility protocols.
3. Close the PARTIAL items or explicitly agree a revised scope.
4. Add dedicated acceptance for controls marked source-only and review language/report output.
5. Complete native dependency/manifest/license/advisory review and owner signing verification.

Runtime finance remains offline and user-owned. No incomplete operation is disguised with a sample financial statistic or coming-soon screen. The limitations above are disclosed instead of being reported as successful production tests.
