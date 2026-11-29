"""Generate an honest per-request feature inventory; host proof is not a native release gate."""
from pathlib import Path
root=Path(__file__).resolve().parents[1]
modules=[
(1,'Onboarding & local profiles','onboarding/onboarding_page.dart','Til tanlash;Asosiy valyuta;Birinchi hamyon;Boshlang‘ich balans;Lokal profil;Shaxsiy/oilaviy/biznes profil;Bir nechta mustaqil profil;Profil almashish;Profil nomini tahrirlash;Ma’lumotlar izolyatsiyasi;Ro‘yxatdan o‘tmasdan ishlash;Brendli splash'),
(2,'Dashboard','dashboard/dashboard_page.dart','Umumiy balans;Jami daromad;Jami xarajat;Sof pul oqimi;Balansni yashirish;Hamyon kartalari;So‘nggi tranzaksiyalar;Dinamika diagrammasi;Budjet holati;Jamg‘arma holati;Yaqin to‘lovlar;Qarzlar holati;Tezkor amallar;Kunlik limit;Moliyaviy salomatlik;Davr va maxsus sana filtri;Komponentlarni ko‘rsatish/yashirish'),
(3,'Wallet manager','planning/module_pages.dart','Naqd/karta/virtual/jamg‘arma hamyonlari;Ko‘p hamyon;Ko‘p valyuta;Boshlang‘ich balans;Nom/rang/ikonka;Hamyonlararo transfer;Transfer komissiyasi;Hamyon tartibi;Arxivlash;Tranzaksiya tarixi;Ledger orqali balans tekshiruvi;Umumiy balansga qo‘shish/chiqarish;Karta nomi faqat lokal belgi'),
(4,'Transaction manager','transactions/transaction_pages.dart','Daromad;Xarajat;Transfer;Balansni tuzatish;Qaytarilgan xarajat;Yaratish;Tahrir va saqlangan versiyalar;Bekor qilish;Nusxalash;Tiklash;Ommaviy bekor qilish/tiklash;Kategoriyalarga xarajat bo‘lish;Sana va vaqt;Hamyon va kategoriya;Izoh;Teglar;Chek biriktirish;Mahsulotlarni qo‘lda kiritish;Shablonlar;Sevimlilar;Qidiruv;Filtr va saralash;Dublikat ogohlantirishi;Audit/o‘zgarishlar tarixi'),
(5,'Smart text parser','transactions/transaction_pages.dart','O‘zbek lotin;O‘zbek kirill;Rus tili;Ingliz tili;Raqam va guruhlash;Ming/million/milliard;50k va 1.5 mln;Valyuta belgilari;Bugun/kecha/aniq sana;Bir nechta operatsiya;Imlo/fuzzy variantlar;Daromad/xarajat yo‘nalishi;Kategoriya tavsiyasi;Shaxsiy qoidalar;Noaniq summani saqlamaslik;Noaniq sanani tasdiqlatish;Har bir natijani ko‘rib saqlash'),
(6,'Category manager','planning/module_pages.dart','Daromad/xarajat kategoriyalari;Subkategoriyalar;Shaxsiy kategoriya;Lokal ikonka/rang tanlash;Ikonka tavsiyasi;Tahrirlash;Arxivlash;Tartibini o‘zgartirish;Birlashtirish;Aniq kalit so‘zlar;Shaxsiy qoidalar ustuvorligi;Tasdiqlangan tuzatishlardan qoida;Fuzzy tavsiyalar;Kategoriya statistikasi'),
(7,'Budget manager','planning/module_pages.dart','Kunlik/haftalik/oylik/yillik davr;Maxsus davr;Umumiy budjet;Kategoriya doirasi;Hamyon doirasi;A’zo doirasi;Takrorlash;Qoldiqni o‘tkazish;Sarflangan/qolgan mablag‘;Kunlik xavfsiz limit;80/90/100 va maxsus chegaralar;Ogohlantirish;Davrlar tarixi;Samaradorlik tahlili'),
(8,'Savings & goals','planning/module_pages.dart','Maqsad yaratish;Maqsad summasi;Boshlang‘ich jamg‘arma;Muddat;Progress;Kunlik/haftalik/oylik reja;Mablag‘ qo‘shish;Mablag‘ yechish;Jamg‘arma hamyoni;Favqulodda zaxira belgisi;Erishish sanasi taxmini;Ko‘p maqsad;Tarix;Eslatmalar;Xarajatni ikki marta hisoblamaslik'),
(9,'Debt manager','planning/module_pages.dart','Olingan qarz;Berilgan qarz;Shaxs/kontakt ma’lumoti;Asosiy summa va valyuta;Boshlanish/qaytarish sanasi;Qisman to‘lov;To‘liq to‘lov;Qoldiq;To‘lovlar tarixi;Muddati o‘tgan holat;Eslatmalar;Foizli/foizsiz hisob;Holatlar;Umumiy statistika;Asosiy summa oddiy daromad/xarajat emas'),
(10,'Credit & installments','planning/module_pages.dart','Kredit summasi/muddati;Yillik foiz;Annuitet;Differensial;Muddatli aktiv xaridi;Boshlang‘ich to‘lov;Oylik jadval;To‘langan/qolgan qarz;Asosiy qarz/foiz ajratish;Muddatidan oldin to‘lov;Alohida komissiya;Lokal kalkulyator;Eslatmalar;Kredit hisoboti;Bank shartlarini avtomatik olmaslik'),
(11,'Subscriptions','planning/module_pages.dart','Internet/aloqa/dastur/o‘yin/ijara va boshqa xizmat;Haftalik/oylik/yillik;Keyingi sana;Narx;Umumiy qiymat valyuta va davr bo‘yicha;Faol/bekor qilingan;Narx tarixi;To‘lov oldi eslatma;Davrni ikki marta to‘lamaslik;Faqat lokal hisob'),
(12,'Recurring engine','planning/module_pages.dart','Takroriy daromad;Takroriy xarajat;Kun/hafta/oy/yil;Maxsus interval;Boshlanish/tugash;Qo‘lda tasdiqlash;Avtomatik tasdiqlash;O‘tkazilgan sanalar;Occurrence tarixi;Pauza/qayta faollashtirish;Noyob ID/dublikat himoyasi;Oy oxiri;Kabisa yili;Civil sana/timezone barqarorligi;Muvaffaqiyatsiz yozuvni qayta urinish;Reja balansdan alohida'),
(13,'Financial calendar','planning/module_pages.dart','Oylik ko‘rinish;Haftalik ko‘rinish;Kunlik operatsiyalar;Daromad sanalari;Rejalashtirilgan xarajatlar;Kredit muddatlari;Qarz muddatlari;Obuna sanalari;Jamg‘arma muddatlari;Sana orqali operatsiya yaratish;O‘tgan muddatlar;Rangli indikatorlar'),
(14,'Currency manager','planning/module_pages.dart','UZS/USD/EUR/RUB;Boshqa valyuta va kasr xonalari;Asosiy hisobot valyutasi;Qo‘lda kurs;Lokal kurs tarixi;Ko‘p valyutali hamyon;Valyutalararo transfer;Konvertatsiya kalkulyatori;Tarixiy kurs snapshoti;Kurs sanasi;Kurs yo‘q bo‘lsa so‘rash;Internetdan kurs olmaslik'),
(15,'Smart finance','analytics/analytics_page.dart','Daromad dinamikasi;Xarajat dinamikasi;Pul oqimi;Oy oxiri balans trendi;Xarajat trendi;Ortiqcha xarajat;IQR noodatiy xarajat;Takroriy xarajat tavsiyasi;Moliyaviy salomatlik;Tejash koeffitsiyenti;Daromad/xarajat nisbati;Budjet kunlik limiti;Sababli tavsiyalar;Davr taqqoslash;Eng katta xarajatlar;Kategoriya bo‘yicha sarf;Jamg‘arma reja samaradorligi;Pul tugashi sanasi taxmini;Zarur/ixtiyoriy/tasniflanmagan;Net worth;Moving average;Weighted moving average;Linear regression;Standard deviation;Frequency analysis;Yetarli tarix bo‘lmasa prognoz yo‘q'),
(16,'Analytics & statistics','analytics/analytics_page.dart','Pie/donut;Bar;Line;Area;Cash-flow;Kategoriya statistikasi;Hamyon statistikasi;Daromad manbalari;Xarajat taqsimoti;Kun/hafta/oy/yil;Maxsus davr;Davrlarni taqqoslash;Interaktiv diagrammalar;Tranzaksiyalarga o‘tish'),
(17,'Local family & business','planning/module_pages.dart','Oilaviy profil;A’zolarni qo‘lda yaratish;A’zoga xarajat biriktirish;Umumiy budjet;Shaxsiy/umumiy hamyon;A’zo limiti va ogohlantirish;Odamlar o‘rtasida taqsimlash;Oilaviy jamg‘arma;Farzand hamyoni/cho‘ntak puli hisobi;Profil PIN cheklovi;Shaxsiy/biznes ajratish;Profil hisobotlari;Bitta qurilma/offline'),
(18,'Import & export','tools/tool_pages.dart','CSV import;XLSX import;MIZON backup import;Mos bank faylini qo‘lda import;CSV eksport;XLSX eksport;PDF eksport;Shifrlangan backup eksport;Ustun moslashtirish;Preview;Xatolarni aniqlash;Dublikat tekshiruvi;Tasdiqlash;Paketni bekor qilish;Profil eksporti;Sana/hamyon/kategoriya filtri'),
(19,'Report center','tools/tool_pages.dart','Kunlik/haftalik/oylik/yillik interval;Maxsus davr;Daromad hisoboti;Xarajat hisoboti;Hamyon qoldiqlari;Budjet yopilish snapshotlari;Qarz hisoboti;Kredit hisoboti;Jamg‘arma hisoboti;Pul oqimi hisoboti;Sof kapital/balans hisoboti;Lokal shriftli PDF;Excel jadvallari;Qurilmada shakllantirish'),
(20,'Search & filters','transactions/transaction_pages.dart','Profil bo‘yicha umumiy tranzaksiya qidiruvi;Nomi;Izoh;Summa filtri;Sana;Kategoriya;Hamyon;Teg;Tur;Birlashtirilgan filtrlar;Saqlangan filtrlar;Qidiruv tarixi;Lokal debounced qidiruv;Cursor pagination;Saralash/sevimli filtri'),
(21,'Attachments & receipts','transactions/transaction_pages.dart','Kamera;Galereya/fayl;Bir nechta rasm;PDF hujjat;Lokal rasm preview;Optimallashtirish;Shifrlangan saqlash;O‘chirish;Qo‘lda mahsulotlar;Lokal QR dekod;OCR/tashqi servis yo‘q;Vaqtinchalik picker keshini tozalash'),
(22,'Notifications & automation','planning/module_pages.dart','Budjet ogohlantirishi;Qarz eslatmasi;Kredit eslatmasi;Jamg‘arma eslatmasi;Obuna eslatmasi;Kunlik kiritish eslatmasi;Haftalik tahlil eslatmasi;Oylik hisobot eslatmasi;Shaxsiy eslatma;Takroriy shablon qoidalari;Bildirishnoma turi sozlamasi;Maxfiy kontent standarti;Android background cheklovlari;Qayta ochilganda catch-up'),
(23,'Security center','settings/settings_pages.dart','PIN;Barmoq izi;OS qo‘llagan yuz biometrikasi;Avtomatik blok;Noto‘g‘ri PIN cheklovi;Balansni yashirish;Shifrlangan SQLite;Xavfsiz random kalit;OS Keystore/Keychain;Shifrlangan fayllar;Screenshot sozlamasi;Recent preview;Profil darajasidagi kirish;Barcha profil backup/tiklash/o‘chirish ruxsati;Maxfiylik sozlamasi;To‘liq o‘chirish;Xavfsizlik tarixi'),
(24,'Backup & restore','tools/tool_pages.dart','Qo‘lda lokal backup;Avtomatik lokal backup;Parolli shifrlash;Yaxlitlik tekshiruvi;Metadata;Format versiyalari;Schema mosligi;Qurilmaga qo‘lda ko‘chirish;Restore preview;To‘liq DB/settings/fayllar;Tarix;Buzilgan fayldan himoya;Noto‘g‘ri parol;Restore rollback;Yangi qurilma kaliti;Boshqa himoyalangan profilni chetlab o‘tmaslik'),
(25,'Habits & education','planning/module_pages.dart','Moliyaviy qayd darajalari;Yutuqlar;Medal belgisi;Moliyaviy rekordlar;Jamg‘arma yutuqlari;Budjetga rioya statistikasi;Tasdiqlangan xarajatsiz kunlar;7 kun marafon;30 kun marafon;Shaxsiy vazifalar;Lokal saboqlar;Odat/progress;Modulni o‘chirish;Zarur xarajatdan voz kechishga undamaslik'),
(26,'Settings','settings/settings_pages.dart','O‘zbek lotin;O‘zbek kirill;Rus tili;Ingliz tili;Light/Dark/System;Asosiy valyuta ma’lumoti;Sana formati;Raqam formati;Hafta boshlanishi;Moliyaviy davr;Bildirishnomalar;Animatsiyani kamaytirish;Accessibility;Ma’lumotlarni boshqarish;Ilova haqida;Offline yordam;Versiya;Maxfiylik siyosati;Litsenziyalar'),
]
proofs={
1:'`test/repository_test.dart`: profile isolation/opening balance; `test/ui_test.dart`: onboarding/locales. Editing controls need dedicated acceptance.',
2:'`test/ui_test.dart`: real dashboard, themes, small screen; `test/extended_features_test.dart`: net/debt/health. Custom filters/toggles need acceptance.',
3:'`test/repository_test.dart`: opening, transfer/fee, FX, scope; `test/financial_edges_test.dart`: cache rebuild. Native UI management controls not exhaustively exercised.',
4:'`test/repository_test.dart`, `test/financial_edges_test.dart`, `test/extended_features_test.dart`: posting/status/revision/splits/tags; `test/ui_test.dart`: keypad save/parser review.',
5:'`packages/finance_core/test/finance_core_test.dart`: rule/parser cases; `test/ui_test.dart`: parsed drafts do not autosave. Not every language phrase is exhaustively covered.',
6:'`test/report_habits_test.dart`: parent-cycle rejection, descendant filtering and rule precedence; `test/repository_test.dart`: merge history. Icon/editor UI needs acceptance.',
7:'Pure BudgetEngine cases; `test/financial_edges_test.dart`: intersected member/category/wallet allocation. Rollover UI/history needs more end-to-end acceptance.',
8:'Pure SavingsEngine cases; `test/repository_test.dart`: contribution/withdrawal accounting; `test/extended_features_test.dart`: initial savings.',
9:'`test/repository_test.dart`: borrow/lend/partial interest; `test/extended_features_test.dart`: future rejection/overview; pure debt bounds.',
10:'Pure annuity/differentiated/rounding cases; repository prepayment/idempotency; financial-edge installment/down-payment/separate-fee cases.',
11:'`test/repository_test.dart`: month-end anchor; `test/extended_features_test.dart`: interval totals and stale-bill idempotency. Price-history editor needs acceptance.',
12:'Pure recurrence/leap/anchor cases; repository pending/dedup; extended tests for failed-rate retry and future time.',
13:'`test/ui_test.dart`: calendar route; repository test for future planned calendar entry. Each entity/date/grid interaction still needs dedicated acceptance.',
14:'Pure money/FX precision cases; repository historical snapshots/missing-rate/source-denomination cases; foreign-asset carrying test.',
15:'Pure statistical/forecast gates and frequency tests; extended health/aggregate/repeat/ratio tests. Projection is an estimate, not financial advice.',
16:'`test/ui_test.dart`: real analytics route; repository statistics/financial tests. Not every chart variant/tap gesture has a dedicated widget assertion.',
17:'Repository cross-profile FK tests; financial-edge participant allocation and budget tests; extended member warning tests. Child allowance is a member wallet workflow, not a separate allowance app.',
18:'Pure CSV/import preview cases; `test/security_backup_test.dart`: XLSX/CSV/atomic undo; backup tests. OS file provider interactions unrun.',
19:'`test/report_habits_test.dart`: native-currency/ending balance/net-worth data and local PDF/XLSX output. Report labels and visual PDF layout require review.',
20:'Repository SQL-bound/escaped search and cursor tests; extended revision data; UI route. Saved-filter/history controls need more acceptance.',
21:'`test/security_backup_test.dart`: authenticated attachment/full restore/AAD. Camera, gallery, file picker and QR workflows need device/native acceptance.',
22:'Scheduling source exists in `notification_service.dart`; host route rendering only. Native permissions, reboot and delivery are NOT RUN.',
23:'Security/format/device-access tests, real cipher/migration tests and offline audit; native biometric/screenshot/OS store tests pending.',
24:'`test/security_backup_test.dart`, `test/security_format_test.dart`, `test/device_access_test.dart`: full restore, authentication, rollback and cross-profile authorization.',
25:'`test/report_habits_test.dart`: real contribution challenge/disabled awards; extended check-in tests; pure habit cases. Education and record UI need further acceptance.',
26:'`test/ui_test.dart`: nonempty translation entries, locale/theme/resize/route checks; finance-cache display-setting test. Language proofreading and every setting/native side effect pending.',
}
# Explicit limitations must remain visible instead of marking the entire brief complete.
partial={
(26,'Asosiy valyuta ma’lumoti'):'The base currency is chosen at profile creation. Historical ledger rebasing to another base currency is not implemented.',
(26,'O‘zbek kirill'):'Local transliteration is implemented; separately proofread Cyrillic copy is not supplied.',
}
native_words=['Brendli splash','Eslatmalar','Ogohlantirish','Kamera','Galereya/fayl','Vaqtinchalik picker','Barmoq izi','yuz biometrikasi','Keystore/Keychain','Screenshot','Recent preview','To‘liq o‘chirish']
lines=['# Feature completion matrix\n','Status date: **2026-11-29**. This inventory names the requested functions individually. **It does not declare the production definition of done satisfied.** APK/AAB, native iOS compile, physical-device results and complete per-control acceptance remain pending.\n',
'## Status meaning\n','| Status | Meaning |\n|---|---|',
'| SOURCE | A concrete code path exists. The proof column states the tests available and their limits; this is not a blanket pass for this exact UI control. |',
'| NATIVE PENDING | Platform code is present, but its real native/device operation has not been executed. |',
'| PARTIAL | A stated capability or professional qualification is still incomplete, as explained. |\n',
'Financial algorithm and repository assertions in the final test logs are host passes only. Common module navigation/rendering tests establish route existence, not every add/edit/error/permission flow. Refer to `TEST_REPORT.md` for actual executed totals, and `DEVICE_AUDIT_PROTOCOL.md` for the unexecuted checks.\n']
counts={'SOURCE':0,'NATIVE PENDING':0,'PARTIAL':0}
for number,title,source,raw in modules:
 lines += [f'## {number:02d} — {title}\n','| Requested function | Status | Code/evidence and boundary |\n|---|---|---|']
 for feature in raw.split(';'):
  state='SOURCE';note=f'`lib/features/{source}`; {proofs[number]}'
  if number==22 or any(word.lower() in feature.lower() for word in native_words):state='NATIVE PENDING'
  if (number,feature) in partial:state='PARTIAL';note=partial[number,feature]+' '+note
  if number==24 and feature=='Avtomatik lokal backup':note='Runs on foreground daily reconciliation, retains seven local files; no guaranteed process-dead background job. '+note
  if number==18 and feature in ['CSV import','XLSX import','Mos bank faylini qo‘lda import']:note='Flat import supports income/expense/refund; linked transfer/debt/split restoration uses full MIZON backup. '+note
  if number==19 and feature=='Kunlik/haftalik/oylik/yillik interval':note='Supported by explicit date-range selection; separate period-preset buttons are not supplied. '+note
  if number==20 and feature=='Summa filtri':note='Filters original native amounts. Select one wallet for comparable currency units. '+note
  if number==25 and feature=='Modulni o‘chirish':note='Stops generating new awards; stored history remains reviewable. '+note
  counts[state]+=1
  lines.append(f'| {feature} | **{state}** | {note} |')
 lines.append('')
lines+=['## Inventory totals\n',f'Functions listed: **{sum(counts.values())}**. '+', '.join(f'**{key}: {value}**' for key,value in counts.items())+'. These are implementation/evidence categories, not a claimed completion percentage.\n',
'## Production blockers\n',
'1. Select/push a GitHub repository and obtain actual successful Android APK/AAB artifacts.\n2. Run iOS compilation and native/device security, offline, crash, battery and accessibility protocols.\n3. Close the PARTIAL items or explicitly agree a revised scope.\n4. Add dedicated acceptance for controls marked source-only and review language/report output.\n5. Complete native dependency/manifest/license/advisory review and owner signing verification.\n',
'Runtime finance remains offline and user-owned. No incomplete operation is disguised with a sample financial statistic or coming-soon screen. The limitations above are disclosed instead of being reported as successful production tests.\n']
(root/'FEATURE_COMPLETION_MATRIX.md').write_text('\n'.join(lines))
print(counts)
