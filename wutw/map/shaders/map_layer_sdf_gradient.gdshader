shader_type canvas_item;

group_uniforms base_color;
uniform float base_gradient_range : hint_range(0.0, 1.0, 0.001) = 0.5;
uniform sampler2D base_gradient : filter_linear_mipmap_anisotropic;

group_uniforms distortion;
uniform float distortion_amplitude : hint_range(0.0001, 0.1) = 0.024;
uniform float distortion_frequency : hint_range(0.001, 500) = 110.0;
uniform vec2 distortion_range = vec2(0.4, 0.205);

group_uniforms noise;
uniform sampler2D noise: filter_linear_mipmap_anisotropic, repeat_enable;

#include "res://visuals/shaders/utils.gdshaderinc"
#include "res://visuals/shaders/noise.gdshaderinc"

void fragment() {
	// Distort the interior parts.
	float base_area_dist = texture(TEXTURE, UV).r;
	vec2 uv = UV;
	vec2 square_distortion_frequency = vec2(distortion_frequency);
	square_distortion_frequency.y /= TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
	vec2 distorted_uv = distort2(uv, 1.0 / distortion_amplitude, square_distortion_frequency, 0.0);
	uv = mix(uv, distorted_uv, remap(base_area_dist, distortion_range.x, distortion_range.y, 0.0, 1.0));

	// Sample again with the distorted UVs.
	float area_dist = texture(TEXTURE, uv).r;
	float area_dist_unit = remap(area_dist, 0.5 - base_gradient_range, 0.5 + base_gradient_range, 0.0, 1.0);
	vec4 color = texture(base_gradient, vec2(area_dist_unit, 0.5));
	COLOR.rgb = color.rgb;
	vec2 square_uv = UV;
	square_uv.y /= TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
	COLOR.a *= color.a * texture(noise, square_uv).r;
}
