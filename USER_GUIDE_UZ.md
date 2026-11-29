# MIZON — foydalanuvchi qo‘llanmasi

## Boshlash

Ilova internet va ro‘yxatdan o‘tishni talab qilmaydi. Til, shaxsiy/oilaviy/biznes profil, hisobot valyutasi va birinchi hamyonni tanlang. Boshlang‘ich balans — avvaldan sizda bor pul; u daromad sifatida hisoblanmaydi. Bir nechta profil yaratsangiz, ularning hisoblari alohida yuritiladi. Profil nomi orqali yoki Menyu → Profillar bo‘limidan almashing.

Asosiy valyuta profil yaratilganda belgilanadi. Mavjud tarixni boshqa asosiy valyutaga qayta hisoblab o‘tkazish uchun bir tugmali rebase funksiyasi yo‘q. Boshqa valyutadagi hamyonlar va qo‘lda kurslar qo‘shilishi mumkin.

## Oddiy operatsiya

Markaziy **+** tugmasini bosing. Xarajat yoki daromad turini, summani, hamyon va kategoriyani tanlab saqlang. Sana/vaqtni, izoh, teglar va oila a’zosini qo‘shimcha maydonlarda belgilash mumkin. Xarajatni kategoriyalarga va odamlar o‘rtasida taqsimlasangiz, qismlar jami asosiy summaga teng bo‘lishi kerak.

Oila a’zosining oylik limiti oshsa, ilova ogohlantiradi. Zarur oziq-ovqat, dori yoki boshqa ehtiyoj uchun tasdiqlab davom etish mumkin. Limit xavfsizlik ruxsati yoki bank blokirovkasi emas.

Kelajakdagi daromad/xarajat reja bo‘lib qoladi va balansni o‘zgartirmaydi. Takroriy operatsiyani qo‘lda yoki oldindan tanlangan avtomatik rejimda tasdiqlash mumkin. Avtomatik ishlar qurilma cheklovlari sabab kechikishi mumkin; ilovani qayta ochganda tekshiriladi.

## Matndan kiritish

Masalan: `Benzin 150 ming, ovqat 45 ming, taksi 20 ming`.

Bu lokal qoidalar va lug‘at bilan ajratiladi. AI ishlatilmaydi. Natijalardagi summani, valyuta, kategoriya va sanani tekshirib, har bir yozuvni alohida tasdiqlang. Noaniq summa yoki sana o‘rniga ilova taxminan pul saqlamaydi. “Bu nom uchun kategoriyani eslab qolish” tanlansa, tasdiqlangan nom keyingi safar lokal qoida sifatida ishlatiladi.

## Hamyonlar va kurslar

Naqd pul, lokal karta, virtual va jamg‘arma hamyonlari mavjud. Karta nomiga Humo, Uzcard yoki Visa deb yozish hisobni belgilaydi; bankka ulanilmaydi, CVV va karta raqami so‘ralmaydi.

Hamyonlararo o‘tkazma daromad/xarajat emas. Komissiya bo‘lsa, alohida xarajat. Valyutalararo o‘tkazmada yuborilgan va qabul qilingan summani kiriting. Hisobotga kerakli kurs bo‘lmasa, uni qo‘lda kiritishingiz kerak. Kurs sanasi va tarixiy yozuvi saqlanadi; keyin yangi kurs kiritish eski operatsiyani o‘zgartirmaydi.

## Budjet va jamg‘arma

Budjetga muddat, limit, kategoriya/hamyon/a’zo doirasini tanlang. Kunlik limit budjet qoldig‘i va qolgan kunlar asosida hisoblanadi; u bankdagi mablag‘ kafolati emas. 80/90/100% kabi chegaralarni o‘zingiz sozlashingiz mumkin. Takroriy budjet qoldig‘i keyingi davrga o‘tkaziladi. Yopilgan davr ma’lumotlari yopilish paytidagi snapshot sifatida saqlanadi.

Maqsad yarating va unga mablag‘ o‘tkazing. Bu xarajat emas. Boshlang‘ich jamg‘arma maydoni boshqa hamyondagi puldan olinadigan o‘tkazma emas, avvaldan alohida mavjud jamg‘arma balansidir. Pul naqd hamyonda allaqachon hisoblangan bo‘lsa, maqsadga “Mablag‘ qo‘shish” orqali o‘tkazing. Bir pulni ikkita boshlang‘ich balansga kiritmang.

## Qarz, kredit va obuna

Olingan qarz majburiyat, berilgan qarz sizning talabingiz hisoblanadi. Asosiy summa oddiy kirim/chiqimga kirmaydi. Qisman yoki to‘liq to‘lovda asosiy summa va amalda to‘langan foizni alohida kiriting.

Kredit kalkulyatori annuitet yoki differensial jadvalni lokal hisoblaydi. Foiz va komissiya xarajat, asosiy qarzni to‘lash esa majburiyatni kamaytirishdir. Aktivni muddatli olishda boshlang‘ich to‘lov, xarid qiymati va moliyalashtirilgan qism ajratiladi. Muddatidan oldin to‘lov qolgan jadvalni qayta hisoblaydi.

Obuna moduli faqat hisob yuritadi. “To‘lash” haqiqiy xizmatga pul jo‘natmaydi; siz amalga oshirgan to‘lovni lokal qayd etadi va keyingi muddatni siljitadi. Haftalik, oylik va yillik qiymatlar bir-biriga aralashtirilmasdan ko‘rsatiladi.

## Qidiruv, tuzatish va hisobot

Tranzaksiyalarni nom/izoh orqali qidiring; sana, hamyon, kategoriya, tur, teg va summa filtrlarini qo‘shing. Summa filtri yozuvning asl valyutasidan foydalanadi; solishtirish uchun bitta hamyonni tanlang. Filtrni nom bilan saqlash va qidiruv tarixidan foydalanish mumkin.

Operatsiya tahriri eski versiyani o‘chirmaydi. Yangi yozuv yaratiladi; oldingisi hisobotdan chiqarilib, o‘zgarishlar tarixida qoladi. Bekor qilish va tiklash ham hisoblarni qayta tekshiradi.

Hisobotda sanalar oralig‘ini tanlab PDF yoki XLSX oling. Kunlik hisobot uchun bir kunni, haftalik uchun kerakli haftani, yillik uchun yil oralig‘ini belgilang. CSV/XLSX eksport tekis operatsiyalar ro‘yxatidir. To‘liq profil, qarzlar, bo‘lingan yozuvlar va cheklarni boshqa qurilmaga o‘tkazish uchun MIZON Backup ishlating.

CSV/XLSX importda ustunlarni moslashtiring, oldindan ko‘rishdagi xato va dublikatlarni tekshiring. Qo‘llanadigan tekis import turlari: daromad, xarajat va qaytarilgan xarajat. Transfer/qarz kabi bog‘langan yozuvlar ushbu oddiy import bilan o‘z-o‘zidan qayta qurilmaydi. Import paketini keyin bekor qilish mumkin.

## Xavfsizlik va zaxira

Menyu → Xavfsizlik orqali 6–12 raqamli PIN, biometrika va avtomatik bloklashni sozlang. Android’da screenshot himoyasi yoqilishi mumkin; iOS barcha screenshotlarni taqiqlay olmaydi, lekin fon ko‘rinishini berkitadi.

To‘liq backup, tiklash yoki barcha ma’lumotlarni o‘chirish boshqa profillarni ham qamrab oladi. Himoyalangan har bir profilning PIN-kodi talab qilinadi. Avtomatik backup uchun bu ruxsat bir marta beriladi; profil yoki PIN o‘zgarsa, qayta tasdiqlanadi.

Backup paroli kamida 10 belgi bo‘lsin. Parol bilan himoyalangan `.mizon` faylni o‘zingiz tanlagan joyga saqlang. Avtomatik lokal backup ilova ochilganda sutkalik tekshiruvdan o‘tadi va oxirgi 7 nusxani saqlaydi. Boshqa qurilmaga fayl va parolni qo‘lda olib o‘ting. Tiklash oldidan sana va tarkibni tekshiring. Buzilgan yoki noto‘g‘ri parolli fayl mavjud bazani almashtirmaydi.

PIN, biometrik ro‘yxat va avtomatik backup paroli qurilmaga tegishli. Yangi qurilmada himoyani qayta sozlang. Backup parolini unutganda uni tiklaydigan server yo‘q. Sozlamalardagi to‘liq o‘chirish barcha lokal moliyaviy yozuvlar, chek va backup fayllarini o‘chiradi.

## Tahlil va odatlar

Prognoz va moliyaviy ko‘rsatkichlar yetarli tarix bo‘lgandagina chiqadi. Ular kiritilgan yozuvlardan hisoblangan taxmin, haqiqiy bank hisobini kuzatish emas. Muhim tavsiyalar sababi va raqamlari ko‘rsatiladi.

7/30 kunlik jamg‘arma marafonlari maqsadlarga o‘tkazilgan sof mablag‘ni hisoblaydi. Kunlik check-in bugungi yozuvlar tekshirilganini bildiradi. Xarajatsiz kun faqat tasdiqlangan va xarajat yozuvi yo‘q kun sifatida hisoblanadi. Zarur ehtiyojlardan voz kechish rag‘batlantirilmaydi. Gamification ixtiyoriy va sozlamada o‘chiriladi.
