shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Senior Mobile Real-Time Skin Shader (Godot 4.7 gl_compatibility + forward_plus)
// Calibrated for warm Persian teahouse lantern lighting (zero blowout, natural velvety skin!)

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness_tex : filter_linear_mipmap, repeat_enable;

uniform vec4 tint_color : source_color = vec4(0.94, 0.96, 0.99, 1.0);
uniform vec4 sss_color : source_color = vec4(0.72, 0.42, 0.34, 1.0);
uniform vec4 blush_tint : source_color = vec4(0.74, 0.34, 0.32, 1.0);
uniform float blush_amount : hint_range(0.0, 1.0) = 0.0;
uniform float blanch_amount : hint_range(0.0, 1.0) = 0.0;
uniform float tension_amount : hint_range(0.0, 1.0) = 0.0;
uniform float normal_scale : hint_range(0.0, 2.5) = 0.22;
uniform float roughness_mult : hint_range(0.4, 1.5) = 1.18;
uniform float wrap_factor : hint_range(0.0, 0.8) = 0.28;
uniform float sss_strength : hint_range(0.0, 1.5) = 0.08;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.08;

void fragment() {
	vec3 alb = texture(albedo_tex, UV).rgb * tint_color.rgb;
	// Subtle UV-aware face blush mask
	float face_uv = smoothstep(0.68, 0.78, UV.x) * (1.0 - smoothstep(0.94, 0.99, UV.x))
	              * smoothstep(0.32, 0.44, UV.y) * (1.0 - smoothstep(0.56, 0.67, UV.y));
	alb = mix(alb, alb * 0.78 + blush_tint.rgb * 0.22, blush_amount * face_uv * 0.30);

	// Subtle realistic knuckle/hand blanching when fist is clenched (zero white rubber!)
	float hand_uv = smoothstep(0.68, 0.75, UV.y);
	float blanch_w = blanch_amount * hand_uv * 0.24;
	alb = mix(alb, mix(alb, vec3(0.90, 0.82, 0.74), 0.55), blanch_w);

	ALBEDO = alb;

	// Natural velvety pores & creases (slightly deepens when tense!)
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = normal_scale * (1.0 + tension_amount * 0.28 + blanch_amount * hand_uv * 0.32);

	float rgh = texture(roughness_tex, UV).r * roughness_mult;
	rgh = mix(rgh, 0.40, clamp(blanch_amount * hand_uv * 0.25 + tension_amount * 0.10, 0.0, 0.35));
	ROUGHNESS = clamp(rgh, 0.32, 0.88);
	METALLIC = 0.0;
	SPECULAR = 0.34;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + wrap_factor) / (1.0 + wrap_factor), 0.0, 1.0);
	float sss_band = exp(-pow((ndl - 0.06) / 0.34, 2.0)) * sss_strength;
	// Balanced photographic human skin response (natural olive-wheat Persian tones, zero orange/plastic shine!)
	vec3 diff = (ALBEDO * wrap + sss_color.rgb * ALBEDO * sss_band * 0.22) * 0.44;

	vec3 h = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, h), 0.0);
	float rough_inv = 1.0 - ROUGHNESS;
	float spec_broad = pow(ndh, 12.0) * (0.015 + rough_inv * 0.025);
	float spec_tight = pow(ndh, 48.0) * (0.018 + rough_inv * 0.045);

	float fres = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.8) * rim_strength;

	DIFFUSE_LIGHT += diff * LIGHT_COLOR * ATTENUATION;
	SPECULAR_LIGHT += ((spec_broad + spec_tight) + fres * sss_color.rgb * 0.35) * LIGHT_COLOR * ATTENUATION;
}
