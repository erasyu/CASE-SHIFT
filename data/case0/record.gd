extends RefCounted
## Half-open timecodes in seconds from midnight; facts use offsets from 22:14.
const START := 80040
const END := START + 1020
const KEYS := [START + 180, START + 420]
const GAP := Vector2i(START + 190, START + 230)
const SOURCES := {"clara":"Клара Орт", "cam":"Камера Б-14", "gate":"Журнал Б"}
const STATES := {"raw":"Исходник", "clean":"Сверено", "lie":"Спорно", "dirty":"Подмена", "gap":"Обрыв", "noise":"Шум"}
const WEIGHTS := {"clara":{"clean":1.0,"lie":0.4,"dirty":0.6}, "cam":{"clean":1.5,"lie":0.2,"dirty":0.8}, "gate":{"clean":1.5,"lie":0.0,"dirty":0.5}}
const PLACES := {"archive":"архив","stairs":"лестница","gate":"проходная"}
const PEOPLE := {"elliot":"Эллиот","clara":"Клара","unknown_silhouette":"второй человек","analyst":"аналитик","none":"без лица"}
# id, source, caption, from, until, original quality, body, place, assertion, unlock
const FACTS := [
	["cam_pre","cam","До смены кадра",0,180,"raw","elliot","archive","present",""],
	["cam_edge","cam","Отражение в стекле",180,190,"raw","elliot","archive","present","clearance"],
	["cam_gap","cam","Потеря несущей",190,230,"gap","none","archive","gap",""],
	["cam_fill","cam","Интерполяция кадра",180,230,"dirty","elliot","archive","present",""],
	["cam_post","cam","Возврат изображения",230,480,"raw","elliot","archive","present",""],
	["clara_b","clara","Подписанный протокол: «Был один»",180,190,"lie","elliot","archive","alone",""],
	["clara_shadow","clara","За его плечом — второй воротник",180,190,"raw","unknown_silhouette","archive","present","silhouette"],
	["clara_hard","clara","Под давлением: «На лестнице»",180,190,"lie","elliot","stairs","present","hard"],
	["gate_clear","gate","Допуск на архивный этаж",180,190,"raw","elliot","archive","present",""],
	["gate_rupture","gate","Двойной импульс возврата",420,480,"raw","none","gate","log","rupture"],
	["gate_mid","gate","Переход на резервный журнал",480,660,"raw","none","gate","log",""],
	["gate_late","gate","Резервный журнал: вахта сдана",660,1020,"raw","none","gate","log",""],
]
const OUTCOMES := {
	"pass_clean":["Алиби принято","В карточке Эллиота появилось: «На пересмотре». В журнале аналитика замечаний нет.","Оуэн: «Чисто. Давно такого не видел»."],
	"pass_dirty":["Принято с оговоркой","Дело Эллиота вернули на пересмотр. На архивной пломбе теперь ваша фамилия.","Дежурный: «Копию изъять. Аналитика оставить на линии»."],
	"pass_system":["Обвинение подтверждено","В официальной записи остался один человек. Карточку техника передали комиссии.","Оуэн: «Быстро. Кружку ему уже не передадут»."],
	"fail":["Материалы возвращены","Комиссия не приняла доску. Исправьте указанные места или сдайте дело без решения.","Клара: «Только не записывайте за меня ещё раз»."],
}

static func clock(t: int) -> String:
	return "%02d:%02d:%02d" % [floori(t/3600.0), floori(t/60.0)%60, t%60]

static func span(f: Dictionary) -> String:
	return "%s – %s" % [clock(int(f.t0)), clock(int(f.t1))]
