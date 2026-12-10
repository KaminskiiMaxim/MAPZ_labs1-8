# Лабораторна робота №6. Діаграми послідовності для ключових сценаріїв системи
**Студент:** Камінський Максим Олександрович, група ІПЗ-23-2  
**Предметна область:** Варіант 12 — система бронювання столиків та передзамовлення в кафе  

## 1. Мета
Побудувати діаграми послідовності UML для двох ключових сценаріїв системи (оформлення та скасування бронювання), застосувати комбіновані фрагменти (`alt`, `opt`, `loop`, `par`), `ref` і перевірити узгодженість із діаграмою класів (Лаб. №2) та діаграмою станів (Лаб. №5).

## 2. Вихідні дані
Використано класи та методи з Лаб. №2 (`Client`, `Administrator`, `CafeTable`, `Booking`, `Payment`) і життєвий цикл об'єкта `Booking` з Лаб. №5.

**Сценарій 1 (`lab06_seq_booking.puml`) — оформлення бронювання з депозитом:** учасники `Client`, `BookingService`, `CafeTable`, тимчасовий об'єкт `BookingAttempt`, `Payment`; фрагменти `alt`, `loop`, `opt`, `par`.
**Сценарій 2 (`lab06_seq_cancel.puml`) — скасування бронювання клієнтом:** учасники `Client`, `BookingService`, `Booking`, `Payment`, `Administrator`; фрагменти `alt`, `opt`, `ref`.

## 3. Виконання

### 3.1. Сценарій 1: Оформлення бронювання та внесення депозиту
Файл: [lab06_seq_booking.puml](lab06_seq_booking.puml)

@startuml
title Сценарій 1
skinparam sequenceMessageAlign center

actor "Client" as Client
participant "BookingService" as BookingSvc
participant "CafeTable" as Table
participant "BookingAttempt" as Attempt
participant "Payment" as Pay

Client -> BookingSvc : createBooking(tableId, guestsCount)
activate Client
activate BookingSvc
BookingSvc -> Table : isAvailable(dateTime)
activate Table
Table --> BookingSvc : available
deactivate Table

alt столик вільний
  BookingSvc -> Table : reserve(bookingId)
  activate Table
  Table --> BookingSvc : reserved
  deactivate Table

  create Attempt
  BookingSvc -> Attempt : <<create>>(tableId, guestsCount)
  activate Attempt
  BookingSvc -> BookingSvc : calculateTotal()

  loop поки оплата не пройшла (спроба <= 3)
    Client -> Pay : payDeposit()
    activate Pay
    Pay --> BookingSvc : paidStatus
    deactivate Pay
  end

  opt депозит оплачено
    par
      BookingSvc ->> Client : sendConfirmation()
    else
      BookingSvc ->> Table : lockSlot()
    end
  end

  BookingSvc -> Attempt : <<destroy>>
  destroy Attempt
  BookingSvc --> Client : bookingCreated
else столик зайнятий
  BookingSvc --> Client : tableUnavailable
end

deactivate BookingSvc
deactivate Client
@enduml

![Сценарій 1: Оформлення бронювання](screens/screean1lab6.png)

### 3.2. Сценарій 2: Скасування бронювання клієнтом
Файл: [lab06_seq_cancel.puml] (lab06_seq_cancel.puml)

@startuml
title Сценарій 2
skinparam sequenceMessageAlign center

actor "Client" as Client
participant "BookingService" as BookingSvc
participant "Booking" as Booking
participant "Payment" as Pay
participant "Administrator" as Admin

Client -> BookingSvc : cancelBooking(bookingId)
activate Client
activate BookingSvc
BookingSvc -> Booking : getStatus()
activate Booking
Booking --> BookingSvc : status
deactivate Booking

alt статус дозволяє скасування (не Confirmed / не Completed)
  BookingSvc -> Booking : cancel()
  activate Booking
  Booking --> BookingSvc : cancelled
  deactivate Booking

  opt оплачено депозит
    BookingSvc -> Pay : refund()
    activate Pay
    Pay --> BookingSvc : refunded
    deactivate Pay
  end

  ref over BookingSvc, Admin : notifyAdministrator(bookingId)
  BookingSvc --> Client : bookingCancelled
else бронювання вже підтверджено або завершено
  BookingSvc --> Client : cancelDenied
end

deactivate BookingSvc
deactivate Client
@enduml

![Сценарій 2: Скасування бронювання](screens/screean2lab6.png)

## 4. Узгодженість з попередніми лабами

| Елемент | Де вже є | Що змінилося / висновок |
| :--- | :--- | :--- |
| `isAvailable()`, `reserve()` | Лаб. №2 (`CafeTable`) | Повністю збігається |
| `calculateTotal()`, `cancel()` | Лаб. №2 (`Booking`) | Повністю збігається |
| `payDeposit()`, `refund()` | Лаб. №2 (`Payment`) | Повністю збігається |
| `BookingService`, `getStatus()`, `lockSlot()`, `sendConfirmation()` | Нові елементи | Потребують додавання до діаграми класів (Лаб. №2) як сервісний клас і допоміжні методи |
| Заборона `cancel()` після `Підтверджено` | Лаб. №5 (`Booking` state) | Узгоджено: гілка `else` блокує скасування для підтвердженої броні |

## 5. Використання ШІ
ШІ допоміг з кодом діаграмми, виправив багато помилок, ще допоміг зробити звіт, зробив таблички.

## 6. Висновки
Під час роботи побудовано дві діаграми послідовності для бронювання та скасування столика. Перевірка з попередніми лабами показала, що основні методи (reserve, payDeposit, refund, cancel) збігаються з діаграмою класів, а логіка скасування відповідає станам об'єкта Booking з Лаб. №5.