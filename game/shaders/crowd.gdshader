// v2 crowd (owner, 28 Nov: "the stadiums need to be full up with more supporters, and animated
// better and less pixelated"; reference: a packed crowd of shaded pixel-art fans, arms up, team
// colours). Each stand band is drawn here into its own picture at SCALE (v2_crowd.gd) times the
// game's resolution, so the fans are pixel art three times finer than the pitch, every pixel
// outlined and shaded from the top left. Nothing of any other game's art is used: every fan is
// built from circles, rounded boxes and capsules below.
//
// Layout (v2_crowd.gd): seats in staggered rows, packed so each fan's head comes up between the
// shoulders of the row behind. Front and back views: rows along x, each row half a seat across
// from the last. Side view (fans facing +x; the left-facing stand is mirrored): rows of fans down
// the stand (y), the rows half a seat apart. Fans are drawn top to bottom, so nearer rows
// (lower on screen) come over the ones behind.
//
// Per seat (fans_a / fans_b, one texel each): a: shirt RGB and bits (0-1 slot: 0 none, 1 empty
// seat, 2 fan; 2 away section; 3 flag; 4 scarf; 5 hat; 6 sleeves in the second colour);
// b: phase, looks (skin, hair, trousers), standing threshold, behaviour.
// Animated from the match (crowd_atmosphere.gd): level (the swell as the ball nears a goal),
// joy per section after a goal, chant while the home crowd sings.
shader_type canvas_item;
render_mode blend_disabled;

uniform sampler2D mask : filter_nearest;
uniform sampler2D fans_a : filter_nearest;
uniform sampler2D fans_b : filter_nearest;
uniform vec2 band = vec2(1.0);
uniform vec2 cell = vec2(7.0, 5.0);
uniform ivec2 grid = ivec2(1);
uniform int view = 0;
uniform bool mirror = false;
uniform float px = 0.3333;
uniform vec4 shadow = vec4(0.0);
uniform vec3 depth_line = vec3(0.0);
uniform vec3 seat_colour = vec3(0.7, 0.3, 0.1);
uniform vec3 home_a = vec3(1.0);
uniform vec3 home_b = vec3(0.0);
uniform vec3 away_a = vec3(1.0);
uniform vec3 away_b = vec3(0.0);
uniform float time = 0.0;
uniform float level = 0.3;
uniform vec2 joy = vec2(0.0);
uniform float chant = 0.0;

const vec3 TERRACE = vec3(0.165, 0.165, 0.19);
const vec3 NOSING = vec3(0.27, 0.27, 0.31);
const vec3 OUTLINE = vec3(0.06, 0.05, 0.07);
const vec3 POLE = vec3(0.55, 0.55, 0.55);
const vec3 MOUTH = vec3(0.35, 0.05, 0.05);
const vec3 SHOES = vec3(0.1, 0.08, 0.07);
const vec3 SKINS[4] = vec3[4](vec3(0.96, 0.74, 0.58), vec3(0.87, 0.6, 0.42), vec3(0.67, 0.43, 0.25), vec3(0.4, 0.24, 0.13));
const vec3 HAIRS[5] = vec3[5](vec3(0.13, 0.08, 0.04), vec3(0.36, 0.22, 0.09), vec3(0.85, 0.65, 0.3), vec3(0.7, 0.3, 0.1), vec3(0.6, 0.6, 0.6));
const vec3 TROUSERS[4] = vec3[4](vec3(0.15, 0.15, 0.22), vec3(0.22, 0.3, 0.45), vec3(0.3, 0.3, 0.3), vec3(0.35, 0.28, 0.2));

float sd_circle(vec2 q, vec2 c, float r) {
	return length(q - c) - r;
}

float sd_box(vec2 q, vec2 c, vec2 h, float r) {
	vec2 d = abs(q - c) - h + r;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

float sd_capsule(vec2 q, vec2 a, vec2 b, float r) {
	vec2 pa = q - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-4), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

// Three tones, lit from the top left: t > 0 towards the light.
vec3 tone(vec3 c, float t) {
	if (t > 0.35) return min(c * 1.2 + 0.04, vec3(1.0));
	if (t < -0.35) return c * 0.66;
	return c;
}

// A part: its colour inside, a one-pixel outline round it.
void paint(inout vec3 col, float d, vec3 c) {
	if (d < 0.0) col = c;
	else if (d < px) col = OUTLINE;
}

// A round part's tone from where q is on it.
float lit(vec2 q, vec2 c, float r) {
	return dot((q - c) / r, vec2(-0.7, -0.7));
}

void seat(inout vec3 col, vec2 q) {
	if (view == 2) {
		paint(col, sd_box(q, vec2(-2.1, 6.4), vec2(0.4, 2.2), 0.2), tone(seat_colour, 0.5));
		paint(col, sd_box(q, vec2(0.2, 8.5), vec2(2.4, 0.4), 0.2), seat_colour);
	} else if (view == 0) {
		paint(col, sd_box(q, vec2(0.0, 6.0), vec2(2.9, 1.9), 0.5), tone(seat_colour, 0.5));
		paint(col, sd_box(q, vec2(0.0, 8.3), vec2(2.9, 0.5), 0.2), seat_colour);
	} else {
		paint(col, sd_box(q, vec2(0.0, 8.1), vec2(3.0, 1.2), 0.4), seat_colour);
	}
}

void flag(inout vec3 col, vec2 q, vec2 hand, vec3 a, vec3 b, float ph) {
	vec2 top = hand + vec2(0.0, -6.5);
	paint(col, sd_capsule(q, hand + vec2(0.0, 1.2), top, 0.3), POLE);
	float x = q.x - top.x;
	if (x > -0.2 && x < 6.0) {
		float w = sin(x * 1.3 - time * 7.0 + ph) * 0.55 * clamp(x / 5.5, 0.0, 1.0);
		vec2 c = top + vec2(2.9, 1.9 + w);
		float d = sd_box(vec2(q.x, q.y), c, vec2(2.8, 1.8), 0.15);
		float t = sin(x * 1.3 - time * 7.0 + ph + 1.2);
		paint(col, d, tone(q.y < c.y ? a : b, t));
	}
}

// One fan (or empty seat) in its slot; q from the slot's origin (x its middle, y its top).
void slot(inout vec3 col, vec2 q, ivec2 id) {
	if (id.x < 0 || id.y < 0 || id.x >= grid.x || id.y >= grid.y) return;
	vec4 a = texelFetch(fans_a, id, 0);
	int bits = int(round(a.a * 255.0));
	int state = bits & 3;
	if (state == 0) return;
	bool has_flag = (bits & 8) != 0;
	if (q.y > 11.5 || q.y < (has_flag ? -12.0 : -6.0) || q.x < -4.8 || q.x > (has_flag ? 9.5 : 4.8)) return;
	if (state == 1) {
		seat(col, q);
		return;
	}
	vec4 b = texelFetch(fans_b, id, 0);
	float ph = b.r * 6.2832;
	int g = int(round(b.g * 255.0));
	vec3 skin = SKINS[g & 3];
	vec3 hair = HAIRS[((g >> 2) & 7) % 5];
	vec3 legs = TROUSERS[(g >> 5) & 3];
	float thr = b.b;
	float kind = b.a;
	int section = (bits >> 2) & 1;
	vec3 ta = section == 1 ? away_a : home_a;
	vec3 tb = section == 1 ? away_b : home_b;
	vec3 shirt = a.rgb;
	vec3 sleeve = (bits & 64) != 0 ? tb : shirt;
	float j = section == 1 ? joy.y : joy.x;
	float sad = section == 1 ? joy.x : joy.y;
	float ch = section == 1 ? 0.0 : chant;
	bool scarf = (bits & 16) != 0;

	// What the fan is doing.
	float down = smoothstep(0.2, 0.5, sad);
	float stand = smoothstep(thr, thr + 0.08, max(level, j * 1.2)) * (1.0 - down);
	float jump = j * abs(sin(time * 6.5 + ph)) * 1.4;
	float up = j * step(kind, 0.8);
	float scarf_up = scarf ? max(ch, j) : 0.0;
	float wave = (kind > 0.8 && kind < 0.9) ? max(j, smoothstep(0.6, 0.8, level)) : 0.0;
	float clap = 0.0;
	float osc = abs(sin(time * 9.0 + ph));
	if (kind < 0.14 && sin(time * 0.45 + ph * 3.0) > 0.2) clap = 1.0;
	if (kind < 0.45 && level > 0.55) clap = 1.0;
	if (ch > 0.5 && kind < 0.6 && !scarf) {
		clap = 1.0;
		osc = abs(sin(time * 6.0));
	}
	float on_head = down * step(kind, 0.45);
	float lift = stand * 1.6 + jump;
	float sway = sin(time * 1.1 + ph) * 0.25 + sin(time * 7.0 + ph) * 0.5 * j;
	vec2 f = vec2(q.x - sway * 0.4, q.y + lift);
	bool cheer = j > 0.3 || ch > 0.5;

	if (view != 1) seat(col, q);

	if (view == 2) {
		// Side on, facing +x.
		vec2 knee = mix(vec2(2.7, 7.9), vec2(0.4, 9.3), stand);
		vec2 foot = mix(vec2(3.0, 10.3), vec2(0.4, 10.8), stand);
		paint(col, sd_capsule(f, knee, foot, 0.85), legs);
		paint(col, sd_circle(f, foot + vec2(0.4, 0.0), 0.6), SHOES);
		paint(col, sd_capsule(f, vec2(0.0, 7.4), knee, 1.0), tone(legs, 0.5));
		paint(col, sd_box(f, vec2(-0.2, 5.7), vec2(1.5, 2.1), 0.9), tone(shirt, -f.x / 1.5 * 0.2 - (f.y - 5.7) / 2.1 * 0.7));
		vec2 hand = vec2(1.6, 7.0);
		hand = mix(hand, vec2(2.3, 4.6 + osc * 0.6), clap);
		hand = mix(hand, vec2(1.0, 0.6), on_head);
		hand = mix(hand, vec2(1.0 + sin(time * 7.0 + ph) * 0.8, -1.6), max(max(up, scarf_up), wave));
		if (has_flag) hand = vec2(1.0, -1.6);
		vec2 nc = vec2(0.4, 2.0);
		paint(col, sd_circle(f, vec2(1.95, 2.35), 0.45), skin);
		float dh = sd_circle(f, nc, 1.7);
		vec2 rel = f - nc;
		bool face = rel.x > -0.4 && rel.y > -0.5;
		vec3 hc = (bits & 32) != 0 ? tb : hair;
		paint(col, dh, face ? tone(skin, lit(f, nc, 1.7)) : tone(hc, lit(f, nc, 1.7)));
		if ((bits & 32) != 0) paint(col, sd_circle(f, nc + vec2(-0.3, -1.8), 0.55), ta);
		if (dh < 0.0 && length(rel - vec2(0.75, -0.1)) < 0.25) col = OUTLINE;
		if (cheer) paint(col, sd_circle(f, nc + vec2(1.05, 0.9), 0.3), MOUTH);
		paint(col, sd_capsule(f, vec2(0.0, 4.5), hand, 0.7), tone(sleeve, 0.0));
		paint(col, sd_circle(f, hand, 0.7), skin);
		if (has_flag) flag(col, f, hand, ta, tb, ph);
		return;
	}

	// Front and back.
	vec2 rest_l = vec2(-1.9, 7.0);
	vec2 rest_r = vec2(1.9, 7.0);
	vec2 hl = mix(rest_l, vec2(-0.35 - 0.6 * osc, 5.0), clap);
	vec2 hr = mix(rest_r, vec2(0.35 + 0.6 * osc, 5.0), clap);
	hl = mix(hl, vec2(-1.5, 0.7), on_head);
	hr = mix(hr, vec2(1.5, 0.7), on_head);
	float sw = sin(time * 7.0 + ph) * 0.7;
	float ups = max(up, scarf_up);
	vec2 sc = vec2(sin(time * 2.2) * 0.5, 0.0);
	hl = mix(hl, scarf ? vec2(-2.6, -1.0) + sc : vec2(-2.7 + sw, -1.4), ups);
	hr = mix(hr, scarf ? vec2(2.6, -1.0) + sc : vec2(2.7 + sw, -1.4), ups);
	hr = mix(hr, vec2(2.5 + sw, -1.6), wave * (1.0 - ups));
	if (has_flag) hr = vec2(2.4, -1.6);
	vec2 nc = vec2(0.0, 2.0);
	vec2 rel = f - nc;
	if (view == 0) {
		paint(col, sd_box(f, vec2(0.0, 8.7), vec2(2.0, 1.3), 0.5), legs);
	} else {
		paint(col, sd_circle(f, nc + vec2(-1.7, 0.2), 0.4), skin);
		paint(col, sd_circle(f, nc + vec2(1.7, 0.2), 0.4), skin);
	}
	paint(col, sd_box(f, vec2(0.0, 5.7), vec2(2.5, 2.1), 1.1), tone(shirt, -f.x / 2.5 * 0.8 - (f.y - 5.7) / 2.1 * 0.5));
	paint(col, sd_capsule(f, vec2(-2.0, 4.4), hl, 0.72), tone(sleeve, 0.5));
	paint(col, sd_capsule(f, vec2(2.0, 4.4), hr, 0.72), tone(sleeve, -0.5));
	if (scarf && ups > 0.5) {
		float d = sd_capsule(f, hl, hr, 0.5);
		float s = fract((f.x - hl.x) / max(hr.x - hl.x, 0.1) * 3.0);
		paint(col, d, s < 0.5 ? ta : tb);
	}
	float dh = sd_circle(f, nc, 1.75);
	vec3 hc = (bits & 32) != 0 ? tb : hair;
	if (view == 0) {
		bool top = rel.y < -0.55 + 0.25 * sin(rel.x * 2.0 + ph) || (abs(rel.x) > 1.3 && rel.y < 0.1);
		if ((bits & 32) != 0) top = rel.y < -0.35;
		paint(col, dh, top ? tone(hc, lit(f, nc, 1.75)) : tone(skin, lit(f, nc, 1.75)));
		if (dh < 0.0 && abs(rel.y - 0.15) < 0.2 && abs(abs(rel.x) - 0.6) < 0.2) col = OUTLINE;
		if (cheer) paint(col, sd_circle(f, nc + vec2(0.0, 0.9), 0.38), MOUTH);
	} else {
		paint(col, dh, rel.y > 1.0 ? skin : tone(hc, lit(f, nc, 1.75)));
		paint(col, sd_box(q, vec2(0.0, 8.1), vec2(3.0, 1.2), 0.4), seat_colour);
	}
	if ((bits & 32) != 0) paint(col, sd_circle(f, nc + vec2(0.0, -1.9), 0.6), ta);
	paint(col, sd_circle(f, hl, 0.68), skin);
	paint(col, sd_circle(f, hr, 0.68), skin);
	if (has_flag) flag(col, f, hr, ta, tb, ph);
}

void fragment() {
	vec2 p = UV * band;
	if (mirror) p.x = band.x - p.x;
	if (texture(mask, p / band).r < 0.5) {
		COLOR = vec4(0.0);
	} else {
		vec3 col = TERRACE;
		if (view == 2) {
			if (mod(p.x, cell.x) > cell.x - px * 1.5) col = NOSING;
			int c0 = int(floor(p.x / cell.x));
			float hy = cell.y * 0.5;
			int k0 = int(floor((p.y - 11.5) / hy));
			int k1 = int(floor((p.y + 12.0) / hy));
			for (int k = k0; k <= k1; k++) {
				for (int c = c0 - 1; c <= c0 + 1; c++) {
					if ((c & 1) != (k & 1)) continue;
					int r = (k - (c & 1)) / 2;
					vec2 o = vec2(float(c) * cell.x + cell.x * 0.5, float(k) * hy);
					slot(col, p - o, ivec2(c, r));
				}
			}
		} else {
			if (mod(p.y, cell.y) > cell.y - px * 1.5) col = NOSING;
			int r0 = int(floor((p.y - 11.5) / cell.y));
			int r1 = int(floor((p.y + 12.0) / cell.y));
			for (int r = r0; r <= r1; r++) {
				float off = (r & 1) == 1 ? cell.x * 0.5 : 0.0;
				int c0 = int(floor((p.x - off) / cell.x));
				for (int c = c0 - 1; c <= c0 + 1; c++) {
					vec2 o = vec2(float(c) * cell.x + off + cell.x * 0.5, float(r) * cell.y);
					slot(col, p - o, ivec2(c, r));
				}
			}
		}
		col *= mix(0.7, 1.0, clamp(dot(p, depth_line.xy) + depth_line.z, 0.0, 1.0));
		if (p.x >= shadow.x && p.x < shadow.x + shadow.z && p.y >= shadow.y && p.y < shadow.y + shadow.w) col *= 0.55;
		COLOR = vec4(col, 1.0);
	}
}
