extends Node2D
## Floor silhouettes in room units, relative to the shared landing point.
## Kneel, hands, elbow, prone, six embrace poses and the final resting pose.
const EDGES := [
	[-66,-9, -32,0, 26,0, 64,-7],
	[-77,-14, -47,0, 0,-8, 43,0, 78,-13],
	[-96,-6, -49,0, 1,0, 63,-6, 92,-10],
	[-110,-6, -63,-2, -7,0, 65,-8, 103,-11],
	[-100,-11, -65,-2, -38,-7, -19,-2, 23,-6, 50,0, 77,-3, 101,-17],
	[-107,-14, -73,-7, -11,-2, 63,0, 103,-3],
	[-114,-9, -68,-5, -33,-1, 48,0, 111,-2],
	[-113,-10, -75,-4, -32,-2, 50,0, 114,-1],
	[-116,-7, -67,-4, -15,-2, 53,0, 114,-2],
	[-119,-9, -71,-5, -17,-2, 61,0, 116,-1],
	[-137,-18, -100,-9, -56,-2, 53,0, 124,-4]
]
var pose := 4


func _draw() -> void:
	paint(self, pose)


static func paint(canvas: Node2D, index: int) -> void:
	var edge: Array = EDGES[index]
	var dark := Color(0.055,0.022,0.088,0.85)
	var clear := Color(dark,0.0)
	# Tight occlusion follows the hem and shoes, fading out over the floor.
	for i in range(0, edge.size()-2, 2):
		var a := Vector2(edge[i],edge[i+1])
		var b := Vector2(edge[i+2],edge[i+3])
		var left := Vector2(-8,0) if i == 0 else Vector2.ZERO
		var right := Vector2(8,0) if i+4 == edge.size() else Vector2.ZERO
		var ca := Color(dark,0.38) if i == 0 else dark
		var cb := Color(dark,0.38) if i+4 == edge.size() else dark
		for offset in [Vector2.UP * 23, Vector2.DOWN * 10]:
			canvas.draw_polygon(PackedVector2Array([a,b,b+offset+right,a+offset+left]),
				PackedColorArray([ca,cb,clear,clear]))
