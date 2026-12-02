class_name TrackGen
extends Reference

# Procedural circuit geometry from a centreline. GLES2 safe, no textures from outside (all generated),
# one draw call per material. Collision is generated from the same geometry.

class Buf:
	var v: PoolVector3Array = PoolVector3Array()
	var n: PoolVector3Array = PoolVector3Array()
	var uv: PoolVector2Array = PoolVector2Array()
	var c: PoolColorArray = PoolColorArray()
	func tri(a: Vector3, b: Vector3, d: Vector3, ua: Vector2, ub: Vector2, ud: Vector2, col: Color) -> void:
		var nn: Vector3 = (b - a).cross(d - a)
		if nn.length() < 0.000001:
			return
		nn = nn.normalized()
		v.append(a); v.append(b); v.append(d)
		n.append(nn); n.append(nn); n.append(nn)
		uv.append(ua); uv.append(ub); uv.append(ud)
		c.append(col); c.append(col); c.append(col)
	func tri_c(a: Vector3, b: Vector3, d: Vector3, ua: Vector2, ub: Vector2, ud: Vector2, ca: Color, cb: Color, cd: Color) -> void:
		var nn: Vector3 = (b - a).cross(d - a)
		if nn.length() < 0.000001:
			return
		nn = nn.normalized()
		v.append(a); v.append(b); v.append(d)
		n.append(nn); n.append(nn); n.append(nn)
		uv.append(ua); uv.append(ub); uv.append(ud)
		c.append(ca); c.append(cb); c.append(cd)
	func tri_up(a: Vector3, b: Vector3, d: Vector3, col: Color) -> void:
		if (b - a).cross(d - a).y < 0.0:
			tri(a, d, b, Vector2(), Vector2(), Vector2(), col)
		else:
			tri(a, b, d, Vector2(), Vector2(), Vector2(), col)
	func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color) -> void:
		# a,b,d,e around the quad
		tri(a, b, d, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), col)
		tri(a, d, e, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), col)
	func mesh(mat: Material) -> MeshInstance:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_COLOR] = c
		var am: ArrayMesh = ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi: MeshInstance = MeshInstance.new()
		mi.mesh = am
		mi.material_override = mat
		return mi

# ---------- textures ----------
# Tileable value noise (bilinear, smoothstep, wraps), returns floats 0..1 for w*h.
static func tile_noise(w: int, h: int, cx: int, cy: int, seed_i: int) -> PoolRealArray:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_i
	var grid: Array = []
	for i in range(cx * cy):
		grid.append(rng.randf())
	var out: PoolRealArray = PoolRealArray()
	out.resize(w * h)
	for y in range(h):
		var fy: float = float(y) * float(cy) / float(h)
		var y0: int = int(fy); var ty: float = fy - float(y0)
		ty = ty * ty * (3.0 - 2.0 * ty)
		var y1: int = (y0 + 1) % cy
		for x in range(w):
			var fx: float = float(x) * float(cx) / float(w)
			var x0: int = int(fx); var tx: float = fx - float(x0)
			tx = tx * tx * (3.0 - 2.0 * tx)
			var x1: int = (x0 + 1) % cx
			var a: float = lerp(grid[y0 * cx + x0], grid[y0 * cx + x1], tx)
			var b: float = lerp(grid[y1 * cx + x0], grid[y1 * cx + x1], tx)
			out[y * w + x] = lerp(a, b, ty)
	return out

static func _cache_load(key: String, aniso: bool = true) -> ImageTexture:
	var p: String = "user://proc_tex_" + key + ".png"
	var f: File = File.new()
	if not f.file_exists(p):
		return null
	var img: Image = Image.new()
	if img.load(p) != OK:
		return null
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.new()
	var fl: int = Texture.FLAGS_DEFAULT
	if aniso:
		fl = fl | 8
	tex.create_from_image(img, fl)
	return tex

static func _cache_save(key: String, img: Image) -> void:
	var im2: Image = Image.new()
	im2.copy_from(img)
	im2.clear_mipmaps()
	im2.save_png("user://proc_tex_" + key + ".png")

static func _finish(img: Image, aniso: bool = true) -> ImageTexture:
	var tex: ImageTexture = ImageTexture.new()
	var fl: int = Texture.FLAGS_DEFAULT
	if aniso:
		fl = fl | 8
	tex.create_from_image(img, fl)
	return tex

# Road surface: u across the full 12 m, v along 24 m. Wheel paths, rubbered racing line, painted edge lines.
static func road_tex() -> ImageTexture:
	var cached: ImageTexture = _cache_load("road")
	if cached != null:
		return cached
	var W: int = 256; var H: int = 512
	var n1: PoolRealArray = tile_noise(W, H, 4, 8, 101)
	var n2: PoolRealArray = tile_noise(W, H, 16, 32, 102)
	var n3: PoolRealArray = tile_noise(W, H, 64, 128, 103)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 104
	var img: Image = Image.new()
	img.create(W, H, false, Image.FORMAT_RGB8)
	img.lock()
	for y in range(H):
		for x in range(W):
			var u: float = float(x) / float(W)
			var k: int = y * W + x
			var g: float = 0.150 + 0.045 * (n1[k] - 0.5) + 0.03 * (n2[k] - 0.5) + 0.05 * (n3[k] - 0.5) + (rng.randf() - 0.5) * 0.07
			# rubbered wheel paths and racing line
			var line: float = exp(-pow((u - 0.30) / 0.075, 2.0)) + exp(-pow((u - 0.70) / 0.075, 2.0)) + 0.55 * exp(-pow((u - 0.50) / 0.20, 2.0))
			g *= 1.0 - 0.30 * clamp(line, 0.0, 1.0) * (0.75 + 0.5 * n1[k])
			# dusty marbles near the edges
			var edge: float = clamp((abs(u - 0.5) - 0.34) / 0.14, 0.0, 1.0)
			g *= 1.0 + 0.22 * edge * (0.5 + n2[k])
			var col: Color = Color(g * 0.98, g * 0.99, g * 1.03)
			# edge lines
			var el: float = 0.0
			if (u > 0.030 and u < 0.046) or (u > 0.954 and u < 0.970):
				el = 0.78 + (n3[k] - 0.5) * 0.35
				col = Color(el, el, el * 0.96)
			img.set_pixel(x, y, col)
	img.unlock()
	_cache_save("road", img)
	img.generate_mipmaps()
	return _finish(img)

# General ground texture: lo..hi mottled by 3 noise scales, optional dry patches and grain.
static func ground_tex(seed_i: int, size: int, lo: Color, hi: Color, dry: Color, dry_amt: float, grain: float, streak: bool = false) -> ImageTexture:
	var cached: ImageTexture = _cache_load("g" + str(seed_i))
	if cached != null:
		return cached
	var n1: PoolRealArray = tile_noise(size, size, 3, 3, seed_i)
	var n2: PoolRealArray = tile_noise(size, size, 12, 12, seed_i + 1)
	var n3: PoolRealArray = tile_noise(size, size, 48, 48, seed_i + 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_i + 3
	var img: Image = Image.new()
	img.create(size, size, false, Image.FORMAT_RGB8)
	img.lock()
	for y in range(size):
		for x in range(size):
			var k: int = y * size + x
			var t: float = clamp(n2[k] * 0.55 + n3[k] * 0.45, 0.0, 1.0)
			var col: Color = lo.linear_interpolate(hi, t)
			var dm: float = clamp((n1[k] - 0.5) * 3.0 + 0.5, 0.0, 1.0) * dry_amt
			col = col.linear_interpolate(dry, dm)
			var gr: float = 1.0 + (rng.randf() - 0.5) * grain
			if streak:
				gr *= 1.0 + (n3[(k + (x % 3) * size) % (size * size)] - 0.5) * 0.25
			col = Color(col.r * gr, col.g * gr, col.b * gr)
			img.set_pixel(x, y, col)
	img.unlock()
	_cache_save("g" + str(seed_i), img)
	img.generate_mipmaps()
	return _finish(img)

static func kerb_tex() -> ImageTexture:
	var img: Image = Image.new()
	img.create(16, 64, true, Image.FORMAT_RGB8)
	img.lock()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for y in range(64):
		var red: bool = (y / 16) % 2 == 0
		for x in range(16):
			var base: Color = Color(0.74, 0.07, 0.06) if red else Color(0.90, 0.90, 0.88)
			var j: float = 1.0 + (rng.randf() - 0.5) * 0.14
			if x < 1 or x > 14:
				j *= 0.82
			img.set_pixel(x, y, Color(base.r * j, base.g * j, base.b * j))
	img.unlock()
	img.generate_mipmaps()
	return _finish(img)

# Leaf clump with alpha: many lit and shaded leaf dots in a round silhouette.
static func leaf_tex(seed_i: int) -> ImageTexture:
	var S: int = 128
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_i
	var img: Image = Image.new()
	img.create(S, S, true, Image.FORMAT_RGBA8)
	img.fill(Color(0.4, 0.5, 0.3, 0.0))
	img.lock()
	for i in range(900):
		var a: float = rng.randf() * TAU
		var rr: float = sqrt(rng.randf())
		var cx: float = 0.5 + cos(a) * rr * 0.42
		var cy: float = 0.5 + sin(a) * rr * 0.40 * (1.0 if sin(a) < 0 else 0.92)
		var rad: float = 2.0 + rng.randf() * 3.0
		var up: float = clamp(1.0 - cy, 0.0, 1.0)
		var lum: float = 0.45 + up * 0.75 + (rng.randf() - 0.5) * 0.3
		var col: Color = Color(0.45 * lum, 0.60 * lum, 0.30 * lum, 1.0)
		for dy in range(-int(rad), int(rad) + 1):
			for dx in range(-int(rad), int(rad) + 1):
				if dx * dx + dy * dy > rad * rad:
					continue
				var px: int = int(cx * S) + dx; var py: int = int(cy * S) + dy
				if px >= 0 and px < S and py >= 0 and py < S:
					img.set_pixel(px, py, col)
	img.unlock()
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.new()
	tex.create_from_image(img, Texture.FLAGS_DEFAULT)
	return tex

# Grandstand crowd: u across = 8 rake rows (rows run along the track), v along = 16 seats. People are
# coloured blobs with a head; seats and gaps are dark.
static func crowd_tex(seed_i: int) -> ImageTexture:
	var cached: ImageTexture = _cache_load("crowdv2" + str(seed_i))
	if cached != null:
		return cached
	var W: int = 256; var H: int = 256
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_i
	var img: Image = Image.new()
	img.create(W, H, true, Image.FORMAT_RGB8)
	img.fill(Color(0.17, 0.17, 0.19))
	img.lock()
	var shirts: Array = [Color(0.55, 0.16, 0.14), Color(0.20, 0.27, 0.45), Color(0.62, 0.62, 0.60), Color(0.62, 0.52, 0.22), Color(0.14, 0.14, 0.16), Color(0.24, 0.38, 0.26), Color(0.55, 0.34, 0.2), Color(0.38, 0.38, 0.42), Color(0.30, 0.30, 0.33)]
	var skins: Array = [Color(0.85, 0.65, 0.5), Color(0.65, 0.45, 0.32), Color(0.45, 0.30, 0.22), Color(0.92, 0.75, 0.62)]
	var rows: int = 8; var seats: int = 16
	var rh: int = W / rows; var sw: int = H / seats
	# x axis = rows, y axis = seats
	for r in range(rows):
		for s in range(seats):
			if rng.randf() < 0.07:
				continue  # empty seat
			var x0: int = r * rh; var y0: int = s * sw
			var shirt: Color = shirts[rng.randi() % shirts.size()]
			var skin: Color = skins[rng.randi() % skins.size()]
			var shade: float = 0.55 + rng.randf() * 0.3
			for dx in range(rh):
				for dy in range(sw):
					var px: int = x0 + dx; var py: int = y0 + dy
					if dx < 3 or dy < 2 or dy > sw - 2:
						continue
					# upper rake side (high x) = head, lower = torso
					var col: Color
					if dx > rh - 11 and dy > 4 and dy < sw - 5:
						col = skin * shade
					elif dx > 3:
						col = shirt * shade
					img.set_pixel(px, py, Color(col.r, col.g, col.b))
	img.unlock()
	_cache_save("crowdv2" + str(seed_i), img)
	img.generate_mipmaps()
	return _finish(img)

static func mat_tex(tex: Texture, uv_scale: Vector3, rough: float, two_sided: bool = false, vcol: bool = false) -> SpatialMaterial:
	var m: SpatialMaterial = SpatialMaterial.new()
	m.vertex_color_use_as_albedo = vcol
	m.albedo_texture = tex
	m.uv1_scale = uv_scale
	m.roughness = rough
	m.metallic = 0.0
	m.metallic_specular = 0.35
	if two_sided:
		m.params_cull_mode = SpatialMaterial.CULL_DISABLED
	return m

static func mat_color(col: Color, rough: float, metal: float = 0.0, vcol: bool = false) -> SpatialMaterial:
	var m: SpatialMaterial = SpatialMaterial.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.vertex_color_use_as_albedo = vcol
	m.params_cull_mode = SpatialMaterial.CULL_DISABLED
	return m

# ---------- profile helpers ----------
static func hash1(i: int, seed_i: int = 0) -> float:
	var x: float = sin(float(i) * 12.9898 + float(seed_i) * 78.233) * 43758.5453
	return x - floor(x)

# Strip between lateral offsets lat_a..lat_b (metres, + = right when side=1) at heights h_a..h_b over points[i0..i1].
# uscale > 0 gives world-scaled u (u = signed lateral * uscale + uoff); otherwise u is 0..1. v = distance (material scales it).
# jit > 0 varies the vertex colour per segment (breaks up texture tiling).
static func strip(buf: Buf, pts: Array, fwd: Array, dist: Array, i0: int, i1: int, side: float, lat_a: float, h_a: float, lat_b: float, h_b: float, col: Color = Color(1, 1, 1), uscale: float = 0.0, uoff: float = 0.0, jit: float = 0.0) -> void:
	var start: int = buf.v.size()
	for i in range(i0, i1):
		var p0: Vector3 = pts[i]; var p1: Vector3 = pts[i + 1]
		var r0: Vector3 = Vector3(-fwd[i].z, 0, fwd[i].x)
		var r1: Vector3 = Vector3(-fwd[i + 1].z, 0, fwd[i + 1].x)
		var a0: Vector3 = p0 + r0 * side * lat_a + Vector3(0, h_a, 0)
		var b0: Vector3 = p0 + r0 * side * lat_b + Vector3(0, h_b, 0)
		var a1: Vector3 = p1 + r1 * side * lat_a + Vector3(0, h_a, 0)
		var b1: Vector3 = p1 + r1 * side * lat_b + Vector3(0, h_b, 0)
		var d0: float = dist[i]; var d1: float = dist[i + 1]
		var ua: float = 0.0; var ub: float = 1.0
		if uscale != 0.0:
			ua = lat_a * side * uscale + uoff
			ub = lat_b * side * uscale + uoff
		var cc: Color = col
		if jit > 0.0:
			var k: float = 1.0 + (hash1(i / 5, 7) - 0.5) * 2.0 * jit
			cc = Color(col.r * k, col.g * k, col.b * k, col.a)
		buf.tri(a0, b0, a1, Vector2(ua, d0), Vector2(ub, d0), Vector2(ua, d1), cc)
		buf.tri(b0, b1, a1, Vector2(ub, d0), Vector2(ub, d1), Vector2(ua, d1), cc)
	# flat-ish strips must face up
	var k0: int = start
	while k0 < buf.v.size():
		if buf.n[k0].y < -0.5:
			var tv: Vector3 = buf.v[k0 + 1]; buf.v[k0 + 1] = buf.v[k0 + 2]; buf.v[k0 + 2] = tv
			var tu: Vector2 = buf.uv[k0 + 1]; buf.uv[k0 + 1] = buf.uv[k0 + 2]; buf.uv[k0 + 2] = tu
			var tc: Color = buf.c[k0 + 1]; buf.c[k0 + 1] = buf.c[k0 + 2]; buf.c[k0 + 2] = tc
			var nn: Vector3 = -buf.n[k0]
			buf.n[k0] = nn; buf.n[k0 + 1] = nn; buf.n[k0 + 2] = nn
		k0 += 3

# Collision-only wall: faces the track.
static func wall_col(buf: Buf, pts: Array, fwd: Array, i0: int, i1: int, side: float, lat: float, h0: float, h1: float) -> void:
	for i in range(i0, i1):
		var r0: Vector3 = Vector3(-fwd[i].z, 0, fwd[i].x) * side
		var r1: Vector3 = Vector3(-fwd[i + 1].z, 0, fwd[i + 1].x) * side
		var a0: Vector3 = pts[i] + r0 * lat + Vector3(0, h0, 0)
		var b0: Vector3 = pts[i] + r0 * lat + Vector3(0, h1, 0)
		var a1: Vector3 = pts[i + 1] + r1 * lat + Vector3(0, h0, 0)
		var b1: Vector3 = pts[i + 1] + r1 * lat + Vector3(0, h1, 0)
		if side > 0.0:
			buf.tri(a0, b0, a1, Vector2(), Vector2(), Vector2(), Color(1, 1, 1))
			buf.tri(b0, b1, a1, Vector2(), Vector2(), Vector2(), Color(1, 1, 1))
		else:
			buf.tri(a0, a1, b0, Vector2(), Vector2(), Vector2(), Color(1, 1, 1))
			buf.tri(b0, a1, b1, Vector2(), Vector2(), Vector2(), Color(1, 1, 1))

# ---------- props ----------
# Foliage tree: tapered trunk plus crossed alpha cards (leaf texture). ~30 tris.
static func tree(buf: Buf, leaf: Buf, pos: Vector3, s: float, rng: RandomNumberGenerator, pine: bool = false) -> void:
	var trunk_col: Color = Color(0.28, 0.20, 0.14)
	var h: float = (3.2 if not pine else 5.5) * s
	var r0: float = 0.22 * s
	var seg: int = 6
	for k in range(seg):
		var a0: float = TAU * float(k) / float(seg); var a1: float = TAU * float(k + 1) / float(seg)
		var b0: Vector3 = pos + Vector3(cos(a0) * r0, 0, sin(a0) * r0)
		var b1: Vector3 = pos + Vector3(cos(a1) * r0, 0, sin(a1) * r0)
		var t0: Vector3 = pos + Vector3(cos(a0) * r0 * 0.5, h, sin(a0) * r0 * 0.5)
		var t1: Vector3 = pos + Vector3(cos(a1) * r0 * 0.5, h, sin(a1) * r0 * 0.5)
		buf.tri(b0, b1, t0, Vector2(), Vector2(), Vector2(), trunk_col)
		buf.tri(b1, t1, t0, Vector2(), Vector2(), Vector2(), trunk_col)
	var tint: Color
	var roll: float = rng.randf()
	if pine:
		tint = Color(0.16 + rng.randf() * 0.05, 0.30 + rng.randf() * 0.06, 0.12, 1.0)
	elif roll < 0.2:
		tint = Color(0.50, 0.50, 0.20, 1.0)   # dry
	else:
		tint = Color(0.20 + rng.randf() * 0.10, 0.34 + rng.randf() * 0.10, 0.12 + rng.randf() * 0.04, 1.0)
	var rot: float = rng.randf() * PI
	var layers: Array = []
	if pine:
		layers = [[h + 1.4 * s, 4.6 * s, 3.4 * s]]
	else:
		layers = [[h * 0.85 + 1.0 * s, 6.0 * s, 4.2 * s], [h + 2.2 * s, 4.6 * s, 3.4 * s]]
	for L in layers:
		var cy: float = L[0]; var w: float = L[1] * 0.5; var hh: float = L[2] * 0.5
		var shade: float = 1.0
		for q in range(3):
			var ang: float = rot + PI * float(q) / 3.0
			var d: Vector3 = Vector3(cos(ang), 0, sin(ang)) * w
			var c: Vector3 = pos + Vector3(0, cy, 0)
			var tl: Vector3 = c - d + Vector3(0, hh, 0)
			var tr: Vector3 = c + d + Vector3(0, hh, 0)
			var br: Vector3 = c + d - Vector3(0, hh, 0)
			var bl: Vector3 = c - d - Vector3(0, hh, 0)
			var col: Color = Color(tint.r * shade, tint.g * shade, tint.b * shade, 1.0)
			# normals point up-ish for soft canopy lighting
			leaf.tri_c(tl, tr, br, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), col, col, col)
			leaf.tri_c(tl, br, bl, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), col, col, col)
			shade *= 0.93
		# horizontal cap so the crown reads from above
		var capd: float = w * 0.9
		var c2: Vector3 = pos + Vector3(0, cy + hh * 0.35, 0)
		leaf.tri_c(c2 + Vector3(-capd, 0, -capd), c2 + Vector3(capd, 0, -capd), c2 + Vector3(capd, 0, capd), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), tint, tint, tint)
		leaf.tri_c(c2 + Vector3(-capd, 0, -capd), c2 + Vector3(capd, 0, capd), c2 + Vector3(-capd, 0, capd), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), tint, tint, tint)

static func _blob(buf: Buf, c: Vector3, rad: float, col: Color, rng: RandomNumberGenerator) -> void:
	var seg: int = 7; var lat: int = 5
	var pts: Array = []
	for j in range(lat + 1):
		var th: float = PI * float(j) / float(lat)
		var row: Array = []
		for k in range(seg):
			var ph: float = TAU * float(k) / float(seg)
			var jr: float = rad * (0.85 + rng.randf() * 0.3)
			row.append(c + Vector3(sin(th) * cos(ph), cos(th) * 0.85, sin(th) * sin(ph)) * jr)
		pts.append(row)
	for j in range(lat):
		for k in range(seg):
			var k2: int = (k + 1) % seg
			var a: Vector3 = pts[j][k]; var b: Vector3 = pts[j][k2]
			var d: Vector3 = pts[j + 1][k]; var e: Vector3 = pts[j + 1][k2]
			var shade: float = 0.75 + 0.5 * (float(lat - j) / float(lat))
			var cc: Color = Color(col.r * shade, col.g * shade, col.b * shade)
			buf.tri(a, d, b, Vector2(), Vector2(), Vector2(), cc)
			buf.tri(b, d, e, Vector2(), Vector2(), Vector2(), cc)

static func box(buf: Buf, centre: Vector3, basis: Basis, size: Vector3, col: Color) -> void:
	var h: Vector3 = size * 0.5
	var corners: Array = []
	for k in range(8):
		corners.append(centre + basis.xform(Vector3(h.x if (k & 1) != 0 else -h.x, h.y if (k & 2) != 0 else -h.y, h.z if (k & 4) != 0 else -h.z)))
	var faces: Array = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 2, 6, 4], [1, 5, 7, 3], [2, 3, 7, 6], [0, 4, 5, 1]]
	for f in faces:
		var a: Vector3 = corners[f[0]]; var b: Vector3 = corners[f[1]]; var d: Vector3 = corners[f[2]]; var e: Vector3 = corners[f[3]]
		var nn: Vector3 = (b - a).cross(d - a)
		# orient outward
		if nn.dot(a - centre) < 0.0:
			var t: Vector3 = b; b = e; e = t
			# swap to flip: use (a,e,d,b)
		buf.tri(a, b, d, Vector2(), Vector2(), Vector2(), col)
		buf.tri(a, d, e, Vector2(), Vector2(), Vector2(), col)

# Stack of 3 tyres (each a bulged 7-sided ring: groove, sidewall bulge, groove). White band tyre optional on top.
static func tyre_stack(buf: Buf, pos: Vector3, r: float, h: float, col_a: Color, col_b: Color) -> void:
	var seg: int = 7
	var th: float = h / 3.0
	for t in range(3):
		var y0: float = float(t) * th
		var col: Color = col_a
		if t == 2:
			col = col_b
		var shade: float = 1.0 - 0.1 * float(t % 2)
		var c2: Color = Color(col.r * shade, col.g * shade, col.b * shade)
		for k in range(seg):
			var a0: float = TAU * float(k) / float(seg) + 0.4 * float(t); var a1: float = TAU * float(k + 1) / float(seg) + 0.4 * float(t)
			var d0: Vector3 = Vector3(cos(a0), 0, sin(a0)); var d1: Vector3 = Vector3(cos(a1), 0, sin(a1))
			var lo0: Vector3 = pos + d0 * r * 0.88 + Vector3(0, y0, 0); var lo1: Vector3 = pos + d1 * r * 0.88 + Vector3(0, y0, 0)
			var mi0: Vector3 = pos + d0 * r + Vector3(0, y0 + th * 0.5, 0); var mi1: Vector3 = pos + d1 * r + Vector3(0, y0 + th * 0.5, 0)
			var hi0: Vector3 = pos + d0 * r * 0.88 + Vector3(0, y0 + th, 0); var hi1: Vector3 = pos + d1 * r * 0.88 + Vector3(0, y0 + th, 0)
			buf.tri(lo0, lo1, mi0, Vector2(), Vector2(), Vector2(), Color(c2.r * 0.6, c2.g * 0.6, c2.b * 0.6))
			buf.tri(lo1, mi1, mi0, Vector2(), Vector2(), Vector2(), Color(c2.r * 0.6, c2.g * 0.6, c2.b * 0.6))
			buf.tri(mi0, mi1, hi0, Vector2(), Vector2(), Vector2(), c2)
			buf.tri(mi1, hi1, hi0, Vector2(), Vector2(), Vector2(), c2)
		if t == 2:
			for k in range(seg):
				var a0: float = TAU * float(k) / float(seg) + 0.8; var a1: float = TAU * float(k + 1) / float(seg) + 0.8
				buf.tri(pos + Vector3(0, h, 0), pos + Vector3(cos(a0), 0, sin(a0)) * r * 0.88 + Vector3(0, h, 0), pos + Vector3(cos(a1), 0, sin(a1)) * r * 0.88 + Vector3(0, h, 0), Vector2(), Vector2(), Vector2(), Color(0.03, 0.03, 0.03))

# Vertical signboard between two track points: u runs along the board (u0..u1 of the atlas row), v up.
static func board(buf: Buf, p0: Vector3, p1: Vector3, h0: float, h1: float, row: int, rows: int) -> void:
	var v0: float = float(row) / float(rows); var v1: float = float(row + 1) / float(rows)
	var a: Vector3 = p0 + Vector3(0, h1, 0); var b: Vector3 = p1 + Vector3(0, h1, 0)
	var c: Vector3 = p1 + Vector3(0, h0, 0); var d: Vector3 = p0 + Vector3(0, h0, 0)
	var w: Color = Color(1, 1, 1)
	buf.tri_c(a, b, c, Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), w, w, w)
	buf.tri_c(a, c, d, Vector2(0, v0), Vector2(1, v1), Vector2(0, v1), w, w, w)

# flat painted rectangle lying on the ground (normal up)
static func rect(buf: Buf, c: Vector3, f: Vector3, r: Vector3, hl: float, hw: float, h: float, col: Color) -> void:
	var p: Vector3 = c + Vector3(0, h, 0)
	var a: Vector3 = p - f * hl - r * hw
	var b: Vector3 = p - f * hl + r * hw
	var d: Vector3 = p + f * hl + r * hw
	var e: Vector3 = p + f * hl - r * hw
	buf.tri_up(a, b, d, col)
	buf.tri_up(a, d, e, col)
