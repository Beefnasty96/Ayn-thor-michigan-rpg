// For what the player holds in first person: drawn in front of everything, so it never sticks into walls.
uniform bool in_hand = false;
// How much light of the sky reaches the player: less in basements and tunnels (Player.see_daylight).
global uniform float daylight;

vec4 place(vec4 clip) {
	if (in_hand) {
		// Depth runs from 1 (near) to 0 (far); squeeze into the nearest tenth. It stays a straight line in w, or faces that come closer to the
		// eye than the camera shows (a stock at the cheek) would cut through each other: these are seen from 2 cm on.
		clip.z = clip.w * 0.9 + clip.z * 0.02;
	}
	return clip;
}
