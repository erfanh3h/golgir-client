class_name MeshBuilder3D
extends RefCounted

## Smooth, subdivided, organically sculpted 3D mesh & procedural PBR texture helpers
## for realistic 3D Persian characters, full shoulder-to-finger arms, and teahouse props.

static func make_skin_material(base_col: Color, roughness: float = 0.56) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base_col
	m.roughness = roughness
	m.metallic = 0.02
	m.rim_enabled = true
	m.rim = 0.28
	m.rim_tint = 0.55
	return m

static func make_cloth_material(base_col: Color, roughness: float = 0.84, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base_col
	m.roughness = roughness
	m.metallic = metallic
	m.rim_enabled = true
	m.rim = 0.22
	m.rim_tint = 0.45
	return m

static func make_hair_material(base_col: Color, roughness: float = 0.62) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base_col
	m.roughness = roughness
	m.metallic = 0.06
	m.rim_enabled = true
	m.rim = 0.30
	m.rim_tint = 0.60
	return m

static func make_sculpted_head_mesh(jaw_w: float = 0.90, face_h: float = 1.04) -> ArrayMesh:
	# Smooth 36x28 UV sphere deformed into an anatomical human Persian head!
	var rings := 26
	var segs := 36
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var verts: Array = []
	for r in range(rings + 1):
		var v := float(r) / float(rings)
		var phi := v * PI # 0=top crown, PI=bottom chin/neck base
		var sp := sin(phi)
		var cp := cos(phi)
		var row: Array[Vector3] = []
		for s in range(segs + 1):
			var u := float(s) / float(segs)
			var theta := u * TAU # 0=+Z front? We align +Z facing camera!
			var sx := sin(theta)
			var cz := cos(theta)

			var x := sp * sx * 0.105
			var y := cp * 0.138 * face_h
			var z := sp * cz * 0.118

			# Back cranium fullness
			if z < 0.0:
				z *= 1.06
			# Cheekbones & jaw sculpting (front half z > 0)
			if y < 0.0 and y > -0.135:
				var jaw_t := clampf(-y / 0.135, 0.0, 1.0)
				x *= lerpf(1.02, 0.72 * jaw_w, pow(jaw_t, 1.35))
				if z > 0.0:
					z *= lerpf(1.0, 0.88, jaw_t * 0.65)
			# Prominent chin tip
			if y < -0.075 and z > 0.03:
				var chin_f := exp(-pow((y + 0.118) / 0.028, 2.0)) * exp(-pow(x / 0.038, 2.0))
				z += chin_f * 0.022
			# Subtle cheekbone volume
			if y < 0.015 and y > -0.055 and z > 0.02:
				var chk_f := exp(-pow((y + 0.018) / 0.026, 2.0)) * exp(-pow((absf(x) - 0.055) / 0.026, 2.0))
				z += chk_f * 0.012
				x += signf(x) * chk_f * 0.008
			# Subtle brow ridge
			if y > 0.022 and y < 0.058 and z > 0.03:
				var br := exp(-pow((y - 0.039) / 0.015, 2.0)) * exp(-pow(x / 0.065, 2.0))
				z += br * 0.010
			# Recessed eye sockets! (makes real 3D eyeballs sit naturally INSIDE skull!)
			if y > -0.004 and y < 0.036 and z > 0.04:
				var sock := exp(-pow((y - 0.016) / 0.017, 2.0)) * exp(-pow((absf(x) - 0.036) / 0.022, 2.0))
				z -= sock * 0.018
			# Slight flat temples
			if y > 0.01 and absf(x) > 0.075:
				x *= 0.94

			row.append(Vector3(x, y, z))
		verts.append(row)

	for r in range(rings):
		for s in range(segs):
			var p00: Vector3 = verts[r][s]
			var p10: Vector3 = verts[r + 1][s]
			var p11: Vector3 = verts[r + 1][s + 1]
			var p01: Vector3 = verts[r][s + 1]
			st.set_uv(Vector2(float(s) / segs, float(r) / rings))
			st.add_vertex(p00)
			st.set_uv(Vector2(float(s + 1) / segs, float(r) / rings))
			st.add_vertex(p01)
			st.set_uv(Vector2(float(s + 1) / segs, float(r + 1) / rings))
			st.add_vertex(p11)

			st.set_uv(Vector2(float(s) / segs, float(r) / rings))
			st.add_vertex(p00)
			st.set_uv(Vector2(float(s + 1) / segs, float(r + 1) / rings))
			st.add_vertex(p11)
			st.set_uv(Vector2(float(s) / segs, float(r + 1) / rings))
			st.add_vertex(p10)

	st.generate_normals()
	return st.commit()

static func make_sculpted_torso_mesh(shoulder_w: float = 0.255, waist_w: float = 0.195, height: float = 0.44) -> ArrayMesh:
	var rings := 18
	var segs := 28
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts: Array = []

	for r in range(rings + 1):
		var t := float(r) / float(rings) # 0=top shoulders, 1=bottom waist
		var y := (0.5 - t) * height
		# Rounded broad shoulder cap curving down to tapered waist!
		var cap := sin(clampf(t * 2.4, 0.0, 1.0) * PI * 0.5) if t < 0.28 else 1.0
		var rx := lerpf(shoulder_w, waist_w, clampf((t - 0.15) / 0.85, 0.0, 1.0)) * cap
		var rz := lerpf(0.125, 0.105, clampf((t - 0.15) / 0.85, 0.0, 1.0)) * cap
		# Gentle sloped shoulders
		var sh_drop := 0.032 * pow(1.0 - clampf(t / 0.25, 0.0, 1.0), 1.6)
		var row: Array[Vector3] = []
		for s in range(segs + 1):
			var a := (float(s) / float(segs)) * TAU
			var sx := sin(a)
			var cz := cos(a)
			var x := sx * rx
			var z := cz * rz
			# Slight chest curve forward
			if cz > 0.0 and t > 0.18 and t < 0.62:
				z += sin((t - 0.18) / 0.44 * PI) * 0.024 * cz
			# Gentle shoulder roundness down edges
			var yy := y - sh_drop * absf(sx)
			row.append(Vector3(x, yy, z))
		verts.append(row)

	for r in range(rings):
		for s in range(segs):
			st.add_vertex(verts[r][s])
			st.add_vertex(verts[r][s + 1])
			st.add_vertex(verts[r + 1][s + 1])
			st.add_vertex(verts[r][s])
			st.add_vertex(verts[r + 1][s + 1])
			st.add_vertex(verts[r + 1][s])

	st.generate_normals()
	return st.commit()

static func make_tapered_limb_mesh(r_top: float, r_bot: float, length: float, segs: int = 16) -> ArrayMesh:
	# Local space: starts at y=0 (parent joint) and extends DOWN/FORWARD along -Y to y=-length
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var verts: Array = []
	for r in range(rings + 1):
		var t := float(r) / float(rings)
		var y := -t * length
		var rad := lerpf(r_top, r_bot, t)
		var row: Array[Vector3] = []
		for s in range(segs + 1):
			var a := (float(s) / float(segs)) * TAU
			row.append(Vector3(cos(a) * rad, y, sin(a) * rad))
		verts.append(row)
	for r in range(rings):
		for s in range(segs):
			st.add_vertex(verts[r][s])
			st.add_vertex(verts[r][s + 1])
			st.add_vertex(verts[r + 1][s + 1])
			st.add_vertex(verts[r][s])
			st.add_vertex(verts[r + 1][s + 1])
			st.add_vertex(verts[r + 1][s])
	st.generate_normals()
	return st.commit()

static func make_sculpted_palm_mesh() -> ArrayMesh:
	# Slightly flattened anatomical box-sphere (wrist at z=0 extending forward along +Z to knuckles at z=0.095)
	var rings := 12
	var segs := 20
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts: Array = []
	for r in range(rings + 1):
		var v := float(r) / float(rings)
		var phi := v * PI
		var row: Array[Vector3] = []
		for s in range(segs + 1):
			var u := float(s) / float(segs)
			var theta := u * TAU
			var z_n := cos(phi) # +1 front knuckles, -1 back wrist
			var sp := sin(phi)
			var x := sp * sin(theta) * lerpf(0.036, 0.048, (z_n + 1.0) * 0.5)
			var y := sp * cos(theta) * 0.020
			var z := (z_n + 1.0) * 0.048 # 0 .. 0.096
			# Slight dorsal arch across back of hand
			if y > 0.0:
				y += (1.0 - absf(x) / 0.052) * 0.004
			row.append(Vector3(x, y, z))
		verts.append(row)
	for r in range(rings):
		for s in range(segs):
			st.add_vertex(verts[r][s])
			st.add_vertex(verts[r][s + 1])
			st.add_vertex(verts[r + 1][s + 1])
			st.add_vertex(verts[r][s])
			st.add_vertex(verts[r + 1][s + 1])
			st.add_vertex(verts[r + 1][s])
	st.generate_normals()
	return st.commit()

static func make_iris_texture(iris_col: Color, pupil_ratio: float = 0.34) -> ImageTexture:
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := (sz - 1) * 0.5
	var sclera := Color(0.92, 0.88, 0.83)
	var limbal := iris_col.darkened(0.62)
	for y in range(sz):
		for x in range(sz):
			var dx := (x - half) / half
			var dy := (y - half) / half
			var d := sqrt(dx * dx + dy * dy)
			var col := sclera
			if d < 0.44:
				# Iris mapped onto front pole of eyeball sphere!
				var r_n := d / 0.44
				var ang := atan2(dy, dx)
				var fiber := 0.88 + 0.12 * sin(ang * 22.0 + r_n * 8.0) * sin(ang * 9.0)
				if r_n < pupil_ratio:
					col = Color(0.03, 0.025, 0.025)
				elif r_n < 0.88:
					col = iris_col.lerp(iris_col.lightened(0.24), (1.0 - r_n) * 0.45) * fiber
					col.a = 1.0
				else:
					col = iris_col.lerp(limbal, (r_n - 0.88) / 0.12)
				# Subtle warm top catchlight
				var cl := sqrt((dx + 0.10) * (dx + 0.10) + (dy + 0.10) * (dy + 0.10))
				if cl < 0.055:
					col = col.lerp(Color(1.0, 0.97, 0.90), clampf(1.0 - cl / 0.055, 0.0, 0.92))
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

static func make_wood_texture() -> ImageTexture:
	var w := 256
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var grain := sin(y * 0.24 + sin(x * 0.04) * 3.8 + sin(y * 0.06 + x * 0.02) * 2.0)
			var fine := sin(y * 1.1 + x * 0.03) * 0.15
			var t := clampf((grain * 0.5 + 0.5) * 0.82 + fine, 0.0, 1.0)
			var c_dark := Color(0.18, 0.10, 0.055)
			var c_mid := Color(0.36, 0.20, 0.11)
			img.set_pixel(x, y, c_dark.lerp(c_mid, t))
	return ImageTexture.create_from_image(img)

static func make_carpet_texture() -> ImageTexture:
	var w := 256
	var h := 384
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var crimson := Color(0.46, 0.11, 0.11)
	var deep := Color(0.24, 0.05, 0.06)
	var gold := Color(0.84, 0.65, 0.28)
	var turq := Color(0.14, 0.44, 0.44)
	for y in range(h):
		for x in range(w):
			var dx := absf(float(x) / w - 0.5) * 2.0
			var dy := absf(float(y) / h - 0.5) * 2.0
			var edge := maxf(dx, dy)
			var col := crimson
			if edge > 0.90:
				col = deep
			elif edge > 0.82:
				col = gold if ((x / 10 + y / 10) % 2 == 0) else turq
			elif edge > 0.76:
				col = deep
			else:
				# Persian diamond medallion center!
				var md := dx * 1.15 + dy * 1.45
				if md < 0.28:
					col = gold
				elif md < 0.48:
					col = turq if ((x / 8 + y / 8) % 2 == 0) else deep
				elif md < 0.58:
					col = gold
				elif ((int(x / 16) + int(y / 16)) % 2 == 0) and (absf(sin(x * 0.22)) * absf(cos(y * 0.22)) > 0.5):
					col = gold.darkened(0.15)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

static func make_tile_wall_texture() -> ImageTexture:
	var sz := 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var bg := Color(0.11, 0.28, 0.30)
	var turq := Color(0.18, 0.56, 0.55)
	var ochre := Color(0.68, 0.50, 0.24)
	for y in range(sz):
		for x in range(sz):
			var fx := fmod(float(x), 64.0) / 64.0 - 0.5
			var fy := fmod(float(y), 64.0) / 64.0 - 0.5
			var md := absf(fx) + absf(fy)
			var col := bg
			if md < 0.30:
				col = ochre
			elif md < 0.46:
				col = turq
			elif absf(fx) > 0.46 or absf(fy) > 0.46:
				col = ochre.darkened(0.35)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
