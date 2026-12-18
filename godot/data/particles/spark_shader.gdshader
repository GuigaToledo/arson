shader_type particles;
render_mode unshaded, blend_add;

// Parâmetros configuráveis via código
uniform vec4 base_color : hint_color;
uniform vec4 end_color : hint_color;
uniform float gravity_y : hint_range(-500, 500) = 100.0;
uniform float initial_velocity_min : hint_range(0, 500) = 50.0;
uniform float initial_velocity_max : hint_range(0, 500) = 100.0;

void vertex() {
    // Aceleração gravitacional (para faíscas subindo)
    PARTICLE_SPEED.y += gravity_y * TIME_STEP;
    
    // Color fade from base to end
    COLOR.rgb = mix(base_color.rgb, end_color.rgb, 1.0 - length(TEXTURE_PIXEL_SIZE));
    COLOR.a = (base_color.a * (1.0 - PARTICLE_age / PARTICLE_lifetime));
    
    // Scale down as particle ages
    PARTICLE_scale = 0.05 + (1.0 - PARTICLE_age / PARTICLE_lifetime) * 0.05;
}

void fragment() {
    // Textura radial simples
    vec2 dist = DISTANCE_TO_WORLD_CENTER.xy;
    float alpha = smoothstep(0.0, 0.5, 1.0 - length(TEXTURE_COORD - 0.5) / 0.5);
    ALPHA = COLOR.a * alpha;
}