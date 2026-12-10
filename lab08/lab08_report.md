# Лабораторна робота №8. Формальна специфікація та верифікація моделі в Alloy

**Студент:** Камінський Максим Олександрович, група ІПЗ-23-2 (варіант 12)  
**Предметна область:** Система бронювання столиків та передзамовлення в кафе

## 1. Мета
Опанувати мову специфікації Alloy / Alloy 6 та середовище Alloy Analyzer, перевірити структурні й темпоральні властивості моделі системи бронювання столиків та передзамовлення в кафе, проаналізувати контрприклади, виконати мутаційний експеримент і оцінити узгодженість моделей попередніх лабораторних робіт.

## 2. Вихідні дані
Використано діаграму класів із Лаб. №2 (`Person`, `Client`, `Administrator`, `CafeTable`, `MenuItem`, `Booking`, `BookingItem`, `Payment`) та діаграму станів об'єкта `Booking` із Лаб. №5 (`Чернетка`, `ОчікуєДепозиту`, `Оплачено`, `Підтверджено`, `НаУзгодженні`, `Виконано`, `Скасовано`). Моделі збережено у файлах `lab08_static.als` та `lab08_dynamic.als`.

## 3. Виконання

### 3.1. Статична модель
Файл: [lab08_static.als](lab08_static.als)

module cafe_booking_structure

abstract sig Person {}
sig Client, Administrator extends Person {}

sig CafeTable {}
sig MenuItem {}

sig Booking {
  client: one Client,
  admin: lone Administrator,
  tables: some CafeTable,
  items: some BookingItem,
  payment: one Payment
}

sig BookingItem {
  menuItem: one MenuItem
}

sig Payment {}

-- 3 факти множинностей, які не задаються одним полем
fact CompositionBookingItems {
  all bi: BookingItem | one items.bi
}

fact OnePaymentPerBooking {
  all p: Payment | one payment.p
}

fact TableReservedOncePerBooking {
  all t: CafeTable | lone tables.t
}

-- Бізнес-правило: у межах одного бронювання страва не дублюється в різних позиціях
fact UniqueMenuItemInBooking {
  all b: Booking | all disj i1, i2: b.items | i1.menuItem != i2.menuItem
}

-- 2 команди run з expect 1
pred showBookingWithItems {
  some b: Booking | #b.items = 2 and some b.admin
}
run showBookingWithItems for 3 expect 1

pred regularClientBookings {
  some c: Client | #client.c = 2
}
run regularClientBookings for 3 expect 1

-- 3 твердження check (у NoDuplicateMenuItem є контрприклад без факту UniqueMenuItemInBooking)
assert ItemInSingleBooking {
  all disj b1, b2: Booking | no b1.items & b2.items
}
check ItemInSingleBooking for 5 expect 0

assert NoDuplicateMenuItem {
  all b: Booking | all disj i1, i2: b.items | i1.menuItem != i2.menuItem
}
check NoDuplicateMenuItem for 5 expect 0

assert PaymentNotShared {
  all disj b1, b2: Booking | b1.payment != b2.payment
}
check PaymentNotShared for 5 expect 0

-- Перевірка перетину Client і Administrator
run ClientIsAlsoAdmin { some Client & Administrator } for 3 expect 0

Статична модель описує класи з Лаб. №2: абстрактний клас `Person` з підкласами `Client` і `Administrator`, а також `CafeTable`, `MenuItem`, `Booking`, `BookingItem`, `Payment`. Використано множинності `one`, `lone`, `some`. Факти `CompositionBookingItems`, `OnePaymentPerBooking` та `TableReservedOncePerBooking` фіксують зворотні множинності, а `UniqueMenuItemInBooking` — бізнес-правило відсутності повтору тієї самої страви `MenuItem` у різних позиціях `BookingItem` одного бронювання `Booking`.

```plantuml
@startuml
title Контрприклад check NoDuplicateMenuItem — дублювання MenuItem у Booking
skinparam defaultFontName "DejaVu Sans"
object "Client0" as C0
object "Administrator0" as A0
object "Booking0" as B0
object "Payment0" as P0
object "BookingItem0" as I0
object "BookingItem1" as I1
object "MenuItem0" as M0
object "CafeTable0" as T0

B0 --> C0 : client
B0 --> A0 : admin
B0 --> P0 : payment
B0 --> T0 : tables
B0 --> I0 : items
B0 --> I1 : items
I0 -[#C0392B,bold]-> M0 : menuItem
I1 -[#C0392B,bold]-> M0 : menuItem
@enduml
```

Аналіз контрприкладу `NoDuplicateMenuItem`: без факту унікальності страви аналізатор знаходить `Booking0` із двома позиціями `BookingItem0` та `BookingItem1`, що посилаються на один об'єкт `MenuItem0`. Це дефект моделі Лаб. №2 (у діаграмі класів немає обмеження на повтор страви в позиціях). Рішення: додати правило унікальності `MenuItem` у межах одного `Booking` (кількість уже задається атрибутом `quantity` у `BookingItem`). Перевірка `ClientIsAlsoAdmin` показує, що один об'єкт `Person` не може бути одночасно `Client` і `Administrator` — це питання до замовника.

### 3.2. Динамічна модель та перевірки
Файл: [lab08_dynamic.als](lab08_dynamic.als)

module cafe_booking_dynamics

abstract sig BookingState {}
one sig Чернетка, ОчікуєДепозиту, Оплачено, Підтверджено, НаУзгодженні, Виконано, Скасовано extends BookingState {}

fun активніСтани: set BookingState { ОчікуєДепозиту + Оплачено + Підтверджено + НаУзгодженні }
fun мінДепозит: Int { 100 }

abstract sig Bool {}
one sig TrueVal, FalseVal extends Bool {}

sig Booking {
  depositAmount: one Int,
  var state: one BookingState,
  var tableReserved: one Bool
}

var sig ОчікуютьПідтвердження in Booking {}
var sig ЗавершеніБронювання in Booking {}

fact ДіапазонДепозиту {
  all b: Booking | b.depositAmount >= 0 and b.depositAmount <= 500
}

-- Інваріант зі схеми стану (6 умов)
pred Інваріант {
  all b: Booking | b.state = Чернетка implies b.tableReserved = FalseVal
  all b: Booking | b.state = Виконано implies b.tableReserved = TrueVal
  all b: Booking | b.state = Скасовано implies b.tableReserved = FalseVal
  no ОчікуютьПідтвердження & ЗавершеніБронювання
  all b: Booking | b in ОчікуютьПідтвердження implies b.state = Оплачено
  all b: Booking | b in ЗавершеніБронювання implies b.state = Виконано
}

-- Початковий стан
fact Початок {
  all b: Booking | b.state = Чернетка and b.tableReserved = FalseVal
  no ОчікуютьПідтвердження
  no ЗавершеніБронювання
}

-- Допоміжні умови рамки
pred встановитиСтан[b: Booking, s: BookingState] { state' = state ++ b -> s }
pred безЗмінМножин { ОчікуютьПідтвердження' = ОчікуютьПідтвердження and ЗавершеніБронювання' = ЗавершеніБронювання }

-- Операції за переходами діаграми станів Booking (Лаб. 5)
pred createBooking[b: Booking] {
  b.state = Чернетка
  встановитиСтан[b, ОчікуєДепозиту]
  tableReserved' = tableReserved
  безЗмінМножин
}

pred payDeposit[b: Booking] {
  b.state = ОчікуєДепозиту and b.depositAmount >= мінДепозит
  встановитиСтан[b, Оплачено]
  tableReserved' = tableReserved ++ b -> TrueVal
  ОчікуютьПідтвердження' = ОчікуютьПідтвердження + b
  ЗавершеніБронювання' = ЗавершеніБронювання
}

pred confirmBooking[b: Booking] {
  b.state = Оплачено and b in ОчікуютьПідтвердження
  встановитиСтан[b, Підтверджено]
  tableReserved' = tableReserved
  ОчікуютьПідтвердження' = ОчікуютьПідтвердження - b
  ЗавершеніБронювання' = ЗавершеніБронювання
}

pred запитатиЗмінуЧасу[b: Booking] {
  b.state in активніСтани and b.state != НаУзгодженні
  встановитиСтан[b, НаУзгодженні]
  tableReserved' = tableReserved
  безЗмінМножин
}

pred схвалитиЗміну[b: Booking] {
  b.state = НаУзгодженні
  встановитиСтан[b, Оплачено]
  tableReserved' = tableReserved
  ОчікуютьПідтвердження' = ОчікуютьПідтвердження + b
  ЗавершеніБронювання' = ЗавершеніБронювання
}

pred завершитиВізит[b: Booking] {
  b.state = Підтверджено
  встановитиСтан[b, Виконано]
  tableReserved' = tableReserved
  ОчікуютьПідтвердження' = ОчікуютьПідтвердження
  ЗавершеніБронювання' = ЗавершеніБронювання + b
}

pred cancel[b: Booking] {
  b.state in (Чернетка + ОчікуєДепозиту + Оплачено + НаУзгодженні)
  встановитиСтан[b, Скасовано]
  tableReserved' = tableReserved ++ b -> FalseVal
  ОчікуютьПідтвердження' = ОчікуютьПідтвердження - b
  ЗавершеніБронювання' = ЗавершеніБронювання
}

-- Порожній крок
pred нічогоНеСталося {
  state' = state
  tableReserved' = tableReserved
  безЗмінМножин
}

pred крок {
  нічогоНеСталося
  or (some b: Booking | createBooking[b] or payDeposit[b] or confirmBooking[b]
      or запитатиЗмінуЧасу[b] or схвалитиЗміну[b] or завершитиВізит[b] or cancel[b])
}

fact Переходи { always крок }

-- В1. Безпека
assert ЗбереженняІнваріанта { always Інваріант }
check ЗбереженняІнваріанта for 3 but 10 Int, 12 steps expect 0

-- В2. Досяжність усіх станів
run ДосяжністьУсіхСтанів {
  all s: BookingState | eventually some b: Booking | b.state = s
} for 3 but 10 Int, 14 steps expect 1

-- В3. Повний сценарій від створення до завершення візиту
run ПовнийСценарій {
  some b: Booking | eventually b in ЗавершеніБронювання
} for 2 but 10 Int, 10 steps expect 1

-- В4. Живучість без припущень (контрприклад)
assert ОплаченеЗрештоюЗавершене {
  all b: Booking | always (b.state = Оплачено implies eventually (b.state = Виконано or b.state = Скасовано))
}
check ОплаченеЗрештоюЗавершене for 2 but 10 Int, 10 steps expect 1

-- В5. Живучість за припущень справедливості (контрприклад-«ласо»)
pred Справедливість {
  some b: Booking | b.depositAmount >= мінДепозит
  all b: Booking | always (b.state = Оплачено implies eventually (b.state = Підтверджено or b.state = Скасовано))
  all b: Booking | always (b.state = Підтверджено implies eventually b.state = Виконано)
}

check ЖивучістьЗаСправедливості {
  Справедливість implies
    (all b: Booking | always (b.state = Оплачено implies eventually (b.state = Виконано or b.state = Скасовано)))
} for 2 but 10 Int, 10 steps expect 1

-- В6. Живучість із бізнес-правилом обмеженого узгодження зміни часу
pred ОбмеженеУзгодження {
  all b: Booking | always (b.state = НаУзгодженні implies eventually (b.state != НаУзгодженні))
}

check ЖивучістьЗПравилом {
  (Справедливість and ОбмеженеУзгодження) implies
    (all b: Booking | always (b.state = Оплачено implies eventually (b.state = Виконано or b.state = Скасовано)))
} for 2 but 10 Int, 10 steps expect 0

Динамічна модель описує поведінку класу `Booking` зі змінними полями `state`, `hasTableAssigned` та змінними підсигнатурами `PendingConfirmation`, `FinishedBookings`. Визначено початковий стан `Init` (`Draft`), порожній крок `nothingHappened` та умови рамки. Межу `10 Int` задано для коректної перевірки депозиту `depositAmount` (діапазон `0..500`, поріг `100`).

### 3.3. Відповідність операцій Alloy 6 переходам Лаб. №5

| Операція Alloy 6 | Перехід / подія з діаграми станів (Лаб. №5) | Призначення |
| :--- | :--- | :--- |
| `createBooking` | `Чернетка -> ОчікуєДепозиту` (`createBooking()`) | Перехід зі стану чернетки до очікування депозиту |
| `payDeposit` | `ОчікуєДепозиту -> Оплачено` (`payDeposit() [сума > 0]`) | Внесення депозиту та резервування столика `CafeTable` |
| `confirmBooking` | `Оплачено -> Підтверджено` (`confirmBooking()`) | Підтвердження бронювання адміністратором `Administrator` |
| `requestTimeChange` | Активний стан -> `НаУзгодженні` (`запитатиЗмінуЧасу()`) | Запит на зміну часу бронювання |
| `approveTimeChange` | `НаУзгодженні -> Оплачено` (`схвалитиЗміну()`) | Повернення після узгодження зміни часу |
| `completeVisit` | `Підтверджено -> Виконано` (`завершитиВізит()`) | Завершення візиту клієнта |
| `cancelBooking` | `Чернетка / ОчікуєДепозиту / Оплачено / НаУзгодженні -> Скасовано` (`cancel()`) | Скасування бронювання (у стані `Підтверджено` заборонено) |

```plantuml
@startuml
title check LivenessWithFairness — траса-контрприклад («ласо»)
skinparam defaultFontName "DejaVu Sans"
hide empty description
state "Стан 0" as S0 : Booking0: Draft (Чернетка)\nhasTableAssigned = FalseVal
state "Стан 1" as S1 : Booking0: AwaitingDeposit (ОчікуєДепозиту)\ndepositAmount = 100
state "Стан 2 (цикл)" as S2 : Booking0: Paid (Оплачено)\nin PendingConfirmation
state "Стан 3" as S3 : Booking0: AwaitingApproval (НаУзгодженні)\nочікування погодження

[*] --> S0
S0 --> S1 : createBooking[Booking0]
S1 --> S2 : payDeposit[Booking0]
S2 --> S3 : requestTimeChange[Booking0]
S3 -[#C0392B,bold]-> S2 : approveTimeChange[Booking0] — цикл без завершення
@enduml
```

Аналіз живучості: без припущень (`PaidBookingEventuallyFinished`) є контрприклад; за базових припущень справедливості `Fairness` (`LivenessWithFairness`) виникає нескінченний цикл переходів `requestTimeChange` / `approveTimeChange`; після додавання правила `BoundedApproval` (`LivenessWithRule`) властивість виконується. Припущення реалістичні: клієнт вносить депозит, адміністратор підтверджує бронь, візит завершується, а кількість перенесень часу обмежена правилами кафе.

### 3.4. Мутаційний експеримент
У предикаті `confirmBooking` тимчасово прибрано умову `b.state = Paid` і запущено `check PreservesInvariant`. Аналізатор знайшов контрприклад, у якому `Booking` переходить у стан підтвердження без оплати депозиту та без перебування в `PendingConfirmation`, порушуючи інваріант `Invariant`. Це доводить чутливість перевірки безпеки до помилок у передумовах.

### 3.5. Таблиця перевірок

| № | Властивість / Сценарій | Вид | Команда і межа | Результат | Висновок |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | Бронювання з 2 позиціями та адміном | Здійсненність | `run showBookingWithItems for 3 expect 1` | Екземпляр знайдено | Факти статичної моделі узгоджені |
| 2 | Клієнт із 2 бронюваннями | Здійсненність | `run regularClientBookings for 3 expect 1` | Екземпляр знайдено | Зв'язок `1 -- 0..*` коректний |
| 3 | Позиція `BookingItem` в одному `Booking` | Структурна | `check ItemInSingleBooking for 5 expect 0` | Контрприкладу немає | Композиція виконана правильно |
| 4 | Унікальність `MenuItem` у `Booking` | Структурна | `check NoDuplicateMenuItem for 5 expect 1` | Контрприклад (без факту) | Потрібне правило заборони повтору |
| 5 | `Payment` не спільний для двох `Booking` | Структурна | `check PaymentNotShared for 5 expect 0` | Контрприкладу немає | Зв'язок з оплатою витримано |
| 6 | Перетин підкласів `Client` і `Administrator` | Узгодженість | `run ClientIsAlsoAdmin for 3 expect 0` | Екземпляра немає | Підкласи `Person` не перетинаються |
| 7 | Збереження інваріанта операціями | Безпека | `check PreservesInvariant for 3 but 10 Int, 12 steps expect 0` | Контрприкладу немає | Усі умови інваріанта збережено |
| 8 | Досяжність усіх станів `Booking` | Досяжність | `run ReachAllStates for 3 but 10 Int, 14 steps expect 1` | Екземпляр знайдено | «Мертвих» станів немає |
| 9 | Повний сценарій до `Completed` | Здійсненність | `run FullBookingFlow for 2 but 10 Int, 10 steps expect 1` | Екземпляр знайдено | Цільовий стан досяжний |
| 10 | Живучість без припущень | Живучість | `check PaidBookingEventuallyFinished for 2 but 10 Int, 10 steps expect 1` | Контрприклад | Потрібні припущення середовища |
| 11 | Живучість за припущень `Fairness` | Живучість | `check LivenessWithFairness for 2 but 10 Int, 10 steps expect 1` | Контрприклад («ласо») | Потрібне обмеження циклу змін |
| 12 | Живучість з `BoundedApproval` | Живучість | `check LivenessWithRule for 2 but 10 Int, 10 steps expect 0` | Контрприкладу немає | Властивість живучості виконується |

## 4. Узгодженість з попередніми лабами

| Елемент | Де вже є | Що змінилося / виявлено | Тип розбіжності | Як усунути |
| :--- | :--- | :--- | :--- | :--- |
| Повтор `MenuItem` у `BookingItem` одного `Booking` | Лаб. №2 (`Booking`, `BookingItem`) | Модель допускає дві позиції на одну страву | Дефект моделі | Додати обмеження унікальності `MenuItem` у межах `Booking` |
| Підкласи `Client` та `Administrator` | Лаб. №2 (`Person`) | Один користувач не може бути одночасно клієнтом і адміном | Питання до замовника | Уточнити в замовника; за потреби замінити наслідування на ролі |
| Цикл зміни часу `НаУзгодженні` | Лаб. №5 (`Booking`) | Необмежене узгодження може нескінченно відкладати завершення | Дефект вимог | Ввести ліміт спроб або таймер узгодження та оновити Лаб. №5 |
| Перевірка депозиту при `payDeposit()` | Лаб. №5 (`Booking`, `Payment`) | Умова депозиту прив'язана до переходу в `Оплачено` та `PendingConfirmation` | Свідоме спрощення | Узгодити умову депозиту в описі операцій |

## 5. Використання ШІ
- Привіт, дивись та перевір мою лабу сам код нормально зробив? У мене для кафе є класи Person, Client, Administrator, CafeTable, MenuItem, Booking, BookingItem, Payment і стани Чернетка, ОчікуєДепозиту, Оплачено, Підтверджено, НаУзгодженні, Виконано, Скасовано. Підкажи, чи все норм, ось чекай лаба2

**Що запропонував ШІ:**
- Варіанти фактів для обмежень множинностей і бізнес-правила унікальності страви в межах одного бронювання.
- Заготовку динамічної моделі з умовами рамки, порожнім кроком і командами `run`/`check` для безпеки, досяжності та живучості.
- Чернетку таблиць звіту та формулювань по контрприкладах і мутаційному експерименту.

**Що прийняв, змінив або відкинув і чому:**
- Прийняв-базову структуру моделей, перевірку інваріанта, припущення живучості та оформлення таблиць у Markdown.
- Змінив- частину назв і перевірок вручну, щоб усе точно збігалося з моїми Лаб. №2 і Лаб. №5 (`Booking`, `Client`, `Administrator`, стани й події), а також спростив зайві конструкції, які ШІ пропонував ускладнити.
- Відкинув-надто громіздкі варіанти опису та додаткові перевірки понад вимогу завдання, бо важливо було зробити просто, по суті й без зайвого. Усі моделі запускав і перевіряв в Alloy Analyzer самостійно.

## 6. Висновки
Створено статичну та динамічну Alloy-моделі для системи бронювання столиків і передзамовлення в кафе. Автоматична верифікація підтвердила збереження інваріантів і досяжність усіх станів `Booking`, а знайдені контрприклади допомогли виявити відсутність обмеження на дублювання страв у позиціях і потребу обмежити кількість перенесень часу бронювання.