shader_type sky;

uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform float twilight : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sun_direction = vec3(0.0, 1.0, 0.0);
uniform vec3 moon_direction = vec3(0.0, -1.0, 0.0);

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void sky() {
	vec3 direction = normalize(EYEDIR);
	float vertical = clamp(direction.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 night_color = mix(vec3(0.025, 0.045, 0.10), vec3(0.035, 0.075, 0.17), vertical);
	vec3 day_color = mix(vec3(0.59, 0.73, 0.88), vec3(0.16, 0.36, 0.68), vertical);
	vec3 color = mix(night_color, day_color, daylight);
	color = mix(color, vec3(0.92, 0.36, 0.20), twilight * (1.0 - vertical) * 0.48);

	vec2 sky_uv = vec2(atan(direction.x, direction.z) / 6.2831853 + 0.5, direction.y);
	vec2 cloud_cell = floor(sky_uv * vec2(95.0, 31.0) + vec2(TIME * 0.025, 0.0));
	float cloud_neighborhood = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 cell = cloud_cell + vec2(float(x), float(y));
			float value = hash21(cell);
			float band = smoothstep(-0.05, 0.45, cell.y / 31.0);
			cloud_neighborhood = max(cloud_neighborhood, step(0.69, value) * band);
		}
	}
	float cloud_fade = smoothstep(-0.02, 0.16, direction.y) * (1.0 - smoothstep(0.82, 0.98, direction.y));
	float clouds = cloud_neighborhood * cloud_fade * (0.78 + 0.22 * hash21(cloud_cell + 13.7));
	color = mix(color, mix(vec3(0.22, 0.28, 0.39), vec3(0.92, 0.95, 1.0), daylight), clouds * 0.82);

	vec2 star_uv = sky_uv * vec2(520.0, 220.0);
	vec2 star_cell = floor(star_uv);
	vec2 star_pixel = fract(star_uv);
	float star = step(0.9965, hash21(star_cell));
	float star_size = mix(0.22, 0.38, step(0.985, hash21(star_cell + 7.1)));
	float square_star = step(max(abs(star_pixel.x - 0.5), abs(star_pixel.y - 0.5)), star_size);
	float star_visibility = (1.0 - smoothstep(-0.08, 0.1, direction.y)) * (1.0 - daylight);
	color += vec3(0.72, 0.82, 1.0) * star * square_star * star_visibility * (0.55 + 0.45 * sin(TIME * 1.7 + hash21(star_cell) * 6.28));

	vec3 moon_dir = normalize(moon_direction);
	vec3 moon_reference = abs(moon_dir.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
	vec3 moon_right = normalize(cross(moon_reference, moon_dir));
	vec3 moon_up = normalize(cross(moon_dir, moon_right));
	vec2 moon_uv = vec2(dot(direction, moon_right), dot(direction, moon_up)) / sin(0.045);
	vec2 moon_pixels = floor((moon_uv + 1.0) * 12.0);
	vec2 moon_pixel_center = moon_pixels / 12.0 - 1.0 + vec2(1.0 / 24.0);
	float moon_disk = step(length(moon_pixel_center), 1.0);
	float moon_texture = hash21(moon_pixels + 41.0);
	float moon_crater = step(0.88, hash21(floor(moon_uv * 7.0) + 93.0)) * step(length(fract(moon_uv * 7.0) - 0.5), 0.28);
	vec3 moon_color = mix(vec3(0.57, 0.68, 0.83), vec3(0.93, 0.96, 1.0), step(0.48, moon_texture));
	moon_color = mix(moon_color, vec3(0.32, 0.42, 0.58), moon_crater * 0.72);
	float moon_dot = dot(direction, moon_dir);
	float moon_halo = exp((moon_dot - 1.0) * 280.0) * 0.42;
	color = mix(color, moon_color, moon_disk * (1.0 - daylight));
	color += vec3(0.65, 0.78, 1.0) * moon_halo * (1.0 - daylight);

	vec3 sun_dir = normalize(sun_direction);
	vec3 sun_reference = abs(sun_dir.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
	vec3 sun_right = normalize(cross(sun_reference, sun_dir));
	vec3 sun_up = normalize(cross(sun_dir, sun_right));
	vec2 sun_uv = vec2(dot(direction, sun_right), dot(direction, sun_up)) / sin(0.035);
	vec2 sun_pixels = floor((sun_uv + 1.0) * 10.0);
	vec2 sun_pixel_center = sun_pixels / 10.0 - 1.0 + vec2(0.05);
	float sun_disk = step(length(sun_pixel_center), 1.0);
	float sun_texture = hash21(sun_pixels + 17.0);
	vec3 sun_color = mix(vec3(1.0, 0.66, 0.31), vec3(1.0, 0.93, 0.63), step(0.42, sun_texture));
	sun_color = mix(sun_color, vec3(0.96, 0.46, 0.19), step(0.86, sun_texture) * 0.55);
	float sun_dot = dot(direction, sun_dir);
	float sun_halo = exp((sun_dot - 1.0) * 120.0) * 0.16;
	color = mix(color, sun_color, sun_disk * max(daylight, twilight * 0.6));
	color += vec3(1.0, 0.78, 0.48) * sun_halo * max(daylight, twilight * 0.6);
	COLOR = color;
}
