// Boats near the player: there is no water inside of them (Boats). (x, z of the middle, the way of the bow divided by half
// the length), (half the length / half the width, two exponents of the outline). See BoatMaker.hole().
uniform int boats = 0;
uniform vec4 boat_at[6];
uniform vec4 boat_form[6];

bool in_boat(vec2 p) {
	for (int k = 0; k < boats; k++) {
		vec2 d = p - boat_at[k].xy;
		vec2 way = boat_at[k].zw;
		float along = abs(dot(d, way));
		if (along < 1.0) {
			float across = abs(d.x * way.y - d.y * way.x) * boat_form[k].x;
			if (across < pow(1.0 - pow(along, boat_form[k].y), boat_form[k].z)) return true;
		}
	}
	return false;
}
