// The game's own C++: what took the script too long, written again here. Godot loads it through game/native/michigan.gdextension.
// Where the library is missing (no build for that machine yet) the scripts do the same work themselves: see game/scripts/native.gd.
#include "bodies.h"
#include "paths.h"
#include "surface.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>

#ifndef SOURCE_HASH
#define SOURCE_HASH ""
#endif

using namespace godot;

namespace michigan {

// Which source the library was built from, so that nobody measures or tests an old build without knowing.
class NativeBuild : public Object {
	GDCLASS(NativeBuild, Object)

protected:
	static void _bind_methods() {
		ClassDB::bind_static_method("NativeBuild", D_METHOD("source"), &NativeBuild::source);
	}

public:
	static String source() {
		return SOURCE_HASH;
	}
};

}

static void initialize(ModuleInitializationLevel level) {
	if (level != MODULE_INITIALIZATION_LEVEL_SCENE) {
		return;
	}
	GDREGISTER_CLASS(michigan::NativeBuild);
	GDREGISTER_CLASS(michigan::NativePaths);
	GDREGISTER_CLASS(michigan::NativeBodies);
	GDREGISTER_CLASS(michigan::NativeSurface);
}

static void terminate(ModuleInitializationLevel level) {
}

extern "C" GDExtensionBool GDE_EXPORT michigan_native_init(GDExtensionInterfaceGetProcAddress get_proc_address, const GDExtensionClassLibraryPtr library, GDExtensionInitialization *initialization) {
	GDExtensionBinding::InitObject init(get_proc_address, library, initialization);
	init.register_initializer(initialize);
	init.register_terminator(terminate);
	init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init.init();
}
