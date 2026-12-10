# Лабораторна робота №3
**Тема:** Побудова діаграм об'єктів, компонентів та розгортання  
**Виконав:** студент групи ІПЗ-23-2 Камінський Максим Олександрович  
**Варіант:** 12 (Система бронювання столиків та передзамовлення в кафе)  

## 1. Діаграма об'єктів

@startuml
skinparam objectAttributeIconSize 0

object "Максим_К : Client" as c1 {
  loyaltyPoints = 150
  isBlocked = false
  registeredAt = "2025-11-12"
}

object "бронь_105 : Booking" as b1 {
  bookingDateTime = "2026-12-05 19:00"
  guestsCount = 3
  status = "Confirmed"
}

object "стіл_4 : CafeTable" as t1 {
  tableNumber = 4
  seats = 4
  zone = "Main Hall"
}

object "позиція_1 : BookingItem" as bi1 {
  quantity = 2
  unitPrice = 160.0
  note = "без льоду"
}

object "латте : MenuItem" as m1 {
  title = "Айс-латте"
  price = 160.0
  isAvailable = true
}

c1 -- b1
b1 -- t1
b1 -- bi1
bi1 -- m1
@enduml

![Діаграма об'єктів](screens/screean1lab3.png)

### Пояснення
Ця діаграма показує реальний стан системи в конкретний момент часу, коли клієнт уже оформив бронь. Вона базується на основних класах із 2-ї лабораторної роботи: `Client`, `Booking`, `CafeTable`, `BookingItem` та `MenuItem`.

На відміну від діаграми класів, тут замість типів даних і множинностей вказані конкретні значення атрибутів (наприклад, номер столика, дата, сума і статус підтвердження) та звичайні лінки між екземплярами об'єктів.

## 2. Діаграма компонентів

@startuml
component "Клієнтський додаток" as ClientApp
component "API Gateway" as Gateway
component "Сервіс бронювань" as BookingSvc
component "Сервіс меню та столів" as CatalogSvc
component "Сервіс оплат" as PaymentSvc
database "База даних кафе" as DB

interface "IBooking" as IBooking
interface "ICatalog" as ICatalog
interface "IPayment" as IPayment

ClientApp ..> Gateway : HTTPS

Gateway -- IBooking
IBooking - BookingSvc

BookingSvc -- ICatalog
ICatalog - CatalogSvc

BookingSvc -- IPayment
IPayment - PaymentSvc

BookingSvc --> DB
CatalogSvc --> DB
PaymentSvc --> DB
@enduml

![Діаграма компонентів](screens/screean2lab3.png)

### Перелік компонентів та інтерфейсів
* **Клієнтський додаток** — інтерфейс користувача, через залежність звертається до `API Gateway` по HTTPS.
* **API Gateway** — єдина точка входу, використовує необхідний інтерфейс `IBooking`.
* **Сервіс бронювань** — відповідає за логіку бронювання; надає інтерфейс `IBooking`, використовує необхідні інтерфейси `ICatalog` та `IPayment`, а також працює з базою даних.
* **Сервіс меню та столів** — керує столами та стравами; надає інтерфейс `ICatalog` і звертається до бази даних.
* **Сервіс оплат** — обробляє депозити та платежі; надає інтерфейс `IPayment` і записує транзакції в базу даних.
* **База даних кафе** — зберігає інформацію про бронювання, столики, меню та оплати.

## 3. Діаграма розгортання

@startuml
node "Пристрій клієнта / Адміністратора" as ClientNode {
  artifact "cafe-booking-app.apk / web-bundle.js" as AppArt
}

node "Веб-сервер / API Gateway (Nginx)" as WebNode {
  artifact "nginx.conf" as NginxArt
}

node "Сервер застосунків" as AppServer {
  artifact "booking-service.jar" as BookingArt
  artifact "catalog-service.jar" as CatalogArt
  artifact "payment-service.jar" as PaymentArt
}

node "Сервер бази даних" as DbNode {
  artifact "cafe_db (PostgreSQL)" as DbArt
}

ClientNode --> WebNode : HTTPS
WebNode --> AppServer : HTTP / REST (JSON)
AppServer --> DbNode : TCP/IP (SQL)
@enduml

![Діаграма розгортання](screens/screean3lab3.png)

### Перелік вузлів, артефактів та протоколів
* **Вузли інфраструктури:**
  1. `Пристрій клієнта / Адміністратора` (смартфон або ПК користувача)
  2. `Веб-сервер / API Gateway (Nginx)`
  3. `Сервер застосунків`
  4. `Сервер бази даних`
* **Розгорнуті артефакти:**
  * `cafe-booking-app.apk / web-bundle.js` — клієнтський додаток на пристрої користувача.
  * `nginx.conf` — конфігурація маршрутизації запитів на веб-сервері.
  * `booking-service.jar`, `catalog-service.jar`, `payment-service.jar` — виконувані файли бекенд-сервісів на сервері застосунків.
  * `cafe_db (PostgreSQL)` — база даних на сервері БД.
* **Протоколи комунікації:**
  * `HTTPS` — між пристроєм користувача та веб-сервером (Nginx).
  * `HTTP / REST (JSON)` — між веб-сервером та сервером застосунків.
  * `TCP/IP (SQL)` — між сервером застосунків та базою даних PostgreSQL.

## 4. Використання ШІ
Що просив: перевірити PlantUML-код діаграм і підказати, як рівніше оформити інтерфейси на діаграмі компонентів.

## 5. Висновок
На мою думку, для сторонніх людей — наприклад, замовника або нового розробника, який тільки прийшов на проєкт — найкраще пояснює систему **діаграма компонентів**. Вона відразу показує загальну структуру: з яких великих частин складається програма, за що відповідає кожен модуль і як вони спілкуються між собою, не перевантажуючи зайвими деталями коду чи налаштуваннями серверів. 
Діаграма об'єктів більше підходить для перевірки конкретних сценаріїв на прикладах даних, а діаграма розгортання потрібна вже для DevOps та адміністрування, щоб розуміти, на якому залізі все крутиться.