extends RefCounted
## Each response is a committed decision; history stays with the case.
const STATIONS := {
	"interview":["clara","Допросная № 2","Клара расправляет манжету у красной лампочки. «Вы тоже хотите, чтобы я просто подписала?»",["soft","neutral","hard","camera","shadow"]],
	"owen":["owen","Оуэн Пайк","У лифта он держит кружку обеими руками. «При сменщике лучше про журнал, а не про людей».",["cover","procedure","tip","tip_late"]],
	"owen_private":["owen","Оуэн · конец перерыва","Дождь попадает Оуэну в кружку. Он не уходит под козырёк. «До зуммера нас здесь двое. О чём хотел спросить?»",["cover","tip","route"]],
	"courtyard":["analyst","Подоконник столовой","На подоконнике сухое кольцо от кружки. За стеклом висит табель: архивная дежурная — Клара Орт, сменный аналитик — Оуэн Пайк.",["courtyard_note"]],
	"canteen":["analyst","Столовая · окно Мары","Мара держит копирку между двумя меню. После 22:20 кружку техника никто не забирал. Если смена уже утренняя — спроси про дверь.",["canteen_note","mara_shame","mara_left","mara_lid"]],
	"gate":["analyst","Журнал проходной","В графе за 22:21 чернила легли дважды. На обложке: «При повторном импульсе приложить резервный журнал».",["gate_note"]],
	"elliot":["elliot","Эллиот · окно выдачи","Эллиот стучит ногтем по стеклу. Два коротких щелчка. «Вот что должно быть в журнале. Не два прохода. Один заевший контакт».",["booth"]],
	"phone":["elliot","Служебная линия","За решёткой динамика шумит улица. «У тебя есть минута. У дежурного определитель».",["call","threat"]],
	"terminal":["analyst","Досье № 01 · Окно 22:14","Эллиот Вейн, техник. Архивный этаж, 22:14–22:31. Проверьте два момента: 22:17 и 22:21. Для каждого нужны независимые источники общим весом 2,0.",["clearance","official","reader"]],
}
const CHOICES := {
	"courtyard_note":{"label":"Прочесть оборот табеля","reply":"«Перерыв до зуммера. После звонка ключи сдавать у лифта». Записка подписана Оуэном."},
	"gate_note":{"label":"Сверить номер журнала","reply":"Б-14 — камера, Б — журнал. Это два независимых источника. Резервную строку выдадут по показанию Эллиота или расписке Оуэна."},
	"soft":{"label":"Что вы помните?  ·  1","group":"opening","cost":1,"add":{"elliot_trust":1},"reply":"«В четырнадцать он вошёл. Выключите верхний свет — так проще»."},
	"neutral":{"label":"Почему округлили время?  ·  1","group":"opening","cost":1,"add":{"clara_fear":1},"reply":"«Секунды убрал не техник. В бланке для них нет места»."},
	"hard":{"label":"Назовите второго. Под запись  ·  1","group":"opening","cost":1,"set":{"clara_hard":true,"owen_view":"hard"},"add":{"clara_fear":2},"unlock":["hard"],"reply":"«На лестнице… нет, в архиве. Я уже путаю»."},
	"camera":{"label":"Когда пропала картинка?","need":"opening","set":{"cam_gap_known":true},"reply":"«С 22:17:10 до без десяти 18. Сорок секунд»."},
	"shadow":{"label":"Что не вошло в протокол?","need":"opening","set":{"silhouette_known":true},"unlock":["silhouette"],"reply":"«Второй воротник. Выше плеча. Лица не видела»."},
	"cover":{"label":"Проверяю его алиби","group":"owen_stance","set":{"owen_view":"soft"},"reply":"«Слушай людей раньше принтера. Про звонок — я был у аппарата»."},
	"procedure":{"label":"Нужен закрытый протокол","group":"owen_stance","set":{"owen_view":"hard"},"reply":"«Подпись Орт есть. Вторая — у машины»."},
	"tip":{"label":"Показать копию журнала","set":{"tipped_owen":true,"gate_rupture_known":true},"unlock":["rupture"],"noflag":"missed_owen","reply":"«Дребезг 22:21. Резервную строку положу на стол»."},
	"tip_late":{"label":"Спросить про журнал","need":"owen_stance","flag":"missed_owen","reply":"«Перерыв кончился. Теперь только через Лид»."},
	"route":{"label":"Где сверяют запись?","reply":"«Сменный зал → архив. Стол, доска, потом CLS»."},
	"canteen_note":{"label":"Перевернуть ведомость","reply":"«Б-14. Пропало 40 секунд». Инициалы Клары.","set":{"cam_gap_known":true}},
	"mara_shame":{"label":"Спросить про подпись на бланке","flag":"case0_done","noflag":"morning_mara_talk","set":{"morning_mara_talk":true},"reply":"«Я просто подписала строку. Мне сказали, это бумага.»"},
	"mara_left":{"label":"Кто открыл дверь в 22:14?","flag":"case0_done","set":{"morning_mara_talk":true},"reply":"«Я не открывала дверь. Я её оставила.»"},
	"mara_lid":{"label":"Чьё это распоряжение?","flag":"case0_done","set":{"morning_mara_talk":true},"reply":"«Сказали — Лид. Не бросай меня как виноватую.»"},
	"booth":{"label":"Принять показание  ·  1","cost":1,"add":{"elliot_trust":1},"set":{"gate_rupture_known":true},"unlock":["rupture"],"reply":"«Один ключ, два импульса. Не два входа»."},
	"call":{"label":"Что со считывателем?","group":"phone","set":{"phoned_elliot":true,"gate_rupture_known":true},"add":{"profile_flag":1},"unlock":["rupture"],"reply":"«Возврат в 22:21. Два щелчка»."},
	"threat":{"label":"Признай: был один","group":"phone","set":{"phoned_elliot":true},"add":{"elliot_trust":-2},"reply":"«Тогда незачем звонить». Гудок."},
	"clearance":{"label":"Кадр по словам Клары","flag":"silhouette_known","unlock":["clearance"],"reply":"Резервная головка: 10 секунд отражения на стол."},
	"official":{"label":"Контрольный кадр к протоколу","unlock":["clearance"],"reply":"Десять секунд до обрыва. В стекле — Вейн."},
	"reader":{"label":"Открыть папку","reply":"Камера и журнал по 1,5. Голос 1,0. Нужен вес 2 на 22:17 и 22:21. Дальше — Клара, потом CLS."}
}
