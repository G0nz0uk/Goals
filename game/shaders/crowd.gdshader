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
uniform float fan_scale = 1.0;   // v2_crowd.gd fan_scale: the figures' size (cell is scaled to match)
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
// v2 (owner, 18 Dec: more crowd movement): a goal runs through the stands from where the ball went in
// (ripple_from, this band's px), joy_age seconds ago; then a surge of higher jumps goes round after it.
uniform vec2 ripple_from = vec2(0.0);
uniform vec2 joy_age = vec2(100.0);
const float RIPPLE = 650.0;       // px a second
const float SURGE = 420.0;
const float SURGE_EVERY = 1500.0; // px between one surge and the next
uniform vec2 applause = vec2(0.0);  // v2 (owner, 19 Dec): the share of the home / away fans clapping with the applause heard
uniform vec2 applaud = vec2(0.0);   // v2 (owner, 18 Dec): the share of the home / away fans on their feet clapping the players off
uniform int arm_style = 2;   // the raised arms: 0 straight (before 18 Dec), 1 with elbows, 2 the same a game pixel wide, as the players' (owner, 18 Dec: "arms looks too basic ... more pixelated like the players")
uniform bool winter = false;      // a snowy pitch: coats, scarves round necks, gloves (v2_crowd.gd winter)
uniform float flag_big = 1.0;   // above 1: more of the big flags, below 1: more small (v2_crowd.gd flag_share)
uniform bool home_national = false;
uniform bool away_national = false;
uniform sampler2D home_flag : filter_nearest;   // the countries' flags at an international
uniform sampler2D away_flag : filter_nearest;
uniform bool scarf_names = false;   // scarves with the team's name held up (v2_crowd.gd scarf_picture), a dot of it a dot of the crowd's
uniform sampler2D home_scarf : filter_nearest;
uniform sampler2D away_scarf : filter_nearest;
const float SCARF_REACH = 9.2;      // half the widest, as far as the loops below look
uniform vec2 leave = vec2(0.0);   // v2: the share of the home / away fans gone home (CrowdAtmosphere.leave)
// Stairs (owner, 28 Nov: "stairs in between sections and the odd person walking up and down
// them with refreshments"): a gangway every aisle_period along the stand, aisle_width wide,
// flight k centred where along - aisle_slope * across = aisle_centres[k], so the flights follow
// the stand's own walkways (v2_crowd.gd _walkways()); no seats on them. depth_range: the stand's
// back and front along its depth (y front and back on, x side on), for the sellers' walk.
// Round the corners (19 Dec): the rows bend where the place along the stand is below curve.x or above curve.y, about a
// centre curve.z across its depth; curve_angled: straight across the corner instead of round.
uniform vec3 curve = vec3(-1e6, 1e6, 0.0);
uniform bool curve_angled = false;
float curve_past(float along) { return max(max(curve.x - along, along - curve.y), 0.0); }
// Where a row (its place across the depth on the straight) is at `along`, and the other way about.
float curve_row(float row, float along) {
	float d = curve_past(along);
	if (d <= 0.0) return row;
	float r = abs(row - curve.z);
	float q = curve_angled ? min(r, r * 1.41421 - d) : sqrt(max(r * r - d * d, 0.0));
	return curve.z + sign(row - curve.z) * q;
}
float curve_flat(float across, float along) {
	float d = curve_past(along);
	if (d <= 0.0) return across;
	float q = abs(across - curve.z);
	float r = curve_angled ? max(q, (q + d) / 1.41421) : length(vec2(q, d));
	return curve.z + sign(across - curve.z) * r;
}
uniform float aisle_slope = 0.0;
uniform float aisle_centres[48];
uniform int aisle_count = 0;
uniform float aisle_width = 6.0;
uniform vec2 depth_range = vec2(0.0, 64.0);

const vec3 TERRACE = vec3(0.165, 0.165, 0.19);
const vec3 NOSING = vec3(0.27, 0.27, 0.31);
const vec3 OUTLINE = vec3(0.06, 0.05, 0.07);
const vec3 POLE = vec3(0.55, 0.55, 0.55);
const vec3 MOUTH = vec3(0.55, 0.08, 0.08);
const vec3 TEETH = vec3(0.95, 0.93, 0.88);
const vec3 SHOES = vec3(0.1, 0.08, 0.07);
const vec3 STEP_TOP = vec3(0.4, 0.4, 0.44);
const vec3 STEP_EDGE = vec3(0.44, 0.44, 0.48);   // owner: "stairs should be more flat"
const vec3 JACKET = vec3(0.95, 0.95, 0.9);
const vec3 CAP = vec3(0.8, 0.12, 0.1);
const vec3 TRAY = vec3(0.55, 0.35, 0.15);
const vec3 SKINS[6] = vec3[6](vec3(0.97, 0.77, 0.62), vec3(0.91, 0.67, 0.49), vec3(0.8, 0.56, 0.36), vec3(0.65, 0.42, 0.25), vec3(0.45, 0.28, 0.16), vec3(0.34, 0.2, 0.11));   // v2_crowd_faces.gd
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

// A fan's eyes and mouth, dot for dot like the players' (owner, 22 Dec: "I can't see their faces, I was hoping i could see their
// little eyes and mouths"): the open mouth had an outline that covered the face, eyes and all. rel: from the head's centre.
void face_front(inout vec3 col, vec2 rel, vec3 skin, bool open) {
	vec2 g = floor(rel * fan_scale / px + 0.5);
	if (abs(g.x) == 2.0 && (g.y == -1.0 || g.y == 0.0)) col = OUTLINE;
	if (open) {
		if (abs(g.x) <= 1.0 && (g.y == 2.0 || g.y == 3.0)) col = g.y == 2.0 ? TEETH : MOUTH;
	} else if (abs(g.x) <= 1.0 && g.y == 3.0) col = skin * 0.5;
}

void face_side(inout vec3 col, vec2 rel, vec3 skin, bool open) {
	vec2 g = floor(rel * fan_scale / px + 0.5);
	if (g.x == 2.0 && (g.y == 0.0 || g.y == 1.0)) col = OUTLINE;
	if (g.x >= 2.0 && g.x <= 3.0 && g.y == 3.0) col = open ? MOUTH : skin * 0.5;
	if (open && g.x == 3.0 && g.y == 2.0) col = MOUTH;
}

// Somebody to spot (v2_hidden.gd): round glasses, or the wizard's white beard and the point of his hat.
void spectacles(inout vec3 col, vec2 rel, int special, bool side) {
	vec2 g = floor(rel * fan_scale / px + 0.5);
	if (special == 3) {
		if (g.y >= 2.0 && g.y <= 8.0 - abs(g.x - (side ? 1.0 : 0.0)) && abs(g.x - (side ? 1.0 : 0.0)) <= 3.0) col = vec3(0.95);
		if (g.y <= -4.0 && g.y >= -8.0 && abs(g.x) <= (g.y + 9.0) * 0.5) col = vec3(0.2, 0.36, 0.7);
	} else if (side) {
		if (g.y == -1.0 && g.x >= 0.0 && g.x <= 3.0) col = OUTLINE;
		if (g.y == 1.0 && g.x >= 1.0 && g.x <= 3.0) col = OUTLINE;
		if (g.y == 0.0 && g.x == 2.0) col = vec3(0.95);
	} else {
		if (g.y == -1.0 && abs(g.x) <= 3.0) col = OUTLINE;
		if (g.y == 0.0 && (abs(g.x) == 1.0 || abs(g.x) == 3.0)) col = OUTLINE;
		if (g.y == 0.0 && abs(g.x) == 2.0) col = vec3(0.95);
	}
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

// v2 (owner, 13 Dec: "crowd flags varied in size, some with the team's badge and/or name"):
// seed (0-1, fixed per seat) picks the flag's size (small, middling, big on a taller pole; all
// inside the slot's reach, so no more drawing) and its design: two halves, three stripes, a
// badge (a ring and its middle in the second colour) or a band with the name across it (dark
// strokes: too small for real letters).
void flag(inout vec3 col, vec2 q, vec2 hand, vec3 a, vec3 b, float ph, float seed, int section) {
	if (distance(a, b) < 0.3) b = distance(a, vec3(0.95)) < 0.3 ? vec3(0.1) : vec3(0.95);   // a club whose two colours are alike
	float size = pow(fract(seed * 7.13), 1.0 / max(flag_big, 0.1));
	vec2 half_size = size < 0.25 ? vec2(1.7, 1.1) : (size < 0.5 ? vec2(2.3, 1.5) : (size < 0.78 ? vec2(2.9, 2.0) : vec2(3.6, 2.7)));
	float pole = size < 0.25 ? 5.2 : (size < 0.78 ? 6.5 : 8.4);
	bool national = (section == 1 ? away_national : home_national) && fract(seed * 3.7) < 0.85;
	vec2 top = hand + vec2(0.0, -pole);
	paint(col, sd_capsule(q, hand + vec2(0.0, 1.2), top, 0.3), POLE);
	float x = q.x - top.x;
	if (x > -0.2 && x < half_size.x * 2.0 + 0.4) {
		float w = sin(x * 1.3 - time * 7.0 + ph) * 0.55 * clamp(x / (half_size.x * 2.0 - 0.3), 0.0, 1.0);
		vec2 c = top + vec2(half_size.x + 0.1, half_size.y + 0.1 + w);
		float d = sd_box(vec2(q.x, q.y), c, half_size, 0.15);
		float t = sin(x * 1.3 - time * 7.0 + ph + 1.2);
		vec2 r = q - c;                                   // from the flag's middle
		vec3 cloth = q.y < c.y ? a : b;                   // two halves
		if (seed < 0.2) {
			cloth = abs(r.x) < half_size.x / 3.0 ? b : a;   // three stripes
		} else if (seed < 0.6) {
			float ring = length(r * vec2(1.0, 1.15));
			float rad = half_size.y * 0.72;
			cloth = ring < rad ? (ring > rad - 0.45 ? a * 0.55 : b) : a;   // a badge
		} else if (seed < 0.85) {
			cloth = a;
			if (abs(r.y) < half_size.y * 0.42) {          // the name on a band
				cloth = b;
				bool stroke = abs(r.y) < half_size.y * 0.24 && abs(r.x) < half_size.x * 0.8 && fract(r.x * 1.6) < 0.55;
				if (stroke) cloth = mix(b, OUTLINE, 0.85);
			}
		}
		if (national) {
			vec2 uv = clamp(r / (half_size * 2.0) + 0.5, 0.02, 0.98);
			if (mirror) uv.x = 1.0 - uv.x;
			cloth = section == 1 ? texture(away_flag, uv).rgb : texture(home_flag, uv).rgb;
		}
		paint(col, d, tone(cloth, t));
	}
}

// A raised arm with an elbow: sleeve to the elbow, bare forearm, a fist. out_x: the way the elbow
// points (-1 left, 1 right). grain: the size of its pixels (the arms are chunkier than the fan).
void arm(inout vec3 col, vec2 f, vec2 from, vec2 hand, float out_x, vec3 sleeve, vec3 skin, float grain) {
	if (grain > 0.0) {
		f = (floor(f / grain) + 0.5) * grain;
		from = (floor(from / grain) + 0.5) * grain;
		hand = (floor(hand / grain) + 0.5) * grain;
	}
	vec2 d = hand - from;
	float reach = length(d);
	vec2 side = reach > 0.01 ? vec2(-d.y, d.x) / reach : vec2(1.0, 0.0);
	if (side.x * out_x < 0.0) side = -side;
	if (abs(d.x) > abs(d.y) && side.y < 0.0) side = -side;   // hands in front: the elbow hangs down
	vec2 elbow = (from + hand) * 0.5 + side * sqrt(max(3.2 * 3.2 - reach * reach * 0.25, 0.0)) * 0.45;
	float light = out_x < 0.0 ? 0.5 : -0.5;
	if (winter) skin = sleeve * 0.9;   // a coat's sleeve to the wrist
	if (grain > 0.0) {
		// One game pixel wide, as the players' arms: the outline on the shaded side only.
		elbow = (floor(elbow / grain) + 0.5) * grain;
		float bare = sd_capsule(f, elbow, hand, 0.55 * grain);
		float clothed = sd_capsule(f, from, elbow, 0.55 * grain);
		vec2 g = f - vec2(grain, 0.0);
		if (min(sd_capsule(g, elbow, hand, 0.55 * grain), sd_capsule(g, from, elbow, 0.55 * grain)) < 0.0) col = OUTLINE;
		if (bare < 0.0) col = out_x < 0.0 ? skin : skin * 0.85;
		if (clothed < 0.0) col = tone(sleeve, light);
		if (abs(f.x - hand.x) < grain * 0.5 && abs(f.y - hand.y) < grain * 0.5) col = min(skin * 1.12, vec3(1.0));
		return;
	}
	float fat = 0.5;
	paint(col, sd_capsule(f, elbow, hand, fat), out_x < 0.0 ? skin : skin * 0.82);
	paint(col, sd_capsule(f, from, elbow, fat + 0.25), tone(sleeve, light));
	if (sd_circle(f, hand, fat + 0.15) < 0.0) col = skin;
}

// Where a cheering fan's hands are (left xy, right zw), eight drawings a second as the players'
// animations are, each fan at his own: both arms up, a fist pump, clapping overhead, both fists.
vec4 cheering(float mine, float ph) {
	float t = floor(time * 10.0 + ph * 3.0) / 10.0;
	float s = sin(t * 8.0 + ph);
	float u = 0.5 + 0.5 * s;
	if (mine < 0.35) return vec4(-2.6 + 0.5 * s, -1.2 + 0.6 * s, 2.6 + 0.5 * s, -1.2 - 0.6 * s);
	if (mine < 0.65) return vec4(-2.2, 6.6, 2.6, 1.8 - 3.6 * u);
	if (mine < 0.8) return vec4(-0.4 - 1.9 * u, -1.6 + 0.6 * u, 0.4 + 1.9 * u, -1.6 + 0.6 * u);
	return vec4(-2.7, 2.2 - 3.4 * u, 2.7, 2.2 - 3.4 * u);
}

// A scarf held between two hands, or let fly from one: waves run along it.
void held_scarf(inout vec3 col, vec2 f, vec2 from, vec2 to, float ph, vec3 a, vec3 b) {
	vec2 d = to - from;
	float s = clamp(dot(f - from, d) / max(dot(d, d), 0.01), 0.0, 1.0);
	float w = sin(s * 7.0 - time * 9.0 + ph);
	vec2 c = from + d * s + vec2(0.0, w * 0.55 * sin(s * 3.1416 * 0.75));
	paint(col, length(f - c) - 0.75, tone(fract(s * 3.0) < 0.5 ? a : b, w));
}

// A scarf with the team's name, stretched out overhead, dot for dot on the crowd's own (or letters break up). q: from the fan's slot,
// which is at seat_at; at: the scarf's middle, as q.
void name_scarf(inout vec3 col, vec2 q, vec2 seat_at, vec2 at, float ph, int section) {
	vec2 size = vec2(section == 1 ? textureSize(away_scarf, 0) : textureSize(home_scarf, 0));
	vec2 t = floor((seat_at + q * fan_scale) / px + 0.01) - floor((seat_at + at * fan_scale) / px + 0.5) + floor(size * 0.5);
	float w = sin((t.x / size.x) * 6.0 - time * 3.5 + ph);
	t.y -= (t.x < 3.0 || t.x > size.x - 4.0 ? 1.0 : 0.0) + (sin(time * 2.6 + ph) > 0.5 ? 1.0 : 0.0);   // up and down in one piece (a wave broke up the letters), the ends drooping
	if (t.x < -1.0 || t.y < -1.0 || t.x > size.x || t.y > size.y) return;
	if (t.x < 0.0 || t.y < 0.0 || t.x >= size.x || t.y >= size.y) {
		col = OUTLINE;
		return;
	}
	col = (section == 1 ? texelFetch(away_scarf, ivec2(t), 0).rgb : texelFetch(home_scarf, ivec2(t), 0).rgb) * (w < -0.6 ? 0.85 : 1.0);
}

// The same side on (owner, 22 Dec: "flags are the wrong way"): the fans face the pitch, so it runs along the stand, as the
// advertising boards do, to be read from the pitch: up the screen in the left stand, down it in the right (the mirrored one).
void name_scarf_side(inout vec3 col, vec2 q, vec2 seat_at, vec2 at, float ph, int section) {
	vec2 size = vec2(section == 1 ? textureSize(away_scarf, 0) : textureSize(home_scarf, 0));
	vec2 d = floor((seat_at + q * fan_scale) / px + 0.01) - floor((seat_at + at * fan_scale) / px + 0.5);
	float along = d.y + floor(size.x * 0.5);
	vec2 t = vec2(mirror ? along : size.x - 1.0 - along, d.x + floor(size.y * 0.5));
	t.y -= sin(time * 2.6 + ph) > 0.5 ? 1.0 : 0.0;
	if (t.x < -1.0 || t.y < -1.0 || t.x > size.x || t.y > size.y) return;
	if (t.x < 0.0 || t.y < 0.0 || t.x >= size.x || t.y >= size.y) {
		col = OUTLINE;
		return;
	}
	float w = sin((t.x / size.x) * 6.0 - time * 3.5 + ph);
	col = (section == 1 ? texelFetch(away_scarf, ivec2(t), 0).rgb : texelFetch(home_scarf, ivec2(t), 0).rgb) * (w < -0.6 ? 0.85 : 1.0);
}

// A jump, -1 to 1: down at the knees, up and over, and a bent landing. beat: 0-1 through it.
float hop(float beat) {
	if (beat < 0.22) return -0.55 * sin(beat / 0.22 * 3.1416);
	if (beat < 0.78) { float t = (beat - 0.22) / 0.56; return 4.0 * t * (1.0 - t); }
	return -0.4 * sin((beat - 0.78) / 0.22 * 3.1416);
}

// A scarf round the neck and its end hanging, in the club's two colours. at: the neck.
void neck_scarf(inout vec3 col, vec2 f, vec2 at, float wide, vec3 a, vec3 b, bool tail) {
	paint(col, sd_box(f, at, vec2(wide, 0.55), 0.3), fract((f.x - at.x) * 0.55 + 0.25) < 0.5 ? a : b);
	if (tail) paint(col, sd_box(f, at + vec2(0.9, 1.6), vec2(0.5, 1.4), 0.1), fract(f.y * 0.5) < 0.5 ? b : a);
}

// A cold day (owner, 19 Dec: "show a little mouth vapour come out of their mouths at times, not everywhere"): about
// three fans in ten, each every 5 to 8 seconds, breathe out a small cloud that drifts up and away. dir: the way he faces.
void breath(inout vec3 col, vec2 f, vec2 mouth, float dir, float ph, float kind) {
	float own = fract(kind * 41.7 + ph * 0.9);
	if (!winter || own > 0.3) return;
	float every = 5.0 + own * 10.0;
	float t = fract(time / every + ph * 0.159) * every / 1.6;
	if (t > 1.0) return;
	vec2 c = mouth + vec2(dir * (0.7 + 2.4 * t), 0.1 - 1.9 * t);
	if (min(sd_circle(f, c, 0.6 + 0.9 * t), sd_circle(f, c + vec2(-0.9 * dir, 0.5), 0.5 + 0.5 * t)) < 0.0) col = mix(col, vec3(0.94, 0.97, 1.0), 0.75 * (1.0 - t * t));
}

// A hot drink in a paper cup, its steam curling up. at: the cup's middle.
void hot_cup(inout vec3 col, vec2 f, vec2 at, float ph) {
	paint(col, sd_box(f, at, vec2(0.65, 0.85), 0.1), f.y > at.y - 0.2 && f.y < at.y + 0.5 ? vec3(0.75, 0.2, 0.12) : vec3(0.97));
	for (int i = 0; i < 2; i++) {
		float t = fract(time * 0.55 + ph * 0.31 + float(i) * 0.5);
		if (sd_circle(f, at + vec2(sin(t * 5.0 + ph) * 0.5, -1.3 - 2.6 * t), 0.35 + 0.35 * t) < 0.0) col = mix(col, vec3(0.95, 0.97, 1.0), 0.65 * (1.0 - t));
	}
}

// One fan (or empty seat) in its slot; q from the slot's origin (x its middle, y its top).
// scarf_only: just his named scarf, side on (over the fans in front of him: they are drawn after).
void slot(inout vec3 col, vec2 q, ivec2 id, vec2 at, bool scarf_only) {
	if (id.x < 0 || id.y < 0 || id.x >= grid.x || id.y >= grid.y) return;
	vec4 a = texelFetch(fans_a, id, 0);
	int bits = int(round(a.a * 255.0));
	int state = bits & 3;
	if (state == 0) return;
	bool has_flag = (bits & 8) != 0;
	bool wide = scarf_names && (bits & 16) != 0;
	bool across = wide && view != 2;
	if (q.y > 11.5 || q.y < (has_flag || wide ? -12.0 : -6.0) || q.x < (across ? -SCARF_REACH : -4.8) || q.x > (has_flag ? 10.4 : (across ? SCARF_REACH : 4.8))) return;
	if (state == 1) {
		if (!scarf_only) seat(col, q);
		return;
	}
	int special = state == 3 ? int(round(a.r * 255.0)) : -1;   // v2_hidden.gd Who: somebody to spot
	vec4 b = texelFetch(fans_b, id, 0);
	// Fans leaving a lost match: each fan's own random byte (b.a) against his end's share gone.
	float gone = ((bits >> 2) & 1) == 1 ? leave.y : leave.x;
	if (b.a < gone) {
		if (!scarf_only) seat(col, q);
		return;
	}
	int rb = int(round(b.r * 255.0));
	float ph = float(rb & 63) / 64.0 * 6.2832;
	int who = rb >> 6;                      // 0 man, 1 woman, 2 child
	bool woman = who == 1;
	bool cap = (bits & 128) != 0;
	int g = int(round(b.g * 255.0));
	vec3 skin = SKINS[(g & 3) | ((g >> 7) << 2)];
	vec3 hair = HAIRS[((g >> 2) & 7) % 5];
	vec3 legs = TROUSERS[(g >> 5) & 3];
	float thr = b.b;
	float kind = b.a;
	int section = (bits >> 2) & 1;
	vec3 ta = section == 1 ? away_a : home_a;
	vec3 tb = section == 1 ? away_b : home_b;
	vec3 shirt = a.rgb;
	vec3 sleeve = (bits & 64) != 0 ? tb : shirt;
	vec3 cap_colour = (bits & 64) != 0 ? tb : ta;
	float j = section == 1 ? joy.y : joy.x;
	float sad = section == 1 ? joy.x : joy.y;
	float mine = fract(kind * 5.31 + ph * 0.7);
	float away_from = distance(at, vec2(mirror ? band.x - ripple_from.x : ripple_from.x, ripple_from.y));
	float age = section == 1 ? joy_age.y : joy_age.x;
	j *= smoothstep(0.0, 0.3, age - away_from / RIPPLE - mine * 0.35);
	float front = (away_from - mod(age * SURGE, SURGE_EVERY)) / 50.0;
	float surge = j * exp(-front * front);
	float ch = section == 1 ? 0.0 : chant;
	bool scarf = (bits & 16) != 0;
	float warm = fract(b.a * 97.3 + ph * 1.7);
	bool named = wide && who != 2 && fract(kind * 31.7 + ph * 0.9) < 0.5;
	float held = named && fract(time / 40.0 + ph * 0.159 + kind * 3.1) < 0.35 ? 1.0 : 0.0;   // 14 s in every 40, each at his own time
	bool wrapped = winter && !scarf && warm < 0.55;          // a scarf round the neck
	vec3 wrap_a = warm < 0.4 ? ta : vec3(0.75, 0.72, 0.66);   // the club's, or a plain one
	vec3 wrap_b = warm < 0.4 ? tb : vec3(0.55, 0.5, 0.45);

	// His bobble hat: the club's second colour; in the snow the club's either way round, or plain wool.
	vec3 wool = tb;
	vec3 bobble = ta;
	if (winter) {
		float knit = fract(b.a * 53.9 + ph * 2.3);
		if (knit < 0.35) { wool = ta; bobble = tb; }
		else if (knit >= 0.6) {
			wool = knit < 0.7 ? vec3(0.16, 0.18, 0.26) : (knit < 0.8 ? vec3(0.42, 0.42, 0.46) : (knit < 0.9 ? vec3(0.2, 0.36, 0.28) : vec3(0.6, 0.42, 0.18)));
			bobble = wool * 1.35;
		}
	}

	if (special >= 0) {
		woman = special == 1;
		skin = SKINS[0];
		hair = special == 3 ? vec3(0.95) : (special == 2 ? HAIRS[0] : HAIRS[1]);
		legs = special == 2 ? vec3(0.12) : (special == 3 ? vec3(0.75, 0.13, 0.12) : vec3(0.2, 0.36, 0.68));
		wool = special == 3 ? vec3(0.2, 0.36, 0.7) : (special == 2 ? vec3(0.95, 0.8, 0.15) : vec3(0.95, 0.93, 0.9));
		bobble = special == 3 ? wool : (special == 2 ? vec3(0.1) : vec3(0.85, 0.15, 0.13));
		wrapped = false;
	}

	// What the fan is doing.
	float down = smoothstep(0.2, 0.5, sad);
	// v2 (owner, 7 Dec: "the odd person stands up and points as if shouting"): one fan in about
	// fifteen (kind 0.6-0.667) now and then (a 3 s spell in each 25 s, each at his own time)
	// stands, points at the pitch and shouts. Not while his side celebrates or despairs.
	float spell = fract(time / 25.0 + ph * 0.159 + kind * 7.3);
	float shout = (kind > 0.6 && kind < 0.667) ? smoothstep(0.0, 0.01, spell) * (1.0 - smoothstep(0.11, 0.12, spell)) : 0.0;
	shout *= (1.0 - down) * (1.0 - smoothstep(0.2, 0.3, j));
	float stand = max(smoothstep(thr, thr + 0.08, max(level, j * 1.2)) * (1.0 - down), shout);
	float leap = j * hop(fract(time * (1.5 + 0.5 * mine) + ph * 0.159));
	float bend = max(-leap, 0.0);
	float jump = leap * (1.5 + 0.9 * surge) * (has_flag ? 0.5 : 1.0);
	float up = j * step(kind, 0.8);
	held *= 1.0 - down;
	stand = max(stand, held);
	float scarf_up = scarf ? max(max(ch, j), held) : 0.0;
	float wave = (kind > 0.8 && kind < 0.9) ? max(j, smoothstep(0.6, 0.8, level)) : 0.0;
	float clap = 0.0;
	float osc = abs(sin(time * 9.0 + ph));
	if (kind < 0.14 && sin(time * 0.45 + ph * 3.0) > 0.2) clap = 1.0;
	if (kind < 0.45 && level > 0.55) clap = 1.0;
	if (ch > 0.5 && kind < 0.6 && !scarf) {
		clap = 1.0;
		osc = abs(sin(time * 6.0));
	}
	float ovation = 0.0;
	if (!has_flag && mine < (section == 1 ? applaud.y : applaud.x)) {
		ovation = 1.0;
		clap = 1.0;
		osc = abs(sin(time * (7.5 + mine * 3.0) + ph));   // each at his own pace
		if (mine < 0.72) stand = 1.0;
	}
	float along_ = section == 1 ? applause.y : applause.x;
	if (!has_flag && ovation < 0.5 && mine < along_) {   // in their seats, the keenest few on their feet
		ovation = 1.0;
		clap = 1.0;
		osc = abs(sin(time * (7.5 + mine * 3.0) + ph));
		if (mine < along_ * 0.25) stand = 1.0;
	}
	float on_head = down * step(kind, 0.45);
	float lift = stand * 1.6 + jump;
	float sway = sin(time * 1.1 + ph) * 0.25 + sin(time * 7.0 + ph) * 0.5 * j;
	vec2 f = vec2(q.x - sway * 0.4, q.y + lift);
	if (who == 2) f = vec2(f.x / 0.72, (f.y - 10.0) / 0.72 + 10.0);   // a child: smaller, lower
	if (special >= 0) {      // his stripes; the wizard's robe
		bool band_ = mod(floor(f.y + 0.4), 2.0) < 1.0;
		shirt = special == 3 ? vec3(0.8, 0.14, 0.12) : (special == 2 ? (band_ ? vec3(0.95, 0.8, 0.15) : vec3(0.12)) : (band_ ? vec3(0.86, 0.14, 0.12) : vec3(0.96, 0.94, 0.9)));
		sleeve = shirt;
	}
	bool cheer = j > 0.3 || ch > 0.5 || shout > 0.5;
	float jab = sin(time * 11.0 + ph) * 0.35;   // the pointing arm jabs as he shouts

	if (scarf_only) {
		if (named && scarf_up > 0.5) name_scarf_side(col, q, at, vec2(3.0, -0.6) - (f - q), ph, section);
		return;
	}
	if (view != 1) seat(col, q);

	// Clapping with the new arms: two drawings, hands apart and together.
	float open = osc > 0.45 ? 1.0 : 0.0;
	bool clapping = arm_style > 0 && clap > 0.5 && !has_flag && !scarf && on_head < 0.5 && shout < 0.5;
	bool over = ovation > 0.5 && mine < 0.45;   // some clap above their heads
	bool flying = scarf && !named && mine < 0.4 && j > 0.3;   // whirls his scarf round his head
	vec2 whirl = vec2(cos(time * 9.0 + ph) * 3.0, sin(time * 9.0 + ph) * 1.3 - 0.4);

	// A cold day: about one in nine has a hot drink, held at his chest and sipped now and then.
	bool drinks = winter && !has_flag && !scarf && who != 2 && fract(kind * 67.1 + ph * 1.3) < 0.11
		&& clap < 0.5 && max(up, wave) < 0.05 && on_head < 0.5 && shout < 0.5;
	float sip = fract(time / 9.0 + ph * 0.159);
	sip = smoothstep(0.0, 0.05, sip) * (1.0 - smoothstep(0.2, 0.25, sip));

	if (view == 2) {
		// Side on, facing +x.
		vec2 knee = mix(vec2(2.7, 7.9), vec2(0.4, 9.3), stand);
		vec2 foot = mix(vec2(3.0, 10.3), vec2(0.4, 10.8), stand);
		knee += vec2(2.2 * bend + 0.8 * max(leap, 0.0), -0.2 * bend) * stand;   // knees bent before and after a jump, drawn up in it
		foot += vec2(-0.7 * max(leap, 0.0), -bend * 1.5);
		paint(col, sd_capsule(f, knee, foot, 0.85), legs);
		paint(col, sd_circle(f, foot + vec2(0.4, 0.0), 0.6), SHOES);
		paint(col, sd_capsule(f, vec2(0.0, 7.4), knee, 1.0), tone(legs, 0.5));
		if (winter) paint(col, sd_capsule(f, vec2(0.0, 7.2), knee, 1.25), tone(shirt, -0.5));   // the coat over the lap
		paint(col, sd_box(f, vec2(-0.2, 5.7), vec2(winter ? 1.75 : 1.5, 2.1), 0.9), tone(shirt, -f.x / 1.5 * 0.2 - (f.y - 5.7) / 2.1 * 0.7));
		vec2 hand = vec2(1.6, 7.0);
		hand = mix(hand, ovation > 0.5 ? vec2(2.5, 2.9 + osc * 1.7) : vec2(2.3, 4.6 + osc * 0.6), clap);
		hand = mix(hand, vec2(1.0, 0.6), on_head);
		hand = mix(hand, vec2(1.0 + sin(time * 7.0 + ph) * 0.8, -1.6), max(max(up, scarf_up), wave));
		if (has_flag) hand = vec2(1.0, -1.6);
		hand = mix(hand, vec2(3.6 + jab, 2.6), shout);   // pointing out at the pitch
		if (drinks) hand = mix(vec2(2.6, 5.3), vec2(2.3, 3.9), sip);
		float raised = max(up, wave);
		bool jointed = (arm_style > 0 && raised > 0.05 && !has_flag && !scarf) || clapping;
		float grain = arm_style == 2 ? 1.0 : 0.0;
		if (jointed) {
			vec4 hands = cheering(mine, ph);
			float at_hands = ovation > 0.5 ? 3.2 : 4.6;
			vec2 low = !clapping ? vec2(1.6, 7.0) : (over ? vec2(1.4 + open * 1.2, -1.2) : vec2(2.7, at_hands + open * 0.8));
			vec2 low_far = !clapping ? vec2(1.6, 7.0) : (over ? vec2(1.4 - open * 1.2, -1.2) : vec2(2.7, at_hands - open * 0.8));
			hand = mix(low, vec2(hands.z * 0.8, hands.w), raised);
			vec2 far = mix(low_far, vec2(1.2 - hands.x * 0.6, hands.y), raised);
			arm(col, f, vec2(0.7, 4.4), far, 1.0, sleeve * 0.8, skin * 0.85, grain);
		}
		if (wrapped) neck_scarf(col, f, vec2(0.5, 4.1), 1.6, wrap_a, wrap_b, true);
		vec2 nc = vec2(0.4, 2.0);
		if (woman) paint(col, sd_box(f, nc + vec2(-0.8, 1.4), vec2(0.95, 1.6), 0.7), tone(hair, 0.0));
		paint(col, sd_circle(f, vec2(1.95, 2.35), 0.45), skin);
		float dh = sd_circle(f, nc, 1.7);
		vec2 rel = f - nc;
		bool face = rel.x > -0.4 && rel.y > -0.5;
		vec3 hc = (bits & 32) != 0 ? wool : hair;
		paint(col, dh, face ? tone(skin, lit(f, nc, 1.7)) : tone(hc, lit(f, nc, 1.7)));
		if (winter && (bits & 32) != 0 && dh < 0.0) {   // the hat down to his ears, hair below it
			if (rel.y < -0.1) col = tone(wool, lit(f, nc, 1.7));
			else if (!face) col = tone(hair, lit(f, nc, 1.7));
		}
		if ((bits & 32) != 0) paint(col, sd_circle(f, nc + vec2(-0.3, -1.8), 0.55), bobble);
		if (cap) {
			if (dh < 0.0 && rel.y < -0.45) col = tone(cap_colour, lit(f, nc, 1.7));
			paint(col, sd_box(f, nc + vec2(1.7, -0.55), vec2(0.9, 0.22), 0.1), cap_colour * 0.75);
		}
		if (dh < 0.0) face_side(col, rel, skin, cheer);
		if (special >= 0) spectacles(col, rel, special, true);
		if (jointed) {
			arm(col, f, vec2(0.0, 4.5), hand, 1.0, sleeve, skin, grain);
		} else {
			paint(col, sd_capsule(f, vec2(0.0, 4.5), hand, 0.7), tone(sleeve, 0.0));
			paint(col, sd_circle(f, hand, 0.7), skin);
		}
		if (drinks) hot_cup(col, f, hand + vec2(0.5, -0.9), ph);
		breath(col, f, nc + vec2(1.7, 0.9), 1.0, ph, kind);
		if (scarf && !named && scarf_up > 0.5) held_scarf(col, f, hand, hand + (flying ? whirl : vec2(-3.2, 0.5)), ph, ta, tb);
		if (has_flag) flag(col, f, hand, ta, tb, ph, fract(sin(dot(vec2(id), vec2(12.9898, 78.233))) * 43758.5453), section);
		return;
	}

	// Front and back.
	vec2 rest_l = vec2(-1.9, 7.0);
	vec2 rest_r = vec2(1.9, 7.0);
	vec2 hl = mix(rest_l, vec2(-0.35 - (0.6 + 1.1 * ovation) * osc, 5.0 - 0.9 * ovation), clap);
	vec2 hr = mix(rest_r, vec2(0.35 + (0.6 + 1.1 * ovation) * osc, 5.0 - 0.9 * ovation), clap);
	hl = mix(hl, vec2(-1.5, 0.7), on_head);
	hr = mix(hr, vec2(1.5, 0.7), on_head);
	float sw = sin(time * 7.0 + ph) * 0.7;
	float ups = max(up, scarf_up);
	vec2 sc = vec2(sin(time * 2.2) * 0.5, 0.0);
	hl = mix(hl, scarf ? vec2(-2.6, -1.0) + sc : vec2(-2.7 + sw, -1.4), ups);
	hr = mix(hr, scarf ? vec2(2.6, -1.0) + sc : vec2(2.7 + sw, -1.4), ups);
	hr = mix(hr, vec2(2.5 + sw, -1.6), wave * (1.0 - ups));
	if (has_flag) hr = vec2(2.4, -1.6);
	if (flying) {
		hl = vec2(-2.4, 6.4);
		hr = vec2(1.5, -1.0);
	}
	hr = mix(hr, vec2(3.0, 1.2 + jab), shout);   // one arm out and up, pointing at the pitch
	bool jointed = (arm_style > 0 && ups > 0.05 && !has_flag && !scarf) || clapping;
	if (jointed) {
		vec4 hands = cheering(mine, ph);
		float high = over ? -1.0 : (ovation > 0.5 ? 3.6 : 5.0);
		hl = mix(clapping ? vec2(-0.5 - open * 1.4, high) : rest_l, hands.xy, ups);
		hr = mix(clapping ? vec2(0.5 + open * 1.4, high) : rest_r, hands.zw, ups);
	}
	if (drinks && view == 0) {
		hr = mix(vec2(0.9, 5.6), vec2(0.6, 3.9), sip);
		hl = vec2(-0.5, 5.8);
	}
	float grain = arm_style == 2 ? 1.0 : 0.0;
	vec2 nc = vec2(0.0, 2.0);
	vec2 rel = f - nc;
	if (view == 0) {
		paint(col, sd_box(f, vec2(0.0, 8.7), vec2(2.0, 1.3), 0.5), legs);
		if (winter) paint(col, sd_box(f, vec2(0.0, 8.0), vec2(2.5, 1.2), 0.4), tone(shirt, -f.x / 2.5 * 0.8));   // a long coat
	} else {
		paint(col, sd_circle(f, nc + vec2(-1.7, 0.2), 0.4), skin);
		paint(col, sd_circle(f, nc + vec2(1.7, 0.2), 0.4), skin);
	}
	// From behind (the owner, 31 Dec: "fans facing wrong way at the bottom again"): what he does in front of him is hidden by his back.
	// The hands in his lap, clapping or round a scarf were drawn over it, and with the skin under his hair he seemed to face us.
	bool behind = view == 1;
	if (behind) {
		if (jointed) {
			arm(col, f, vec2(-2.0, 4.4), hl, -1.0, sleeve, skin, grain);
			arm(col, f, vec2(2.0, 4.4), hr, 1.0, sleeve, skin, grain);
		} else {
			paint(col, sd_capsule(f, vec2(-2.0, 4.4), hl, 0.72), tone(sleeve, 0.5));
			paint(col, sd_capsule(f, vec2(2.0, 4.4), hr, 0.72), tone(sleeve, -0.5));
			paint(col, sd_circle(f, hl, 0.68), skin);
			paint(col, sd_circle(f, hr, 0.68), skin);
		}
	}
	paint(col, sd_box(f, vec2(0.0, 5.7), vec2(2.5, 2.1), 1.1), tone(shirt, -f.x / 2.5 * 0.8 - (f.y - 5.7) / 2.1 * 0.5));
	if (behind && !jointed) {   // his upper arms, at his sides
		if (hl.y > 4.4) paint(col, sd_capsule(f, vec2(-2.2, 4.6), vec2(-2.3, 6.4), 0.55), tone(sleeve, 0.5));
		if (hr.y > 4.4) paint(col, sd_capsule(f, vec2(2.2, 4.6), vec2(2.3, 6.4), 0.55), tone(sleeve, -0.5));
	}
	if (winter && view == 0 && abs(f.x) < px * 0.6 && f.y > 4.2 && f.y < 9.0) col = shirt * 0.5;   // its zip
	if (wrapped) neck_scarf(col, f, vec2(0.0, 3.95), 1.75, wrap_a, wrap_b, view == 0);
	if (!behind && jointed) {
		arm(col, f, vec2(-2.0, 4.4), hl, -1.0, sleeve, skin, grain);
		arm(col, f, vec2(2.0, 4.4), hr, 1.0, sleeve, skin, grain);
	} else if (!behind) {
		paint(col, sd_capsule(f, vec2(-2.0, 4.4), hl, 0.72), tone(sleeve, 0.5));
		paint(col, sd_capsule(f, vec2(2.0, 4.4), hr, 0.72), tone(sleeve, -0.5));
	}
	if (named && ups > 0.5) {
		name_scarf(col, q, at, vec2(sc.x, hl.y - 2.5) - (f - q), ph, section);
	} else if (scarf && ups > 0.5) {
		held_scarf(col, f, flying ? hr : hl, flying ? hr + whirl : hr, ph, ta, tb);
	}
	float dh = sd_circle(f, nc, 1.75);
	vec3 hc = (bits & 32) != 0 ? wool : hair;
	if (woman && view == 0) {
		// Long hair either side of the face, down to the shoulders (not under the chin).
		float dl = min(sd_box(f, nc + vec2(-1.45, 1.2), vec2(0.65, 1.6), 0.5), sd_box(f, nc + vec2(1.45, 1.2), vec2(0.65, 1.6), 0.5));
		paint(col, dl, tone(hair, -f.x * 0.3));
	}
	if (view == 0) {
		bool top = rel.y < -0.55 + 0.25 * sin(rel.x * 2.0 + ph) || (abs(rel.x) > 1.3 && rel.y < 0.1);
		if (woman) top = top || rel.y < -0.4;
		if ((bits & 32) != 0) top = rel.y < -0.35;
		paint(col, dh, top ? tone(hc, lit(f, nc, 1.75)) : tone(skin, lit(f, nc, 1.75)));
		if (cap) {
			if (dh < 0.0 && rel.y < -0.35) col = tone(cap_colour, lit(f, nc, 1.75));
			paint(col, sd_box(f, nc + vec2(0.0, -0.3), vec2(1.95, 0.28), 0.12), cap_colour * 0.75);
		}
		if (dh < 0.0) face_front(col, rel, skin, cheer);
		if (special >= 0) spectacles(col, rel, special, false);
	} else {
		if (!woman) paint(col, sd_box(f, nc + vec2(0.0, 1.8), vec2(0.5, 0.5), 0.1), skin * 0.85);   // the back of his neck, no wider
		paint(col, dh, tone((bits & 32) != 0 && rel.y > 0.9 ? hair : hc, lit(f, nc, 1.75)));
		if (woman) paint(col, sd_box(f, nc + vec2(0.0, 1.6), vec2(1.65, 1.6), 0.8), tone(hair, lit(f, nc, 1.75)));
		if (cap && dh < 0.0 && rel.y < -0.35) col = tone(cap_colour, lit(f, nc, 1.75));
		paint(col, sd_box(q, vec2(0.0, 8.1), vec2(3.0, 1.2), 0.4), seat_colour);
	}
	if ((bits & 32) != 0) paint(col, sd_circle(f, nc + vec2(0.0, -1.9), 0.6), bobble);
	if (!jointed && (!behind || on_head > 0.5)) {
		paint(col, sd_circle(f, hl, 0.68), skin);
		paint(col, sd_circle(f, hr, 0.68), skin);
	}
	if (view == 0) {
		if (drinks) hot_cup(col, f, hr + vec2(-0.4, -0.7), ph);
		breath(col, f, nc + vec2(0.0, 1.0), ph > 3.1416 ? 1.0 : -1.0, ph, kind);
	}
	if (has_flag) flag(col, f, hr, ta, tb, ph, fract(sin(dot(vec2(id), vec2(12.9898, 78.233))) * 43758.5453), section);
}

float hash1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

// The nearest flight of stairs: (distance along the stand from its middle, measured along the
// walkways' slant; its number k). As v2_crowd.gd stair_offset().
vec2 stair(float along, float across) {
	if (curve_past(along) > 0.0) return vec2(1e4, -1.0);   // the corner's are in the picture
	float s = along - aisle_slope * across;
	vec2 best = vec2(1e6, -1.0);
	for (int k = 0; k < aisle_count; k++) {
		if (abs(s - aisle_centres[k]) < abs(best.x)) best = vec2(s - aisle_centres[k], float(k));
	}
	return best;
}

// A seller on gangway k (some gangways only): walking up and down the steps with a tray of
// drinks, pausing at each end. q from the gangway's middle (across) and the stand's back.
// carry: instead, on a cold day, a fan in a coat and hat bringing two hot drinks down to his seat (owner, 19 Dec:
// "show some drinking hot drinks too and walking down with them"), and going up again without them.
void seller(inout vec3 col, vec2 q, float k, float along, bool carry) {
	if (carry ? hash1(k + 11.0) > 0.7 : hash1(k) > 0.55) return;
	vec3 JACKET_ = JACKET;
	vec3 CAP_ = CAP;
	float number = k;
	if (carry) {
		float cloth = hash1(k + 13.0);
		JACKET_ = cloth < 0.3 ? home_a * 0.85 : (cloth < 0.55 ? vec3(0.14, 0.16, 0.24) : (cloth < 0.8 ? vec3(0.3, 0.2, 0.13) : vec3(0.18, 0.3, 0.2)));
		CAP_ = hash1(k + 17.0) < 0.6 ? home_b : vec3(0.45);
		k += 41.0;
	}
	float span = max(depth_range.y - depth_range.x - 11.0, 1.0);
	float c = time * (0.035 + 0.02 * hash1(k + 3.0)) + hash1(k + 7.0);
	float tri = abs(fract(c) * 2.0 - 1.0);
	float at = smoothstep(0.08, 0.92, tri) * span;
	bool towards = fract(c) > 0.5;               // walking down towards the pitch
	float moving = tri > 0.08 && tri < 0.92 ? 1.0 : 0.0;
	float walk = sin(time * 9.0 + k) * moving;
	if (view == 2) {
		// Side on: the walk runs across the stand (x, towards the pitch +x), the seller upright
		// on the gangway, facing the way they walk; g: across the screen, then down from the cap.
		float dir = towards ? 1.0 : -1.0;
		// q.y is measured along the slanting flight: put it back upright at the seller.
		vec2 g = vec2((q.x - at - 3.0) * dir, q.y + aisle_slope * (q.x - at - 3.0) + 8.0);
		if (abs(g.x) > 5.0 || g.y < -1.0 || g.y > 11.5) return;
		paint(col, sd_capsule(g, vec2(0.0, 7.4), vec2(walk * 1.2, 10.4), 0.8), TROUSERS[0] * 0.8);
		paint(col, sd_capsule(g, vec2(0.0, 7.4), vec2(-walk * 1.2, 10.4), 0.8), TROUSERS[0]);
		paint(col, sd_box(g, vec2(0.0, 5.6), vec2(1.5, 2.1), 0.8), tone(JACKET_, -g.x * 0.3));
		if (!carry) {
			paint(col, sd_box(g, vec2(1.8, 5.0), vec2(1.3, 0.6), 0.2), TRAY);
			paint(col, sd_circle(g, vec2(1.3, 4.1), 0.45), vec3(0.95));
			paint(col, sd_circle(g, vec2(2.4, 4.1), 0.45), CAP);
		} else if (towards) {
			paint(col, sd_capsule(g, vec2(0.2, 4.6), vec2(2.4, 5.3), 0.6), JACKET_ * 0.8);
			hot_cup(col, g, vec2(3.0, 4.5), number);
		} else {
			paint(col, sd_capsule(g, vec2(0.0, 4.6), vec2(walk * 1.2, 7.0), 0.6), JACKET_ * 0.8);
		}
		paint(col, sd_circle(g, vec2(0.3, 2.0), 1.6), tone(SKINS[int(hash1(k + 1.0) * 4.0)], lit(g, vec2(0.3, 2.0), 1.6)));
		paint(col, sd_box(g, vec2(0.1, 0.8), vec2(1.6, 0.6), 0.4), CAP_);
		if (carry) paint(col, sd_circle(g, vec2(0.0, -0.1), 0.5), JACKET_);
		return;
	}
	float fy = q.y - (view == 1 ? span - at : at);
	vec2 f = vec2(q.x + aisle_slope * fy, fy);
	if (abs(f.x) > 5.0 || f.y < -1.0 || f.y > 11.5) return;
	bool face = towards != (view == 1);
	paint(col, sd_capsule(f, vec2(-0.9, 7.4), vec2(-0.9, 10.2 - max(walk, 0.0) * 0.8), 0.8), TROUSERS[0]);
	paint(col, sd_capsule(f, vec2(0.9, 7.4), vec2(0.9, 10.2 - max(-walk, 0.0) * 0.8), 0.8), TROUSERS[0]);
	paint(col, sd_box(f, vec2(0.0, 5.6), vec2(2.2, 2.1), 1.0), tone(JACKET_, -f.x / 2.2 * 0.8));
	vec3 skin = SKINS[int(hash1(k + 1.0) * 4.0)];
	if (carry) {
		for (int i = -1; i <= 1; i += 2) {
			vec2 hold = towards ? vec2(float(i) * 2.9, 5.6) : vec2(float(i) * 2.5, 7.0);
			paint(col, sd_capsule(f, vec2(float(i) * 1.9, 4.5), hold, 0.65), JACKET_ * 0.85);
			if (towards) hot_cup(col, f, hold + vec2(0.0, -0.9), number + float(i));
		}
	} else if (face) {
		paint(col, sd_box(f, vec2(0.0, 5.4), vec2(3.0, 0.8), 0.2), TRAY);
		for (int i = 0; i < 3; i++) {
			paint(col, sd_circle(f, vec2(-1.8 + float(i) * 1.8, 4.5), 0.55), i == 1 ? CAP : vec3(0.95));
		}
		paint(col, sd_circle(f, vec2(-2.6, 5.6), 0.6), skin);
		paint(col, sd_circle(f, vec2(2.6, 5.6), 0.6), skin);
	}
	vec2 nc = vec2(0.0, 2.0);
	paint(col, sd_circle(f, nc, 1.6), tone(face ? skin : HAIRS[0], lit(f, nc, 1.6)));
	if (face && sd_circle(f, nc, 1.6) < 0.0 && abs(f.y - 2.2) < 0.2 && abs(abs(f.x) - 0.55) < 0.2) col = OUTLINE;
	paint(col, sd_box(f, vec2(0.0, 0.8), vec2(1.7, 0.7), 0.5), CAP_);
	if (face && !carry) paint(col, sd_box(f, vec2(0.0, 1.5), vec2(1.9, 0.25), 0.1), CAP * 0.7);
	if (carry) paint(col, sd_circle(f, vec2(0.0, -0.2), 0.55), JACKET_);
}

// Whether q may be on an empty seat (seat() and its outline).
bool on_seat(vec2 q) {
	if (view == 2) return q.x > -2.55 - px && q.x < 2.65 + px && q.y > 4.15 - px && q.y < 8.95 + px;
	if (view == 0) return abs(q.x) < 2.95 + px && q.y > 4.05 - px && q.y < 8.85 + px;
	return abs(q.x) < 3.05 + px && q.y > 6.85 - px && q.y < 9.35 + px;
}

// Whether anything of the fan or seat in a slot may be at q: the quick answer, before he is worked out (slot). A fan
// with nothing of his own going on (no goal, snow, flag or applause, nor one of those who wave or shout) keeps to his
// seat and the outline of his head, arms and legs: the rest of his slot, over half of it, is passed by. 20 Dec, again
// for the Steam Deck: round a curved corner the fans are further apart, so most dots had several worked out for nothing.
// The figures are the widest of slot()'s parts; tests/crowd_shader_probe.gd checks the picture is the same without this.
uniform bool quick = true;
bool reaches(vec2 q, ivec2 id) {
	if (q.y > 11.5 || q.y < -12.0 || q.x < (scarf_names ? -SCARF_REACH : -4.8) || q.x > 10.4) return false;
	if (id.x < 0 || id.y < 0 || id.x >= grid.x || id.y >= grid.y) return false;
	int bits = int(round(texelFetch(fans_a, id, 0).a * 255.0));
	if ((bits & 3) == 0) return false;
	if (!quick) return true;
	if ((bits & 3) == 1) return on_seat(q);
	if ((bits & 8) != 0) return true;
	if (scarf_names && (bits & 16) != 0) return q.x <= (view == 2 ? 4.8 : SCARF_REACH);
	if (q.y < -6.0 || q.x > 4.8 || q.x < -4.8) return false;
	if ((bits & 3) == 3) return true;   // somebody to spot
	if (winter || joy.x + joy.y > 0.0 || arm_style != 2) return true;
	vec4 b = texelFetch(fans_b, id, 0);
	bool away = (bits & 4) != 0;
	if (b.a < (away ? leave.y : leave.x)) return on_seat(q);
	float kind = b.a;
	if ((level > 0.6 && kind >= 0.8 && kind <= 0.9) || (kind > 0.6 && kind < 0.667)) return true;   // waving, shouting
	if (!away && chant > 0.0 && (bits & 16) != 0) return true;                                        // his scarf up
	int rb = int(round(b.r * 255.0));
	float claps = max(away ? applaud.y : applaud.x, away ? applause.y : applause.x);
	if (claps > 0.0 && fract(kind * 5.31 + float(rb & 63) / 64.0 * 6.2832 * 0.7) <= claps) return true;
	if (on_seat(q)) return true;
	// On his feet or not, and a child's smaller figure, as slot() has them; then the outline.
	vec2 f = vec2(q.x, q.y + smoothstep(b.b, b.b + 0.08, level) * 1.6);
	if ((rb >> 6) == 2) f = vec2(f.x / 0.72, (f.y - 10.0) / 0.72 + 10.0);
	float m = px + 0.2;   // the outline, and his swaying
	if (view == 2) {
		if (f.y < 1.2 - px) return f.y > -0.4 - m && f.x > -1.0 - m && f.x < 1.8 + m;
		if (f.y < 2.95) return f.x > -1.4 - m && f.x < 3.0 + m;
		return f.x > (f.y > 8.8 ? -0.9 : -1.75) - m && f.x < 4.05 + m;
	}
	if (f.y < 1.4 - px) return f.y > -0.55 - m && abs(f.x) < 1.6 + m;
	if (f.y < 3.65 - px) return abs(f.x) < 2.15 + m;
	if (f.y < 7.85 + px) return f.x > -2.8 - m && f.x < (kind < 0.6 ? 3.8 : 2.8) + m;   // clapping: his elbows
	return view == 0 && abs(f.x) < 2.05 + m && f.y < 10.05 + m;
}

void fragment() {
	vec2 p = UV * band;
	if (mirror) p.x = band.x - p.x;
	if (texture(mask, p / band).r < 0.5) {
		COLOR = vec4(0.0);
	} else {
		vec3 col = TERRACE;
		vec2 f = view == 2 ? vec2(curve_flat(p.x, p.y), p.y) : vec2(p.x, curve_flat(p.y, p.x));   // as on the straight
		if (view == 2) {
			if (mod(f.x, cell.x) > cell.x - px * 1.5) col = NOSING;
			bool on_stairs = abs(stair(p.y, p.x).x) < aisle_width * 0.5;
			if (on_stairs) {
				col = mod(p.x, cell.x) > cell.x - px ? STEP_EDGE : STEP_TOP;
			}
			float hy = cell.y * 0.5;
			int k0 = int(floor((p.y - 11.5 * fan_scale) / hy));
			int k1 = int(floor((p.y + 12.0 * fan_scale) / hy));
			// Nobody leans over the stairs (owner, 29 Nov: "there are no stairs between
			// sections": the fans either side covered them).
			if (on_stairs) k1 = k0 - 1;
			// Nearest first, and no further once something is hit (20 Dec: the Steam Deck; every dot had all five or so fans
			// that reach it worked out, for the last to cover the rest). Each turn looks on quickly to the next fan who
			// may be there, then works him out: dots side by side wait for one another, so they do the slow part together.
			// Snow's breath and steam are seen through: back to front, all of them.
			int all = (k1 - k0 + 1) * 3;
			int i = 0;
			// The named scarves first, for they go over everyone; few dots are in the narrow strip one can be in.
			for (int s = 0; scarf_names && s < all; s++) {
				int k = k1 - s / 3;
				int c = int(floor(curve_flat(p.x, float(k) * hy) / cell.x)) + 1 - s % 3;
				if ((c & 1) != (k & 1)) continue;
				vec2 o = vec2(curve_row(float(c) * cell.x + cell.x * 0.5, float(k) * hy), float(k) * hy);
				vec2 q = (p - o) / fan_scale;
				if (q.x < 1.0 || q.x > 4.8 || q.y > 11.5 || q.y < -12.0) continue;
				ivec2 id = ivec2(c, (k - (c & 1)) / 2);
				if (id.x < 0 || id.y < 0 || id.x >= grid.x || id.y >= grid.y) continue;
				if ((int(round(texelFetch(fans_a, id, 0).a * 255.0)) & 19) != 18) continue;   // a fan with a scarf
				vec3 got = vec3(-1.0);
				slot(got, q, id, o, true);
				if (got.r >= 0.0) {
					col = got;
					i = all;   // nothing else to see here
					break;
				}
			}
			for (int turn = 0; turn < 48; turn++) {
				vec2 q = vec2(0.0);
				vec2 o = vec2(0.0);
				ivec2 id = ivec2(-1);
				bool found = false;
				for (; i < all && !found; i++) {
					int k = winter ? k0 + i / 3 : k1 - i / 3;
					int c = int(floor(curve_flat(p.x, float(k) * hy) / cell.x)) + (winter ? i % 3 - 1 : 1 - i % 3);
					if ((c & 1) != (k & 1)) continue;
					id = ivec2(c, (k - (c & 1)) / 2);
					o = vec2(curve_row(float(c) * cell.x + cell.x * 0.5, float(k) * hy), float(k) * hy);
					q = (p - o) / fan_scale;
					found = reaches(q, id);
				}
				if (!found) break;
				vec3 got = winter ? col : vec3(-1.0);
				slot(got, q, id, o, false);
				if (got.r >= 0.0) {
					col = got;
					if (!winter) break;
				}
			}
		} else {
			if (mod(f.y, cell.y) > cell.y - px * 1.5) col = NOSING;
			bool on_stairs = abs(stair(p.x, p.y).x) < aisle_width * 0.5;
			if (on_stairs) {
				col = mod(p.y, cell.y) > cell.y - px ? STEP_EDGE : STEP_TOP;
			}
			int r0 = int(floor((p.y - 11.5 * fan_scale) / cell.y));
			int r1 = int(floor((p.y + 12.0 * fan_scale) / cell.y));
			if (on_stairs) r1 = r0 - 1;
			else if (curve_past(p.x - 12.0 * fan_scale) > 0.0 || curve_past(p.x + 12.0 * fan_scale) > 0.0) {
				r0 = int(floor(curve_flat(p.y - 11.5 * fan_scale, p.x) / cell.y)) - 2;
				r1 = int(floor(curve_flat(p.y + 12.0 * fan_scale, p.x) / cell.y)) + 2;
			}
			int all = (r1 - r0 + 1) * 3;   // as side on, above
			int i = 0;
			for (int turn = 0; turn < 48; turn++) {
				vec2 q = vec2(0.0);
				vec2 o = vec2(0.0);
				ivec2 id = ivec2(-1);
				bool found = false;
				for (; i < all && !found; i++) {
					int r = winter ? r0 + i / 3 : r1 - i / 3;
					float off = (r & 1) == 1 ? cell.x * 0.5 : 0.0;
					int c = int(floor((p.x - off) / cell.x)) + (winter ? i % 3 - 1 : 1 - i % 3);
					id = ivec2(c, r);
					o = vec2(float(c) * cell.x + off + cell.x * 0.5, 0.0);
					o.y = curve_row(float(r) * cell.y, o.x);
					q = (p - o) / fan_scale;
					found = reaches(q, id);
				}
				if (!found) break;
				vec3 got = winter ? col : vec3(-1.0);
				slot(got, q, id, o, false);
				if (got.r >= 0.0) {
					col = got;
					if (!winter) break;
				}
			}
		}
		float along = view == 2 ? p.y : p.x;
		vec2 st = view == 2 ? stair(p.y, p.x) : stair(p.x, p.y);
		float k = st.y;
		float a = st.x;
		vec2 steps = view == 2 ? vec2(p.x - depth_range.x, a) : vec2(a, p.y - depth_range.x);
		seller(col, steps, k, along, false);
		if (winter) seller(col, steps, k, along, true);
		col *= mix(0.7, 1.0, clamp(dot(f, depth_line.xy) + depth_line.z, 0.0, 1.0));
		if (f.x >= shadow.x && f.x < shadow.x + shadow.z && f.y >= shadow.y && f.y < shadow.y + shadow.w) col *= 0.55;
		COLOR = vec4(col, 1.0);
	}
}
