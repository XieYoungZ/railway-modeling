extends RefCounted
## Stable save codes. Group order follows 车站 / 楼房 / 树木 / 小物件.
## Metres, centred on the ground, with the front facing local +Z.
const BENCH := "test.bench"
const STATION := "scenery.station"
const HOUSE := "scenery.house"
const PINE := "scenery.pine"
const LAMP := "scenery.lamp"
const FENCE := "scenery.fence"
const GROUPS := [[STATION], [HOUSE], [PINE], [BENCH, LAMP, FENCE]]
const LABELS := {
	STATION:"木造站房", HOUSE:"两层住宅", PINE:"雪松",
	BENCH:"站前长椅", LAMP:"路灯", FENCE:"木栅栏",
}
const SIZES := {
	STATION:Vector3(16,7,9), HOUSE:Vector3(9,8,8), PINE:Vector3(4,9,4),
	BENCH:Vector3(2.4,1.2,0.9), LAMP:Vector3(1,4,1), FENCE:Vector3(4,1.3,0.3),
}
