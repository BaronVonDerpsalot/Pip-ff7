// SplatSorter: puts a room's splats in back-to-front order for the camera, on whatever thread calls it.
// One small Godot class in plain C, so it builds for Windows, Android and Linux with nothing but a compiler (build.sh).
//   setup(PackedFloat32Array xyzr, how many)               the splats' centres, and how far out each can be seen
//   sort(PackedByteArray like, PackedFloat32Array view)    a copy of `like` filled with splat numbers as floats, furthest first
//   count()                                                how many of them the last sort kept
// view = camera position, right, up, forward (3 floats each), tan(half fov) x and y, near, how many splats to use.
#include "gdextension_interface.h"
#include <math.h>
#include <stdlib.h>
#include <string.h>

#define BUCKETS 65536
typedef struct { void *a; void *b; } Name;          // room enough for a StringName or a String
typedef struct { uint8_t raw[40]; } Slot;           // room enough for a Variant or a packed array
typedef struct {
	float *xyzr;
	uint16_t *key;
	uint32_t *id;
	int n, kept;
	uint32_t hist[BUCKETS + 1];
} Sorter;

static GDExtensionClassLibraryPtr lib;
static GDExtensionInterfaceStringNameNewWithLatin1Chars make_name;
static GDExtensionInterfaceStringNewWithUtf8Chars make_string;
static GDExtensionInterfaceClassdbConstructObject2 construct;
static GDExtensionInterfaceObjectSetInstance set_instance;
static GDExtensionInterfaceClassdbRegisterExtensionClass6 register_class;
static GDExtensionInterfaceClassdbRegisterExtensionClassMethod register_method;
static GDExtensionInterfacePackedByteArrayOperatorIndex bytes_w;
static GDExtensionInterfacePackedFloat32ArrayOperatorIndexConst floats_r;
static GDExtensionTypeFromVariantConstructorFunc to_bytes, to_floats, to_int;
static GDExtensionVariantFromTypeConstructorFunc from_bytes, from_int;
static GDExtensionPtrDestructor drop_bytes, drop_floats;
static Name n_class, n_parent, n_empty, s_empty;

static GDExtensionObjectPtr create(void *u, GDExtensionBool notify) {
	(void)u; (void)notify;
	GDExtensionObjectPtr o = construct(&n_parent);
	set_instance(o, &n_class, calloc(1, sizeof(Sorter)));
	return o;
}

static void destroy(void *u, GDExtensionClassInstancePtr p) {
	(void)u;
	Sorter *s = p;
	free(s->xyzr); free(s->key); free(s->id); free(s);
}


static void setup(void *u, GDExtensionClassInstancePtr p, const GDExtensionConstVariantPtr *a, GDExtensionInt c, GDExtensionVariantPtr r, GDExtensionCallError *e) {
	(void)u; (void)r;
	if (c < 2) { e->error = GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS; e->expected = 2; return; }
	Sorter *s = p;
	Slot f; int64_t n = 0;
	to_floats(&f, (GDExtensionVariantPtr)a[0]);
	to_int(&n, (GDExtensionVariantPtr)a[1]);
	s->n = (int)n;
	s->xyzr = realloc(s->xyzr, n * 4 * sizeof(float));
	s->key = realloc(s->key, n * sizeof(uint16_t));
	s->id = realloc(s->id, n * sizeof(uint32_t));
	if (n > 0) memcpy(s->xyzr, floats_r(&f, 0), n * 4 * sizeof(float));
	drop_floats(&f);
}

static void sort(void *u, GDExtensionClassInstancePtr p, const GDExtensionConstVariantPtr *a, GDExtensionInt c, GDExtensionVariantPtr r, GDExtensionCallError *e) {
	(void)u;
	if (c < 2) { e->error = GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS; e->expected = 2; return; }
	Sorter *s = p;
	Slot out, f;
	to_bytes(&out, (GDExtensionVariantPtr)a[0]);
	to_floats(&f, (GDExtensionVariantPtr)a[1]);
	const float *v = floats_r(&f, 0);
	const float px = v[0], py = v[1], pz = v[2], tx = v[12], ty = v[13], near = v[14];
	int use = (int)v[15];
	if (use > s->n) use = s->n;
	const float far = 60.0f;
	const float wide = sqrtf(1.0f + tx * tx), high = sqrtf(1.0f + ty * ty);
	memset(s->hist, 0, sizeof(s->hist));
	int kept = 0;
	// Nearer splats get finer steps: the bucket goes with the log of the depth, from the float's own bits.
	union { float f; int32_t i; } b0, b1, b;
	b0.f = near; b1.f = far;
	const float scale = (BUCKETS - 1) / (float)(b1.i - b0.i);
	for (int i = 0; i < use; i++) {
		const float x = s->xyzr[i * 4] - px, y = s->xyzr[i * 4 + 1] - py, z = s->xyzr[i * 4 + 2] - pz;
		const float d = x * v[9] + y * v[10] + z * v[11];
		const float r = s->xyzr[i * 4 + 3];
		// its middle may be behind the camera and its edge still in the picture, as with a big flat patch of floor
		if (d + r < near || d >= far) continue;
		if (fabsf(x * v[3] + y * v[4] + z * v[5]) > d * tx + r * wide) continue;
		if (fabsf(x * v[6] + y * v[7] + z * v[8]) > d * ty + r * high) continue;
		b.f = d > near ? d : near;
		const uint16_t k = (uint16_t)(BUCKETS - 1 - (int)((b.i - b0.i) * scale));
		s->key[kept] = k;
		s->id[kept++] = i;
		s->hist[k + 1]++;
	}
	for (int i = 0; i < BUCKETS; i++) s->hist[i + 1] += s->hist[i];
	if (kept > 0) {
		float *o = (float *)bytes_w(&out, 0);
		for (int i = 0; i < kept; i++) o[s->hist[s->key[i]]++] = (float)s->id[i];
	}
	s->kept = kept;
	from_bytes(r, &out);
	drop_bytes(&out);
	drop_floats(&f);
}

static void count(void *u, GDExtensionClassInstancePtr p, const GDExtensionConstVariantPtr *a, GDExtensionInt c, GDExtensionVariantPtr r, GDExtensionCallError *e) {
	(void)u; (void)a; (void)c; (void)e;
	int64_t k = ((Sorter *)p)->kept;
	from_int(r, &k);
}

static GDExtensionPropertyInfo prop(GDExtensionVariantType t) {
	GDExtensionPropertyInfo i = { t, &n_empty, &n_empty, 0, &s_empty, 6 };
	return i;
}

static void add(const char *name, GDExtensionClassMethodCall f, GDExtensionVariantType ret, int argc, GDExtensionVariantType a0, GDExtensionVariantType a1) {
	Name n;
	make_name(&n, name, 0);
	GDExtensionPropertyInfo back = prop(ret), args[2] = { prop(a0), prop(a1) };
	GDExtensionClassMethodArgumentMetadata meta[2] = { 0, 0 };
	GDExtensionClassMethodInfo m;
	memset(&m, 0, sizeof m);
	m.name = &n;
	m.call_func = f;
	m.method_flags = GDEXTENSION_METHOD_FLAGS_DEFAULT;
	m.has_return_value = ret != GDEXTENSION_VARIANT_TYPE_NIL;
	m.return_value_info = &back;
	m.argument_count = argc;
	m.arguments_info = args;
	m.arguments_metadata = meta;
	register_method(lib, &n_class, &m);
}

static void init(void *u, GDExtensionInitializationLevel level) {
	(void)u;
	if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
	make_name(&n_class, "SplatSorter", 0);
	make_name(&n_parent, "RefCounted", 0);
	make_name(&n_empty, "", 0);
	make_string(&s_empty, "");
	GDExtensionClassCreationInfo6 i;
	memset(&i, 0, sizeof i);
	i.is_exposed = 1;
	i.create_instance_func = (GDExtensionClassCreateInstance3)create;
	i.free_instance_func = destroy;
	register_class(lib, &n_class, &n_parent, &i);
	add("setup", setup, GDEXTENSION_VARIANT_TYPE_NIL, 2, GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY, GDEXTENSION_VARIANT_TYPE_INT);
	add("sort", sort, GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY, 2, GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY, GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY);
	add("count", count, GDEXTENSION_VARIANT_TYPE_INT, 0, 0, 0);
}

static void quit(void *u, GDExtensionInitializationLevel level) { (void)u; (void)level; }

#ifdef _WIN32
__declspec(dllexport)
#else
__attribute__((visibility("default")))
#endif
GDExtensionBool splat_sorter_init(GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr library, GDExtensionInitialization *out) {
	lib = library;
	make_name = (void *)get("string_name_new_with_latin1_chars");
	make_string = (void *)get("string_new_with_utf8_chars");
	construct = (void *)get("classdb_construct_object2");
	set_instance = (void *)get("object_set_instance");
	register_class = (void *)get("classdb_register_extension_class6");
	register_method = (void *)get("classdb_register_extension_class_method");
	bytes_w = (void *)get("packed_byte_array_operator_index");
	floats_r = (void *)get("packed_float32_array_operator_index_const");
	GDExtensionInterfaceGetVariantToTypeConstructor to = (void *)get("get_variant_to_type_constructor");
	GDExtensionInterfaceGetVariantFromTypeConstructor from = (void *)get("get_variant_from_type_constructor");
	GDExtensionInterfaceVariantGetPtrDestructor drop = (void *)get("variant_get_ptr_destructor");
	to_bytes = to(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY);
	to_floats = to(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY);
	to_int = to(GDEXTENSION_VARIANT_TYPE_INT);
	from_bytes = from(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY);
	from_int = from(GDEXTENSION_VARIANT_TYPE_INT);
	drop_bytes = drop(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY);
	drop_floats = drop(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY);
	out->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	out->initialize = init;
	out->deinitialize = quit;
	return 1;
}
