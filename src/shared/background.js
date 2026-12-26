// Background: a circular arc from a random height on the left edge to a random
// height on the right edge guides a vertical gradient — secondary above, primary
// below. Colours are set in OKHSL from the params sidebar; PARAMS comes from
// params.js, which pages load first.

const params = Object.fromEntries(PARAMS.filter((p) => p.key).map((p) => [p.key, p.value]));

const colours = () => brandColours(params);

// The arc's shape is random per load and kept as fractions so it survives resizes.
function randomArc() {
  return {
    left: Math.random(), // height on the left edge, 0 = top
    right: Math.random(),
    bend: 1 + Math.random() * 2, // radius as a multiple of half the chord
    side: Math.random() < 0.5 ? 1 : -1, // centre below (arc humps up) or above
  };
}

// Circle through (0, yL) and (w, yR). Both ends must sit on the same half of
// the circle so the arc spans the full width as one curve; grow the radius
// until they do.
function arcGeometry(arc, w, h) {
  const yL = arc.left * h, yR = arc.right * h;
  const dx = w, dy = yR - yL;
  const chord = Math.hypot(dx, dy);
  const nx = -dy / chord, ny = dx / chord; // unit normal, pointing down-ish
  let r = (arc.bend * chord) / 2;
  for (;;) {
    const off = arc.side * Math.sqrt(r * r - (chord / 2) ** 2);
    const cx = dx / 2 + nx * off, cy = (yL + yR) / 2 + ny * off;
    const ok = arc.side > 0 ? cy > Math.max(yL, yR) : cy < Math.min(yL, yR);
    // branch: which half of the circle the arc is on (-1 upper, +1 lower)
    if (ok) return { cx, cy, r, branch: -arc.side };
    r *= 1.1;
  }
}

// The gradient is mixed in OKLCH on the CPU (gradientSrgb) and the shader
// blends between these many sRGB stops.
const STOPS = 32;

const VERTEX = `
attribute vec2 pos;
void main() { gl_Position = vec4(pos, 0.0, 1.0); }`;

const FRAGMENT = `
precision highp float;
uniform vec2 res;        // device pixels
uniform vec2 center;     // arc circle centre, device pixels, y down
uniform float radius;
uniform float branch;
uniform float width;     // gradient width, device pixels
uniform float dpr;
uniform vec3 stops[${STOPS}]; // sRGB, top to bottom
uniform vec3 guideColor; // OKLab
uniform bool guide;

vec3 oklabToLinear(vec3 c) {
  float l = c.x + 0.3963377774 * c.y + 0.2158037573 * c.z;
  float m = c.x - 0.1055613458 * c.y - 0.0638541728 * c.z;
  float s = c.x - 0.0894841775 * c.y - 1.2914855480 * c.z;
  l = l * l * l; m = m * m * m; s = s * s * s;
  return vec3(
    4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
    -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
    -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s);
}

vec3 toSrgb(vec3 lab) {
  vec3 x = clamp(oklabToLinear(lab), 0.0, 1.0);
  return mix(12.92 * x, 1.055 * pow(x, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, x));
}

vec3 gradient(float t) {
  float x = t * ${STOPS - 1}.0;
  vec3 rgb = stops[0];
  for (int i = 0; i < ${STOPS - 1}; i++) {
    if (x > float(i)) rgb = mix(stops[i], stops[i + 1], min(x - float(i), 1.0));
  }
  return rgb;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void main() {
  vec2 p = vec2(gl_FragCoord.x, res.y - gl_FragCoord.y);
  float dx = p.x - center.x;
  float arcY = center.y + branch * sqrt(max(radius * radius - dx * dx, 0.0));
  // 0 at the top edge of the gradient band, 1 at the bottom; the arc is the middle.
  float t = clamp(0.5 + (p.y - arcY) / width, 0.0, 1.0);
  vec3 rgb = gradient(t);

  if (guide) {
    float dist = abs(length(p - center) - radius);
    float onArc = step(0.0, (p.y - center.y) * branch);
    rgb = mix(rgb, toSrgb(guideColor), clamp(dpr * 0.5 + 0.5 - dist, 0.0, 1.0) * onArc);
  }

  rgb += (hash(p) - 0.5) / 255.0; // dither so long, soft gradients don't band
  gl_FragColor = vec4(rgb, 1.0);
}`;

// Null without WebGL or when a shader fails, and the page keeps its flat --primary.
function createBackground(canvas) {
  try {
    return buildBackground(canvas);
  } catch (error) {
    console.error(error);
    return null;
  }
}

function buildBackground(canvas) {
  const gl = canvas.getContext("webgl");
  if (!gl) return null;

  const shader = (type, src) => {
    const s = gl.createShader(type);
    gl.shaderSource(s, src);
    gl.compileShader(s);
    if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s));
    return s;
  };
  const program = gl.createProgram();
  gl.attachShader(program, shader(gl.VERTEX_SHADER, VERTEX));
  gl.attachShader(program, shader(gl.FRAGMENT_SHADER, FRAGMENT));
  gl.linkProgram(program);
  gl.useProgram(program);

  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
  const pos = gl.getAttribLocation(program, "pos");
  gl.enableVertexAttribArray(pos);
  gl.vertexAttribPointer(pos, 2, gl.FLOAT, false, 0, 0);

  const u = (name) => gl.getUniformLocation(program, name);
  let arc = randomArc();

  function draw() {
    const dpr = devicePixelRatio || 1;
    const w = innerWidth, h = innerHeight;
    // A window with no area has nothing to draw, and no arc spans a zero width.
    if (!w || !h) return;
    // Resizing reallocates the canvas, so only do it when the size changed;
    // the marketing page redraws on every scroll frame.
    const cw = Math.round(w * dpr), ch = Math.round(h * dpr);
    if (canvas.width !== cw || canvas.height !== ch) {
      canvas.width = cw;
      canvas.height = ch;
      gl.viewport(0, 0, cw, ch);
    }

    const g = arcGeometry(arc, w, h);
    const c = colours();
    gl.uniform2f(u("res"), canvas.width, canvas.height);
    gl.uniform2f(u("center"), g.cx * dpr, g.cy * dpr);
    gl.uniform1f(u("radius"), g.r * dpr);
    gl.uniform1f(u("branch"), g.branch);
    gl.uniform1f(u("width"), (params.width / 100) * h * dpr);
    gl.uniform1f(u("dpr"), dpr);
    gl.uniform3fv(u("stops"), gradientSrgb(c.secondary, c.primary, STOPS).flat());
    gl.uniform3fv(u("guideColor"), c.guide);
    gl.uniform1i(u("guide"), params.guide);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }

  // The shader's colour along the window's top and bottom edges, each averaged
  // across the width in OKLab.
  function edges() {
    const w = innerWidth, h = innerHeight;
    const g = arcGeometry(arc, w, h);
    const width = (params.width / 100) * h;
    const { primary, secondary } = colours();
    const SAMPLES = 32;
    const along = (y) => {
      const sum = [0, 0, 0];
      for (let i = 0; i <= SAMPLES; i++) {
        const dx = (w * i) / SAMPLES - g.cx;
        const arcY = g.cy + g.branch * Math.sqrt(Math.max(g.r * g.r - dx * dx, 0));
        mixOklch(secondary, primary, clamp01(0.5 + (y - arcY) / width)).forEach((x, j) => { sum[j] += x; });
      }
      return sum.map((x) => x / (SAMPLES + 1));
    };
    return { top: along(0), bottom: along(h) };
  }

  return {
    draw,
    edges,
    newArc() { arc = randomArc(); draw(); },
  };
}

// For pages that only show the background (home, settings, privacy): a random
// primary hue from the hue slider's range (the first random number drawn),
// the page colours from it, and the gradient, redrawn on resize and when
// appearance.js changes between light and dark. Returns the background (null
// without WebGL).
function paintBackground(canvas) {
  const { min, max } = PARAMS.find((p) => p.key === "h");
  params.h = min + Math.floor(Math.random() * (max - min + 1));
  const background = createBackground(canvas);
  applyColours();
  background?.draw();
  addEventListener("resize", () => background?.draw());
  addEventListener("appearance", () => { applyColours(); background?.draw(); });
  return background;
}

function applyColours() {
  const c = colours();
  const behind = oklabHex(c.text[0] < c.primary[0] ? c.text : c.primary);
  const root = document.documentElement.style;
  root.setProperty("--primary", oklabCss(c.primary));
  root.setProperty("--secondary", oklabCss(c.secondary));
  root.setProperty("--ink", oklabCss(c.text));
  // Browsers that tint their bars from these match the page behind the canvas
  // (--behind in brand.css): Safari reads the strips, Chrome on Android
  // theme-color.
  for (const strip of document.querySelectorAll(".edge.behind")) tintStrip(strip, behind);
  document.querySelector('meta[name="theme-color"]')?.setAttribute("content", behind);
}

// Safari reads a strip's colour once, when the strip is added, so a new
// colour needs a new strip. Returns the strip now in the page.
function tintStrip(strip, colour) {
  if (strip.dataset.colour === colour) return strip;
  const fresh = strip.cloneNode();
  fresh.dataset.colour = colour;
  fresh.style.backgroundColor = colour;
  strip.replaceWith(fresh);
  return fresh;
}

// The background's colours along the window's top and bottom edges, in OKLab.
// Without WebGL the page is flat primary.
function edgeColours(background) {
  const { primary } = colours();
  return background?.edges() ?? { top: primary, bottom: primary };
}

// Blends the browser's bars into the page, for pages whose strips aren't
// marked .behind. Safari tints its bars from the strips and its overscroll from
// the root background; other browsers read theme-color.
function tintBars(top, bottom) {
  tintStrip(document.querySelector('[data-edge="top"]'), top);
  tintStrip(document.querySelector('[data-edge="bottom"]'), bottom);
  document.documentElement.style.backgroundColor = top;
  document.querySelector('meta[name="theme-color"]').content = top;
}

// The bars in the gradient's colours at the window's edges.
function tintBarsToEdges(background) {
  const { top, bottom } = edgeColours(background);
  tintBars(oklabHex(top), oklabHex(bottom));
}

function buildSidebar(panel, onChange) {
  const form = panel.querySelector("form");
  for (const p of PARAMS) {
    if (p.group) {
      const h = document.createElement("h2");
      h.textContent = p.group;
      form.append(h);
      continue;
    }
    const row = document.createElement("label");
    if (p.type === "checkbox") {
      row.className = "check";
      const input = Object.assign(document.createElement("input"), {
        type: "checkbox", name: p.key, checked: params[p.key],
      });
      row.append(input, " ", Object.assign(document.createElement("span"), { textContent: p.label }));
      input.addEventListener("input", () => { params[p.key] = input.checked; onChange(); });
    } else {
      // min, max and step go before value, which they limit.
      const input = Object.assign(document.createElement("input"), {
        type: "range", name: p.key, min: p.min, max: p.max, step: p.step ?? 1, value: params[p.key],
      });
      const out = Object.assign(document.createElement("output"), { textContent: params[p.key] });
      row.append(Object.assign(document.createElement("span"), { textContent: p.label }), out, input);
      input.addEventListener("input", () => {
        params[p.key] = Number(input.value);
        out.textContent = input.value;
        onChange();
      });
    }
    form.append(row);
  }
}
