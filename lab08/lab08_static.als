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