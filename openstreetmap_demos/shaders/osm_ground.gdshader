shader_type spatial;
render_mode unshaded;

// Direct-color ground for the OSM demo palette. Map.generate_ground_texture()
// replaces this texture for each tile through ground.gd.
uniform sampler2D splatmap : source_color;

void fragment() {
	ALBEDO = texture(splatmap, UV).rgb;
}
