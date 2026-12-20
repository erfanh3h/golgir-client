shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Unreal-inspired real-time Wrap-Diffuse Subsurface Scattering Skin Shader
// Works cleanly in BOTH gl_compatibility and forward_plus with zero photos!

uniform vec4 skin_color : source_color = vec4(0.80, 0.61, 0.47, 1.0);
uniform vec4 sss_color : source_color = vec4(0.92, 0.34, 0.24, 1.0);
uniform vec4 blush_tint : source_color = vec4(0.88, 0.24, 0.22, 1.0);
uniform float blush_amount : hint_range(0.0, 1.0) = 0.0;
uniform float blanch_amount : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_base : hint_range(0.1, 1.0) = 0.58;
uniform float wrap_factor : hint_range(0.0, 0.8) = 0.38;
uniform float sss_strength : hint_range(0.0, 1.5) = 0.42;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.22;
uniform sampler2D normal_tex : hint_normal, repeat_enable;
uniform float normal_scale : hint_range(0.0, 2.0) = 0.28;
uniform float uv_tiling : hint_range(1.0, 16.0) = 7.0;

void fragment() {
	// Subtle procedural pore normal detail (no 2D face photo!)
	NORMAL_MAP = texture(normal_tex, UV * uv_tiling).rgb;
	NORMAL_MAP_DEPTH = normal_scale;

	vec3 base = mix(skin_color.rgb, blush_tint.rgb, blush_amount * 0.42);
	base = mix(base, vec3(0.97, 0.92, 0.86), blanch_amount * 0.62);
	ALBEDO = base;
	ROUGHNESS = mix(roughness_base, 0.32, blanch_amount * 0.35);
	METALLIC = 0.01;
	SPECULAR = 0.42;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Wrap diffuse softens shadow terminators realistically like translucent human skin!
	float wrap = clamp((ndl + wrap_factor) / (1.0 + wrap_factor), 0.0, 1.0);
	// Warm crimson-peach subsurface scatter right across the shadow terminator!
	float sss_band = exp(-pow((ndl - 0.06) / 0.34, 2.0)) * sss_strength;
	vec3 diff = ALBEDO * wrap + sss_color.rgb * ALBEDO * sss_band * 0.65;

	// Soft natural human skin sheen (velvety matte-satin, zero plastic shine!)
	vec3 h = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, h), 0.0);
	float spec_broad = pow(ndh, 14.0) * 0.07;
	float spec_tight = pow(ndh, 48.0) * 0.10;

	// Fresnel warm golden rim scattering around jaw, ears & fingers!
	float fres = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.2) * rim_strength;

	DIFFUSE_LIGHT += diff * LIGHT_COLOR * ATTENUATION;
	SPECULAR_LIGHT += ((spec_broad + spec_tight) + fres * sss_color.rgb * 0.45) * LIGHT_COLOR * ATTENUATION;
}
