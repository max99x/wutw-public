shader_type particles;
render_mode disable_velocity;

group_uniforms Mask;
uniform sampler2D landmass_sdf : repeat_disable, filter_linear;
uniform float landmass_fade_size: hint_range(0.001, 0.5, 0.001) = 0.05;

group_uniforms Camera;
uniform vec2 map_size = vec2(455.0, 255.0);
uniform vec2 base_camera_view_size = vec2(1920.0, 1080.0);
uniform float margin = 50.0;
uniform vec2 camera_position = vec2(0.0);
uniform float camera_zoom: hint_range(1.0, 8.0, 0.01) = 1.0;
uniform vec2 min_zoom = vec2(2, 4);

group_uniforms Particles;
uniform vec3 base_color: source_color = vec3(1.0, 1.0, 1.0);
uniform vec2 particle_size = vec2(0.2, 0.4);
uniform vec2 fall_speed = vec2(80.0, 120.0);
uniform float base_wind_strength = -0.15;
uniform vec2 wind_strength = vec2(-30.0, -70);
uniform bool orient_to_motion = false;

#include "res://visuals/shaders/utils.gdshaderinc"
#include "res://visuals/shaders/noise.gdshaderinc"
#include "res://visuals/shaders/wind.gdshaderinc"

float get_target_level(int pool, float z_log) {
	if (pool == 0) {
		return round(z_log * 0.5) * 2.0;
	} else {
		return round((z_log - 1.0) * 0.5) * 2.0 + 1.0;
	}
}

void start() {
	uint seed = NUMBER + RANDOM_SEED + INDEX;

	// Spritesheet frame.
	float r_frame = seed_noise(seed);

	// Location.
	int pool = int(INDEX % 2U);
	float z_log = log2(max(camera_zoom, 0.001));
	float level = get_target_level(pool, z_log);
	float level_zoom = pow(2.0, level);
	vec2 position_noise = vec2(seed_noise(seed + 1U), seed_noise(seed + 2U));
	vec2 padded_view_size = base_camera_view_size + margin * 2.0;
	vec2 wrap_size = padded_view_size / level_zoom;
	vec2 spawn_position = camera_position - wrap_size * 0.5 + position_noise * wrap_size;

	// Scale.
	float base_flake_scale = mix(particle_size.x, particle_size.y, seed_noise(seed + 3U));
	float world_scale = base_flake_scale / level_zoom;

	// Assemple transform.
	TRANSFORM = mat4(
		vec4(world_scale, 0.0, 0.0, 0.0),
		vec4(0.0, world_scale, 0.0, 0.0),
		vec4(0.0, 0.0, 1.0, 0.0),
		vec4(spawn_position.x, spawn_position.y, 0.0, 1.0)
	);

	// Velocity.
	float base_fall_speed = remap(seed_noise(seed + 4U), 0.0, 1.0, fall_speed.x, fall_speed.y);
	VELOCITY = vec3(0.0, base_fall_speed / level_zoom, 0.0);

	// Additional state: scale, normalized age, spritesheet frame, current level.
	CUSTOM = vec4(base_flake_scale, 0.0, r_frame, level);

	// Color
	COLOR.rgb = base_color;
	COLOR.a = 0.0;
}

void process() {
	CUSTOM.y += DELTA / LIFETIME;

	int pool = int(INDEX % 2U);
	float z_log = log2(camera_zoom);
	float target_level = get_target_level(pool, z_log);

	// Fade based on distance from zoom level.
	float level_alpha = 1.0 - smoothstep(0.0, 1.0, abs(z_log - target_level));

	if (level_alpha < 1.0 / 256.0) {
		COLOR.a = 0.0;
		TRANSFORM[0].x = 0.0;
		TRANSFORM[1].y = 0.0;
	} else {
		float level_zoom = pow(2.0, target_level);
		vec2 padded_view_size = base_camera_view_size + margin * 2.0;
		vec2 wrap_size = padded_view_size / level_zoom;
		vec2 pos = TRANSFORM[3].xy;

		// If switched zoom levels, re-scatter.
		if (abs(target_level - CUSTOM.w) > 0.5) {
			CUSTOM.w = target_level;
			uint seed = INDEX + uint(TIME * 1000.0);
			vec2 rnd = vec2(seed_noise(seed), seed_noise(seed + 1U));
			pos = camera_position - wrap_size * 0.5 + rnd * wrap_size;
			float base_fall_speed = remap(seed_noise(seed + 4U), 0.0, 1.0, fall_speed.x, fall_speed.y);
			VELOCITY.xy = vec2(0.0, base_fall_speed / level_zoom);
		}

		// Movement.
		vec2 global_position_uv = remap2(
			pos,
			-base_camera_view_size / 4.0, base_camera_view_size / 4.0,
			vec2(0), vec2(1));
		vec2 global_position = global_position_uv * map_size;
		float wind = get_wind(global_position);
		float particle_wind_strength = pow(seed_noise(INDEX), 2);
		float wind_impact = smoothstep(0.1, 0.8, wind) * remap(particle_wind_strength, 0, 1, wind_strength.x, wind_strength.y);
		float wind_drag = remap(wind_impact, wind_strength.x, wind_strength.y, 1.0, 0.3);
		VELOCITY.x = mix(VELOCITY.x, (base_wind_strength + wind_impact) / level_zoom, DELTA);
		pos.x += VELOCITY.x * DELTA;
		pos.y += VELOCITY.y * DELTA * wind_drag;

		// Position: wrap inside viewport.
		vec2 min_bound = camera_position - wrap_size * 0.5;
		vec2 wrapped_pos = mod(pos - min_bound, wrap_size) + min_bound;
		TRANSFORM[3].xy = wrapped_pos;

		// Rotation & scale.
		float world_scale = CUSTOM.x / level_zoom;
		if (orient_to_motion) {
			TRANSFORM[1].xyz = normalize(vec3(VELOCITY.x, VELOCITY.y * wind_drag, 0.0));
			TRANSFORM[0].xyz = normalize(cross(TRANSFORM[1].xyz, TRANSFORM[2].xyz));
			TRANSFORM[2] = vec4(0.0, 0.0, 1.0, 0.0);
			TRANSFORM[0].xyz *= world_scale;
			TRANSFORM[1].xyz *= world_scale;
			TRANSFORM[2].xyz *= world_scale;
		} else {
			TRANSFORM[0].x = world_scale;
			TRANSFORM[1].y = world_scale;
		}

		// Scale.

		// Fade at lifetime start/end.
		float life_fade = smoothstep(0.0, 0.1, CUSTOM.y) * smoothstep(1.0, 0.9, CUSTOM.y);
		COLOR.a = life_fade * level_alpha;

		// Fade out away from landmass.
		float distance_to_landmass = texture(landmass_sdf, global_position_uv).r;
		COLOR.a *= smoothstep(0.5 - landmass_fade_size, 0.5 + landmass_fade_size, distance_to_landmass);

		// Fade out at minimum zoom.
		COLOR.a *= smoothstep(min_zoom.x, min_zoom.y, camera_zoom);

		// Debug.
		//COLOR.r = global_position_uv.x;
		//COLOR.g = global_position_uv.y;
		//COLOR.b = 0.0;
		//COLOR.a = 10.0;

		//COLOR.r = wind;
		//COLOR.g = 0.0;
		//COLOR.b = 0.0;
		//COLOR.a = 2.0;

		//COLOR.r = distance_to_landmass;
		//COLOR.g = 0.0;
		//COLOR.b = 0.0;
		//COLOR.a = 10.0;
	}
}