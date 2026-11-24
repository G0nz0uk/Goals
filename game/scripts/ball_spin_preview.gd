class_name BallSpinPreview
extends RefCounted
## Owner-requested visual experiment, separate from original ball physics.
## Soccer-ball panels rotate on a sphere; lighting stays fixed to the screen.
const RADIUS := 2.5
var orientation := Quaternion.IDENTITY
var angular_step := Vector3.ZERO
var kick_step := Vector3.ZERO
var faces: Array = []
var source: Image
var canvas := Image.create(16,16,false,Image.FORMAT_RGBA8)
var texture: ImageTexture
var masks: Array = []

func _init() -> void:
	source = OriginalAssets.texture("res://assets/original/ball.png").get_image()
	var phi := (1.0+sqrt(5.0))/2.0
	var vertices: Array[Vector3] = []
	for a in [-1.0,1.0]:
		for b in [-1.0,1.0]:
			vertices.append(Vector3(0,a,b*phi).normalized())
			vertices.append(Vector3(a,b*phi,0).normalized())
			vertices.append(Vector3(b*phi,0,a).normalized())
	var edge := INF
	for i in range(12):
		for j in range(i+1,12): edge = minf(edge,vertices[i].distance_squared_to(vertices[j]))
	var neighbours: Array = []
	for i in range(12):
		var adjacent: Array = []
		for j in range(12):
			if i != j and absf(vertices[i].distance_squared_to(vertices[j])-edge) < 0.001: adjacent.append(j)
		neighbours.append(adjacent)
		var point: Vector3 = (vertices[i]*2.0+vertices[adjacent[0]])/3.0
		faces.append({"normal":vertices[i],"distance":point.dot(vertices[i]),"black":true})
	for i in range(12):
		for j in range(i+1,12):
			if j not in neighbours[i]: continue
			for k in range(j+1,12):
				if k not in neighbours[i] or k not in neighbours[j]: continue
				var normal: Vector3 = (vertices[i]+vertices[j]+vertices[k]).normalized()
				var point: Vector3 = (vertices[i]*2.0+vertices[j])/3.0
				faces.append({"normal":normal,"distance":point.dot(normal),"black":false})
	for frame in range(12):
		var minimum := Vector2i(16,16)
		var maximum := Vector2i.ZERO
		for y in range(16):
			for x in range(16):
				if source.get_pixel(frame*16+x,y).a > 0:
					minimum = minimum.min(Vector2i(x,y))
					maximum = maximum.max(Vector2i(x,y))
		var centre := (Vector2(minimum)+Vector2(maximum))*0.5
		var radius := maxf(maximum.x-minimum.x,maximum.y-minimum.y)*0.5+0.15
		masks.append({"centre":centre,"radius":radius})
	texture = ImageTexture.create_from_image(canvas)

func reset() -> void:
	orientation = Quaternion.IDENTITY
	angular_step = Vector3.ZERO
	kick_step = Vector3.ZERO

func advance(travel: Vector2, height_fixed: int, velocity_fixed: Vector2i, held: bool, kicked: bool, touch: OriginalAftertouch) -> void:
	if held:
		angular_step = Vector3.ZERO
		return
	var velocity := Vector2(velocity_fixed)/65536.0
	var axis := Vector3(velocity.y,-velocity.x,0).normalized()
	if kicked:
		kick_step = axis*clampf(velocity.length()/RADIUS*0.25,0.08,1.2)
		angular_step = kick_step
	if height_fixed <= 65536:
		angular_step = Vector3(travel.y,-travel.x,0)/RADIUS
	elif touch.remaining > touch.cutoff:
		var backspin := -float(touch.last_lift)/5500.0
		var sidespin := -float(touch.last_bend)/15.0
		var target := kick_step+axis*(backspin*0.15)+Vector3(0,0,sidespin*0.2)
		angular_step = angular_step.lerp(target,0.18)
	else:
		angular_step *= 0.998
	var angle := angular_step.length()
	if angle > 0.00001: orientation = (Quaternion(angular_step/angle,angle)*orientation).normalized()

func render(frame: int) -> Texture2D:
	canvas.fill(Color.TRANSPARENT)
	var mask: Dictionary = masks[frame]
	var inverse := orientation.inverse()
	var light := Vector3(-0.4,-0.6,0.7).normalized()
	for y in range(16):
		for x in range(16):
			var original := source.get_pixel(frame*16+x,y)
			if original.a <= 0: continue
			var xy := (Vector2(x,y)-Vector2(mask.centre))/float(mask.radius)
			var length_squared := xy.length_squared()
			if length_squared >= 1.0:
				canvas.set_pixel(x,y,original)
				continue
			var normal := Vector3(xy.x,xy.y,sqrt(1.0-length_squared))
			# A slightly elevated camera, in the ball's physical pitch coordinates.
			var world_normal := Vector3(normal.x,normal.y*0.8-normal.z*0.6,normal.y*0.6+normal.z*0.8)
			var local: Vector3 = inverse*world_normal
			var first := -INF
			var second := -INF
			var black := false
			for face in faces:
				var score := Vector3(face.normal).dot(local)/float(face.distance)
				if score > first:
					second = first
					first = score
					black = bool(face.black)
				elif score > second: second = score
			var base := Color(0.075,0.085,0.075) if black else Color(1.0,1.0,0.95)
			if first-second < 0.013: base = Color(0.22,0.24,0.21)
			var shade := 0.48+0.52*maxf(0,normal.dot(light))
			canvas.set_pixel(x,y,Color(roundf(base.r*shade*15.0)/15.0,roundf(base.g*shade*15.0)/15.0,roundf(base.b*shade*15.0)/15.0,original.a))
	texture.update(canvas)
	return texture
