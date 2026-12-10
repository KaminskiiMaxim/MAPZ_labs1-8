# Лабораторна робота №7. Формальна специфікація фрагмента системи (Z-нотація та VDM)

**Студент:** Камінський Максим Олександрович, група ІПЗ-23-2 (варіант 12)  
**Предметна область:** Система бронювання столиків та передзамовлення в кафе

## 1. Мета

Навчитися описувати критичну логіку системи формально (у Z-нотації та VDM-SL), задавати інваріанти стану й умови виконання операцій, перевіряти їх на суперечності та узгоджувати з попередніми UML-моделями.

## 2. Вихідні дані

Використано сутності та зв'язки з діаграми класів (`CafeTable`, `Booking`, `Payment`, Лаб. №2), стани бронювання з діаграми станів (Лаб. №5) та сценарії бронювання і скасування (Лаб. №6).

Обраний фрагмент — **бронювання столика та внесення депозиту**. Він критичний, бо помилка тут одразу дає серйозний збій: два замовлення на один стіл, посадка гостей за замалий стіл або підтвердження броні без оплати депозиту.

## 3. Виконання

### 3.1. Бізнес-правила та неоднозначності

| № | Бізнес-правило | Джерело |
| :--- | :--- | :--- |
| П1 | Один столик одночасно може бути закріплений максимум за одним активним бронюванням | Асоціація `Booking` — `CafeTable` (Лаб. №2) |
| П2 | Бронювання має закріплений стіл тоді й лише тоді, коли перебуває в активному стані (`awaiting_deposit`, `paid`, `confirmed`, `rescheduling`) | Діаграма станів `Booking` (Лаб. №5) |
| П3 | Кількість гостей не може перевищувати кількість місць за вибраним столиком | Поля `CafeTable.seats` та `Booking.guestsCount` (Лаб. №2) |
| П4 | Внести депозит можна лише зі статусу `awaiting_deposit`, сума має бути не менше `200` | Перехід `payDeposit()` та `Payment` (Лаб. №2, №5) |
| П5 | Завершене бронювання (`completed`) не може бути в активних або тримати стіл | Діаграма станів та сценарії (Лаб. №5, №6) |

| № | Неоднозначність | Чому виявили при формалізації | Прийняте рішення |
| :--- | :--- | :--- | :--- |
| Н1 | Чи бронюється стіл уже на етапі `draft` | У діаграмі станів перехід у `awaiting_deposit` є, але момент фіксації столу не уточнено | Закріплюємо стіл в операції `ReserveTable` при переході в `awaiting_deposit` |
| Н2 | Які межі для депозиту та місць за столом | У класах типи без числових обмежень | Ввели константу `min_deposit = 200` і тип `Seats` (`1..20`) |
| Н3 | Що повертати при зайнятому чи замалому столі | У сценарії описано лише успішний шлях | Додали повну операцію `ReserveTableFull` з кодами помилок |

### 3.2. Z-специфікація

Файл: [`lab07_spec_z.txt`](lab07_spec_z.txt)

Лабораторна робота №7. Формальна специфікація (Z-нотація):
бронювання столиків та передзамовлення в кафе (варіант 12).

[TABLE_ID, BOOKING_ID]

BOOKING_STATE ::= draft | awaiting_deposit | paid | confirmed | completed | rescheduling | cancelled

active_states == {awaiting_deposit, paid, confirmed, rescheduling}

│ min_deposit : ℕ
├──────────────────
│ min_deposit = 200

┌─ CafeBookingSystem ─────────────────────────────────────────────────
│ table_seats     : TABLE_ID ⇸ ℕ1
│ table_booking   : TABLE_ID ⇸ BOOKING_ID
│ booking_state   : BOOKING_ID ⇸ BOOKING_STATE
│ booking_guests  : BOOKING_ID ⇸ ℕ1
│ deposit_paid    : BOOKING_ID ⇸ ℕ
│ completed_ids   : ℙ BOOKING_ID
├─────────────────────────────────────────────────────────────────────
│ dom table_booking ⊆ dom table_seats
│ ran table_booking ⊆ dom booking_state
│ dom booking_guests = dom booking_state
│ dom deposit_paid ⊆ dom booking_state
│ ∀ b : dom booking_state • b ∈ ran table_booking ⇔ booking_state b ∈ active_states
│ ∀ t : dom table_booking • booking_guests (table_booking t) ≤ table_seats t
│ completed_ids ∩ (dom booking_state ∪ ran table_booking) = ∅
└─────────────────────────────────────────────────────────────────────

┌─ InitCafeBookingSystem ─────────────────────────────────────────────
│ CafeBookingSystem'
├─────────────────────────────────────────────────────────────────────
│ table_seats' = ∅ ∧ table_booking' = ∅ ∧ booking_state' = ∅
│ booking_guests' = ∅ ∧ deposit_paid' = ∅ ∧ completed_ids' = ∅
└─────────────────────────────────────────────────────────────────────

┌─ ReserveTable ──────────────────────────────────────────────────────
│ ΔCafeBookingSystem
│ t? : TABLE_ID
│ b? : BOOKING_ID
│ g? : ℕ1
├─────────────────────────────────────────────────────────────────────
│ t? ∈ dom table_seats
│ t? ∉ dom table_booking
│ b? ∈ dom booking_state
│ b? ∉ ran table_booking
│ booking_state b? = draft
│ g? ≤ table_seats t?
│ table_booking' = table_booking ∪ {t? ↦ b?}
│ booking_state' = booking_state ⊕ {b? ↦ awaiting_deposit}
│ booking_guests' = booking_guests ⊕ {b? ↦ g?}
│ table_seats' = table_seats ∧ deposit_paid' = deposit_paid ∧ completed_ids' = completed_ids
└─────────────────────────────────────────────────────────────────────

┌─ PayDeposit ────────────────────────────────────────────────────────
│ ΔCafeBookingSystem
│ b? : BOOKING_ID
│ amt? : ℕ1
├─────────────────────────────────────────────────────────────────────
│ b? ∈ dom booking_state
│ booking_state b? = awaiting_deposit
│ amt? ≥ min_deposit
│ deposit_paid' = deposit_paid ⊕ {b? ↦ amt?}
│ booking_state' = booking_state ⊕ {b? ↦ paid}
│ table_seats' = table_seats ∧ table_booking' = table_booking
│ booking_guests' = booking_guests ∧ completed_ids' = completed_ids
└─────────────────────────────────────────────────────────────────────

┌─ ConfirmBooking ────────────────────────────────────────────────────
│ ΔCafeBookingSystem
│ b? : BOOKING_ID
├─────────────────────────────────────────────────────────────────────
│ b? ∈ dom booking_state
│ booking_state b? = paid
│ b? ∈ dom deposit_paid
│ deposit_paid b? ≥ min_deposit
│ booking_state' = booking_state ⊕ {b? ↦ confirmed}
│ table_seats' = table_seats ∧ table_booking' = table_booking
│ booking_guests' = booking_guests ∧ deposit_paid' = deposit_paid
│ completed_ids' = completed_ids
└─────────────────────────────────────────────────────────────────────

┌─ GetFreeTables ─────────────────────────────────────────────────────
│ ΞCafeBookingSystem
│ g? : ℕ1
│ free_tables! : ℙ TABLE_ID
├─────────────────────────────────────────────────────────────────────
│ free_tables! = { t : dom table_seats | t ∉ dom table_booking ∧ table_seats t ≥ g? }
└─────────────────────────────────────────────────────────────────────

OP_RESULT ::= ok | table_busy | wrong_state | not_enough_seats

┌─ ReserveTableOk ────────────────────────────────────────────────────
│ ReserveTable
│ res! : OP_RESULT
├─────────────────────────────────────────────────────────────────────
│ res! = ok
└─────────────────────────────────────────────────────────────────────

┌─ ErrTableBusy ──────────────────────────────────────────────────────
│ ΞCafeBookingSystem
│ t? : TABLE_ID
│ b? : BOOKING_ID
│ g? : ℕ1
│ res! : OP_RESULT
├─────────────────────────────────────────────────────────────────────
│ t? ∈ dom table_booking
│ res! = table_busy
└─────────────────────────────────────────────────────────────────────

┌─ ErrNotEnoughSeats ─────────────────────────────────────────────────
│ ΞCafeBookingSystem
│ t? : TABLE_ID
│ b? : BOOKING_ID
│ g? : ℕ1
│ res! : OP_RESULT
├─────────────────────────────────────────────────────────────────────
│ t? ∈ dom table_seats
│ g? > table_seats t?
│ res! = not_enough_seats
└─────────────────────────────────────────────────────────────────────

┌─ ErrWrongState ─────────────────────────────────────────────────────
│ ΞCafeBookingSystem
│ t? : TABLE_ID
│ b? : BOOKING_ID
│ g? : ℕ1
│ res! : OP_RESULT
├─────────────────────────────────────────────────────────────────────
│ b? ∈ dom booking_state
│ booking_state b? ≠ draft
│ res! = wrong_state
└─────────────────────────────────────────────────────────────────────

ReserveTableFull ≙ ReserveTableOk ∨ ErrTableBusy ∨ ErrNotEnoughSeats ∨ ErrWrongState


Пояснення рішень:
- Базові типи `[TABLE_ID, BOOKING_ID]` і перелік `BOOKING_STATE` відповідають сутностям і станам попередніх лаб.
- Константа `min_deposit = 200` задає мінімальний депозит.
- У схемі стану `CafeBookingSystem` 6 змінних і 7 умов інваріанта (серед них міжсутнісний зв'язок кількості гостей і місць за столом).
- Правило П1 виражено структурою — частковою ін'єкцією `table_booking : TABLE_ID ⤔ BOOKING_ID` (один столик — одне бронювання).
- Додано `InitCafeBookingSystem`, операції зі зміною стану (`ReserveTable`, `PayDeposit`, `ConfirmBooking`), запит без зміни стану (`GetFreeTables`) і повну операцію `ReserveTableFull` з помилками `table_busy` та `not_enough_seats`.

### 3.3. VDM-SL специфікація

Файл: [`lab07_spec.vdmsl`](lab07_spec.vdmsl)

module CafeBookingSpec

values
  MIN_DEPOSIT : nat = 200;

types
  TableId = token;
  BookingId = token;

  BookingState = <Draft> | <AwaitingDeposit> | <Paid> | <Confirmed>
               | <Completed> | <Rescheduling> | <Cancelled>;

  Seats = nat1
    inv s == s >= 1 and s <= 20;

state CafeBookingState of
  tableSeats    : map TableId to Seats
  tableBooking  : inmap TableId to BookingId
  bookingState  : map BookingId to BookingState
  bookingGuests : map BookingId to nat1
  depositPaid   : map BookingId to nat
  completedIds  : set of BookingId
inv mk_CafeBookingState(ts, tb, bs, bg, dp, cid) ==
  dom tb subset dom ts
  and rng tb subset dom bs
  and dom bg = dom bs
  and dom dp subset dom bs
  and (forall b in set dom bs &
        (b in set rng tb <=> bs(b) in set {<AwaitingDeposit>, <Paid>, <Confirmed>, <Rescheduling>}))
  and (forall t in set dom tb & bg(tb(t)) <= ts(t))
  and cid inter (dom bs union rng tb) = {}
init s ==
  s = mk_CafeBookingState({|->}, {|->}, {|->}, {|->}, {|->}, {})
end

functions
  -- Явна функція: вільні столики, які вміщують потрібну кількість гостей
  freeTables : map TableId to Seats * set of TableId * nat1 -> set of TableId
  freeTables(ts, busy, guests) ==
    { t | t in set dom ts & t not in set busy and ts(t) >= guests };

  -- Неявна функція: вибір столика з мінімально достатньою кількістю місць
  pickBestTable(candidates : set of TableId, ts : map TableId to Seats) tid : TableId
  pre candidates <> {} and candidates subset dom ts
  post tid in set candidates and forall t in set candidates & ts(tid) <= ts(t);

operations
  ReserveTable : TableId * BookingId * nat1 ==> ()
  ReserveTable(t, b, guests) ==
    atomic (
      tableBooking := tableBooking munion {t |-> b};
      bookingState := bookingState ++ {b |-> <AwaitingDeposit>};
      bookingGuests := bookingGuests ++ {b |-> guests}
    )
  pre t in set dom tableSeats
      and t not in set dom tableBooking
      and b in set dom bookingState
      and b not in set rng tableBooking
      and bookingState(b) = <Draft>
      and guests <= tableSeats(t)
  post tableBooking = tableBooking~ munion {t |-> b}
       and bookingState = bookingState~ ++ {b |-> <AwaitingDeposit>}
       and bookingGuests = bookingGuests~ ++ {b |-> guests};

  PayDeposit : BookingId * nat1 ==> ()
  PayDeposit(b, amt) ==
    atomic (
      depositPaid := depositPaid ++ {b |-> amt};
      bookingState := bookingState ++ {b |-> <Paid>}
    )
  pre b in set dom bookingState
      and bookingState(b) = <AwaitingDeposit>
      and amt >= MIN_DEPOSIT
  post depositPaid = depositPaid~ ++ {b |-> amt}
       and bookingState = bookingState~ ++ {b |-> <Paid>};

end CafeBookingSpec

Пояснення рішень:
- Тип `Seats` має інваріант `1 <= s <= 20`.
- У стані `CafeBookingState` використано `inmap` для `tableBooking`, задано `inv` та початковий стан `init`.
- Явна функція `freeTables` повертає вільні столики під кількість гостей, неявна `pickBestTable` вибирає столик із найменшим запасом місць.
- Операції `ReserveTable` і `PayDeposit` мають `pre`, `post` і `atomic`, щоб оновлення кількох змінних відбувалося без проміжного порушення інваріанта.

### 3.4. Обов'язки доведення (неформально)

- **Початковий стан (`InitCafeBookingSystem`):** усі множини й відображення порожні (`∅`), тому включення, перетини й квантори виконуються. Інваріант істинний.
- **Збереження інваріанта в `ReserveTable`:** за передумови `t? ∉ dom table_booking` додавання `{t? ↦ b?}` зберігає ін'єктивність. Статус переходить у `awaiting_deposit` (входить в `active_states`), а `g? ≤ table_seats t?` гарантує коректність кількості гостей.
- **Збереження інваріанта в `PayDeposit`:** змінюються лише `deposit_paid` і статус `awaiting_deposit -> paid` (обидва в `active_states`), зв'язки зі столиками та гостями не змінюються. Інваріант зберігається.
- **Необхідність умов передумови `ReserveTable`:**
  - `t? ∈ dom table_seats` — столик існує в системі;
  - `t? ∉ dom table_booking` — не затирає чуже активне бронювання (П1);
  - `booking_state b? = draft` — бронювати стіл можна тільки зі статусу чернетки;
  - `g? ≤ table_seats t?` — гостей не більше, ніж місць за столом (П3).

## 4. Узгодженість з попередніми лабами

| Елемент | Де вже є | Що змінилося / уточнено |
| :--- | :--- | :--- |
| `CafeTable` (`seats`) | Лаб. №2 (`lab02_classes.puml`) | Додано явні межі місць `1..20` та перевірку місткості при бронюванні |
| `Booking` (`guestsCount`, `status`) | Лаб. №2, Лаб. №5 (`lab05_order_state.puml`) | Складений стан активного бронювання розгорнуто в плоский перелік станів |
| `Payment` (`amount`, `payDeposit()`) | Лаб. №2, Лаб. №5 | Додано мінімальний поріг депозиту `min_deposit = 200` |
| Сценарій створення/скасування | Лаб. №6 | Додано перевірку зайнятості столика та помилки `table_busy` / `not_enough_seats` |

| Правило | Z-нотація | VDM-SL | Елемент UML-моделі |
| :--- | :--- | :--- | :--- |
| П1 | `table_booking : TABLE_ID ⤔ BOOKING_ID` | `tableBooking : inmap TableId to BookingId` | Асоціація `Booking` — `CafeTable` (Лаб. №2) |
| П2 | `b ∈ ran table_booking ⇔ booking_state b ∈ active_states` | `inv` у `CafeBookingState` | Стани `Booking` (Лаб. №5) |
| П3 | `g? ≤ table_seats t?` | `guests <= tableSeats(t)` | `CafeTable.seats`, `Booking.guestsCount` (Лаб. №2) |
| П4 | Передумова `PayDeposit` (`amt? ≥ min_deposit`) | `pre` у `PayDeposit` | `Payment.payDeposit()` (Лаб. №2, №5) |
| П5 | `completed_ids ∩ (dom booking_state ∪ ran table_booking) = ∅` | `cid inter ... = {}` | Стани `Booking` (Лаб. №5) |

## 5. Використання ШІ
Привіт, дивись та перевір мою лабб сам код нормально зробив?

У Z-коді в ReserveTable: у тебе b? ∈ dom booking_state і booking_state b? = draft, але в table_booking' = table_booking ∪ {t? ↦ b?} — якщо b? уже був прив'язаний до якогось столу (хоча при draft не повинен), краще для надійності тримати b? ∉ ran table_booking або явно спиратися на інваріант. Ще в PayDeposit варто додати b? ∉ dom deposit_paid або перезапис через ⊕ (у тебе ⊕, це норм).

У VDM-SL в ReserveTable: стоїть tableBooking munion {t |-> b} — за умовою t not in set dom tableBooking це норм, але для повної чистоти інваріанта в pre добре ще перевіряти b in set dom bookingState і bookingState(b) = <Draft>.

У ReserveTableFull (Z): якщо t? уже зайнятий (t? ∈ dom table_booking), в ErrTableBusy у тебе ΞCafeBookingSystem, тобто стан не змінюється, але g? і b? у схему ReserveTableFull входять, і всі гілки за типами сходяться.

То допоможи мені виправити це
## 6. Висновки
Формальний опис у Z та VDM-SL допоміг чітко розділити інваріанти системи й умови конкретних операцій, а також виявити нечіткі місця щодо моменту бронювання столика, мінімального депозиту та місткості столу.