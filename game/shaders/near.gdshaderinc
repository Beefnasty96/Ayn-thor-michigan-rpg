// For what the player holds in first person: drawn in front of everything, so it never sticks into walls.
uniform bool in_hand = false;
// How much light of the sky reaches the player: less in basements and tunnels (Player.see_daylight).
global uniform float daylight;

vec4 place(vec4 clip) {
	if (in_hand) {
		// Depth runs from 1 (near) to 0 (far); squeeze into the nearest tenth.
		clip.z = min(mix(clip.w, clip.z, 0.1), clip.w * 0.9999);
	}
	return clip;
}
