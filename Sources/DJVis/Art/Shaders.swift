import SpriteKit

/// Fragment shaders (SpriteKit GLSL dialect, compiled to Metal). Kept inline so the
/// hand-assembled .app needs no resource bundle.
enum Shaders {
    /// Flat comic water bands with foam lines. `u_phase` is the waves' clock (advanced by the stage, faster on
    /// drops, never jumping back) and `u_energy` their height (smoothed by the stage).
    static func water(deep: SIMD4<Float>, light: SIMD4<Float>) -> SKShader {
        let s = SKShader(source: """
        void main() {
            // The sprite reaches 8% above the waterline (see `ActScene.seaHeadroom`), so wave crests never get cut off.
            vec2 uv = vec2(v_tex_coord.x, v_tex_coord.y * 1.08);
            float t = u_phase;
            float wave = sin(uv.x * 22.0 + t * 1.6 + uv.y * 12.0) * 0.012 * (1.0 + u_energy * 2.5)
                       + sin(uv.x * 7.0 - t * 0.9) * 0.01;
            float band = fract((uv.y + wave) * 7.0 + t * 0.12);
            vec3 col = mix(u_deep.rgb, u_light.rgb, uv.y * 0.6 + step(0.55, band) * 0.25);
            float foam = smoothstep(0.035, 0.0, abs(band - 0.55)) * step(0.15, uv.y);
            col = mix(col, vec3(1.0), foam * 0.75);
            // Wavy top edge: a white foam crest with a slim dark line, and the sky showing above it
            // (so no hard dark band where the water meets the sky).
            float edge = uv.y + wave * 0.6 + sin(uv.x * 40.0 - t * 2.0) * 0.004;
            col = mix(col, vec3(1.0), smoothstep(0.955, 0.972, edge));
            col = mix(col, u_deep.rgb * 0.45, smoothstep(0.978, 0.984, edge));
            float alpha = 1.0 - smoothstep(0.986, 0.99, edge);
            gl_FragColor = vec4(col, 1.0) * alpha * v_color_mix.a;
        }
        """)
        s.uniforms = [
            SKUniform(name: "u_deep", vectorFloat4: deep),
            SKUniform(name: "u_light", vectorFloat4: light),
            SKUniform(name: "u_energy", float: 0),
            SKUniform(name: "u_phase", float: 0),
        ]
        return s
    }

    /// Vertical gradient with Ben-Day halftone dots that swell with `u_pulse`.
    static func halftoneSky(top: SIMD4<Float>, bottom: SIMD4<Float>, dot: SIMD4<Float>, aspect: Float) -> SKShader {
        let s = SKShader(source: """
        void main() {
            vec2 uv = v_tex_coord;
            vec3 col = mix(u_bottom.rgb, u_top.rgb, uv.y);
            vec2 p = uv * vec2(u_aspect, 1.0) * 46.0;
            p.x += step(1.0, mod(p.y, 2.0)) * 0.5;
            vec2 cell = fract(p) - 0.5;
            float r = (1.0 - uv.y) * 0.42 * (0.55 + u_pulse * 0.6);
            float d = smoothstep(r, r - 0.06, length(cell));
            col = mix(col, u_dot.rgb, d * 0.4);
            gl_FragColor = vec4(col, 1.0) * v_color_mix.a;
        }
        """)
        s.uniforms = [
            SKUniform(name: "u_top", vectorFloat4: top),
            SKUniform(name: "u_bottom", vectorFloat4: bottom),
            SKUniform(name: "u_dot", vectorFloat4: dot),
            SKUniform(name: "u_aspect", float: aspect),
            SKUniform(name: "u_pulse", float: 0),
        ]
        return s
    }

    /// Open water for the Tiefsee act: a gradient with big printed blossoms drifting through it like the pattern
    /// of a holiday shirt, and light shafts slanting down from the surface. `u_phase` is the waves' clock.
    static func deepSea(top: SIMD4<Float>, bottom: SIMD4<Float>, print: SIMD4<Float>, rays: Float, aspect: Float) -> SKShader {
        let s = SKShader(source: """
        float blossom(vec2 p) {
            vec2 cell = floor(p);
            float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
            float g = fract(h * 91.17);
            vec2 f = fract(p) - 0.5 - vec2(h - 0.5, g - 0.5) * 0.35;
            float r = length(f);
            float petals = 4.0 + floor(g * 3.0);
            float a = atan(f.y, f.x) + h * 6.28318;
            float rim = (0.17 + 0.12 * h) * (0.55 + 0.45 * abs(cos(a * petals * 0.5)));
            float inside = 1.0 - smoothstep(rim - 0.012, rim, r);
            float heart = 1.0 - smoothstep(0.035, 0.045, r);
            return step(0.3, g) * (inside - heart * 0.8);
        }
        void main() {
            vec2 uv = v_tex_coord;
            float t = u_phase;
            vec2 q = vec2(uv.x * u_aspect, uv.y);
            q.x += 0.012 * sin(q.y * 7.0 + t * 0.6);
            vec3 col = mix(u_bottom.rgb, u_top.rgb, smoothstep(0.0, 1.0, uv.y));
            float b = blossom(q * 3.1 + vec2(t * 0.02, t * 0.008));
            float small = blossom(q * 5.7 + vec2(11.3 - t * 0.013, 4.7));
            col = mix(col, u_print.rgb, b * (0.3 + 0.12 * u_pulse) + small * 0.14);
            float x = uv.x * u_aspect + (uv.y - 1.0) * 0.45;
            float shaft = smoothstep(0.35, 1.0, sin(x * 5.0 + t * 0.12) * 0.6 + sin(x * 11.0 - t * 0.2) * 0.4);
            col += shaft * u_rays * uv.y * (0.2 + 0.14 * u_pulse);
            gl_FragColor = vec4(min(col, vec3(1.0)), 1.0) * v_color_mix.a;
        }
        """)
        s.uniforms = [
            SKUniform(name: "u_top", vectorFloat4: top),
            SKUniform(name: "u_bottom", vectorFloat4: bottom),
            SKUniform(name: "u_print", vectorFloat4: print),
            SKUniform(name: "u_rays", float: rays),
            SKUniform(name: "u_aspect", float: aspect),
            SKUniform(name: "u_pulse", float: 0),
            SKUniform(name: "u_phase", float: 0),
        ]
        return s
    }

    /// Rotating comic speed-line burst, faded in on drops.
    static func speedBurst(a: SIMD4<Float>, b: SIMD4<Float>, aspect: Float) -> SKShader {
        let s = SKShader(source: """
        void main() {
            vec2 p = v_tex_coord - 0.5;
            p.x *= u_aspect;
            float ang = atan(p.y, p.x);
            float rays = step(0.5, fract(ang * 22.0 / 6.28318 + u_time * 0.3));
            float r = length(p);
            vec3 col = mix(u_a.rgb, u_b.rgb, rays);
            float alpha = u_alpha * smoothstep(0.08, 0.45, r);
            gl_FragColor = vec4(col * alpha, alpha);
        }
        """)
        s.uniforms = [
            SKUniform(name: "u_a", vectorFloat4: a),
            SKUniform(name: "u_b", vectorFloat4: b),
            SKUniform(name: "u_aspect", float: aspect),
            SKUniform(name: "u_alpha", float: 0),
        ]
        return s
    }
}

extension SKShader {
    func set(_ name: String, _ value: Float) {
        uniformNamed(name)?.floatValue = value
    }
}

extension SIMD4 where Scalar == Float {
    static func rgb(_ r: Float, _ g: Float, _ b: Float) -> SIMD4<Float> { SIMD4(r, g, b, 1) }
}
