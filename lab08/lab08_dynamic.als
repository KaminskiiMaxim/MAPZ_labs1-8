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