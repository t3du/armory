import arm
import arm.material.cycles as cycles
import arm.material.make_attrib as make_attrib
import arm.material.make_finalize as make_finalize
import arm.material.make_mesh as make_mesh
import arm.material.mat_state as mat_state

if arm.is_reload(__name__):
    cycles = arm.reload_module(cycles)
    make_attrib = arm.reload_module(make_attrib)
    make_finalize = arm.reload_module(make_finalize)
    make_mesh = arm.reload_module(make_mesh)
    mat_state = arm.reload_module(mat_state)
else:
    arm.enable_reload(__name__)


def make(context_id):
    rpdat = arm.utils.get_rp()
    rid = rpdat.rp_renderer
    use_depth_tex = (rid == 'Deferred') or (rid == 'Forward' and rpdat.rp_render_to_texture)

    con_volume = mat_state.data.add_context({
        'name': context_id,
        'depth_write': False,
        'compare_mode': 'always' if use_depth_tex else 'less',
        'cull_mode': 'none',
        'blend_source': 'source_alpha',
        'blend_destination': 'inverse_source_alpha',
        'blend_operation': 'add',
        'alpha_blend_source': 'blend_one',
        'alpha_blend_destination': 'inverse_source_alpha',
        'alpha_blend_operation': 'add'
    })

    make_mesh.make_base(con_volume, parse_opacity=True)

    vert = con_volume.vert
    frag = con_volume.frag

    # make_finalize supplies mposition using the mesh's unpacked local position.
    frag.write_attrib('vec3 volumeLocalPos = mposition;')
    frag.add_uniform('vec3 eye', link='_cameraPosition')
    frag.add_uniform('mat4 W', link='_worldMatrix')
    frag.add_uniform('mat4 invW', link='_inverseWorldMatrix')
    frag.add_uniform('vec3 dim', link='_dim')
    frag.add_uniform('vec3 hdim', link='_halfDim')

    if use_depth_tex:
        frag.add_include('std/gbuffer.glsl')
        frag.add_uniform('vec2 screenSize', link='_screenSize')
        frag.add_uniform('sampler2D gbufferD', link='gbufferD')
        frag.add_uniform('mat4 invVP', link='_inverseViewProjectionMatrix')

    color = 'vec3(0.5)'
    density = '1.0'
    emission_color = 'vec3(0.0)'
    emission_strength = '1.0'
    anisotropy = '0.0'
    noise_scale = '1.8'
    time_value = 'time * 0.03'
    flow_dir = 'vec3(1.0, 1.0, 1.0)'
    light_dir = 'vec3(-1.0, 1.0, 0.5)'
    steps = 24
    use_uniform_time = True

    output_node = mat_state.output_node
    volume_socket = output_node.inputs.get('Volume') if output_node is not None else None
    if volume_socket is not None and volume_socket.is_linked:
        volume_node = volume_socket.links[0].from_node
        while volume_node.bl_idname == 'NodeReroute' and volume_node.inputs[0].is_linked:
            volume_node = volume_node.inputs[0].links[0].from_node

        is_arm_volume = (volume_node.type == 'GROUP' and volume_node.node_tree is not None and volume_node.node_tree.name.startswith('Armory Volume'))
        if volume_node.bl_idname in ('ShaderNodeVolumeScatter', 'ShaderNodeVolumePrincipled') or is_arm_volume:
            def input_value(name, fallback):
                socket = volume_node.inputs.get(name)
                if socket is None:
                    return fallback
                return cycles.parse_input_socket(socket, con_volume, vert, frag)

            color = input_value('Color', color)
            density = input_value('Density', density)
            emission_color = input_value('Emission Color', emission_color)
            emission_strength = input_value('Emission Strength', emission_strength)
            anisotropy = input_value('Anisotropy', anisotropy)

            if is_arm_volume:
                noise_scale = input_value('Noise Scale', noise_scale)
                time_value = input_value('Time', '0.0')
                flow_dir = input_value('Direction', 'vec3(1.0, 0.0, 0.0)')
                light_dir = input_value('Light Direction', light_dir)
                use_uniform_time = False

                steps_socket = volume_node.inputs.get('Steps')
                if steps_socket is not None:
                    steps = max(int(steps_socket.default_value), 1)

    if use_uniform_time:
        frag.add_uniform('float time', link='_time')

    if (frag.contains('texCoord') and not vert.contains('texCoord')) or (frag.contains('texCoord1') and not vert.contains('texCoord1')):
        make_attrib.write_tex_coords(con_volume, vert, frag, con_volume.tese)

    frag.add_out('vec4 fragColor')
    frag.add_function("""
    float fhash(float n) { return fract(sin(n) * 43758.5453); }

    float noise(vec3 x) {
        vec3 p = floor(x);
        vec3 f = fract(x);
        f = f * f * (3.0 - 2.0 * f);
        float n = p.x + p.y * 57.0 + 113.0 * p.z;
        return mix(mix(mix(fhash(n + 0.0), fhash(n + 1.0), f.x),
                       mix(fhash(n + 57.0), fhash(n + 58.0), f.x), f.y),
                   mix(mix(fhash(n + 113.0), fhash(n + 114.0), f.x),
                       mix(fhash(n + 170.0), fhash(n + 171.0), f.x), f.y), f.z);
    }

    float fbm(vec3 p, float scale, vec3 flow) {
        vec3 pTime = p * scale - flow;
        return 0.5 * noise(pTime) + 0.25 * noise(pTime * 2.02);
    }
    """)

    depth_code = """
        vec2 screenUV = gl_FragCoord.xy / screenSize;
        float sceneDepth = textureLod(gbufferD, screenUV, 0.0).r * 2.0 - 1.0;
        vec3 scenePosition = getPos2(invVP, sceneDepth, screenUV);
        vec3 sceneLocalPos = (invW * vec4(scenePosition, 1.0)).xyz;
        float sceneDistance = dot(sceneLocalPos - rayStart, rayDir);
        if (sceneDistance <= 0.0) discard;
        rayLength = min(rayLength, sceneDistance);
    """ if use_depth_tex else ''

    shader_code = """
    vec3 cloudColor = {0};
    vec3 emissionColor = {1} * max({2}, 0.0);
    float volumeDensity = max({3}, 0.0) * 0.8;
    float anisotropy = clamp({4}, -0.9, 0.9);
    float noiseScale = max({6}, 0.001);
    vec3 volumeFlow = ({8}) * ({7});
    vec3 worldLightDir = normalize(length({9}) > 0.0001 ? {9} : vec3(-1.0, 1.0, 0.5));
    vec3 shadowColor = cloudColor * (0.4 + anisotropy * 0.2);
    vec3 lightDir = normalize((invW * vec4(worldLightDir, 0.0)).xyz);

    vec3 boxMin = min(-hdim, dim - hdim);
    vec3 boxMax = max(-hdim, dim - hdim);
    vec3 localEye = (invW * vec4(eye, 1.0)).xyz;
    bool cameraInside = all(greaterThanEqual(localEye, boxMin)) && all(lessThanEqual(localEye, boxMax));
    if (!cameraInside && !gl_FrontFacing) discard;

    vec3 rayStart = cameraInside ? localEye : volumeLocalPos;
    vec3 rayDir = normalize(volumeLocalPos - localEye);
    vec3 raySign = mix(vec3(1.0), sign(rayDir), greaterThan(abs(rayDir), vec3(0.00001)));
    vec3 invRayDir = raySign / max(abs(rayDir), vec3(0.00001));
    vec3 t0 = (boxMin - rayStart) * invRayDir;
    vec3 t1 = (boxMax - rayStart) * invRayDir;
    vec3 tFar = max(t0, t1);
    float rayLength = min(min(tFar.x, tFar.y), tFar.z);
    if (rayLength <= 0.0001) discard;
    {5}
    if (rayLength <= 0.0001) discard;

    float stepLength = rayLength / float({10});
    float worldStepLength = stepLength * length(mat3(W) * rayDir);
    float transmission = 1.0;
    vec3 accumulatedColor = vec3(0.0);
    float jitter = fhash(gl_FragCoord.x + gl_FragCoord.y * 1000.0);
    vec3 worldRayDir = normalize(mat3(W) * rayDir);
    float g = clamp(anisotropy, -0.9, 0.9);
    float phase = clamp(0.5 + 0.5 * g * dot(worldRayDir, worldLightDir), 0.0, 1.0);

    for (int i = 0; i < {10}; ++i) {{
        vec3 p = rayStart + rayDir * ((float(i) + jitter) * stepLength);
        float sampleDensity = smoothstep(0.4, 0.6, fbm(p, noiseScale, volumeFlow));
        if (sampleDensity > 0.01 && volumeDensity > 0.0) {{
            float lightAccum = 0.0;
            vec3 lightP = p;
            for (int j = 0; j < 2; ++j) {{
                lightP += lightDir * stepLength * 2.0;
                lightAccum += smoothstep(0.4, 0.6, fbm(lightP, noiseScale, volumeFlow));
            }}
            float shadow = 0.1 + exp(-lightAccum * volumeDensity * 1.5) * 0.9;
            float opticalDepth = sampleDensity * volumeDensity * worldStepLength * 1.5;
            float stepAlpha = 1.0 - exp(-opticalDepth);
            vec3 stepColor = mix(shadowColor, cloudColor, shadow * (0.75 + phase * 0.25));
            accumulatedColor += transmission * stepAlpha * stepColor;
            transmission *= 1.0 - stepAlpha;
            if (transmission < 0.01) break;
        }}
    }}

    float alpha = 1.0 - transmission;
    if (alpha < 0.002) discard;
    vec3 finalColor = accumulatedColor / max(alpha, 0.0001) + emissionColor;
    fragColor = vec4(finalColor, alpha);
    """.format(color, emission_color, emission_strength, density, anisotropy, depth_code, noise_scale, time_value, flow_dir, light_dir, steps)

    frag.write(shader_code)
    make_finalize.make(con_volume)

    return con_volume
