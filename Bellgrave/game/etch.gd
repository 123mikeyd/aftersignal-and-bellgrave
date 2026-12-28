extends Node3D
## Add to the active Camera3D. Hide this node to bypass the entire pass.

const ETCH := """
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform float woodcut = 0.0;

void vertex() {
    POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float depth_at(vec2 uv) {
    return textureLod(depth_map, uv, 0.0).r;
}

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

float value_at(vec2 uv) {
    return dot(textureLod(scene, uv, 0.0).rgb, LUMA);
}

// Filter the continuous phase, not the discontinuity at the repeat point.
float stroke(float phase, float pressure) {
    float aa = max(0.025, 0.56 * fwidth(phase));
    return 1.0 - smoothstep(pressure - aa, pressure + aa, abs(fract(phase) - 0.5));
}

void fragment() {
    vec2 uv = SCREEN_UV;
    vec3 light = textureLod(scene, uv, 0.0).rgb;
    float y = dot(light, LUMA);
    float z = depth_at(uv);
    float scale = max(1.0, VIEWPORT_SIZE.y / 1080.0);
    vec2 step_uv = floor(scale + 0.5) / VIEWPORT_SIZE;

    // Reverse Z is affine across a projected plane. Opposite taps cancel
    // slopes, even on cobbles seen at a grazing angle. Positive = near lip.
    vec2 curvature = (2.0 * z - vec2(
        depth_at(uv + vec2(step_uv.x, 0.0)) + depth_at(uv - vec2(step_uv.x, 0.0)),
        depth_at(uv + vec2(0.0, step_uv.y)) + depth_at(uv - vec2(0.0, step_uv.y))
    )) / max(z, 0.00025);
    float lip = max(curvature.x, curvature.y);
    float recess = -min(curvature.x, curvature.y);
    float contour = smoothstep(0.016, 0.105, lip);
    // Suppress the far-side halo across wide depth gaps and the sky.
    float seam = smoothstep(0.002, 0.017, recess) * (1.0 - smoothstep(0.05, 0.20, recess));
    float solid = smoothstep(0.00004, 0.00065, z);

    // Four bilinear taps pick up folds and painted details absent from depth.
    // Ink the darker bank only, leaving fine bright trim intact.
    vec2 d = 1.45 * scale / VIEWPORT_SIZE;
    float surround = 0.25 * (value_at(uv+d) + value_at(uv-d)
        + value_at(uv+vec2(d.x,-d.y)) + value_at(uv-vec2(d.x,-d.y)));
    float relief = (y-surround) / (y+surround+0.035);
    float cut = smoothstep(0.065, 0.39, -relief);
    float glint = smoothstep(0.04, 0.36, relief);

    // Two dry nibs: long bowed cuts and a shorter counter-grain in shade.
    // Fixed on the print, with no temporal grain crawling over the faces.
    vec2 p = FRAGCOORD.xy / scale;
    vec2 bend = sin(vec2(dot(p,vec2(0.027,-0.041)),dot(p,vec2(0.071,0.023))));
    float drag = sin(dot(p,vec2(-0.063,0.104)) + 2.4*bend.y);
    float nib = stroke(dot(p,vec2(0.119,0.072)) + 0.23*bend.x + 0.08*bend.y,
        0.105 + 0.055*drag);
    float crosscut = stroke(dot(p,vec2(-0.061,0.152)) + 0.17*bend.y, 0.09);
    float shade = smoothstep(0.006,0.033,y) * (1.0-smoothstep(0.105,0.32,y));
    float hatch = nib*(0.32+0.13*drag) + crosscut*0.26*(1.0-smoothstep(0.035,0.115,y));

    // Separate the spot inks by channel ratios before ACES. Don't turn
    // the copper haze into scarlet, or snow into yellow paper.
    vec3 key = light / (max(max(light.r,light.g),light.b)+0.009);
    float gold = smoothstep(0.065,0.32,key.g-key.b)*smoothstep(0.0,0.25,key.r-key.b);
    float red = smoothstep(0.49,0.86,key.r-max(key.g,key.b))*(1.0-gold);
    float cold = smoothstep(0.045,0.38,key.b-key.r);
    float shine = smoothstep(0.21,0.85,y);
    float accent = max(red,gold);
    vec3 dye = mix(vec3(y),light,0.61 + 0.39*max(accent,cold));
    dye *= mix(vec3(0.73,0.87,1.16), vec3(1.04,1.0,0.96),smoothstep(0.028,0.19,y));
    dye = mix(dye,light*vec3(1.39,0.72,0.64),red);
    dye = mix(dye,light*vec3(1.22,1.26,0.53),gold);
    dye *= vec3(1.0) + cold*vec3(-0.14,0.08,0.16);

    // Soft steps give the shadow masses weight without crushing the toe.
    float plate = 0.41 + 0.43*smoothstep(0.021,0.093,y)
        + 0.36*smoothstep(0.112,0.245,y);
    float gain = mix(plate,1.07,accent*smoothstep(0.008,0.075,y));
    float edge = max(0.84*contour,0.46*seam)*(1.0-0.73*glint);
    float ink = max(edge,0.48*cut)*(1.0-0.70*shine);
    vec3 color = dye*mix(gain,1.0,shine);
    color *= 1.0 + 0.32*glint*solid;
    color *= 1.0 - ink*solid;
    color *= 1.0 - hatch*shade*solid*(1.0-0.68*accent-0.29*cold);
    float mask = woodcut * (1.0 - red) * (1.0 - shine*0.8);
    vec3 paper = vec3(0.88,0.93,1.04) * dot(color,LUMA);
    color = mix(color,paper,mask*0.53);
    color *= 1.0 - woodcut*solid*min(0.54,0.40*hatch*shade+0.33*contour);
    ALBEDO = mix(light,color,0.28+0.72*solid);
}
"""

func _ready() -> void:
	var shader := Shader.new()
	shader.code = ETCH
	var material := ShaderMaterial.new()
	material.shader = shader
	# The screen copy contains opaque geometry only. Draw before particles,
	# translucent effects and the HUD so the copy never paints over them.
	material.render_priority = Material.RENDER_PRIORITY_MIN
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.material = material
	var screen := MeshInstance3D.new()
	screen.name = "EtchPass"
	screen.mesh = quad
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	screen.ignore_occlusion_culling = true
	screen.extra_cull_margin = 4.0
	add_child(screen)
