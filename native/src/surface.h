// What wheels roll and feet stand on: the twin of RideSurface.sample in game/scripts/ride_surface.gd with what it asks of
// MapTileBuilder.raw_height_at, StreetParking.lift_at and StreetEdges._look. Those explain it and stay as the fallback where this
// library is missing. Whoever changes one changes the other; `--zombies=twin` checks that both find the same ground.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>

namespace michigan {

class NativeSurface : public godot::RefCounted {
	GDCLASS(NativeSurface, godot::RefCounted)

protected:
	static void _bind_methods();

public:
	godot::Array sample(const godot::Dictionary &t, const godot::Dictionary &ride, double u, double v, double from_z);
};

}
