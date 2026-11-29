import 'package:flutter/material.dart';

/// Each shipped key has Uzbek, Russian and English text. Uzbek Cyrillic is a
/// deterministic transliteration of the Uzbek Latin copy.
const translations = <String, List<String>>{
  'splitPeople': [
    'Odamlar o‘rtasida taqsimlash',
    'Разделить между участниками',
    'Split between people',
  ],
  'installment': [
    'Aktivni muddatli to‘lovga olish',
    'Покупка актива в рассрочку',
    'Buy an asset in installments',
  ],
  'downPayment': [
    'Boshlang‘ich to‘lov',
    'Первоначальный взнос',
    'Down payment',
  ],
  'calculator': [
    'Kredit kalkulyatori',
    'Кредитный калькулятор',
    'Loan calculator',
  ],
  "posted": ["Tasdiqlangan", "Проведено", "Recorded"],
  "void": ["Bekor qilingan", "Отменено", "Cancelled"],
  "superseded": ["Oldingi versiya", "Предыдущая версия", "Previous revision"],
  "draft": ["Qoralama", "Черновик", "Draft"],
  "opening": ["Boshlang‘ich balans", "Начальный баланс", "Opening balance"],
  "saving": [
    "Jamg‘arma o‘tkazmasi",
    "Перевод в накопления",
    "Savings transfer",
  ],
  "debtPayment": ["Qarz to‘lovi", "Платёж по долгу", "Debt payment"],
  "loanPayment": ["Kredit to‘lovi", "Платёж по кредиту", "Loan payment"],
  "failed": ["Tekshirish kerak", "Требует проверки", "Needs review"],
  "parse_missing_amount": [
    "Summani kiriting.",
    "Укажите сумму.",
    "Enter the amount.",
  ],
  "parse_multiple_amounts": [
    "Bitta yozuvda bir nechta summa bor. Ularni ajrating.",
    "В записи несколько сумм. Разделите их.",
    "This entry has several amounts. Separate them.",
  ],
  "parse_ambiguous_amount": [
    "Son formati noaniq. Summani qayta kiriting.",
    "Неоднозначный формат числа. Введите сумму заново.",
    "The number format is ambiguous. Re-enter the amount.",
  ],
  "parse_ambiguous_date": [
    "Sanani yil-oy-kun ko‘rinishida kiriting.",
    "Укажите дату в формате год-месяц-день.",
    "Use year-month-day for the date.",
  ],
  "parse_invalid_date": [
    "To‘g‘ri sanani tanlang.",
    "Выберите корректную дату.",
    "Choose a valid date.",
  ],
  "parse_future_date": [
    "Bu kelajakdagi sana. Yozuv rejalashtiriladi.",
    "Будущая дата. Запись будет запланирована.",
    "This is a future date. The entry will stay scheduled.",
  ],
  "parse_negative_amount": [
    "Kirim yoki chiqim summasini musbat kiriting.",
    "Введите положительную сумму.",
    "Enter a positive income or expense amount.",
  ],
  "parse_positive_amount_required": [
    "Summa noldan katta bo‘lsin.",
    "Сумма должна быть больше нуля.",
    "The amount must be greater than zero.",
  ],
  "parse_excess_precision": [
    "Valyuta uchun kasr xonalari ortiqcha.",
    "Слишком много десятичных знаков.",
    "Too many decimal places for this currency.",
  ],
  "parse_invalid_amount": [
    "Summani to‘g‘ri kiriting.",
    "Проверьте сумму.",
    "Check the amount.",
  ],
  "parse_ambiguous_direction": [
    "Daromad yoki xarajat turini tanlang.",
    "Выберите доход или расход.",
    "Choose income or expense.",
  ],

  'recommended': [
    'Lokal tavsiya',
    'Локальная рекомендация',
    'Local suggestion',
  ],
  'financialRecords': [
    'Shaxsiy moliyaviy rekordlar',
    'Личные финансовые рекорды',
    'Personal financial records',
  ],
  'bestMonthIncome': [
    'Eng yuqori qayd etilgan oylik daromad',
    'Максимальный записанный доход за месяц',
    'Highest recorded monthly income',
  ],
  'peakSavings': [
    'Eng yuqori kun yakuni jamg‘arma balansi',
    'Максимум накоплений на конец дня',
    'Highest recorded end-of-day savings balance',
  ],
  'largestContribution': [
    'Eng katta jamg‘arma o‘tkazmasi',
    'Крупнейший перевод в накопления',
    'Largest savings contribution',
  ],
  'longestCheckInStreak': [
    'Eng uzoq kunlik tekshiruv ketma-ketligi',
    'Самая длинная серия ежедневных проверок',
    'Longest daily review streak',
  ],
  'privateReminder': [
    'Moliyaviy rejalaringizni MIZON ichida tekshiring.',
    'Проверьте финансовые планы в MIZON.',
    'Review your financial plans inside MIZON.',
  ],
  'notificationDetails': [
    'Bildirishnomada eslatma nomini ko‘rsatish',
    'Показывать название напоминания в уведомлении',
    'Show reminder titles in notifications',
  ],
  'allProfilesAuthorization': [
    'Barcha profillar uchun PIN tasdig‘i',
    'PIN-подтверждение всех профилей',
    'PIN approval for all profiles',
  ],
  'autoBackupAuthorization': [
    'Avtomatik backup uchun ruxsat yangilanishi kerak. Yangi profil yoki PIN o‘zgargan. Tugmani o‘chirib, qayta yoqing va profillarni tasdiqlang.',
    'Нужно обновить разрешение на автокопирование: изменён профиль или PIN. Выключите и снова включите функцию, подтвердив профили.',
    'Automatic backup needs renewed approval after a profile or PIN change. Turn it off and on, then approve the profiles.',
  ],
  'dailyCheckIn': [
    'Bugungi yozuvlarni tekshirdim',
    'Сегодняшние записи проверены',
    'I reviewed today’s records',
  ],
  'versions': [
    'O‘zgarishlar versiyalari',
    'Версии изменений',
    'Revision history',
  ],
  'days': ['kun', 'дней', 'days'],
  'goalEstimate': [
    'Joriy jamg‘arish trendida taxminiy muddat',
    'Оценка срока по текущему темпу накоплений',
    'Estimated completion at the recorded savings rate',
  ],
  'activeSubscriptionsTotal': [
    'Faol obunalar: valyuta va davr bo‘yicha',
    'Активные подписки: по валюте и периоду',
    'Active subscriptions by currency and interval',
  ],
  'memberLimitWarning': [
    'Oila a’zosining oylik limiti oshadi. Bu ogohlantirish: zarur xarajatni tasdiqlab davom ettirishingiz mumkin.',
    'Месячный лимит участника будет превышен. Это предупреждение: необходимый расход можно подтвердить.',
    'A member’s monthly limit will be exceeded. This is a warning; essential spending can still be confirmed.',
  ],
  'savingRatio': [
    'Daromaddan qolgan ulush',
    'Доля оставшегося дохода',
    'Recorded income retained',
  ],
  'incomeSources': ['Daromad manbalari', 'Источники дохода', 'Income sources'],
  'largestExpenses': [
    'Eng katta xarajatlar',
    'Крупнейшие расходы',
    'Largest expenses',
  ],
  'repeatedExpenses': [
    'Takrorlanayotgan xarajatlar',
    'Повторяющиеся расходы',
    'Repeated expenses',
  ],
  'optional': [
    'Ixtiyoriy deb belgilangan',
    'Отмечено как необязательное',
    'Marked discretionary',
  ],
  'unclassified': ['Tasniflanmagan', 'Не классифицировано', 'Unclassified'],
  'classificationExplain': [
    'Tasnif kategoriyadagi “zarur xarajat” belgisidan olinadi. Uni o‘zingiz o‘zgartirishingiz mumkin.',
    'Классификация следует признаку необходимости в категории. Её можно изменить.',
    'Classification follows the category’s essential flag, which you can edit.',
  ],
  'frequencyExplain': [
    'Kamida 3 xil sanada bir xil nom va summa qayd etilgan, oraliqlar muntazam. Taklif; avtomatik operatsiya yaratilmaydi.',
    'Одинаковые названия и суммы минимум в 3 даты с регулярными интервалами. Это подсказка без автоматического создания операций.',
    'Equal titles and amounts on at least three dates with regular gaps. These are suggestions; no transactions are created.',
  ],
  'shorterPeriod': [
    'Tahlil uchun qisqaroq davrni tanlang (5 000 yozuvdan oshdi).',
    'Выберите меньший период (более 5 000 записей).',
    'Choose a shorter period (over 5,000 entries).',
  ],
  'healthHistory': [
    'Ko‘rsatkich uchun kamida 90 kunlik tarix, 30 faol kun va daromad kerak.',
    'Для оценки нужны минимум 90 дней истории, 30 активных дней и доход.',
    'This score requires at least 90 days of history, 30 active days, and recorded income.',
  ],
  'licenses': ['Litsenziyalar', 'Лицензии', 'Licenses'],
  'forecastMethod': [
    '28 kunlik o‘rtacha pul oqimi va vaznli xarajat trendi. Rejalashtirilgan majburiyatlar kiritilmagan. Bu taxmin.',
    'Средний поток и взвешенные расходы за 28 дней. Плановые обязательства не включены. Это оценка.',
    '28-day average cash flow and weighted expense trend. Planned obligations are excluded. This is an estimate.',
  ],
  'projectedBalance': [
    'Oy oxiridagi taxminiy balans',
    'Ожидаемый баланс в конце месяца',
    'Estimated month-end balance',
  ],
  'projectedExpense': [
    'Oy oxirigacha taxminiy qo‘shimcha xarajat',
    'Ожидаемые дополнительные расходы до конца месяца',
    'Estimated additional spending through month-end',
  ],
  'depletionDate': [
    'Joriy trendda pul tugashi mumkin bo‘lgan sana',
    'Возможная дата исчерпания средств при текущем тренде',
    'Possible depletion date at the recorded trend',
  ],
  'insight_negative_cashflow': [
    'Qayd etilgan xarajatlar daromaddan yuqori. Yaqin majburiy to‘lovlarni ko‘rib chiqing.',
    'Записанные расходы выше доходов. Проверьте ближайшие обязательства.',
    'Recorded expenses exceed income. Review upcoming obligations.',
  ],
  'insight_expense_growth': [
    'Xarajatlar teng uzunlikdagi oldingi davrdan 20% dan ko‘proq oshgan.',
    'Расходы более чем на 20% выше сопоставимого предыдущего периода.',
    'Expenses are more than 20% above the comparable previous period.',
  ],
  'insight_unusual_expenses': [
    'Ayrim summalar uchinchi kvartil + 1,5 × kvartillar oralig‘idan yuqori. Ularning to‘g‘ri kiritilganini tekshiring.',
    'Некоторые суммы выше третьего квартиля + 1,5 × межквартильный размах. Проверьте записи.',
    'Some amounts exceed the third quartile plus 1.5 times the interquartile range. Check their accuracy.',
  ],
  'insight_positive_cashflow': [
    'Daromad xarajatlardan yuqori. Jamg‘armaga pul ajratishdan oldin kelgusi zarur to‘lovlarni tekshiring.',
    'Доходы выше расходов. Перед накоплениями проверьте будущие обязательные платежи.',
    'Income exceeds expenses. Review upcoming essential obligations before saving.',
  ],
  'current': ['Joriy davr', 'Текущий период', 'Current period'],
  'previous': ['Oldingi davr', 'Предыдущий период', 'Previous period'],
  'surplus': ['Ortiqcha mablag‘', 'Излишек', 'Surplus'],
  'count': ['Soni', 'Количество', 'Count'],
  'sort': ['Saralash', 'Сортировка', 'Sort'],
  'newest': ['Avval yangi', 'Сначала новые', 'Newest first'],
  'oldest': ['Avval eski', 'Сначала старые', 'Oldest first'],
  'nativeAmountFilter': [
    'Summa operatsiyaning asl valyutasida. Bitta hamyonni tanlash tavsiya etiladi.',
    'Сумма в исходной валюте операции. Выберите один кошелёк для сравнения.',
    'Amounts use each entry’s original currency. Select one wallet for comparable amounts.',
  ],
  'level': ['Hisob yuritish darajasi', 'Уровень учёта', 'Bookkeeping level'],
  'recordedNoExpense': [
    'Tekshirilgan xarajatsiz kunlar',
    'Подтверждённые дни без расходов',
    'Confirmed days without expenses',
  ],
  'budgetsMet': [
    'Limit doirasida yakunlangan budjetlar',
    'Завершено в рамках бюджета',
    'Closed budgets within limit',
  ],
  'habitExplain': [
    'Daraja har 25 ta qayd etilgan operatsiyada oshadi. Bu moliyaviy baho emas. Zarur ehtiyojlardan voz kechmang.',
    'Уровень растёт каждые 25 записей. Это не оценка благосостояния. Не отказывайтесь от необходимых расходов.',
    'The level increases every 25 recorded entries. It does not rate wealth. Keep essential spending.',
  ],
  'challengeExplain': [
    'Marafon progressi shu davrda jamg‘arma maqsadlariga o‘tkazilgan sof mablag‘dan hisoblanadi. Zarur xarajatlarni saqlang.',
    'Прогресс — чистые переводы в цели за этот период. Сохраняйте необходимые расходы.',
    'Progress uses net transfers into savings goals during this period. Preserve essential spending.',
  ],
  'first_savings': ['Birinchi jamg‘arma', 'Первое накопление', 'First savings'],
  'lessons_complete': [
    'Saboqlar yakunlandi',
    'Уроки пройдены',
    'Lessons completed',
  ],
  'budget_met': [
    'Budjetga rioya qilindi',
    'Бюджет соблюдён',
    'Budget respected',
  ],
  'goal_complete': ['Maqsadga erishildi', 'Цель достигнута', 'Goal reached'],
  'rememberCategory': [
    'Bu nom uchun kategoriyani eslab qolish',
    'Запомнить категорию для этого названия',
    'Remember this category for this title',
  ],
  'owner': ['Egasi', 'Владелец', 'Owner'],
  'child': ['Farzand', 'Ребёнок', 'Child'],
  'decimalPlaces': [
    'Kasr xonalari soni',
    'Десятичных знаков',
    'Decimal places',
  ],
  'planned': ['Rejalashtirish', 'Запланировать', 'Schedule'],
  'home': ['Bosh sahifa', 'Главная', 'Home'],
  'transactions': ['Tranzaksiyalar', 'Операции', 'Transactions'],
  'analytics': ['Tahlil', 'Аналитика', 'Analytics'],
  'menu': ['Menyu', 'Меню', 'Menu'],
  'add': ['Qo‘shish', 'Добавить', 'Add'],
  'quickAdd': ['Tezkor kiritish', 'Быстрый ввод', 'Quick add'],
  'wallets': ['Hamyonlar', 'Кошельки', 'Wallets'],
  'budgets': ['Budjetlar', 'Бюджеты', 'Budgets'],
  'savings': ['Jamg‘armalar', 'Накопления', 'Savings'],
  'debts': ['Qarzlar', 'Долги', 'Debts'],
  'credits': ['Kreditlar', 'Кредиты', 'Loans'],
  'subscriptions': ['Obunalar', 'Подписки', 'Subscriptions'],
  'calendar': ['Kalendar', 'Календарь', 'Calendar'],
  'profiles': ['Profillar', 'Профили', 'Profiles'],
  'reports': ['Hisobotlar', 'Отчёты', 'Reports'],
  'achievements': ['Yutuqlar', 'Достижения', 'Achievements'],
  'security': ['Xavfsizlik', 'Безопасность', 'Security'],
  'backup': ['Zaxira nusxa', 'Резервная копия', 'Backup'],
  'settings': ['Sozlamalar', 'Настройки', 'Settings'],
  'categories': ['Kategoriyalar', 'Категории', 'Categories'],
  'recurring': [
    'Takroriy operatsiyalar',
    'Повторяющиеся операции',
    'Recurring',
  ],
  'currencies': ['Valyutalar', 'Валюты', 'Currencies'],
  'members': ['Oila a’zolari', 'Участники', 'Members'],
  'education': ['Moliyaviy saboqlar', 'Финансовые уроки', 'Money lessons'],
  'reminders': ['Eslatmalar', 'Напоминания', 'Reminders'],
  'balance': ['Umumiy balans', 'Общий баланс', 'Total balance'],
  'income': ['Daromad', 'Доход', 'Income'],
  'expense': ['Xarajat', 'Расход', 'Expense'],
  'transfer': ['O‘tkazma', 'Перевод', 'Transfer'],
  'refund': ['Qaytarilgan xarajat', 'Возврат расхода', 'Expense refund'],
  'adjustment': ['Balansni tuzatish', 'Корректировка', 'Adjustment'],
  'netFlow': ['Sof pul oqimi', 'Чистый денежный поток', 'Net cash flow'],
  'netWorth': ['Sof kapital', 'Чистый капитал', 'Net worth'],
  'recent': ['So‘nggi operatsiyalar', 'Последние операции', 'Recent activity'],
  'viewAll': ['Barchasi', 'Все', 'View all'],
  'cashflow': ['Pul oqimi', 'Денежный поток', 'Cash flow'],
  'spending': [
    'Xarajatlar taqsimoti',
    'Структура расходов',
    'Spending breakdown',
  ],
  'safeDaily': [
    'Kunlik xavfsiz limit',
    'Безопасный дневной лимит',
    'Daily safe-to-spend',
  ],
  'financialHealth': [
    'Moliyaviy holat',
    'Финансовое здоровье',
    'Financial health',
  ],
  'insights': [
    'Moliyaviy tavsiyalar',
    'Финансовые подсказки',
    'Money insights',
  ],
  'upcoming': ['Yaqin to‘lovlar', 'Ближайшие платежи', 'Upcoming'],
  'today': ['Bugun', 'Сегодня', 'Today'],
  'yesterday': ['Kecha', 'Вчера', 'Yesterday'],
  'week': ['Hafta', 'Неделя', 'Week'],
  'month': ['Oy', 'Месяц', 'Month'],
  'year': ['Yil', 'Год', 'Year'],
  'custom': ['Maxsus davr', 'Свой период', 'Custom period'],
  'save': ['Saqlash', 'Сохранить', 'Save'],
  'cancel': ['Bekor qilish', 'Отмена', 'Cancel'],
  'confirm': ['Tasdiqlash', 'Подтвердить', 'Confirm'],
  'delete': ['O‘chirish', 'Удалить', 'Delete'],
  'edit': ['Tahrirlash', 'Изменить', 'Edit'],
  'copy': ['Nusxalash', 'Копировать', 'Duplicate'],
  'restore': ['Tiklash', 'Восстановить', 'Restore'],
  'archive': ['Arxivlash', 'Архивировать', 'Archive'],
  'search': ['Qidirish', 'Поиск', 'Search'],
  'filters': ['Filtrlar', 'Фильтры', 'Filters'],
  'clear': ['Tozalash', 'Очистить', 'Clear'],
  'all': ['Barchasi', 'Все', 'All'],
  'date': ['Sana', 'Дата', 'Date'],
  'from': ['Boshlanish', 'С даты', 'From'],
  'to': ['Tugash', 'По дату', 'To'],
  'amount': ['Summa', 'Сумма', 'Amount'],
  'name': ['Nomi', 'Название', 'Name'],
  'note': ['Izoh', 'Примечание', 'Note'],
  'wallet': ['Hamyon', 'Кошелёк', 'Wallet'],
  'category': ['Kategoriya', 'Категория', 'Category'],
  'tags': ['Teglar', 'Теги', 'Tags'],
  'tagHint': [
    'Vergul bilan ajrating',
    'Разделяйте запятыми',
    'Separate with commas',
  ],
  'fee': ['Komissiya', 'Комиссия', 'Fee'],
  'received': ['Qabul qilingan summa', 'Полученная сумма', 'Amount received'],
  'destination': [
    'Qabul qiluvchi hamyon',
    'Кошелёк назначения',
    'Destination wallet',
  ],
  'member': ['Oila a’zosi', 'Участник', 'Member'],
  'empty': ['Hali yozuvlar yo‘q', 'Записей пока нет', 'Nothing recorded yet'],
  'emptyBody': [
    'Birinchi yozuvni qo‘shing. Barcha ma’lumotlar qurilmangizda qoladi.',
    'Добавьте первую запись. Все данные остаются на устройстве.',
    'Add your first entry. Everything stays on your device.',
  ],
  'error': [
    'Amalni bajarib bo‘lmadi',
    'Не удалось выполнить действие',
    'Could not complete this action',
  ],
  'retry': ['Qayta urinish', 'Повторить', 'Try again'],
  'saved': ['Saqlandi', 'Сохранено', 'Saved'],
  'required': [
    'Bu maydonni to‘ldiring',
    'Заполните поле',
    'This field is required',
  ],
  'invalid': ['Qiymatni tekshiring', 'Проверьте значение', 'Check this value'],
  'offline': ['To‘liq offline', 'Полностью офлайн', 'Fully offline'],
  'localOnly': [
    'Faqat ushbu qurilmada',
    'Только на этом устройстве',
    'On this device only',
  ],
  'welcome': [
    'Pulingiz. Nazoratingiz.',
    'Ваши деньги. Ваш контроль.',
    'Your Money. Your Control.',
  ],
  'welcomeBody': [
    'Daromad, xarajat va maqsadlaringiz bitta xotirjam joyda. Internet va ro‘yxatdan o‘tish shart emas.',
    'Доходы, расходы и цели в одном спокойном месте. Без интернета и регистрации.',
    'Income, spending and goals in one calm place. No internet or sign-up required.',
  ],
  'getStarted': ['Boshlash', 'Начать', 'Get started'],
  'continue': ['Davom etish', 'Продолжить', 'Continue'],
  'profileName': ['Profil nomi', 'Название профиля', 'Profile name'],
  'personal': ['Shaxsiy', 'Личный', 'Personal'],
  'family': ['Oilaviy', 'Семейный', 'Family'],
  'businessProfile': ['Biznes', 'Бизнес', 'Business'],
  'baseCurrency': ['Asosiy valyuta', 'Основная валюта', 'Base currency'],
  'firstWallet': ['Birinchi hamyon', 'Первый кошелёк', 'First wallet'],
  'openingBalance': [
    'Boshlang‘ich balans',
    'Начальный баланс',
    'Opening balance',
  ],
  'cash': ['Naqd pul', 'Наличные', 'Cash'],
  'card': ['Lokal karta hisobi', 'Локальный счёт карты', 'Local card account'],
  'virtual': ['Virtual', 'Виртуальный', 'Virtual'],
  'noBank': [
    'Bu lokal hisob. Karta raqami va bank ma’lumotlari kerak emas.',
    'Это локальный учёт. Данные карты и банка не нужны.',
    'A local account. No card number or bank credentials needed.',
  ],
  'parser': ['Matndan kiritish', 'Ввод из текста', 'Add from text'],
  'parserHint': [
    'Benzin 150 ming, ovqat 45 ming, taksi 20 ming',
    'Бензин 150 тыс, еда 45 тыс',
    'Fuel 50 USD, lunch 12 USD',
  ],
  'parse': ['Ajratish', 'Разобрать', 'Parse text'],
  'review': [
    'Tekshirib tasdiqlang',
    'Проверьте и подтвердите',
    'Review and confirm',
  ],
  'reviewRequired': [
    'Har bir yozuvni saqlashdan oldin tekshiring. Noaniq summa yoki sanani tuzating.',
    'Проверьте каждую запись. Исправьте неоднозначные суммы или даты.',
    'Review each entry. Correct ambiguous amounts or dates before saving.',
  ],
  'noHistory': [
    'Hisoblash uchun yetarli tarix yo‘q',
    'Недостаточно истории для расчёта',
    'Not enough history for a reliable calculation',
  ],
  'forecast': ['Taxminiy balans', 'Прогноз баланса', 'Projected balance'],
  'daily': ['Kunlik', 'Ежедневно', 'Daily'],
  'weekly': ['Haftalik', 'Еженедельно', 'Weekly'],
  'monthly': ['Oylik', 'Ежемесячно', 'Monthly'],
  'yearly': ['Yillik', 'Ежегодно', 'Yearly'],
  'limit': ['Limit', 'Лимит', 'Limit'],
  'remaining': ['Qoldiq', 'Остаток', 'Remaining'],
  'spent': ['Sarflangan', 'Потрачено', 'Spent'],
  'rollover': [
    'Qoldiqni keyingi davrga o‘tkazish',
    'Перенос остатка',
    'Carry remaining budget forward',
  ],
  'repeat': ['Takrorlash', 'Повторять', 'Repeat'],
  'target': ['Maqsad summasi', 'Целевая сумма', 'Target amount'],
  'deadline': ['Muddat', 'Срок', 'Deadline'],
  'deposit': ['Mablag‘ qo‘shish', 'Пополнить', 'Contribute'],
  'withdraw': ['Mablag‘ yechish', 'Снять', 'Withdraw'],
  'emergency': ['Favqulodda zaxira', 'Резервный фонд', 'Emergency fund'],
  'person': ['Shaxs', 'Человек', 'Person'],
  'contact': ['Aloqa ma’lumoti', 'Контакт', 'Contact'],
  'borrow': ['Olingan qarz', 'Взятый долг', 'Borrowed'],
  'lend': ['Berilgan qarz', 'Выданный долг', 'Lent'],
  'pay': ['To‘lovni qayd etish', 'Записать платёж', 'Record payment'],
  'principal': ['Asosiy qarz', 'Основной долг', 'Principal'],
  'interest': ['Foiz', 'Проценты', 'Interest'],
  'annualRate': [
    'Yillik foiz (%)',
    'Годовая ставка (%)',
    'Annual interest (%)',
  ],
  'months': ['Muddat (oy)', 'Срок (месяцы)', 'Term (months)'],
  'annuity': ['Annuitet', 'Аннуитет', 'Annuity'],
  'differentiated': ['Differensial', 'Дифференцированный', 'Differentiated'],
  'schedule': ['To‘lov jadvali', 'График платежей', 'Payment schedule'],
  'prepay': [
    'Muddatidan oldin to‘lash',
    'Досрочное погашение',
    'Early principal payment',
  ],
  'paid': ['To‘langan', 'Оплачено', 'Paid'],
  'active': ['Faol', 'Активно', 'Active'],
  'paused': ['To‘xtatilgan', 'Приостановлено', 'Paused'],
  'overdue': ['Muddati o‘tgan', 'Просрочено', 'Overdue'],
  'frequency': ['Takrorlanish', 'Периодичность', 'Frequency'],
  'interval': ['Interval', 'Интервал', 'Interval'],
  'autoPost': [
    'Avtomatik tasdiqlash',
    'Автоподтверждение',
    'Post automatically',
  ],
  'pending': [
    'Tasdiq kutilmoqda',
    'Ожидает подтверждения',
    'Pending confirmation',
  ],
  'manualRate': [
    'Kursni qo‘lda kiriting',
    'Введите курс вручную',
    'Enter the exchange rate manually',
  ],
  'rate': ['Kurs', 'Курс', 'Exchange rate'],
  'convert': ['Konvertor', 'Конвертер', 'Converter'],
  'import': ['Import', 'Импорт', 'Import'],
  'export': ['Eksport', 'Экспорт', 'Export'],
  'preview': ['Ko‘rib chiqish', 'Предпросмотр', 'Preview'],
  'importUndo': ['Importni bekor qilish', 'Отменить импорт', 'Undo import'],
  'duplicate': [
    'Ehtimoliy dublikat',
    'Возможный дубликат',
    'Possible duplicate',
  ],
  'attachments': ['Biriktirilgan fayllar', 'Вложения', 'Attachments'],
  'camera': ['Kamera', 'Камера', 'Camera'],
  'file': ['Fayl', 'Файл', 'File'],
  'receiptItems': ['Chek mahsulotlari', 'Позиции чека', 'Receipt items'],
  'qr': ['QR ma’lumotini o‘qish', 'Прочитать QR', 'Read QR data'],
  'history': ['O‘zgarishlar tarixi', 'История изменений', 'Change history'],
  'favorite': ['Sevimli', 'Избранное', 'Favorite'],
  'templates': ['Shablonlar', 'Шаблоны', 'Templates'],
  'saveTemplate': [
    'Shablon sifatida saqlash',
    'Сохранить шаблон',
    'Save as template',
  ],
  'cancelled': ['Bekor qilinganlar', 'Отменённые', 'Cancelled'],
  'cancelConfirm': [
    'Operatsiya bekor qilinsinmi? Tarix saqlanadi.',
    'Отменить операцию? История сохранится.',
    'Cancel this transaction? History will be kept.',
  ],
  'language': ['Til', 'Язык', 'Language'],
  'theme': ['Ko‘rinish', 'Оформление', 'Appearance'],
  'light': ['Yorug‘', 'Светлая', 'Light'],
  'dark': ['Qorong‘i', 'Тёмная', 'Dark'],
  'system': ['Tizim', 'Системная', 'System'],
  'reduceMotion': [
    'Animatsiyalarni kamaytirish',
    'Уменьшить анимации',
    'Reduce motion',
  ],
  'notifications': ['Bildirishnomalar', 'Уведомления', 'Notifications'],
  'hideBalance': ['Balansni yashirish', 'Скрыть баланс', 'Hide balance'],
  'pin': ['PIN-kod', 'PIN-код', 'PIN code'],
  'pinHint': ['6–12 ta raqam', '6–12 цифр', '6–12 digits'],
  'unlock': ['Ochish', 'Разблокировать', 'Unlock'],
  'biometrics': ['Biometrika', 'Биометрия', 'Biometrics'],
  'lockNow': ['Hozir bloklash', 'Заблокировать', 'Lock now'],
  'screenshot': [
    'Ekran tasvirini himoyalash',
    'Защита снимков экрана',
    'Screenshot protection',
  ],
  'autoLock': [
    'Avtomatik bloklash (soniya)',
    'Автоблокировка (секунды)',
    'Auto-lock (seconds)',
  ],
  'password': ['Parol', 'Пароль', 'Password'],
  'backupPassword': [
    'Kamida 10 belgili backup paroli',
    'Пароль копии: минимум 10 символов',
    'Backup password: at least 10 characters',
  ],
  'createBackup': ['Backup yaratish', 'Создать копию', 'Create backup'],
  'restoreBackup': [
    'Backupdan tiklash',
    'Восстановить копию',
    'Restore backup',
  ],
  'restoreConfirm': [
    'Joriy ma’lumotlar tanlangan backup bilan almashtiriladi. Davom etilsinmi?',
    'Текущие данные будут заменены выбранной копией. Продолжить?',
    'Replace current data with this backup?',
  ],
  'autoBackup': [
    'Avtomatik lokal backup',
    'Автоматическая локальная копия',
    'Automatic local backup',
  ],
  'privacy': ['Maxfiylik siyosati', 'Конфиденциальность', 'Privacy policy'],
  'help': ['Offline qo‘llanma', 'Офлайн-справка', 'Offline guide'],
  'about': ['Ilova haqida', 'О приложении', 'About'],
  'version': ['Versiya', 'Версия', 'Version'],
  'erase': [
    'Barcha ma’lumotlarni o‘chirish',
    'Удалить все данные',
    'Erase all data',
  ],
  'eraseConfirm': [
    'Barcha lokal profillar va fayllar o‘chiriladi. MIZON deb yozing.',
    'Все локальные профили и файлы будут удалены. Введите MIZON.',
    'All local profiles and files will be deleted. Type MIZON.',
  ],
  'gamification': [
    'Yutuqlar modulini yoqish',
    'Включить достижения',
    'Enable achievements',
  ],
  'challenge': ['Tejash marafoni', 'Марафон накоплений', 'Savings challenge'],
  'food': ['Oziq-ovqat', 'Продукты', 'Food'],
  'transport': ['Transport', 'Транспорт', 'Transport'],
  'homeCategory': ['Uy va kommunal', 'Жильё и услуги', 'Home & utilities'],
  'health': ['Sog‘liq', 'Здоровье', 'Health'],
  'shopping': ['Xaridlar', 'Покупки', 'Shopping'],
  'educationCategory': ['Ta’lim', 'Образование', 'Education'],
  'entertainment': ['Hordiq', 'Развлечения', 'Entertainment'],
  'salary': ['Maosh', 'Зарплата', 'Salary'],
  'business': ['Loyihalar', 'Проекты', 'Projects'],
  'gift': ['Sovg‘alar', 'Подарки', 'Gifts'],
  'other': ['Boshqa', 'Другое', 'Other'],
  'included': [
    'Umumiy balansga qo‘shish',
    'Включать в общий баланс',
    'Include in total balance',
  ],
  'color': ['Rang', 'Цвет', 'Color'],
  'icon': ['Belgi', 'Значок', 'Icon'],
  'essential': ['Zarur xarajat', 'Необходимый расход', 'Essential expense'],
  'parent': ['Asosiy kategoriya', 'Родительская категория', 'Parent category'],
  'merge': ['Birlashtirish', 'Объединить', 'Merge'],
  'keyword': ['Kalit so‘z', 'Ключевое слово', 'Keyword'],
  'rule': ['Shaxsiy qoida', 'Личное правило', 'Personal rule'],
  'thresholds': [
    'Ogohlantirish foizlari',
    'Пороги уведомлений',
    'Alert thresholds',
  ],
  'dashboardSettings': [
    'Bosh sahifani sozlash',
    'Настроить главную',
    'Customize dashboard',
  ],
  'dateFormat': ['Sana formati', 'Формат даты', 'Date format'],
  'numberFormat': ['Raqam formati', 'Формат чисел', 'Number format'],
  'weekStart': ['Hafta boshlanishi', 'Начало недели', 'Week starts on'],
  'monday': ['Dushanba', 'Понедельник', 'Monday'],
  'sunday': ['Yakshanba', 'Воскресенье', 'Sunday'],
  'financialDay': [
    'Moliyaviy oy boshlanadigan kun',
    'Начало финансового месяца',
    'Financial month start day',
  ],
  'more': ['Yana', 'Ещё', 'More'],
  'loadMore': ['Yana yuklash', 'Загрузить ещё', 'Load more'],
  'noNetwork': [
    'Tarmoqsiz. Reklamasiz. Sizning nazoratingizda.',
    'Без сети. Без рекламы. Под вашим контролем.',
    'No network. No ads. Your control.',
  ],
  'split': [
    'Kategoriyalarga taqsimlash',
    'Разделить по категориям',
    'Split by categories',
  ],
  'savedFilters': [
    'Saqlangan filtrlar',
    'Сохранённые фильтры',
    'Saved filters',
  ],
  'min': ['Eng kam', 'Минимум', 'Minimum'],
  'max': ['Eng ko‘p', 'Максимум', 'Maximum'],
  'reconcile': [
    'Balans yaxlitligini tekshirish',
    'Проверить целостность баланса',
    'Verify ledger balance',
  ],
  'checkPassed': [
    'Yaxlitlik tekshiruvi muvaffaqiyatli',
    'Проверка целостности пройдена',
    'Integrity check passed',
  ],
};

String uzCyrillic(String input) {
  final saved = <String>[];
  final protected = [
    'Backup',
    'backup',
    'Snapshot',
    'snapshot',
    'APK',
    'AAB',
    'API',
    'WAL',
    'SHA-256',
    'SHA256',
    'PBKDF2',
    'Dart',
    'Flutter',
    'CVV',
    'Uzcard',
    'Humo',
    'Visa',
    'Mastercard',
    'Your Money. Your Control.',
    'SQLCipher',
    'Keystore',
    'Keychain',
    'Android',
    'Face ID',
    'MIZON',
    'SysOne',
    'Inter',
    'XLSX',
    'CSV',
    'PDF',
    'PIN',
    'SMS',
    'AES-GCM',
    'iOS',
    'UZS',
    'USD',
    'EUR',
    'RUB',
    'QR',
    'AI',
    'SQLite',
    'Excel',
  ];
  var text = input;
  for (final token in protected) {
    text = text.replaceAllMapped(
      RegExp('(?<![A-Za-z])${RegExp.escape(token)}(?![A-Za-z])'),
      (match) {
        final index = saved.length;
        saved.add(token);
        return '\uE000$index\uE001';
      },
    );
  }
  text = text
      .replaceAllMapped(
        RegExp('budjet', caseSensitive: false),
        (m) => m[0]!.startsWith('B') ? 'Byudjet' : 'byudjet',
      )
      .replaceAllMapped(
        RegExp('offline', caseSensitive: false),
        (m) => m[0]!.startsWith('O') ? 'Oflayn' : 'oflayn',
      )
      .replaceAllMapped(
        RegExp('screenshot', caseSensitive: false),
        (m) => m[0]!.startsWith('S') ? 'Skrinshot' : 'skrinshot',
      );
  text = text.replaceAll('ksiya', 'кция').replaceAll('Ksiya', 'Кция');
  const pairs = {
    'O‘': 'Ў',
    'o‘': 'ў',
    'Oʻ': 'Ў',
    'oʻ': 'ў',
    "O'": 'Ў',
    "o'": 'ў',
    'G‘': 'Ғ',
    'g‘': 'ғ',
    'Gʻ': 'Ғ',
    'gʻ': 'ғ',
    "G'": 'Ғ',
    "g'": 'ғ',
    'Ye': 'Е',
    'ye': 'е',
    'YE': 'Е',
    'Yo': 'Ё',
    'yo': 'ё',
    'Yu': 'Ю',
    'yu': 'ю',
    'Ya': 'Я',
    'ya': 'я',
    'Sh': 'Ш',
    'sh': 'ш',
    'Ch': 'Ч',
    'ch': 'ч',
    'ts': 'ц',
    'Ts': 'Ц',
    'ksiya': 'кция',
    'ng': 'нг',
  };
  text = text.replaceAllMapped(
    RegExp(r'(^|[^A-Za-z\u0400-\u04FF])([Ee])'),
    (m) => '${m[1]}${m[2] == 'E' ? 'Э' : 'э'}',
  );
  for (final pair in pairs.entries) {
    text = text.replaceAll(pair.key, pair.value);
  }
  const latin = 'abdefghijklmnopqrstuvxyzABDEFGHIJKLMNOPQRSTUVXYZ';
  const cyril = 'абдефгҳижклмнопқрстувхйзАБДЕФГҲИЖКЛМНОПҚРСТУВХЙЗ';
  text = text.split('').map((c) {
    final i = latin.indexOf(c);
    return i < 0 ? c : cyril[i];
  }).join();
  return text.replaceAllMapped(
    RegExp('\uE000([0-9]+)\uE001'),
    (m) => saved[int.parse(m[1]!)],
  );
}

String textFor(String locale, String key) {
  final label = key == 'home_category'
      ? 'homeCategory'
      : key == 'education_category'
      ? 'educationCategory'
      : key;
  final options = translations[label];
  if (options == null) return key;
  return locale == 'ru'
      ? options[1]
      : locale == 'en'
      ? options[2]
      : locale == 'uz_Cyrl'
      ? uzCyrillic(options[0])
      : options[0];
}

extension MizonStrings on BuildContext {
  String tr(String key) {
    final locale = Localizations.localeOf(this);
    return textFor(
      locale.scriptCode == 'Cyrl' ? 'uz_Cyrl' : locale.languageCode,
      key,
    );
  }

  String categoryText(String key) => tr(
    key == 'home'
        ? 'homeCategory'
        : key == 'education'
        ? 'educationCategory'
        : key,
  );
}
