shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

// Invisible-seam 3D Table Depth Occluder (uses the exact painted 2D teahouse_bg.jpg!)
// Clips characters' lower torsos/waists CLEANLY behind the walnut tabletop while letting
// their chests, forearms, wrists & fists rest naturally ON TOP of the table!
uniform sampler2D bg_tex : source_color, filter_linear;

void fragment() {
	// Match SubViewport's 16:9 canvas to teahouse_bg.jpg's SCREEN_UV seamlessly
	ALBEDO = texture(bg_tex, SCREEN_UV).rgb;
}
