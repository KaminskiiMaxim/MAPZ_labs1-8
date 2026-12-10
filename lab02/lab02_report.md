# Лабораторна робота №2. Побудова діаграми класів предметної області

**Студент:** Камінський Максим, група ІПЗ-23-2  
**Предметна область:** Система бронювання столиків у кафе

## 1. Мета
Опанувати нотацію діаграми класів UML та побудувати узгоджену модель класів для системи бронювання столиків у кафе з усіма основними типами зв'язків, множинностями, абстрактним класом та інтерфейсом.

## 2. Вихідні дані
Використано результати Лабораторної роботи №1: діаграму варіантів використання (актори `Гість`, `Клієнт`, `Адміністратор кафе`, `Платіжна система` та прецеденти перегляду меню і столиків, реєстрації, входу, бронювання столика, внесення депозиту, додавання передзамовлення, скасування, підтвердження бронювання, керування столиками та меню).

## 3. Виконання

@startuml
skinparam classAttributeIconSize 0

abstract class Person {
  # name: String
  # phone: String
  # email: String
  + getContacts(): String
  + updatePhone(newPhone: String): void
}

class Client {
  - loyaltyPoints: int
  - isBlocked: boolean
  - registeredAt: String
  + createBooking(tableId: int, guestsCount: int): Booking
  + cancelBooking(bookingId: int): void
}

class Administrator {
  - employeeCode: String
  - shift: String
  - isOnDuty: boolean
  + confirmBooking(bookingId: int): void
  + manageTables(): void
}

interface Reservable {
  + isAvailable(dateTime: String): boolean
  + reserve(bookingId: int): void
}

class CafeTable {
  - tableNumber: int
  - seats: int
  - zone: String
  + isAvailable(dateTime: String): boolean
  + reserve(bookingId: int): void
}

class MenuItem {
  - title: String
  - price: double
  - isAvailable: boolean
  + updatePrice(newPrice: double): void
  + setAvailability(available: boolean): void
}

class Booking {
  - bookingDateTime: String
  - guestsCount: int
  - status: String
  + calculateTotal(): double
  + cancel(): void
}

class BookingItem {
  - quantity: int
  - unitPrice: double
  - note: String
  + getSubtotal(): double
  + changeQuantity(newQty: int): void
}

class Payment {
  - amount: double
  - method: String
  - status: String
  + payDeposit(): boolean
  + refund(): void
}

' Узагальнення (generalization)
Person <|-- Client
Person <|-- Administrator

' Реалізація інтерфейсу (realization)
CafeTable ..|> Reservable

' Асоціації з множинністю (association)
Client "1" -- "0..*" Booking : creates >
Administrator "0..1" -- "0..*" Booking : confirms >
Booking "1" -- "0..1" Payment : paid via >
Booking "1" -- "0..*" BookingItem : includes preorder >
BookingItem "0..*" -- "1" MenuItem : references >

' Агрегація (aggregation)
Booking "1" o-- "1..*" CafeTable : reserves

' Композиція (composition)
Booking "1" *-- "0..*" BookingItem : owns items
@enduml

### 3.1. Перелік класів
* `Person` (абстрактний клас) — спільні контактні дані користувачів системи.
* `Client` (нащадок `Person`) — клієнт кафе, який створює та скасовує бронювання.
* `Administrator` (нащадок `Person`) — адміністратор кафе, який підтверджує бронювання та керує столиками й меню.
* `Reservable` (інтерфейс) — контракт перевірки доступності та резервування об'єкта.
* `CafeTable` (реалізує `Reservable`) — столик у залі кафе з кількістю місць і зоною.
* `MenuItem` — позиція меню кафе (страва або напій) з ціною та статусом наявності.
* `Booking` — бронювання столика клієнтом на визначений час і кількість гостей.
* `BookingItem` — рядок передзамовлення в межах конкретного бронювання.
* `Payment` — операція внесення депозиту або повернення коштів.

### 3.2. Діаграма класів
Файл: [lab02_classes.puml](lab02_classes.puml)

### 3.3. Обґрунтування відношень "ціле-частина"

| Відношення | Тип | Обґрунтування за тестом "чи має сенс частині існувати без цілого" |
| :--- | :--- | :--- |
| `Booking` — `CafeTable` | Агрегація | Столик у кафе існує незалежно від конкретного бронювання і залишається в залі після завершення чи скасування бронювання. |
| `Booking` — `BookingItem` | Композиція | Рядок передзамовлення належить лише конкретному бронюванню і не має сенсу без нього; при видаленні бронювання видаляються і його позиції. |

### 3.4. Узгодженість з діаграмою варіантів використання (Лаб. №1)

| Варіант використання (Лаб. №1) | Відповідні елементи діаграми класів (Лаб. №2) |
| :--- | :--- |
| Переглянути меню та столики | `CafeTable`, `MenuItem`, `Reservable.isAvailable()` |
| Зареєструватися / Увійти в акаунт | `Person`, `Client`, `Administrator` |
| Забронювати столик | `Client.createBooking()`, `Booking`, `CafeTable.reserve()` |
| Внести депозит | `Payment`, `Payment.payDeposit()` |
| Додати передзамовлення | `BookingItem`, `MenuItem`, `Booking.calculateTotal()` |
| Скасувати бронювання | `Client.cancelBooking()`, `Booking.cancel()`, `Payment.refund()` |
| Підтвердити бронювання | `Administrator.confirmBooking()` |
| Керувати столиками / Керувати меню | `Administrator.manageTables()`, `CafeTable`, `MenuItem` |

## 4. Узгодженість з попередніми лабами

| Елемент | Де вже є | Що змінилося |
| :--- | :--- | :--- |
| Актори `Гість`, `Клієнт`, `Адміністратор кафе` | Лаб. №1 (`lab01_usecase.puml`) | Спільні дані винесено в абстрактний клас `Person`, реалізовано `Client` та `Administrator`. |
| Сценарії бронювання, депозиту, передзамовлення та керування | Лаб. №1 (`lab01_usecase.puml`) | Перетворено на класи `Booking`, `BookingItem`, `Payment`, `CafeTable`, `MenuItem` та їхні методи. |

## 5. Використання ШІ
Спочатку самостійно ознайомився з умовою лабораторної роботи, вимогами до оформлення та структурою моделі з Лаб. №1. ШІ використовував як помічника для швидкої чернетки класів, зв'язків та перевірки синтаксису PlantUML. У процесі звіряв запропоновані варіанти з вимогами завдання, прибирав зайве та коригував деталі, щоб модель залишалася простою та узгодженою з попередніми етапами. ШІ ще написав висновок.

№№6. Висновки
Побудовано діаграму класів предметної області для системи бронювання столиків у кафе. Виділено 8 конкретних класів, 1 абстрактний клас і 1 інтерфейс, застосовано всі потрібні типи зв'язків із множинностями, обґрунтовано вибір агрегації та композиції й забезпечено узгодженість із Лабораторною роботою №1.