shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo : source_color = vec4(0.6, 0.6, 0.7, 1.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_strength : hint_range(0.0, 12.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float rim_power : hint_range(0.0, 8.0) = 2.4;
uniform float rim_amount : hint_range(0.0, 2.0) = 0.35;
uniform float bands : hint_range(1.0, 8.0) = 3.0;
uniform float band_softness : hint_range(0.0, 1.0) = 0.25;

void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = 0.78;
	METALLIC = 0.0;
	SPECULAR = 0.15;
	EMISSION = emission_color.rgb * emission_strength;
}

void light() {
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float stepped = floor(ndl * bands) / bands;
	stepped = mix(stepped, ndl, band_softness);
	DIFFUSE_LIGHT += stepped * LIGHT_COLOR / PI;

	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	DIFFUSE_LIGHT += rim * rim_color.rgb * rim_amount * ATTENUATION;
}
