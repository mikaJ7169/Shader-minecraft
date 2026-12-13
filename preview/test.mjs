// Harnais de test headless pour preview/index.html (node preview/test.mjs).
// Mock de navigateur + WebGL : exécute la page, lint les shaders GLSL
// (précision des uniforms partagés VS/FS, varyings, délimiteurs) et
// avorte sur la moindre erreur, comme le ferait la console du navigateur.
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const here = dirname(fileURLToPath(import.meta.url));
const html = readFileSync(join(here, 'index.html'), 'utf8');
const m = html.match(/<script>([\s\S]*)<\/script>/);
if (!m) { console.error('FAIL: bloc <script> introuvable'); process.exit(1); }
const code = m[1];

const errors = [];

/* ---------- lint GLSL ---------- */
function lintGLSL(src, label) {
  const s = src.replace(/\/\*[\s\S]*?\*\//g, '').replace(/\/\/[^\n]*/g, '');
  const pairs = { '{': '}', '(': ')', '[': ']' };
  const stack = [];
  for (const ch of s) {
    if (pairs[ch]) stack.push(pairs[ch]);
    else if (ch === '}' || ch === ')' || ch === ']') {
      if (stack.pop() !== ch) { errors.push(`${label}: délimiteur déséquilibré près de '${ch}'`); return; }
    }
  }
  if (stack.length) errors.push(`${label}: délimiteur non fermé`);
  if (/^\s*precision\s/m.test(src) === false && label.startsWith('FS'))
    errors.push(`${label}: fragment shader sans 'precision mediump float;' (WebGL l'exige)`);
  if (/void\s+main\s*\(/.test(s) === false) errors.push(`${label}: pas de main()`);
}
function parseUniforms(src) {
  const out = {};
  const re = /uniform\s+(highp\s+|mediump\s+|lowp\s+)?(\w+)\s+([\w,\s]+?)\s*;/g;
  let mm;
  while ((mm = re.exec(src))) out[mm[3].trim().split(/[\s,]+/)[0]] = (mm[1] || '').trim();
  return out;
}
function parseVaryings(src) {
  const out = new Set();
  const re = /varying\s+(?:highp\s+|mediump\s+|lowp\s+)?\w+\s+(\w+)\s*;/g;
  let mm; while ((mm = re.exec(src))) out.add(mm[1]);
  return out;
}
function lintProgram(vsSrc, fsSrc, label) {
  lintGLSL(vsSrc, label + '.vs'); lintGLSL(fsSrc, label + '.fs');
  const vu = parseUniforms(vsSrc), fu = parseUniforms(fsSrc);
  const vDef = /vertex/i.test(label) ? 'highp' : 'highp';
  const fDef = /precision\s+(highp|mediump|lowp)/.exec(fsSrc)?.[1] || 'mediump';
  for (const name of Object.keys(vu)) {
    if (fu[name] !== undefined) {
      const pV = vu[name] || 'highp', pF = fu[name] || fDef;
      if (pV !== pF) errors.push(`${label}: uniform '${name}' précision VS=${pV} vs FS=${pF}`);
    }
  }
  const vv = parseVaryings(vsSrc), fv = parseVaryings(fsSrc);
  for (const v of fv) if (!vv.has(v)) errors.push(`${label}: varying '${v}' utilisé en FS mais non déclaré en VS`);
}

/* ---------- mock WebGL ---------- */
let constCounter = 0x0900;
const consts = new Map();
function glConst(name) {
  if (!consts.has(name)) consts.set(name, constCounter++);
  return consts.get(name);
}
const shaders = [];
const programs = [];
const glMock = new Proxy({}, {
  get(target, prop) {
    if (typeof prop !== 'string') return undefined;
    if (/^[A-Z0-9_]+$/.test(prop)) return glConst(prop);
    if (prop === 'checkFramebufferStatus') return () => glConst('FRAMEBUFFER_COMPLETE');
    if (prop === 'getShaderParameter') return (s, pname) => {
      if (pname === glConst('COMPILE_STATUS')) {
        const src = s._src || '';
        lintGLSL(src, `shader#${s._id}`);
        return !errors.length || !src.includes('__never__');
      }
      return true;
    };
    if (prop === 'getShaderInfoLog') return (s) => `shader#${s._id} info`;
    if (prop === 'getProgramParameter') return (p, pname) => {
      if (pname === glConst('LINK_STATUS')) {
        const vs = p._shaders.find(s => s._type === glConst('VERTEX_SHADER'));
        const fs = p._shaders.find(s => s._type === glConst('FRAGMENT_SHADER'));
        lintProgram(vs?._src || '', fs?._src || '', `program#${p._id}`);
        return true;
      }
      return true;
    };
    if (prop === 'getProgramInfoLog') return (p) => `program#${p._id} info`;
    if (prop === 'createShader') return (type) => { const s = { _id: shaders.length, _type: type, _src: '' }; shaders.push(s); return s; };
    if (prop === 'shaderSource') return (s, src) => { s._src = src; };
    if (prop === 'createProgram') return () => { const p = { _id: programs.length, _shaders: [] }; programs.push(p); return p; };
    if (prop === 'attachShader') return (p, s) => { p._shaders.push(s); };
    if (prop === 'getAttribLocation') return (p, name) => (name === 'aPos' ? 0 : 1);
    if (prop === 'getUniformLocation') return (p, name) => ({ _u: name });
    if (prop === 'getExtension') return () => ({});
    return (...args) => undefined;
  }
});

/* ---------- mock navigateur ---------- */
const listeners = {};
const elemStub = (id) => ({
  style: {}, value: id === 'weather' ? 'auto' : '10.5', checked: true, textContent: '',
  addEventListener: (ev, fn) => { (listeners[ev] = listeners[ev] || []).push(fn); },
});
const elems = {};
const canvasStub = {
  clientWidth: 960, clientHeight: 540, width: 0, height: 0,
  addEventListener: (ev, fn) => { (listeners[ev] = listeners[ev] || []).push(fn); },
  getContext: () => glMock,
};
globalThis.document = {
  getElementById: (id) => (elems[id] = elems[id] || (id === 'c' ? canvasStub : elemStub(id))),
  body: { innerHTML: '' },
};
let errHandler = null;
globalThis.window = {
  addEventListener: (ev, fn) => { if (ev === 'error') errHandler = fn; (listeners['w:' + ev] = listeners['w:' + ev] || []).push(fn); },
};
globalThis.performance = { now: () => perfNow };
let perfNow = 0;
let rafQueue = [];
globalThis.requestAnimationFrame = (fn) => { rafQueue.push(fn); };
globalThis.Math = Math;

/* ---------- exécution ---------- */
try {
  new Function('window', 'document', 'performance', 'requestAnimationFrame', code)(
    globalThis.window, globalThis.document, globalThis.performance, globalThis.requestAnimationFrame);
} catch (e) {
  console.error('FAIL runtime:', e.message);
  process.exit(1);
}

// pompe 8 frames dans le scénario par défaut
for (let f = 0; f < 8; f++) {
  perfNow += 16.7;
  const q = rafQueue; rafQueue = [];
  for (const fn of q) {
    try { fn(); } catch (e) { console.error(`FAIL frame ${f}:`, e.message); process.exit(1); }
  }
}

// scénarios : toutes les météos x plusieurs heures (aurores, orage, lever/coucher)
const scenarios = [];
for (const w of ['clear', 'cloudy', 'rain', 'snow', 'storm', 'auto'])
  for (const t of [0, 6.5, 10.5, 17.8, 23]) scenarios.push([w, t]);
let si = 0;
for (const [w, t] of scenarios) {
  elems['weather'].value = w;
  elems['tod'].value = String(t);
  si++;
  for (let f = 0; f < 3; f++) {
    perfNow += 16.7;
    const q = rafQueue; rafQueue = [];
    for (const fn of q) {
      try { fn(); } catch (e) { console.error(`FAIL scénario ${si} (météo=${w}, heure=${t}) frame ${f}:`, e.message); process.exit(1); }
    }
  }
}

if (errHandler) { /* rien à faire, le handler n'est déclenché que sur erreur window */ }
if (errors.length) {
  console.error('FAIL lint GLSL:');
  for (const e of errors) console.error(' -', e);
  process.exit(1);
}
console.log(`OK: ${programs.length} programmes linkés, ${shaders.length} shaders compilés, ${8 + scenarios.length * 3} frames sans erreur sur ${scenarios.length} scénarios météo/heure.`);
