extends Node3D

# One instanced draw per active layer. World-space wrapping keeps the field
# stationary under player motion, including when the game clock is paused.
enum Kind { RAIN, SNOW, ASH, FIREFLY }
const PERIOD := 130.0
const FIELD := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform int kind;
uniform float clock;
uniform float strength;
varying vec4 tint;

void vertex() {
    vec4 seed = INSTANCE_CUSTOM;
    vec3 origin = MODEL_MATRIX[3].xyz;
    float phase = clock * 6.2831853 / 130.0;
    float a = seed.w * 6.2831853;
    float flutter = sin(phase * 37.0 + a);
    float gust = sin(phase * 13.0);
    float height = 12.0;
    float size = 0.035 + 0.05 * seed.w;
    vec3 travel = vec3(0.0);
    float opacity = strength;
    vec3 rgb;
    if (kind == 0) {
        // Drift derivative also sets the streak's wind angle below.
        travel.x = clock * (510.0 / 130.0) - 3.0 * cos(phase * 13.0);
        travel.y = -clock * (180.0 + floor(35.0 * seed.w)) * height / 130.0;
        rgb = vec3(0.55, 0.73, 0.92);
        opacity *= 0.20 + 0.14 * seed.w;
    } else if (kind == 3) {
        height = 3.0;
        travel = vec3(sin(phase * 12.0 + a), 0.36 * flutter, cos(phase * 9.0 + a));
        size = 0.24;
        rgb = vec3(1.8, 1.3, 0.22);
        opacity *= smoothstep(-0.65, 0.8, sin(phase * 29.0 + a));
    } else {
        travel.x = clock * (136.0 + 34.0 * floor(seed.w * 3.0)) / 130.0;
        travel.x += 1.6 * gust + 0.42 * flutter;
        travel.z = 1.3 * sin(phase * 14.0 + a);
        travel.y = -clock * (9.0 + floor(seed.z * 10.0)) * height / 130.0;
        rgb = vec3(0.81, 0.89, 1.0);
        opacity *= 0.68;
        if (kind == 2) {
            bool ember = fract(seed.x * 41.0) < 0.29;
            travel.x *= 2.0;
            travel.y = clock * (ember ? 12.0 : -7.0) * height / 130.0 + 0.6 * flutter;
            rgb = ember ? vec3(2.4, 0.44, 0.048) : vec3(0.34, 0.29, 0.26);
            opacity *= 0.75 + 0.25 * flutter;
        }
    }
    vec3 span = vec3(34.0, height, 34.0);
    vec3 p = mod(seed.xyz * span + travel - vec3(origin.x, 0.0, origin.z), span);
    p.xz -= vec2(17.0);
    opacity *= 1.0 - smoothstep(11.0, 17.0, length(p.xz));
    opacity *= smoothstep(0.0, 0.12, min(p.y, height - p.y) / height);
    p.y -= kind == 3 ? 0.0 : 2.0;
    vec3 view_pos = (VIEW_MATRIX * vec4(origin + p, 1.0)).xyz;
    opacity *= smoothstep(1.8, 4.5, -view_pos.z);
    vec2 offset = VERTEX.xy * size;
    if (kind == 0) {
        vec2 axis = (mat3(VIEW_MATRIX) * vec3(4.0 + 1.885 * gust, -18.0, 0.0)).xy;
        offset = VERTEX.y * axis * (0.017 + seed.w * 0.011);
        offset += VERTEX.x * vec2(-axis.y, axis.x) * 0.0012;
    }
    tint = vec4(rgb, opacity);
    POSITION = PROJECTION_MATRIX * vec4(view_pos + vec3(offset, 0.0), 1.0);
}

void fragment() {
    vec2 q = UV * 2.0 - 1.0;
    float r2 = dot(q, q);
    float mask = 1.0 - smoothstep(0.12, 1.0, r2);
    if (kind == 3) {
        mask = 0.21 * mask * mask + 0.79 * (1.0 - smoothstep(0.0, 0.09, r2));
    }
    ALBEDO = tint.rgb;
    ALPHA = tint.a * mask;
}
"""

var _layers: Array[MultiMeshInstance3D] = []
var _flash := OmniLight3D.new()

func _ready() -> void:
    top_level = true
    var shader := Shader.new()
    shader.code = FIELD
    var rng := RandomNumberGenerator.new()
    rng.seed = 7319
    for count in [2400, 1250, 740, 96]:
        var batch := MultiMesh.new()
        batch.transform_format = MultiMesh.TRANSFORM_3D
        batch.use_custom_data = true
        batch.mesh = QuadMesh.new()
        batch.instance_count = count
        batch.custom_aabb = AABB(Vector3(-18, -3, -18), Vector3(36, 14, 36))
        for i in count:
            batch.set_instance_transform(i, Transform3D.IDENTITY)
            batch.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
        var mat := ShaderMaterial.new()
        mat.shader = shader
        mat.set_shader_parameter(&"kind", _layers.size())
        var layer := MultiMeshInstance3D.new()
        layer.multimesh = batch
        layer.material_override = mat
        layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        layer.hide()
        add_child(layer)
        _layers.append(layer)
    _flash.light_color = Color(0.68, 0.79, 1.0)
    _flash.omni_range = 36.0
    _flash.omni_attenuation = 1.0
    _flash.hide()
    add_child(_flash)

func _set_layer(kind: Kind, time: float, weight: float) -> void:
    var layer := _layers[kind]
    layer.visible = weight > 0.001
    if layer.visible:
        var mat := layer.material_override as ShaderMaterial
        mat.set_shader_parameter(&"clock", time)
        mat.set_shader_parameter(&"strength", weight)

func update(pos: Vector3, seconds: float) -> void:
    global_position = pos
    var t := fposmod(seconds, PERIOD)
    # A west-to-east front; sampling local phase lets riders outrun it.
    var front := fposmod(t - pos.x * 0.18 - pos.z * 0.05, PERIOD)
    var storm := smoothstep(34.0, 52.0, front) * (1.0 - smoothstep(80.0, 98.0, front))
    var snow := smoothstep(169.0, 171.0, -pos.z)
    var ash := smoothstep(169.0, 171.0, pos.z)
    var center := 1.0 - snow - ash
    _set_layer(Kind.RAIN, t, center * storm)
    _set_layer(Kind.SNOW, t, snow)
    _set_layer(Kind.ASH, t, ash)
    _set_layer(Kind.FIREFLY, t, center * (1.0 - storm))

    # Brief, shadowless sheet lightning, confined to nearby surfaces.
    # Keep pulse duration independent of riding speed through the front.
    var age := fposmod(t - 65.0, 13.0)
    var pulse := 1.0 - smoothstep(0.0, 0.32, age) if age >= 0.0 else 0.0
    _flash.visible = pulse * center * storm > 0.001
    if _flash.visible:
        _flash.position = Vector3(9.0 * sin(front * 0.2), 13.0, -5.0)
        _flash.light_energy = 6.0 * pulse * storm * center
