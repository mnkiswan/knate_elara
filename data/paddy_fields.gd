extends RefCounted

# Water search bounds, first pass and exclusive end. Keep the river out.
const BEDS := [
	[Rect2i(410,2490,1290,1260),0,5], [Rect2i(2560,2490,1536,1180),5,10],
	[Rect2i(2600,485,1496,1070),10,16], [Rect2i(1170,575,720,340),16,18],
	[Rect2i(450,615,490,320),18,20], [Rect2i(460,1210,500,420),20,22],
	[Rect2i(1160,1210,710,530),22,25],
]

static func intersects(area: Rect2) -> bool:
	for bed in BEDS:
		if Rect2(bed[0]).intersects(area):
			return true
	return false
