import '../models/production_models.dart';

/// Flagship built-in 3D interactive physics & explainer demos for Imagine.
///
/// Every demo is a self-contained Three.js (r147) 3D studio optimized for both
/// desktop/web (mouse orbit + wheel zoom) and budget Android phones like the
/// Redmi 13C / Mali-4xx (touch orbit + pinch zoom, `CLUBES_LOW_END` segment &
/// pixel-ratio capping, zero `backdrop-filter`, pooled particles).
///
/// Each demo includes:
///  - 5 guided interactive steps (Prev/Next) with smooth camera focus glides
///  - Live mathematical formulas updating with real physical values & units
///  - Multi-parameter sliders & toggles with realistic reactive physics
///  - Breakable failure states (overheat, knock, thrown rod, servo burnout,
///    blown fuse/charred resistor, storm blade shear) + one-tap Repair.
class ImagineDemos {
  ImagineDemos._();

  static final DateTime _demoDate = DateTime.utc(2026, 11, 26);

  static const String physicsClubId = '30000000-0000-4000-8000-000000000001';
  static const String mathClubId = '30000000-0000-4000-8000-000000000002';
  static const String mechatronicsClubId = '30000000-0000-4000-8000-000000000003';
  static const String aiClubId = '30000000-0000-4000-8000-000000000004';

  static final List<ImagineScene> all = <ImagineScene>[
    v3Engine,
    roboticsArm,
    powerCircuit,
    windTurbine,
  ];

  /// Returns demos prioritized for a club so the most relevant 3D machine
  /// appears first while keeping all 4 flagship demos reachable with one tap.
  static List<ImagineScene> forClub(String clubId) {
    if (clubId == physicsClubId) {
      return [powerCircuit, v3Engine, windTurbine, roboticsArm];
    }
    if (clubId == mechatronicsClubId) {
      return [roboticsArm, v3Engine, powerCircuit, windTurbine];
    }
    if (clubId == mathClubId || clubId == aiClubId) {
      return [windTurbine, roboticsArm, v3Engine, powerCircuit];
    }
    return all;
  }

  // ---------------------------------------------------------------------------
  // Shared 3D Studio CSS + Orbit/Pinch Camera + HUD Shell
  // ---------------------------------------------------------------------------
  static const String _sharedCss = r'''
<style>
  * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }
  html, body {
    margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden;
    background: #050507; color: #FFFFFF;
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    user-select: none; -webkit-user-select: none;
  }
  #stage { position: fixed; inset: 0; width: 100%; height: 100%; touch-action: none; cursor: grab; }
  #stage:active { cursor: grabbing; }

  /* 3D Projected Callout Labels pointing directly to what is happening */
  .pin-layer { position: fixed; inset: 0; pointer-events: none; z-index: 6; overflow: hidden; }
  .pin-layer.hidden { display: none; }
  .pin {
    position: absolute; left: 0; top: 0;
    transform: translate(-50%, -125%);
    display: flex; flex-direction: column; align-items: center;
    transition: opacity 140ms ease;
    will-change: transform;
  }
  .pin-tag {
    background: rgba(12, 12, 14, 0.88);
    border: 1px solid rgba(255, 255, 255, 0.22);
    border-radius: 999px;
    padding: 3px 8px;
    font-size: 10px; font-weight: 700; color: #FFFFFF;
    white-space: nowrap;
    display: flex; align-items: center; gap: 5px;
  }
  .pin-dot-sm { width: 6px; height: 6px; border-radius: 99px; background: #5C7CFF; flex-shrink: 0; }
  .pin-stem { width: 1.5px; height: 14px; background: rgba(255,255,255,0.45); }
  .pin-anchor { width: 6px; height: 6px; border-radius: 99px; background: #FFFFFF; border: 1.5px solid #000; }

  /* Top Compact Collapsible Step Explainer */
  .hud-top {
    position: fixed; top: 8px; left: 8px; right: 8px; z-index: 10;
    background: rgba(12, 12, 14, 0.90);
    border: 1px solid rgba(255, 255, 255, 0.14);
    border-radius: 14px;
    padding: 8px 10px;
    pointer-events: auto;
    max-width: 520px;
  }
  .hud-top.mini .step-desc, .hud-top.mini .formula-bar { display: none; }
  .hud-row { display: flex; align-items: center; gap: 6px; justify-content: space-between; }
  .step-pill {
    font-size: 10px; font-weight: 800; letter-spacing: 0.4px; text-transform: uppercase;
    padding: 2px 7px; border-radius: 999px;
    background: rgba(255, 255, 255, 0.12); color: #FFFFFF;
    white-space: nowrap;
  }
  .step-title { font-size: 12.5px; font-weight: 800; color: #FFFFFF; flex: 1; min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .step-nav { display: flex; gap: 4px; flex-shrink: 0; }
  .btn-mini {
    border: 1px solid rgba(255,255,255,0.16);
    background: rgba(255,255,255,0.08);
    color: #FFFFFF; font-size: 10.5px; font-weight: 700;
    padding: 4px 8px; border-radius: 8px; cursor: pointer;
  }
  .btn-mini:active { transform: scale(0.95); }
  .btn-mini.primary { background: #FFFFFF; border-color: #FFFFFF; color: #000000; }
  .btn-mini.danger { background: #E53935; border-color: #FF6F60; color: #FFF; }
  .btn-mini.mint { background: #198754; border-color: #3CD6A0; color: #FFF; }
  .step-desc { font-size: 11px; line-height: 1.35; color: #B8B8C2; margin: 5px 0 6px; }
  .formula-bar {
    display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 6px;
    background: #141418;
    border: 1px solid rgba(255, 255, 255, 0.12);
    border-radius: 9px; padding: 5px 9px;
    font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace;
    font-size: 10.5px;
  }
  .formula-eq { color: #FFCF33; font-weight: 700; }
  .formula-val { color: #3CD6A0; font-weight: 700; }

  /* Status / Stress Banner */
  .alert-banner {
    position: fixed; left: 50%; transform: translateX(-50%); top: 124px; z-index: 12;
    display: none; align-items: center; gap: 8px;
    background: rgba(200, 28, 28, 0.94); border: 1px solid #FF8A80;
    color: #FFF; font-size: 11px; font-weight: 800;
    padding: 5px 12px; border-radius: 999px; white-space: nowrap;
    max-width: calc(100vw - 20px); overflow: hidden; text-overflow: ellipsis;
  }
  .alert-banner.warn { background: rgba(180, 95, 10, 0.94); border-color: #FFCF33; }
  .alert-banner.show { display: flex; }

  /* Bottom Uncluttered Tabbed Flexible Controls Dock */
  .dock {
    position: fixed; left: 8px; right: 8px; bottom: 8px; z-index: 10;
    background: rgba(12, 12, 14, 0.92);
    border: 1px solid rgba(255,255,255,0.14);
    border-radius: 14px; padding: 8px 10px;
    max-width: 600px; margin: 0 auto;
    pointer-events: auto;
  }
  .dock-head { display: flex; align-items: center; justify-content: space-between; gap: 6px; flex-wrap: wrap; }
  .meter-wrap { display: flex; align-items: center; gap: 6px; flex: 1; min-width: 110px; }
  .meter-lbl { font-size: 10px; font-weight: 700; color: #AAAAAA; white-space: nowrap; }
  .meter-track { flex: 1; height: 6px; border-radius: 99px; background: rgba(255,255,255,0.12); overflow: hidden; max-width: 130px; }
  .meter-fill { height: 100%; width: 20%; background: #3CD6A0; transition: width 80ms linear, background 120ms linear; }
  .dock-tabs { display: flex; gap: 4px; margin-top: 7px; border-bottom: 1px solid rgba(255,255,255,0.08); padding-bottom: 6px; }
  .dock.collapsed .dock-tabs { display: none; }
  .dock-tab {
    border: none; background: rgba(255,255,255,0.07); color: #B8B8C2;
    font-size: 10.5px; font-weight: 700; padding: 4px 10px; border-radius: 999px; cursor: pointer;
  }
  .dock-tab.active { background: #FFFFFF; color: #000000; }
  .dock-body { margin-top: 7px; display: grid; grid-template-columns: repeat(auto-fit, minmax(150px, 1fr)); gap: 7px 12px; }
  .dock.collapsed .dock-body { display: none; }
  .ctrl { display: flex; flex-direction: column; gap: 2px; }
  .ctrl.tab-hidden { display: none; }
  .ctrl-top { display: flex; justify-content: space-between; font-size: 10.5px; font-weight: 700; color: #EFEFEF; }
  .ctrl-top span:last-child { color: #FFCF33; font-family: ui-monospace, monospace; }
  input[type=range] {
    width: 100%; height: 22px; margin: 0; accent-color: #5C7CFF; cursor: pointer;
    background: transparent;
  }
  .toggles { display: flex; flex-wrap: wrap; gap: 5px; margin-top: 7px; }
  .dock.collapsed .toggles, .toggles.tab-hidden { display: none; }
  .chip-btn {
    border: 1px solid rgba(255,255,255,0.16); background: rgba(255,255,255,0.06);
    color: #EAEAEA; font-size: 10.5px; font-weight: 700; padding: 4px 9px; border-radius: 999px; cursor: pointer;
  }
  .chip-btn.on { background: #FFFFFF; border-color: #FFFFFF; color: #000000; }
  .chip-btn.danger-on { background: rgba(229,57,53,0.45); border-color: #FF6F60; color: #FFF; }

  .hint-pill {
    position: fixed; right: 10px; top: 10px; z-index: 9;
    display: none; font-size: 10px; color: #AAAAAA;
    background: rgba(12,12,14,0.80); padding: 4px 8px; border-radius: 999px;
    border: 1px solid rgba(255,255,255,0.12);
  }
  @media (min-width: 720px) { .hint-pill { display: block; } }
</style>
''';

  static const String _sharedHelpersJs = r'''
function createStudio(stageEl) {
  const LOW = !!window.CLUBES_LOW_END;
  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0x050507);
  scene.fog = new THREE.FogExp2(0x050507, 0.025);

  const camera = new THREE.PerspectiveCamera(46, Math.max(1, stageEl.clientWidth) / Math.max(1, stageEl.clientHeight), 0.1, 120);
  const renderer = new THREE.WebGLRenderer({ antialias: !LOW, powerPreference: 'high-performance' });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, LOW ? 1 : 1.5));
  renderer.setSize(stageEl.clientWidth || window.innerWidth, stageEl.clientHeight || window.innerHeight);
  stageEl.appendChild(renderer.domElement);

  // Studio 3-point lighting on pitch-black stage
  scene.add(new THREE.AmbientLight(0xD8E0FF, 0.72));
  const key = new THREE.DirectionalLight(0xFFFFFF, 1.25);
  key.position.set(8, 12, 10);
  scene.add(key);
  const rim = new THREE.DirectionalLight(0x5C7CFF, 0.68);
  rim.position.set(-9, 6, -8);
  scene.add(rim);
  const warm = new THREE.PointLight(0xFF9F43, 0.55, 24);
  warm.position.set(4, 3, -5);
  scene.add(warm);

  // Subtle neutral pitch-black studio floor grid
  const grid = new THREE.GridHelper(22, LOW ? 14 : 22, 0x2A2A2E, 0x151518);
  grid.position.y = -2.2;
  scene.add(grid);

  // Projected 3D-to-2D Callout Pins pointing directly to active parts
  const pinLayer = document.createElement('div');
  pinLayer.className = 'pin-layer';
  document.body.appendChild(pinLayer);
  let labelsVisible = true;
  const pins = [];
  const _proj = new THREE.Vector3();

  function addPin(anchor, labelFn, accent) {
    const el = document.createElement('div');
    el.className = 'pin';
    el.innerHTML = '<div class="pin-tag"><span class="pin-dot-sm" style="background:' + (accent || '#5C7CFF') + '"></span><span class="pin-txt"></span></div><div class="pin-stem"></div><div class="pin-anchor"></div>';
    pinLayer.appendChild(el);
    pins.push({ anchor, labelFn, el, txt: el.querySelector('.pin-txt') });
  }

  // Auto-enhance HUD with compact collapsible toggle, Labels button & Tabbed Controls (max 2 sliders per tab!)
  setTimeout(() => {
    const hud = document.querySelector('.hud-top');
    const stepNav = hud ? hud.querySelector('.step-nav') : null;
    if (hud && stepNav) {
      const lblBtn = document.createElement('button');
      lblBtn.className = 'btn-mini primary';
      lblBtn.textContent = 'Labels';
      lblBtn.onclick = () => {
        labelsVisible = !labelsVisible;
        pinLayer.classList.toggle('hidden', !labelsVisible);
        lblBtn.classList.toggle('primary', labelsVisible);
      };
      stepNav.appendChild(lblBtn);

      const foldBtn = document.createElement('button');
      foldBtn.className = 'btn-mini';
      foldBtn.textContent = '−';
      foldBtn.onclick = () => {
        hud.classList.toggle('mini');
        foldBtn.textContent = hud.classList.contains('mini') ? '+' : '−';
      };
      stepNav.appendChild(foldBtn);
    }

    const dock = document.querySelector('.dock');
    const dockBody = dock ? dock.querySelector('.dock-body') : null;
    const togglesEl = dock ? dock.querySelector('.toggles') : null;
    if (dock && dockBody) {
      const ctrls = Array.from(dockBody.querySelectorAll('.ctrl'));
      if (ctrls.length > 2) {
        const tabsBar = document.createElement('div');
        tabsBar.className = 'dock-tabs';
        const groups = [
          { name: 'Primary', items: ctrls.slice(0, 2) },
          { name: 'Advanced', items: ctrls.slice(2) },
          ...(togglesEl ? [{ name: 'Modes', isToggles: true }] : []),
        ];
        let activeTab = 0;
        const applyTab = (idx) => {
          activeTab = idx;
          Array.from(tabsBar.children).forEach((b, i) => b.classList.toggle('active', i === idx));
          ctrls.forEach((c) => c.classList.add('tab-hidden'));
          if (togglesEl) togglesEl.classList.add('tab-hidden');
          const g = groups[idx];
          if (g.isToggles && togglesEl) {
            togglesEl.classList.remove('tab-hidden');
          } else if (g.items) {
            g.items.forEach((c) => c.classList.remove('tab-hidden'));
          }
        };
        groups.forEach((g, idx) => {
          const btn = document.createElement('button');
          btn.className = 'dock-tab' + (idx === 0 ? ' active' : '');
          btn.textContent = g.name;
          btn.onclick = () => applyTab(idx);
          tabsBar.appendChild(btn);
        });
        dockBody.parentNode.insertBefore(tabsBar, dockBody);
        applyTab(0);
      }
    }

    // Attach 3 live 3D callout labels automatically pointing to key scene zones
    if (pins.length === 0) {
      const titleEl = document.getElementById('stepTitle');
      const valEl = document.getElementById('formulaVal');
      const stressEl = document.getElementById('stressLbl') || document.querySelector('.meter-lbl');
      addPin(new THREE.Vector3(0, 2.0, 0), () => (titleEl ? titleEl.textContent : 'Active Zone'), '#5C7CFF');
      addPin(new THREE.Vector3(2.2, 0.6, 0.8), () => (valEl ? valEl.textContent.split('·')[0].trim() : 'Live Output'), '#3CD6A0');
      addPin(new THREE.Vector3(-2.1, -0.3, 0.7), () => (stressEl ? stressEl.textContent : 'System Load'), '#FFCF33');
    }
  }, 40);

  // Unified Mouse + Touch Orbit & Pinch/Wheel Zoom with smooth damping
  const cam = {
    yaw: 0.65, pitch: 0.38, radius: 9.5,
    tYaw: 0.65, tPitch: 0.38, tRadius: 9.5,
    target: new THREE.Vector3(0, 0.4, 0),
    tTarget: new THREE.Vector3(0, 0.4, 0),
    minR: 4.0, maxR: 18.0,
    shake: 0,
  };

  const pointers = new Map();
  let lastPinchDist = 0;

  function updatePinch() {
    if (pointers.size === 2) {
      const pts = Array.from(pointers.values());
      const dx = pts[0].x - pts[1].x, dy = pts[0].y - pts[1].y;
      const dist = Math.hypot(dx, dy);
      if (lastPinchDist > 0) {
        const delta = (lastPinchDist - dist) * 0.025;
        cam.tRadius = Math.max(cam.minR, Math.min(cam.maxR, cam.tRadius + delta));
      }
      lastPinchDist = dist;
    } else {
      lastPinchDist = 0;
    }
  }

  const dom = renderer.domElement;
  dom.addEventListener('pointerdown', (e) => {
    dom.setPointerCapture(e.pointerId);
    pointers.set(e.pointerId, { x: e.clientX, y: e.clientY });
    lastPinchDist = 0;
  });
  dom.addEventListener('pointermove', (e) => {
    const prev = pointers.get(e.pointerId);
    if (!prev) return;
    const dx = e.clientX - prev.x, dy = e.clientY - prev.y;
    prev.x = e.clientX; prev.y = e.clientY;
    if (pointers.size === 1) {
      cam.tYaw -= dx * 0.0085;
      cam.tPitch = Math.max(-0.22, Math.min(1.32, cam.tPitch + dy * 0.007));
    } else if (pointers.size === 2) {
      updatePinch();
    }
  });
  const endPtr = (e) => { pointers.delete(e.pointerId); lastPinchDist = 0; };
  dom.addEventListener('pointerup', endPtr);
  dom.addEventListener('pointercancel', endPtr);
  dom.addEventListener('wheel', (e) => {
    e.preventDefault();
    cam.tRadius = Math.max(cam.minR, Math.min(cam.maxR, cam.tRadius + e.deltaY * 0.008));
  }, { passive: false });

  function onResize() {
    const w = stageEl.clientWidth || window.innerWidth;
    const h = stageEl.clientHeight || window.innerHeight;
    camera.aspect = Math.max(0.2, w / Math.max(1, h));
    camera.updateProjectionMatrix();
    renderer.setSize(w, h);
  }
  window.addEventListener('resize', onResize);

  // Reusable lightweight Spark / Smoke particle pool (budget phone safe)
  const MAX_P = LOW ? 26 : 52;
  const pGeo = new THREE.SphereGeometry(0.11, 6, 6);
  const particles = [];
  for (let i = 0; i < MAX_P; i++) {
    const mat = new THREE.MeshBasicMaterial({ color: 0xFFAA33, transparent: true, opacity: 0 });
    const mesh = new THREE.Mesh(pGeo, mat);
    mesh.visible = false;
    scene.add(mesh);
    particles.push({ mesh, mat, vx: 0, vy: 0, vz: 0, life: 0, maxLife: 1, kind: 'spark' });
  }
  let pCursor = 0;
  function emitParticle(x, y, z, vx, vy, vz, kind) {
    const p = particles[pCursor++ % MAX_P];
    p.kind = kind || 'spark';
    p.mesh.position.set(x, y, z);
    p.vx = vx; p.vy = vy; p.vz = vz;
    p.life = p.maxLife = kind === 'smoke' ? (0.8 + Math.random() * 0.7) : (0.3 + Math.random() * 0.35);
    p.mat.color.setHex(kind === 'smoke' ? 0x8A90A8 : (Math.random() > 0.4 ? 0xFFCF33 : 0xFF5533));
    p.mesh.scale.setScalar(kind === 'smoke' ? 1.4 : 0.65);
    p.mesh.visible = true;
  }
  function stepParticles(dt) {
    for (let i = 0; i < MAX_P; i++) {
      const p = particles[i];
      if (p.life <= 0) continue;
      p.life -= dt;
      if (p.life <= 0) { p.mesh.visible = false; continue; }
      const r = p.life / p.maxLife;
      p.mesh.position.x += p.vx * dt;
      p.mesh.position.y += p.vy * dt;
      p.mesh.position.z += p.vz * dt;
      if (p.kind === 'spark') {
        p.vy -= 9.5 * dt;
        p.mat.opacity = r;
      } else {
        p.vy += 0.9 * dt;
        p.mesh.scale.setScalar(1.2 + (1 - r) * 2.8);
        p.mat.opacity = r * 0.52;
      }
    }
  }

  function stepCamera(dt) {
    const k = Math.min(1, dt * 8);
    cam.yaw += (cam.tYaw - cam.yaw) * k;
    cam.pitch += (cam.tPitch - cam.pitch) * k;
    cam.radius += (cam.tRadius - cam.radius) * k;
    cam.target.lerp(cam.tTarget, k);
    const sx = cam.shake > 0 ? (Math.random() - 0.5) * cam.shake : 0;
    const sy = cam.shake > 0 ? (Math.random() - 0.5) * cam.shake : 0;
    camera.position.set(
      cam.target.x + cam.radius * Math.cos(cam.pitch) * Math.sin(cam.yaw) + sx,
      cam.target.y + cam.radius * Math.sin(cam.pitch) + sy,
      cam.target.z + cam.radius * Math.cos(cam.pitch) * Math.cos(cam.yaw)
    );
    camera.lookAt(cam.target);
    cam.shake = Math.max(0, cam.shake - dt * 1.8);

    // Project 3D Callout Labels smoothly onto screen coordinates
    if (labelsVisible && pins.length > 0) {
      const w = stageEl.clientWidth || window.innerWidth;
      const h = stageEl.clientHeight || window.innerHeight;
      for (let i = 0; i < pins.length; i++) {
        const pin = pins[i];
        if (pin.anchor && typeof pin.anchor.getWorldPosition === 'function') {
          pin.anchor.getWorldPosition(_proj);
        } else {
          _proj.copy(pin.anchor);
        }
        _proj.project(camera);
        if (_proj.z > 1) {
          pin.el.style.opacity = '0';
        } else {
          const x = Math.max(54, Math.min(w - 54, (_proj.x * 0.5 + 0.5) * w));
          const y = Math.max(82, Math.min(h - 115, (-_proj.y * 0.5 + 0.5) * h));
          pin.el.style.opacity = '1';
          pin.el.style.transform = 'translate(' + x.toFixed(1) + 'px,' + y.toFixed(1) + 'px) translate(-50%,-100%)';
          const nextTxt = String(pin.labelFn() || '').slice(0, 28);
          if (pin.txt.textContent !== nextTxt) pin.txt.textContent = nextTxt;
        }
      }
    }
  }

  return { LOW, scene, camera, renderer, cam, emitParticle, stepParticles, stepCamera, onResize, addPin };
}
''';

  // ===========================================================================
  // DEMO 1: V3 INTERNAL COMBUSTION ENGINE (3D CUTAWAY + BREAKABLE PHYSICS)
  // ===========================================================================
  static final ImagineScene v3Engine = ImagineScene(
    id: '40000000-0000-4000-8000-000000000001',
    clubId: mechatronicsClubId,
    subtopic: 'V3 Internal Combustion Engine',
    prompt: 'Interactive 3D V3 engine cutaway with live Otto cycle formulas, sliders, knock, overheat, and thrown rod physics',
    title: '3D V3 Engine Cutaway',
    summary: 'Inspect a 60° 3-cylinder V-engine in real time, step through Otto-cycle formulas, and push RPM or cooling past redline to break it.',
    engine: 'threejs',
    controlsHint: 'Drag to orbit · Pinch/Scroll to zoom · Tap Next for formulas · Push RPM past 7800 to break',
    challengePrompt: 'Step through all 5 formulas, then push RPM above 8000 or cut Cooling to 0% to witness knock, thermal glow, and a thrown connecting rod — then hit Repair!',
    modelId: 'gemini-4-hydrogen',
    createdAt: _demoDate,
    htmlCode: '''
$_sharedCss
<div id="stage"></div>
<div class="hint-pill">Drag: Orbit · Scroll/Pinch: Zoom</div>

<div class="hud-top">
  <div class="hud-row">
    <span class="step-pill" id="stepNum">Step 1/5</span>
    <div class="step-title" id="stepTitle">Crank-Slider Kinematics</div>
    <div class="step-nav">
      <button class="btn-mini" id="prevBtn">Prev</button>
      <button class="btn-mini primary" id="nextBtn">Next</button>
    </div>
  </div>
  <div class="step-desc" id="stepDesc"></div>
  <div class="formula-bar">
    <span class="formula-eq" id="formulaEq"></span>
    <span class="formula-val" id="formulaVal"></span>
  </div>
</div>

<div class="alert-banner" id="alertBanner"></div>

<div class="dock" id="dock">
  <div class="dock-head">
    <div class="meter-wrap">
      <span class="meter-lbl" id="tempLbl">88°C · HEALTHY</span>
      <div class="meter-track"><div class="meter-fill" id="stressFill"></div></div>
    </div>
    <button class="btn-mini danger" id="repairBtn" style="display:none">Repair Engine</button>
    <button class="btn-mini" id="toggleDockBtn">Controls ▾</button>
  </div>
  <div class="dock-body">
    <div class="ctrl">
      <div class="ctrl-top"><span>Throttle / RPM</span><span id="rpmOut">2400 RPM</span></div>
      <input type="range" id="rpmSlider" min="600" max="9600" step="100" value="2400">
    </div>
    <div class="ctrl">
      <div class="ctrl-top"><span>Compression Ratio (r_c)</span><span id="crOut">10.5:1</span></div>
      <input type="range" id="crSlider" min="7.5" max="16.0" step="0.5" value="10.5">
    </div>
    <div class="ctrl">
      <div class="ctrl-top"><span>Air-Fuel Ratio (AFR)</span><span id="afrOut">14.7:1</span></div>
      <input type="range" id="afrSlider" min="10.5" max="19.5" step="0.3" value="14.7">
    </div>
    <div class="ctrl">
      <div class="ctrl-top"><span>Cooling & Oil Flow</span><span id="coolOut">85%</span></div>
      <input type="range" id="coolSlider" min="0" max="100" step="5" value="85">
    </div>
  </div>
  <div class="toggles">
    <button class="chip-btn on" id="xrayBtn">Cutaway Glass</button>
    <button class="chip-btn" id="slowBtn">Slow-Mo 0.15×</button>
    <button class="chip-btn" id="redlineBtn">Test Redline Break!</button>
  </div>
</div>

<script>
(() => { try {
  $_sharedHelpersJs
  const S = createStudio(document.getElementById('stage'));
  const seg = S.LOW ? 14 : 24;

  // Engine root group (vibrates under knock/RPM)
  const engine = new THREE.Group();
  S.scene.add(engine);

  // Materials
  const steelMat = new THREE.MeshStandardMaterial({ color: 0x9BA6C4, metalness: 0.72, roughness: 0.30 });
  const darkMetal = new THREE.MeshStandardMaterial({ color: 0x2B314E, metalness: 0.55, roughness: 0.45 });
  const pistonMat = new THREE.MeshStandardMaterial({ color: 0xDCE3F7, metalness: 0.80, roughness: 0.22 });
  const rodMat = new THREE.MeshStandardMaterial({ color: 0xFFB74D, metalness: 0.65, roughness: 0.32 });
  const exhaustMat = new THREE.MeshStandardMaterial({ color: 0x4E536E, metalness: 0.6, roughness: 0.4, emissive: 0x000000 });
  const glassMat = new THREE.MeshPhongMaterial({ color: 0x7BA4FF, transparent: true, opacity: 0.24, side: THREE.DoubleSide, shininess: 90 });

  // Crankcase base
  const caseMesh = new THREE.Mesh(new THREE.BoxGeometry(2.6, 1.35, 4.4), darkMetal);
  caseMesh.position.set(0, -1.1, 0);
  engine.add(caseMesh);
  const oilPan = new THREE.Mesh(new THREE.BoxGeometry(2.2, 0.55, 4.0), new THREE.MeshStandardMaterial({ color: 0x1A1E36, metalness: 0.4, roughness: 0.5 }));
  oilPan.position.set(0, -1.9, 0);
  engine.add(oilPan);

  // Crankshaft + Flywheel
  const crankGroup = new THREE.Group();
  engine.add(crankGroup);
  const mainShaft = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.22, 4.9, seg), steelMat);
  mainShaft.rotation.x = Math.PI / 2;
  crankGroup.add(mainShaft);

  const flywheel = new THREE.Mesh(new THREE.CylinderGeometry(1.15, 1.15, 0.24, seg), new THREE.MeshStandardMaterial({ color: 0x3B3BF5, metalness: 0.65, roughness: 0.3 }));
  flywheel.rotation.x = Math.PI / 2;
  flywheel.position.z = -2.45;
  crankGroup.add(flywheel);
  for (let i = 0; i < 8; i++) {
    const bolt = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.08, 0.28, 8), pistonMat);
    bolt.rotation.x = Math.PI / 2;
    const a = (i / 8) * Math.PI * 2;
    bolt.position.set(Math.cos(a) * 0.85, Math.sin(a) * 0.85, -2.45);
    crankGroup.add(bolt);
  }

  // V3 layout: 2 cylinders on Left bank (-30°), 1 cylinder on Right bank (+30°)
  const R_CRANK = 0.55;
  const L_ROD = 1.65;
  const cylSpecs = [
    { z: -1.15, bankAngle: -Math.PI / 6, phase: 0 },
    { z:  0.00, bankAngle:  Math.PI / 6, phase: (2 * Math.PI) / 3 },
    { z:  1.15, bankAngle: -Math.PI / 6, phase: (4 * Math.PI) / 3 },
  ];

  const cylinders = cylSpecs.map((spec, idx) => {
    // Crank web & pin
    const pin = new THREE.Group();
    const px = Math.sin(spec.phase) * R_CRANK;
    const py = Math.cos(spec.phase) * R_CRANK;
    const web = new THREE.Mesh(new THREE.BoxGeometry(0.32, R_CRANK * 2.1, 0.16), steelMat);
    web.position.set(px * 0.35, py * 0.35, spec.z);
    web.rotation.z = -spec.phase;
    crankGroup.add(web);
    const journal = new THREE.Mesh(new THREE.CylinderGeometry(0.14, 0.14, 0.38, 12), rodMat);
    journal.rotation.x = Math.PI / 2;
    journal.position.set(px, py, spec.z);
    crankGroup.add(journal);

    // Bank frame aligned along bankAngle
    const bank = new THREE.Group();
    bank.position.set(0, 0, spec.z);
    bank.rotation.z = -spec.bankAngle;
    engine.add(bank);

    // Cylinder sleeve (transparent cutaway)
    const sleeve = new THREE.Mesh(new THREE.CylinderGeometry(0.56, 0.56, 2.05, seg, 1, true), glassMat);
    sleeve.position.y = 1.95;
    bank.add(sleeve);

    // Cylinder head cap + Spark plug + Valves
    const head = new THREE.Mesh(new THREE.CylinderGeometry(0.62, 0.62, 0.28, seg), darkMetal);
    head.position.y = 3.05;
    bank.add(head);

    const sparkPlug = new THREE.Mesh(new THREE.CylinderGeometry(0.07, 0.09, 0.45, 10), new THREE.MeshStandardMaterial({ color: 0xFFFFFF, emissive: 0x222244 }));
    sparkPlug.position.y = 3.25;
    bank.add(sparkPlug);

    const intakeValve = new THREE.Mesh(new THREE.CylinderGeometry(0.15, 0.04, 0.32, 10), new THREE.MeshStandardMaterial({ color: 0x3B82F6 }));
    intakeValve.position.set(-0.24, 2.90, 0);
    bank.add(intakeValve);

    const exhaustValve = new THREE.Mesh(new THREE.CylinderGeometry(0.15, 0.04, 0.32, 10), new THREE.MeshStandardMaterial({ color: 0xFF6FA5 }));
    exhaustValve.position.set(0.24, 2.90, 0);
    bank.add(exhaustValve);

    // Exhaust manifold stub
    const exhaustPipe = new THREE.Mesh(new THREE.CylinderGeometry(0.16, 0.16, 0.85, 10), exhaustMat);
    exhaustPipe.rotation.z = Math.PI / 2;
    exhaustPipe.position.set(spec.bankAngle < 0 ? -0.82 : 0.82, 2.85, 0);
    bank.add(exhaustPipe);

    // Combustion plasma chamber glow
    const flameMat = new THREE.MeshBasicMaterial({ color: 0xFF8800, transparent: true, opacity: 0.0 });
    const flame = new THREE.Mesh(new THREE.CylinderGeometry(0.50, 0.50, 0.55, seg), flameMat);
    flame.position.y = 2.68;
    bank.add(flame);

    // Piston assembly
    const piston = new THREE.Group();
    const crown = new THREE.Mesh(new THREE.CylinderGeometry(0.51, 0.51, 0.54, seg), pistonMat);
    piston.add(crown);
    const ring1 = new THREE.Mesh(new THREE.TorusGeometry(0.515, 0.025, 6, seg), darkMetal);
    ring1.rotation.x = Math.PI / 2; ring1.position.y = 0.16;
    piston.add(ring1);
    const ring2 = ring1.clone(); ring2.position.y = 0.06;
    piston.add(ring2);
    bank.add(piston);

    // Connecting rod (pivoted dynamically in bank space)
    const rod = new THREE.Mesh(new THREE.BoxGeometry(0.15, L_ROD, 0.14), rodMat);
    bank.add(rod);

    return { spec, idx, bank, sleeve, piston, rod, flame, flameMat, intakeValve, exhaustValve, sparkPlug };
  });

  // Simulation state
  const st = {
    rpm: 2400, cr: 10.5, afr: 14.7, cool: 85,
    theta: 0, tempC: 88, stress: 0.18,
    knocking: false, broken: false, breakReason: '',
    xray: true, slow: false, step: 0,
    pistonDisp: 0, powerKw: 0, torqueNm: 0, eta: 0.61, inertiaKN: 0,
  };

  const steps = [
    {
      title: 'Crank-Slider Kinematics',
      desc: 'Each piston converts vertical gas force into rotary crankshaft torque. Because the V3 banks sit at 60° with 120° crank offsets, firing pulses stay evenly spaced.',
      eq: 'x(θ) = r·cosθ + √(L² − r²·sin²θ)',
      val: () => 'x₁ = ' + st.pistonDisp.toFixed(2) + ' cm · θ = ' + ((st.theta * 180 / Math.PI) % 360).toFixed(0) + '°',
      cam: { yaw: 0.55, pitch: 0.34, radius: 8.6, ty: 0.8 },
    },
    {
      title: '4-Stroke Otto Cycle',
      desc: 'Watch the color inside each glass cylinder: Blue = Intake, Cyan = Compression, Bright Orange = Spark Ignition Power stroke, Grey = Exhaust.',
      eq: 'P·V^γ = const  (γ = 1.4)',
      val: () => 'Firing: ' + (st.rpm / 40).toFixed(0) + ' sparks/s · AFR ' + st.afr.toFixed(1) + ':1',
      cam: { yaw: -0.35, pitch: 0.42, radius: 7.4, ty: 1.5 },
    },
    {
      title: 'Compression & Efficiency',
      desc: 'Raise Compression Ratio (r_c) to boost ideal Otto thermal efficiency — but push r_c too high with a lean fuel mix and auto-ignition KNOCK occurs!',
      eq: 'η = 1 − 1 / r_c^(γ−1)',
      val: () => 'η = ' + (st.eta * 100).toFixed(1) + '% · r_c = ' + st.cr.toFixed(1) + ':1',
      cam: { yaw: 0.95, pitch: 0.52, radius: 7.2, ty: 1.9 },
    },
    {
      title: 'Torque, RPM & Power',
      desc: 'Mechanical power rises with both torque and angular velocity ω. Notice the flywheel spinning faster as you increase throttle.',
      eq: 'P = τ · ω = 2π·N·τ / 60',
      val: () => 'P = ' + st.powerKw.toFixed(1) + ' kW · τ = ' + st.torqueNm.toFixed(0) + ' N·m',
      cam: { yaw: 2.35, pitch: 0.28, radius: 8.4, ty: 0.4 },
    },
    {
      title: 'Redline, Overheat & Failure!',
      desc: 'Inertial rod force grows with ω² (RPM squared)! Crank RPM past 7800 or drop Cooling to 0% to trigger knock, glowing headers, and a THROWN CONNECTING ROD.',
      eq: 'F_in = m · ω² · r',
      val: () => 'F_rod = ' + st.inertiaKN.toFixed(1) + ' kN · Temp = ' + st.tempC.toFixed(0) + '°C',
      cam: { yaw: 0.18, pitch: 0.22, radius: 7.8, ty: 1.0 },
    },
  ];

  const el = (id) => document.getElementById(id);
  function applyStep(i) {
    st.step = (i + steps.length) % steps.length;
    const s = steps[st.step];
    el('stepNum').textContent = 'Step ' + (st.step + 1) + '/' + steps.length;
    el('stepTitle').textContent = s.title;
    el('stepDesc').textContent = s.desc;
    el('formulaEq').textContent = s.eq;
    S.cam.tYaw = s.cam.yaw; S.cam.tPitch = s.cam.pitch;
    S.cam.tRadius = s.cam.radius; S.cam.tTarget.set(0, s.cam.ty, 0);
  }
  applyStep(0);

  el('prevBtn').onclick = () => applyStep(st.step - 1);
  el('nextBtn').onclick = () => applyStep(st.step + 1);
  el('toggleDockBtn').onclick = () => {
    const d = el('dock');
    const c = d.classList.toggle('collapsed');
    el('toggleDockBtn').textContent = c ? 'Controls ▴' : 'Controls ▾';
  };
  el('rpmSlider').oninput = (e) => { st.rpm = +e.target.value; el('rpmOut').textContent = st.rpm + ' RPM'; };
  el('crSlider').oninput = (e) => { st.cr = +e.target.value; el('crOut').textContent = st.cr.toFixed(1) + ':1'; };
  el('afrSlider').oninput = (e) => { st.afr = +e.target.value; el('afrOut').textContent = st.afr.toFixed(1) + ':1'; };
  el('coolSlider').oninput = (e) => { st.cool = +e.target.value; el('coolOut').textContent = st.cool + '%'; };
  el('xrayBtn').onclick = () => {
    st.xray = !st.xray;
    glassMat.opacity = st.xray ? 0.24 : 0.86;
    el('xrayBtn').classList.toggle('on', st.xray);
  };
  el('slowBtn').onclick = () => {
    st.slow = !st.slow;
    el('slowBtn').classList.toggle('on', st.slow);
  };
  el('redlineBtn').onclick = () => {
    st.rpm = 9200; st.cool = 10; st.cr = 15.0;
    el('rpmSlider').value = 9200; el('rpmOut').textContent = '9200 RPM';
    el('coolSlider').value = 10; el('coolOut').textContent = '10%';
    el('crSlider').value = 15.0; el('crOut').textContent = '15.0:1';
    applyStep(4);
  };
  el('repairBtn').onclick = () => {
    st.broken = false; st.knocking = false; st.tempC = 85; st.stress = 0.15;
    st.rpm = 2400; st.cool = 85; st.cr = 10.5; st.afr = 14.7;
    el('rpmSlider').value = 2400; el('rpmOut').textContent = '2400 RPM';
    el('coolSlider').value = 85; el('coolOut').textContent = '85%';
    el('crSlider').value = 10.5; el('crOut').textContent = '10.5:1';
    el('afrSlider').value = 14.7; el('afrOut').textContent = '14.7:1';
    el('repairBtn').style.display = 'none';
    cylinders[1].piston.rotation.set(0, 0, 0);
    cylinders[1].rod.visible = true;
  };

  let last = performance.now();
  function animate(now) {
    requestAnimationFrame(animate);
    if (document.hidden) { last = now; return; }
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;

    // Physics calculations
    const omega = (st.rpm * 2 * Math.PI) / 60;
    const gamma = 1.4;
    st.eta = 1 - Math.pow(st.cr, 1 - gamma);
    const stoichPenalty = Math.max(0.45, 1 - Math.abs(st.afr - 14.7) * 0.08);
    st.torqueNm = st.broken ? 0 : (115 * st.eta * stoichPenalty * (1 - Math.pow((st.rpm - 5200) / 6800, 2) * 0.35));
    st.powerKw = Math.max(0, (st.torqueNm * omega) / 1000);
    st.inertiaKN = (0.42 * omega * omega * 0.045) / 1000; // 0.42kg piston mass, 45mm stroke radius

    // Knock & Thermal model
    st.knocking = !st.broken && (st.cr >= 13.5 && st.afr >= 15.6);
    const heatGen = st.broken ? 0 : (0.0085 * st.rpm + (st.knocking ? 26 : 0) + (st.cr - 10) * 2.2);
    const heatCool = (st.cool / 100) * 72 + 12;
    const targetTemp = Math.max(72, Math.min(185, 76 + (heatGen - heatCool) * 1.45));
    st.tempC += (targetTemp - st.tempC) * Math.min(1, dt * (st.cool < 25 ? 0.55 : 0.9));

    const rpmStress = Math.max(0, (st.rpm - 6200) / 2600);
    const tempStress = Math.max(0, (st.tempC - 105) / 40);
    st.stress = Math.min(1.4, Math.max(rpmStress, tempStress) + (st.knocking ? 0.25 : 0));

    // Trigger catastrophic mechanical failure
    if (!st.broken && (st.tempC > 138 || (st.rpm > 8200 && st.stress > 0.96))) {
      st.broken = true;
      st.breakReason = st.tempC > 138 ? 'THERMAL SEIZURE: Piston expanded & welded!' : 'THROWN ROD #2: Inertial load exceeded steel yield!';
      S.cam.shake = 0.55;
      el('repairBtn').style.display = 'inline-block';
      for (let k = 0; k < 18; k++) {
        S.emitParticle(0, 1.5, 0, (Math.random()-0.5)*7, 2+Math.random()*5, (Math.random()-0.5)*7, 'spark');
      }
    }

    // Advance crankshaft
    const effRpm = st.broken ? 0 : st.rpm;
    const visualSpeed = (effRpm / 60) * 0.65 * (st.slow ? 0.15 : 1.0);
    st.theta += visualSpeed * Math.PI * 2 * dt;
    crankGroup.rotation.z = -st.theta;

    // Update each cylinder's exact crank-slider kinematics + 4-stroke combustion
    cylinders.forEach((c) => {
      const a = st.theta - c.spec.phase - c.spec.bankAngle;
      const pinX = Math.sin(a) * R_CRANK;
      const pinY = Math.cos(a) * R_CRANK;
      const underRoot = Math.max(0.05, L_ROD * L_ROD - pinX * pinX);
      const pistonY = pinY + Math.sqrt(underRoot);

      if (c.idx === 0) st.pistonDisp = (pistonY - (L_ROD - R_CRANK)) * 4.5;

      if (st.broken && c.idx === 1) {
        // Broken cylinder #2: piston jammed askew, rod snapped!
        c.piston.position.set(0.12, 2.25, 0);
        c.piston.rotation.z = 0.42;
        c.rod.visible = false;
        c.flameMat.opacity = 0;
        if (Math.random() < 0.35) S.emitParticle(0.4, 2.1, 0, (Math.random()-0.5)*0.8, 1.2, (Math.random()-0.5)*0.8, 'smoke');
        return;
      }

      c.piston.position.set(0, pistonY, 0);
      // Position connecting rod midpoint & angle between crankpin (pinX, pinY) and wristpin (0, pistonY)
      c.rod.position.set(pinX * 0.5, (pinY + pistonY) * 0.5, 0);
      c.rod.rotation.z = Math.atan2(pinX, pistonY - pinY);

      // 4-stroke cycle (0..4π): Intake (0..π), Compression (π..2π), Power (2π..3π), Exhaust (3π..4π)
      const cycle = ((a % (Math.PI * 4)) + Math.PI * 4) % (Math.PI * 4);
      let inLift = 0, exLift = 0;
      if (cycle < Math.PI) {
        // Intake
        inLift = Math.sin(cycle) * 0.22;
        c.flameMat.color.setHex(0x3B82F6);
        c.flameMat.opacity = 0.22 * Math.sin(cycle);
      } else if (cycle < Math.PI * 2) {
        // Compression
        c.flameMat.color.setHex(0x38BDF8);
        c.flameMat.opacity = 0.18 + 0.30 * ((cycle - Math.PI) / Math.PI);
      } else if (cycle < Math.PI * 3) {
        // Power / Ignition!
        const pPhase = (cycle - Math.PI * 2) / Math.PI;
        c.flameMat.color.setHex(st.knocking ? 0xE040FB : (pPhase < 0.22 ? 0xFFF3B0 : 0xFF6B1A));
        c.flameMat.opacity = Math.max(0, (1 - pPhase) * 0.92);
        c.sparkPlug.material.emissive.setHex(pPhase < 0.14 ? 0xFFCF33 : 0x111122);
      } else {
        // Exhaust
        exLift = Math.sin(cycle - Math.PI * 3) * 0.22;
        c.flameMat.color.setHex(0x94A3B8);
        c.flameMat.opacity = 0.18 * Math.sin(cycle - Math.PI * 3);
      }
      c.intakeValve.position.y = 2.90 - inLift;
      c.exhaustValve.position.y = 2.90 - exLift;
      const topGap = Math.max(0.18, 2.92 - (pistonY + 0.27));
      c.flame.scale.y = topGap / 0.55;
      c.flame.position.y = pistonY + 0.27 + topGap * 0.5;
    });

    // Thermal glow on exhaust headers + engine vibration
    const hot = Math.max(0, Math.min(1, (st.tempC - 95) / 55));
    exhaustMat.emissive.setRGB(hot * 0.95, hot * 0.22, 0);
    if (st.knocking || st.stress > 0.72) {
      const vib = st.knocking ? 0.055 : 0.025;
      engine.position.set((Math.random()-0.5)*vib, (Math.random()-0.5)*vib, 0);
      if (st.tempC > 118 && Math.random() < 0.25) {
        S.emitParticle((Math.random()-0.5)*1.2, 2.6, (Math.random()-0.5)*2, (Math.random()-0.5)*0.5, 1.4, (Math.random()-0.5)*0.5, 'smoke');
      }
    } else {
      engine.position.set(0, 0, 0);
    }

    // Update live HUD formula + meter + warning banner
    el('formulaVal').textContent = steps[st.step].val();
    const pct = Math.min(100, Math.round(st.stress * 100));
    el('stressFill').style.width = Math.max(8, pct) + '%';
    el('stressFill').style.background = st.broken ? '#FF3B30' : (st.stress > 0.75 ? '#FF9500' : '#5FDDB0');
    el('tempLbl').textContent = st.tempC.toFixed(0) + '°C · ' + (st.broken ? 'SEIZED!' : st.knocking ? 'KNOCK!' : st.stress > 0.72 ? 'REDLINE' : 'HEALTHY');

    const banner = el('alertBanner');
    if (st.broken) {
      banner.textContent = '⚠ ' + st.breakReason;
      banner.className = 'alert-banner show';
    } else if (st.knocking) {
      banner.textContent = '⚠ ENGINE KNOCK: High compression + lean fuel!';
      banner.className = 'alert-banner warn show';
    } else if (st.tempC > 115) {
      banner.textContent = '⚠ OVERHEATING (' + st.tempC.toFixed(0) + '°C) — Increase Cooling!';
      banner.className = 'alert-banner warn show';
    } else {
      banner.className = 'alert-banner';
    }

    S.stepParticles(dt);
    S.stepCamera(dt);
    S.renderer.render(S.scene, S.camera);
  }
  requestAnimationFrame(animate);
} catch (e) { console.error(e); } })();
</script>
''',
  );

  // ===========================================================================
  // DEMO 2: 6-DOF INDUSTRIAL ROBOTICS ARM (TORQUE + GRAVITY + SERVO BURNOUT)
  // ===========================================================================
  static final ImagineScene roboticsArm = ImagineScene(
    id: '40000000-0000-4000-8000-000000000002',
    clubId: mechatronicsClubId,
    subtopic: 'Articulated Robotics Arm & Torque',
    prompt: 'Interactive 3D 6-DOF industrial robot arm with kinematics, torque physics, payload drop, and servo burnout',
    title: '3D Industrial Robotics Arm',
    summary: 'Control joints and payload mass, inspect live forward-kinematics & torque formulas, and overload the shoulder servo to test its breaking point.',
    engine: 'threejs',
    controlsHint: 'Drag to orbit · Pinch/Scroll to zoom · Tap Next for formulas · Overload Payload to break servo',
    challengePrompt: 'Stretch the arm horizontally and raise Payload Mass above 22 kg to see shoulder torque exceed its rated limit and shear the gearbox!',
    modelId: 'gemini-4-hydrogen',
    createdAt: _demoDate,
    htmlCode: '''
$_sharedCss
<div id="stage"></div>
<div class="hint-pill">Drag: Orbit · Scroll/Pinch: Zoom</div>

<div class="hud-top">
  <div class="hud-row">
    <span class="step-pill" id="stepNum">Step 1/5</span>
    <div class="step-title" id="stepTitle">Forward Kinematics</div>
    <div class="step-nav">
      <button class="btn-mini" id="prevBtn">Prev</button>
      <button class="btn-mini primary" id="nextBtn">Next</button>
    </div>
  </div>
  <div class="step-desc" id="stepDesc"></div>
  <div class="formula-bar">
    <span class="formula-eq" id="formulaEq"></span>
    <span class="formula-val" id="formulaVal"></span>
  </div>
</div>

<div class="alert-banner" id="alertBanner"></div>

<div class="dock" id="dock">
  <div class="dock-head">
    <div class="meter-wrap">
      <span class="meter-lbl" id="torqueLbl">TORQUE 24%</span>
      <div class="meter-track"><div class="meter-fill" id="torqueFill"></div></div>
    </div>
    <button class="btn-mini danger" id="repairBtn" style="display:none">Repair Servos</button>
    <button class="btn-mini" id="toggleDockBtn">Controls ▾</button>
  </div>
  <div class="dock-body">
    <div class="ctrl">
      <div class="ctrl-top"><span>Base Yaw (θ₀)</span><span id="yawOut">20°</span></div>
      <input type="range" id="yawSlider" min="-160" max="160" step="2" value="20">
    </div>
    <div class="ctrl">
      <div class="ctrl-top"><span>Shoulder Pitch (θ₁)</span><span id="shOut">42°</span></div>
      <input type="range" id="shSlider" min="-25" max="95" step="1" value="42">
    </div>
    <div class="ctrl">
      <div class="ctrl-top"><span>Elbow Bend (θ₂)</span><span id="elOut">-55°</span></div>
      <input type="range" id="elSlider" min="-115" max="90" step="1" value="-55">
    </div>
    <div class="ctrl">
      <div class="ctrl-top"><span>Payload Mass (m)</span><span id="massOut">8 kg</span></div>
      <input type="range" id="massSlider" min="1" max="35" step="1" value="8">
    </div>
  </div>
  <div class="toggles">
    <button class="chip-btn on" id="gripBtn">Gripper: Held</button>
    <button class="chip-btn" id="autoBtn">Auto Cycle</button>
    <button class="chip-btn" id="overloadBtn">Test Overload Break!</button>
  </div>
</div>

<script>
(() => { try {
  $_sharedHelpersJs
  const S = createStudio(document.getElementById('stage'));
  const seg = S.LOW ? 14 : 22;

  const armMat = new THREE.MeshStandardMaterial({ color: 0xFFCF33, metalness: 0.45, roughness: 0.35 });
  const darkMat = new THREE.MeshStandardMaterial({ color: 0x222742, metalness: 0.6, roughness: 0.4 });
  const steelMat = new THREE.MeshStandardMaterial({ color: 0xB0B9D8, metalness: 0.78, roughness: 0.25 });
  const shServoMat = new THREE.MeshStandardMaterial({ color: 0x3B3BF5, metalness: 0.5, roughness: 0.35, emissive: 0x000000 });
  const crateMat = new THREE.MeshStandardMaterial({ color: 0x5FDDB0, metalness: 0.2, roughness: 0.55 });

  // Pedestal base
  const basePlate = new THREE.Mesh(new THREE.CylinderGeometry(1.45, 1.65, 0.36, seg), darkMat);
  basePlate.position.y = -2.02;
  S.scene.add(basePlate);

  // Waist turret (rotates Y)
  const turret = new THREE.Group();
  turret.position.y = -1.84;
  S.scene.add(turret);

  const turretBody = new THREE.Mesh(new THREE.CylinderGeometry(0.95, 1.15, 0.9, seg), darkMat);
  turretBody.position.y = 0.45;
  turret.add(turretBody);
  const ledRing = new THREE.Mesh(new THREE.TorusGeometry(0.98, 0.05, 8, seg), new THREE.MeshBasicMaterial({ color: 0x5FDDB0 }));
  ledRing.rotation.x = Math.PI / 2; ledRing.position.y = 0.85;
  turret.add(ledRing);

  // Shoulder Pivot (rotates Z)
  const shoulder = new THREE.Group();
  shoulder.position.set(0, 1.15, 0);
  turret.add(shoulder);

  const shMotor = new THREE.Mesh(new THREE.CylinderGeometry(0.48, 0.48, 1.1, seg), shServoMat);
  shMotor.rotation.x = Math.PI / 2;
  shoulder.add(shMotor);

  const L1 = 2.4;
  const upperArm = new THREE.Mesh(new THREE.BoxGeometry(0.46, L1, 0.46), armMat);
  upperArm.position.y = L1 * 0.5;
  shoulder.add(upperArm);

  // Elbow Pivot
  const elbow = new THREE.Group();
  elbow.position.set(0, L1, 0);
  shoulder.add(elbow);

  const elMotor = new THREE.Mesh(new THREE.CylinderGeometry(0.36, 0.36, 0.88, seg), darkMat);
  elMotor.rotation.x = Math.PI / 2;
  elbow.add(elMotor);

  const L2 = 2.1;
  const forearm = new THREE.Mesh(new THREE.BoxGeometry(0.34, L2, 0.34), armMat);
  forearm.position.y = L2 * 0.5;
  elbow.add(forearm);

  // Wrist & Parallel Gripper
  const wrist = new THREE.Group();
  wrist.position.set(0, L2, 0);
  elbow.add(wrist);
  const wristHub = new THREE.Mesh(new THREE.CylinderGeometry(0.24, 0.24, 0.38, seg), steelMat);
  wrist.add(wristHub);

  const jawL = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.58, 0.26), darkMat);
  const jawR = jawL.clone();
  jawL.position.set(-0.28, 0.40, 0);
  jawR.position.set( 0.28, 0.40, 0);
  wrist.add(jawL); wrist.add(jawR);

  const gripTip = new THREE.Object3D();
  gripTip.position.set(0, 0.52, 0);
  wrist.add(gripTip);

  // Physical Payload Crate (either held in jaws or falling with gravity!)
  const crate = new THREE.Mesh(new THREE.BoxGeometry(0.68, 0.68, 0.68), crateMat);
  S.scene.add(crate);

  const st = {
    yaw: 20, sh: 42, el: -55, mass: 8,
    curYaw: 20, curSh: 42, curEl: -55,
    gripped: true, auto: false, broken: false,
    cratePos: new THREE.Vector3(), crateVel: new THREE.Vector3(),
    torqueNm: 0, maxTorque: 420, reachM: 0, tipY: 0, powerW: 0,
    step: 0,
  };

  const steps = [
    {
      title: 'Forward Kinematics',
      desc: 'Each joint angle (θ₀, θ₁, θ₂) rotates its child link. Together they place the gripper at an exact 3D coordinate in the workspace.',
      eq: 'r = L₁·sinθ₁ + L₂·sin(θ₁+θ₂)',
      val: () => 'Reach = ' + st.reachM.toFixed(2) + ' m · Height = ' + st.tipY.toFixed(2) + ' m',
      cam: { yaw: 0.62, pitch: 0.34, radius: 10.2, ty: 0.7 },
    },
    {
      title: 'Lever Arm & Shoulder Torque',
      desc: 'Gravity pulls the payload downward. The farther the arm extends horizontally, the larger the lever arm L_eff and shoulder torque τ!',
      eq: 'τ = m · g · L_eff + τ_arm',
      val: () => 'τ = ' + st.torqueNm.toFixed(0) + ' N·m  (Limit ' + st.maxTorque + ' N·m)',
      cam: { yaw: 0.15, pitch: 0.26, radius: 8.5, ty: 0.4 },
    },
    {
      title: 'Gripper Clamping Friction',
      desc: 'Parallel jaws hold the box using static friction (μ = 0.6). Release the gripper or drop the load to watch real projectile gravity & bounce!',
      eq: 'F_grip ≥ (m · g) / (2μ)',
      val: () => 'F_min = ' + ((st.mass * 9.81) / 1.2).toFixed(0) + ' N · m = ' + st.mass + ' kg',
      cam: { yaw: 0.95, pitch: 0.42, radius: 7.4, ty: 1.4 },
    },
    {
      title: 'Actuator Power & Inertia',
      desc: 'Toggle Auto Cycle to see smooth joint motion. Heavy payloads require high electrical power P = τ·ω and slower acceleration.',
      eq: 'P = τ · ω',
      val: () => 'P = ' + st.powerW.toFixed(0) + ' W · Mass = ' + st.mass + ' kg',
      cam: { yaw: -0.65, pitch: 0.38, radius: 9.6, ty: 0.8 },
    },
    {
      title: 'Servo Overload & Burnout!',
      desc: 'Push Payload above 22 kg with Shoulder near 80° and Elbow straight (0°). Torque spikes past 135% — shearing the shoulder gearbox and dropping the crate!',
      eq: 'τ > 1.35·τ_max ⇒ Burnout',
      val: () => 'Load = ' + Math.round((st.torqueNm / st.maxTorque) * 100) + '% · ' + (st.broken ? 'FAILED!' : 'ACTIVE'),
      cam: { yaw: 0.32, pitch: 0.22, radius: 9.4, ty: 0.3 },
    },
  ];

  const el = (id) => document.getElementById(id);
  function applyStep(i) {
    st.step = (i + steps.length) % steps.length;
    const s = steps[st.step];
    el('stepNum').textContent = 'Step ' + (st.step + 1) + '/' + steps.length;
    el('stepTitle').textContent = s.title;
    el('stepDesc').textContent = s.desc;
    el('formulaEq').textContent = s.eq;
    S.cam.tYaw = s.cam.yaw; S.cam.tPitch = s.cam.pitch;
    S.cam.tRadius = s.cam.radius; S.cam.tTarget.set(0, s.cam.ty, 0);
  }
  applyStep(0);

  el('prevBtn').onclick = () => applyStep(st.step - 1);
  el('nextBtn').onclick = () => applyStep(st.step + 1);
  el('toggleDockBtn').onclick = () => {
    const c = el('dock').classList.toggle('collapsed');
    el('toggleDockBtn').textContent = c ? 'Controls ▴' : 'Controls ▾';
  };
  el('yawSlider').oninput = (e) => { st.yaw = +e.target.value; el('yawOut').textContent = st.yaw + '°'; };
  el('shSlider').oninput = (e) => { st.sh = +e.target.value; el('shOut').textContent = st.sh + '°'; };
  el('elSlider').oninput = (e) => { st.el = +e.target.value; el('elOut').textContent = st.el + '°'; };
  el('massSlider').oninput = (e) => { st.mass = +e.target.value; el('massOut').textContent = st.mass + ' kg'; };
  el('gripBtn').onclick = () => {
    if (st.broken) return;
    st.gripped = !st.gripped;
    if (!st.gripped) {
      gripTip.getWorldPosition(st.cratePos);
      st.crateVel.set(0, 0, 0);
    }
    el('gripBtn').textContent = st.gripped ? 'Gripper: Held' : 'Gripper: Open (Dropped)';
    el('gripBtn').classList.toggle('on', st.gripped);
  };
  el('autoBtn').onclick = () => {
    st.auto = !st.auto;
    el('autoBtn').classList.toggle('on', st.auto);
  };
  el('overloadBtn').onclick = () => {
    st.auto = false; el('autoBtn').classList.remove('on');
    st.sh = 82; st.el = 0; st.mass = 32; st.gripped = true;
    el('shSlider').value = 82; el('shOut').textContent = '82°';
    el('elSlider').value = 0; el('elOut').textContent = '0°';
    el('massSlider').value = 32; el('massOut').textContent = '32 kg';
    el('gripBtn').textContent = 'Gripper: Held'; el('gripBtn').classList.add('on');
    applyStep(4);
  };
  el('repairBtn').onclick = () => {
    st.broken = false; st.sh = 35; st.el = -50; st.mass = 8; st.gripped = true;
    el('shSlider').value = 35; el('shOut').textContent = '35°';
    el('elSlider').value = -50; el('elOut').textContent = '-50°';
    el('massSlider').value = 8; el('massOut').textContent = '8 kg';
    el('gripBtn').textContent = 'Gripper: Held'; el('gripBtn').classList.add('on');
    el('repairBtn').style.display = 'none';
    ledRing.material.color.setHex(0x5FDDB0);
  };

  let tAcc = 0, last = performance.now();
  function animate(now) {
    requestAnimationFrame(animate);
    if (document.hidden) { last = now; return; }
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;
    tAcc += dt;

    if (st.auto && !st.broken) {
      st.yaw = Math.sin(tAcc * 0.85) * 95;
      st.sh = 38 + Math.sin(tAcc * 1.1) * 26;
      st.el = -52 + Math.cos(tAcc * 1.1) * 32;
      el('yawSlider').value = Math.round(st.yaw); el('yawOut').textContent = Math.round(st.yaw) + '°';
      el('shSlider').value = Math.round(st.sh); el('shOut').textContent = Math.round(st.sh) + '°';
      el('elSlider').value = Math.round(st.el); el('elOut').textContent = Math.round(st.el) + '°';
    }

    // Smooth joint tracking + sag under heavy load
    const prevSh = st.curSh;
    const tSh = st.broken ? 102 : st.sh;
    const tEl = st.broken ? 48 : st.el;
    const rate = Math.min(1, dt * (st.broken ? 4.2 : 6.5));
    st.curYaw += (st.yaw - st.curYaw) * rate;
    st.curSh += (tSh - st.curSh) * rate;
    st.curEl += (tEl - st.curEl) * rate;

    const r1 = (st.curSh * Math.PI) / 180;
    const r2 = (st.curEl * Math.PI) / 180;
    const L1m = 1.1, L2m = 0.95; // physical meters
    st.reachM = Math.abs(L1m * Math.sin(r1) + L2m * Math.sin(r1 + r2));
    st.tipY = Math.max(0.2, 0.9 + L1m * Math.cos(r1) + L2m * Math.cos(r1 + r2));

    const effMass = st.gripped ? st.mass : 0;
    const armSelfTorque = 45 * Math.abs(Math.sin(r1));
    st.torqueNm = effMass * 9.81 * st.reachM + armSelfTorque;
    const omegaSh = Math.abs((st.curSh - prevSh) * Math.PI / 180) / Math.max(0.008, dt);
    st.powerW = st.torqueNm * (omegaSh + 0.35);

    const loadRatio = st.torqueNm / st.maxTorque;
    const sagDeg = (!st.broken && loadRatio > 0.85) ? (loadRatio - 0.85) * 18 : 0;
    const jitter = (!st.broken && loadRatio > 0.95) ? (Math.random() - 0.5) * 0.04 : 0;

    turret.rotation.y = (st.curYaw * Math.PI) / 180;
    shoulder.rotation.z = -((st.curSh + sagDeg) * Math.PI) / 180 + jitter;
    elbow.rotation.z = -(st.curEl * Math.PI) / 180;
    jawL.position.x = st.gripped ? -0.34 : -0.48;
    jawR.position.x = st.gripped ?  0.34 :  0.48;

    // Trigger Gearbox Shear / Servo Burnout
    if (!st.broken && loadRatio > 1.32) {
      st.broken = true;
      st.gripped = false;
      gripTip.getWorldPosition(st.cratePos);
      st.crateVel.set((Math.random()-0.5)*1.2, 0.4, (Math.random()-0.5)*1.2);
      S.cam.shake = 0.45;
      ledRing.material.color.setHex(0xFF3B30);
      el('repairBtn').style.display = 'inline-block';
      el('gripBtn').textContent = 'Gripper: Lost Power';
      el('gripBtn').classList.remove('on');
      for (let k = 0; k < 20; k++) {
        S.emitParticle(0, -0.7, 0, (Math.random()-0.5)*6, 1.5+Math.random()*5, (Math.random()-0.5)*6, 'spark');
      }
    }

    // Shoulder servo thermal glow & smoke
    const heat = st.broken ? 1.0 : Math.max(0, Math.min(1, (loadRatio - 0.65) / 0.65));
    shServoMat.emissive.setRGB(heat * 0.95, heat * 0.14, 0);
    if ((st.broken || loadRatio > 1.05) && Math.random() < 0.28) {
      S.emitParticle(0, -0.6, 0, (Math.random()-0.5)*0.6, 1.3, (Math.random()-0.5)*0.6, 'smoke');
    }

    // Crate scale reflects payload mass + realistic gravity bounce when dropped
    const cScale = 0.72 + (st.mass / 35) * 0.68;
    crate.scale.setScalar(cScale);
    if (st.gripped) {
      gripTip.getWorldPosition(crate.position);
      crate.rotation.set(0, turret.rotation.y, 0);
    } else {
      st.crateVel.y -= 9.81 * dt;
      st.cratePos.addScaledVector(st.crateVel, dt);
      const floorY = -2.2 + 0.34 * cScale;
      if (st.cratePos.y < floorY) {
        st.cratePos.y = floorY;
        st.crateVel.y = -st.crateVel.y * 0.32;
        st.crateVel.x *= 0.78; st.crateVel.z *= 0.78;
      }
      crate.position.copy(st.cratePos);
    }

    // HUD updates
    el('formulaVal').textContent = steps[st.step].val();
    const pct = Math.min(100, Math.round(loadRatio * 100));
    el('torqueFill').style.width = Math.max(6, pct) + '%';
    el('torqueFill').style.background = st.broken ? '#FF3B30' : (loadRatio > 0.95 ? '#FF9500' : '#5FDDB0');
    el('torqueLbl').textContent = 'TORQUE ' + Math.round(loadRatio * 100) + '% · ' + (st.broken ? 'BURNOUT!' : loadRatio > 0.95 ? 'OVERLOAD' : 'SAFE');

    const banner = el('alertBanner');
    if (st.broken) {
      banner.textContent = '⚠ SERVO BURNOUT: Shoulder torque exceeded 420 N·m — Payload dropped!';
      banner.className = 'alert-banner show';
    } else if (loadRatio > 0.95) {
      banner.textContent = '⚠ OVERLOAD (' + st.torqueNm.toFixed(0) + ' N·m) — Reduce Mass or shorten reach!';
      banner.className = 'alert-banner warn show';
    } else {
      banner.className = 'alert-banner';
    }

    S.stepParticles(dt);
    S.stepCamera(dt);
    S.renderer.render(S.scene, S.camera);
  }
  requestAnimationFrame(animate);
} catch (e) { console.error(e); } })();
</script>
''',
  );

  // ===========================================================================
  // DEMO 3: 3D POWER CIRCUIT & ELECTROMAGNET WORKBENCH (OHM'S LAW + FUSE BLOW)
  // ===========================================================================
  static final ImagineScene powerCircuit = ImagineScene(
    id: '40000000-0000-4000-8000-000000000003',
    clubId: physicsClubId,
    subtopic: "Ohm's Law & Series Circuits",
    prompt: 'Interactive 3D electrical circuit workbench with Ohm law, electron drift, solenoid magnetic field, fuse blowout, and resistor thermal runaway',
    title: "3D Power Circuit & Coil Lab",
    summary: 'Watch 3D electrons drift, coil magnetic rings expand, and resistors heat up — then bypass the fuse to trigger a real short-circuit meltdown.',
    engine: 'threejs',
    controlsHint: 'Drag to orbit · Pinch/Scroll to zoom · Tap Next for formulas · Bypass Fuse & max Voltage to burn out',
    challengePrompt: 'Raise Voltage and lower Resistance to blow the glass fuse safely — then toggle "Bypass Fuse" to see why circuits need fuses!',
    modelId: 'gemini-4-hydrogen',
    createdAt: _demoDate,
    htmlCode: '''
$_sharedCss
<div id="stage"></div>
<div class="hint-pill">Drag: Orbit · Scroll/Pinch: Zoom</div>

<div class="hud-top">
  <div class="hud-row">
    <span class="step-pill" id="stepNum">Step 1/5</span>
    <div class="step-title" id="stepTitle">Ohm's Law & Current</div>
    <div class="step-nav">
      <button class="btn-mini" id="prevBtn">Prev</button>
      <button class="btn-mini primary" id="nextBtn">Next</button>
    </div>
  </div>
  <div class="step-desc" id="stepDesc"></div>
  <div class="formula-bar">
    <span class="formula-eq" id="formulaEq"></span>
    <span class="formula-val" id="formulaVal"></span>
  </div>
</div>

<div class="alert-banner" id="alertBanner"></div>

<div class="dock" id="dock">
  <div class="dock-head">
    <div class="meter-wrap">
      <span class="meter-lbl" id="curLbl">2.00 A · 24 W</span>
      <div class="meter-track"><div class="meter-fill" id="curFill"></div></div>
    </div>
    <button class="btn-mini danger" id="repairBtn" style="display:none">Replace Parts</button>
    <button class="btn-mini" id="toggleDockBtn">Controls ▾</button>
  </div>
  <div class="dock-body">
    <div class="ctrl">
      <div class="ctrl-top"><span>Supply Voltage (V)</span><span id="vOut">12 V</span></div>
      <input type="range" id="vSlider" min="0" max="48" step="1" value="12">
    </div>
    <div class="ctrl">
      <div class="ctrl-top"><span>Load Resistance (R)</span><span id="rOut">6 Ω</span></div>
      <input type="range" id="rSlider" min="1" max="30" step="1" value="6">
    </div>
    <div class="ctrl">
      <div class="ctrl-top"><span>Solenoid Turns (N)</span><span id="nOut">50 turns</span></div>
      <input type="range" id="nSlider" min="10" max="120" step="5" value="50">
    </div>
    <div class="ctrl">
      <div class="ctrl-top"><span>Fuse Rating (I_max)</span><span id="fOut">5.0 A</span></div>
      <input type="range" id="fSlider" min="2" max="10" step="0.5" value="5">
    </div>
  </div>
  <div class="toggles">
    <button class="chip-btn on" id="swBtn">Switch: ON</button>
    <button class="chip-btn" id="bypassBtn">Bypass Fuse (Danger)</button>
    <button class="chip-btn" id="shortBtn">Test Short Circuit!</button>
  </div>
</div>

<script>
(() => { try {
  $_sharedHelpersJs
  const S = createStudio(document.getElementById('stage'));
  const seg = S.LOW ? 12 : 20;

  // Lab workbench board
  const board = new THREE.Mesh(
    new THREE.BoxGeometry(8.6, 0.32, 5.2),
    new THREE.MeshStandardMaterial({ color: 0x181D3A, metalness: 0.25, roughness: 0.72 })
  );
  board.position.y = -0.35;
  S.scene.add(board);

  // Copper bus track (rectangular loop: x ∈ [-3.2, 3.2], z ∈ [-1.7, 1.7])
  const wireMat = new THREE.MeshStandardMaterial({ color: 0xD98245, metalness: 0.8, roughness: 0.28 });
  function addBar(x, z, w, d) {
    const m = new THREE.Mesh(new THREE.BoxGeometry(w, 0.11, d), wireMat);
    m.position.set(x, -0.13, z);
    S.scene.add(m);
  }
  addBar(0, -1.7, 6.5, 0.14);
  addBar(0,  1.7, 6.5, 0.14);
  addBar(-3.2, 0, 0.14, 3.5);
  addBar( 3.2, 0, 0.14, 3.5);

  // 1. Variable DC Power Supply (left: x = -3.2)
  const psu = new THREE.Mesh(new THREE.BoxGeometry(1.25, 1.35, 1.7), new THREE.MeshStandardMaterial({ color: 0x262D52, metalness: 0.5, roughness: 0.4 }));
  psu.position.set(-3.2, 0.5, 0);
  S.scene.add(psu);
  const posTerm = new THREE.Mesh(new THREE.CylinderGeometry(0.14, 0.14, 0.3, 12), new THREE.MeshStandardMaterial({ color: 0xFF4757 }));
  posTerm.position.set(-3.2, 1.25, -0.45); S.scene.add(posTerm);
  const negTerm = new THREE.Mesh(new THREE.CylinderGeometry(0.14, 0.14, 0.3, 12), new THREE.MeshStandardMaterial({ color: 0x3B82F6 }));
  negTerm.position.set(-3.2, 1.25, 0.45); S.scene.add(negTerm);

  // 2. Glass Cartridge Fuse (front-left: x = -1.2, z = 1.7)
  const fuseCapMat = new THREE.MeshStandardMaterial({ color: 0xC6CEE8, metalness: 0.85, roughness: 0.2 });
  const capL = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.22, 0.25, 12), fuseCapMat);
  capL.rotation.z = Math.PI / 2; capL.position.set(-1.7, 0.15, 1.7); S.scene.add(capL);
  const capR = capL.clone(); capR.position.x = -0.5; S.scene.add(capR);
  const fuseGlass = new THREE.Mesh(new THREE.CylinderGeometry(0.20, 0.20, 0.95, 12), new THREE.MeshPhongMaterial({ color: 0xA8C8FF, transparent: true, opacity: 0.32 }));
  fuseGlass.rotation.z = Math.PI / 2; fuseGlass.position.set(-1.1, 0.15, 1.7); S.scene.add(fuseGlass);
  const fuseWireMat = new THREE.MeshStandardMaterial({ color: 0xFFE082, emissive: 0x000000 });
  const fuseWire = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.03, 0.95, 8), fuseWireMat);
  fuseWire.rotation.z = Math.PI / 2; fuseWire.position.set(-1.1, 0.15, 1.7); S.scene.add(fuseWire);

  // 3. Ceramic Power Resistor (front-right: x = 1.4, z = 1.7)
  const resMat = new THREE.MeshStandardMaterial({ color: 0xE6C79C, metalness: 0.15, roughness: 0.65, emissive: 0x000000 });
  const resistor = new THREE.Mesh(new THREE.CylinderGeometry(0.32, 0.32, 1.45, seg), resMat);
  resistor.rotation.z = Math.PI / 2; resistor.position.set(1.4, 0.24, 1.7);
  S.scene.add(resistor);
  const bandColors = [0xEF4444, 0x3B82F6, 0xFFCF33];
  bandColors.forEach((col, i) => {
    const b = new THREE.Mesh(new THREE.CylinderGeometry(0.33, 0.33, 0.11, seg), new THREE.MeshBasicMaterial({ color: col }));
    b.rotation.z = Math.PI / 2; b.position.set(1.0 + i * 0.35, 0.24, 1.7);
    S.scene.add(b);
  });

  // 4. Incandescent Light Bulb (right: x = 3.2, z = 0)
  const bulbBase = new THREE.Mesh(new THREE.CylinderGeometry(0.38, 0.42, 0.45, seg), fuseCapMat);
  bulbBase.position.set(3.2, 0.1, 0); S.scene.add(bulbBase);
  const bulbGlassMat = new THREE.MeshPhongMaterial({ color: 0xFFF4CC, transparent: true, opacity: 0.36, shininess: 100 });
  const bulbGlass = new THREE.Mesh(new THREE.SphereGeometry(0.72, seg, seg), bulbGlassMat);
  bulbGlass.position.set(3.2, 0.92, 0); S.scene.add(bulbGlass);
  const filMat = new THREE.MeshBasicMaterial({ color: 0x555566 });
  const filament = new THREE.Mesh(new THREE.TorusGeometry(0.22, 0.035, 8, 16), filMat);
  filament.position.set(3.2, 0.88, 0); S.scene.add(filament);
  const bulbLight = new THREE.PointLight(0xFFD56B, 0.1, 10);
  bulbLight.position.set(3.2, 1.1, 0); S.scene.add(bulbLight);

  // 5. Copper Solenoid Electromagnet + 3D Magnetic Flux Rings + Compass (back: x = 0, z = -1.7)
  const core = new THREE.Mesh(new THREE.CylinderGeometry(0.26, 0.26, 2.3, seg), new THREE.MeshStandardMaterial({ color: 0x525B7A, metalness: 0.75, roughness: 0.3 }));
  core.rotation.z = Math.PI / 2; core.position.set(0, 0.35, -1.7); S.scene.add(core);
  const coilMat = new THREE.MeshStandardMaterial({ color: 0xE67E22, metalness: 0.78, roughness: 0.26 });
  for (let i = 0; i < 10; i++) {
    const turn = new THREE.Mesh(new THREE.TorusGeometry(0.36, 0.055, 8, 18), coilMat);
    turn.rotation.y = Math.PI / 2;
    turn.position.set(-0.95 + i * 0.21, 0.35, -1.7);
    S.scene.add(turn);
  }
  const fluxRings = [];
  const fluxMat = new THREE.MeshBasicMaterial({ color: 0x5FDDB0, transparent: true, opacity: 0.0 });
  for (let i = 0; i < 4; i++) {
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.85 + i * 0.32, 0.028, 6, 24), fluxMat);
    ring.position.set(0, 0.35, -1.7);
    ring.rotation.x = (i % 2 === 0 ? 0.35 : -0.35);
    S.scene.add(ring);
    fluxRings.push(ring);
  }
  // Compass needle sitting in front of solenoid
  const compassBase = new THREE.Mesh(new THREE.CylinderGeometry(0.42, 0.45, 0.12, 16), new THREE.MeshStandardMaterial({ color: 0x262E52 }));
  compassBase.position.set(0, -0.1, -0.45); S.scene.add(compassBase);
  const needle = new THREE.Group();
  needle.position.set(0, 0.02, -0.45);
  const nRed = new THREE.Mesh(new THREE.ConeGeometry(0.08, 0.34, 8), new THREE.MeshBasicMaterial({ color: 0xFF4757 }));
  nRed.rotation.z = -Math.PI / 2; nRed.position.x = 0.16; needle.add(nRed);
  const nWht = new THREE.Mesh(new THREE.ConeGeometry(0.08, 0.34, 8), new THREE.MeshBasicMaterial({ color: 0xEEF0FF }));
  nWht.rotation.z = Math.PI / 2; nWht.position.x = -0.16; needle.add(nWht);
  S.scene.add(needle);

  // 24 glowing electron spheres traveling around the circuit loop
  const E_COUNT = S.LOW ? 18 : 28;
  const eGeo = new THREE.SphereGeometry(0.11, 8, 8);
  const eMat = new THREE.MeshBasicMaterial({ color: 0x5FDDB0 });
  const electrons = [];
  for (let i = 0; i < E_COUNT; i++) {
    const m = new THREE.Mesh(eGeo, eMat);
    S.scene.add(m);
    electrons.push({ mesh: m, t: i / E_COUNT });
  }
  function loopPoint(t) {
    const u = ((t % 1) + 1) % 1;
    // Perimeter: top 6.4, right 3.4, bottom 6.4, left 3.4 -> total 19.6
    let d = u * 19.6;
    if (d < 6.4) return [-3.2 + d, 0.02, -1.7];
    d -= 6.4;
    if (d < 3.4) return [3.2, 0.02, -1.7 + d];
    d -= 3.4;
    if (d < 6.4) return [3.2 - d, 0.02, 1.7];
    d -= 6.4;
    return [-3.2, 0.02, 1.7 - d];
  }

  const st = {
    v: 12, r: 6, n: 50, fuseMax: 5.0,
    sw: true, bypass: false,
    fuseBlown: false, resistorBurned: false,
    currentA: 2.0, powerW: 24, bFieldMt: 0, resHeat: 0,
    step: 0,
  };

  const steps = [
    {
      title: "Ohm's Law & Current",
      desc: 'Voltage pushes charge around the loop while Resistance opposes it. Raise Voltage or lower Resistance and watch the circuit respond immediately.',
      eq: 'I = V / R',
      val: () => 'I = ' + st.currentA.toFixed(2) + ' A  (' + st.v + 'V / ' + st.r + 'Ω)',
      cam: { yaw: 0.45, pitch: 0.56, radius: 10.6, ty: 0.2 },
    },
    {
      title: 'Electron Drift Speed',
      desc: 'The glowing mint spheres visualize electron flow around the copper bus. Higher current I increases drift velocity v_d proportionally.',
      eq: 'v_d = I / (n · A · e)',
      val: () => 'I = ' + st.currentA.toFixed(2) + ' A · ' + (st.currentA > 0 ? 'Flowing' : 'Open Circuit'),
      cam: { yaw: -0.22, pitch: 0.72, radius: 9.8, ty: 0.0 },
    },
    {
      title: 'Joule Heating & Power',
      desc: 'Electrical energy turns into heat inside the ceramic resistor and light inside the bulb filament. Notice power scales with I²!',
      eq: 'P = V · I = I² · R',
      val: () => 'P = ' + st.powerW.toFixed(1) + ' W · Heat = ' + Math.round(st.resHeat * 100) + '%',
      cam: { yaw: 0.72, pitch: 0.36, radius: 7.4, ty: 0.4 },
    },
    {
      title: 'Solenoid Magnetic Field',
      desc: 'Current spiraling through the copper coil generates a magnetic field B proportional to Turns (N) and Current (I), deflecting the compass needle!',
      eq: 'B = μ₀ · (N / L) · I',
      val: () => 'B = ' + st.bFieldMt.toFixed(2) + ' mT · N = ' + st.n,
      cam: { yaw: 3.10, pitch: 0.44, radius: 7.6, ty: 0.3 },
    },
    {
      title: 'Short Circuit & Fuse Blowout!',
      desc: 'Push Current past the Fuse Rating to snap the glass fuse safely. Then enable "Bypass Fuse" and drop R to 1 Ω to burn out the resistor & shatter the bulb!',
      eq: 'I > I_fuse ⇒ Thermal Break',
      val: () => st.resistorBurned ? 'MELTDOWN!' : st.fuseBlown ? 'FUSE BLOWN (0 A)' : 'I = ' + st.currentA.toFixed(1) + 'A / ' + st.fuseMax + 'A',
      cam: { yaw: 0.15, pitch: 0.42, radius: 8.6, ty: 0.3 },
    },
  ];

  const el = (id) => document.getElementById(id);
  function applyStep(i) {
    st.step = (i + steps.length) % steps.length;
    const s = steps[st.step];
    el('stepNum').textContent = 'Step ' + (st.step + 1) + '/' + steps.length;
    el('stepTitle').textContent = s.title;
    el('stepDesc').textContent = s.desc;
    el('formulaEq').textContent = s.eq;
    S.cam.tYaw = s.cam.yaw; S.cam.tPitch = s.cam.pitch;
    S.cam.tRadius = s.cam.radius; S.cam.tTarget.set(0, s.cam.ty, 0);
  }
  applyStep(0);

  el('prevBtn').onclick = () => applyStep(st.step - 1);
  el('nextBtn').onclick = () => applyStep(st.step + 1);
  el('toggleDockBtn').onclick = () => {
    const c = el('dock').classList.toggle('collapsed');
    el('toggleDockBtn').textContent = c ? 'Controls ▴' : 'Controls ▾';
  };
  el('vSlider').oninput = (e) => { st.v = +e.target.value; el('vOut').textContent = st.v + ' V'; };
  el('rSlider').oninput = (e) => { st.r = +e.target.value; el('rOut').textContent = st.r + ' Ω'; };
  el('nSlider').oninput = (e) => { st.n = +e.target.value; el('nOut').textContent = st.n + ' turns'; };
  el('fSlider').oninput = (e) => { st.fuseMax = +e.target.value; el('fOut').textContent = st.fuseMax.toFixed(1) + ' A'; };
  el('swBtn').onclick = () => {
    st.sw = !st.sw;
    el('swBtn').textContent = st.sw ? 'Switch: ON' : 'Switch: OFF';
    el('swBtn').classList.toggle('on', st.sw);
  };
  el('bypassBtn').onclick = () => {
    st.bypass = !st.bypass;
    el('bypassBtn').classList.toggle('danger-on', st.bypass);
    el('bypassBtn').textContent = st.bypass ? 'Fuse BYPASSED!' : 'Bypass Fuse (Danger)';
  };
  el('shortBtn').onclick = () => {
    st.sw = true; st.bypass = true; st.v = 36; st.r = 1;
    el('vSlider').value = 36; el('vOut').textContent = '36 V';
    el('rSlider').value = 1; el('rOut').textContent = '1 Ω';
    el('swBtn').textContent = 'Switch: ON'; el('swBtn').classList.add('on');
    el('bypassBtn').textContent = 'Fuse BYPASSED!'; el('bypassBtn').classList.add('danger-on');
    applyStep(4);
  };
  el('repairBtn').onclick = () => {
    st.fuseBlown = false; st.resistorBurned = false; st.resHeat = 0; st.bypass = false;
    st.v = 12; st.r = 6;
    el('vSlider').value = 12; el('vOut').textContent = '12 V';
    el('rSlider').value = 6; el('rOut').textContent = '6 Ω';
    el('bypassBtn').textContent = 'Bypass Fuse (Danger)'; el('bypassBtn').classList.remove('danger-on');
    el('repairBtn').style.display = 'none';
    fuseWire.visible = true;
    resMat.color.setHex(0xE6C79C);
    filament.visible = true;
  };

  let last = performance.now();
  function animate(now) {
    requestAnimationFrame(animate);
    if (document.hidden) { last = now; return; }
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;

    const circuitClosed = st.sw && !st.resistorBurned && (!st.fuseBlown || st.bypass);
    st.currentA = circuitClosed ? (st.v / Math.max(0.5, st.r)) : 0;
    st.powerW = st.currentA * st.currentA * st.r;
    st.bFieldMt = (1.2566e-3 * (st.n / 0.12) * st.currentA); // mT

    // Safe fuse blow check
    if (!st.bypass && !st.fuseBlown && st.currentA > st.fuseMax) {
      st.fuseBlown = true;
      fuseWire.visible = false;
      S.cam.shake = 0.25;
      el('repairBtn').style.display = 'inline-block';
      for (let k = 0; k < 14; k++) {
        S.emitParticle(-1.1, 0.2, 1.7, (Math.random()-0.5)*5, 1.5+Math.random()*3, (Math.random()-0.5)*5, 'spark');
      }
    }

    // Resistor Joule thermal model + catastrophic burnout if fuse bypassed
    const targetHeat = Math.min(1.6, st.powerW / 120);
    st.resHeat += (targetHeat - st.resHeat) * Math.min(1, dt * 1.4);
    if (!st.resistorBurned && st.bypass && st.resHeat > 1.05) {
      st.resistorBurned = true;
      resMat.color.setHex(0x1E1B1B);
      filament.visible = false;
      S.cam.shake = 0.5;
      el('repairBtn').style.display = 'inline-block';
      for (let k = 0; k < 22; k++) {
        S.emitParticle(1.4, 0.35, 1.7, (Math.random()-0.5)*6, 2+Math.random()*5, (Math.random()-0.5)*6, 'spark');
        S.emitParticle(3.2, 0.95, 0, (Math.random()-0.5)*4, 1+Math.random()*4, (Math.random()-0.5)*4, 'spark');
      }
    }

    // Visual thermal feedback
    const glow = st.resistorBurned ? 0.15 : Math.max(0, Math.min(1, st.resHeat));
    resMat.emissive.setRGB(glow * 1.0, glow * 0.22, 0);
    if ((st.resHeat > 0.65 || st.resistorBurned) && Math.random() < 0.28) {
      S.emitParticle(1.4 + (Math.random()-0.5)*0.5, 0.55, 1.7, (Math.random()-0.5)*0.4, 1.2, (Math.random()-0.5)*0.4, 'smoke');
    }

    // Bulb brightness
    const br = st.resistorBurned ? 0 : Math.min(1.4, st.currentA / 4.0);
    bulbLight.intensity = br * 2.4;
    filMat.color.setRGB(0.35 + br * 0.65, 0.35 + br * 0.55, 0.25 + br * 0.18);
    bulbGlassMat.opacity = 0.28 + Math.min(0.45, br * 0.28);

    // Magnetic flux rings & compass needle deflection
    const bNorm = Math.min(1, st.bFieldMt / 4.5);
    fluxMat.opacity = bNorm * 0.55;
    fluxRings.forEach((ring, i) => {
      ring.scale.setScalar(0.65 + bNorm * 0.7 + Math.sin(now * 0.004 + i) * 0.05);
    });
    const targetNeedle = Math.atan2(st.bFieldMt, 0.45);
    needle.rotation.y += (targetNeedle - needle.rotation.y) * Math.min(1, dt * 8);

    // Move electrons around copper loop
    const speed = st.currentA * 0.045;
    electrons.forEach((e) => {
      e.t = (e.t + speed * dt) % 1;
      const p = loopPoint(e.t);
      e.mesh.position.set(p[0], p[1], p[2]);
      e.mesh.visible = st.currentA > 0.01;
    });

    // HUD updates
    el('formulaVal').textContent = steps[st.step].val();
    const loadPct = Math.min(100, Math.round((st.currentA / Math.max(1, st.fuseMax)) * 100));
    el('curFill').style.width = Math.max(5, st.resistorBurned ? 100 : loadPct) + '%';
    el('curFill').style.background = st.resistorBurned ? '#FF3B30' : (st.fuseBlown ? '#FFCF33' : loadPct > 85 ? '#FF9500' : '#5FDDB0');
    el('curLbl').textContent = st.currentA.toFixed(2) + ' A · ' + st.powerW.toFixed(0) + ' W';

    const banner = el('alertBanner');
    if (st.resistorBurned) {
      banner.textContent = '⚠ SHORT CIRCUIT MELTDOWN: Resistor charred & Bulb filament snapped!';
      banner.className = 'alert-banner show';
    } else if (st.fuseBlown && !st.bypass) {
      banner.textContent = '⚡ FUSE BLOWN (> ' + st.fuseMax.toFixed(1) + ' A) — Circuit protected safely!';
      banner.className = 'alert-banner warn show';
    } else if (st.resHeat > 0.72) {
      banner.textContent = '⚠ RESISTOR OVERHEATING (' + st.powerW.toFixed(0) + ' W) — Lower Voltage or raise R!';
      banner.className = 'alert-banner warn show';
    } else {
      banner.className = 'alert-banner';
    }

    S.stepParticles(dt);
    S.stepCamera(dt);
    S.renderer.render(S.scene, S.camera);
  }
  requestAnimationFrame(animate);
} catch (e) { console.error(e); } })();
</script>
''',
  );

  // ===========================================================================
  // DEMO 4: 3D WIND TURBINE & GENERATOR CUTAWAY (BETZ LIMIT + STORM SHEAR)
  // ===========================================================================
  static final ImagineScene windTurbine = ImagineScene(
    id: '40000000-0000-4000-8000-000000000004',
    clubId: aiClubId,
    subtopic: 'Wind Turbine Aerodynamics & Generator',
    prompt: 'Interactive 3D wind turbine cutaway with Betz limit power physics, blade pitch feathering, gearbox generator, and storm overspeed blade shear',
    title: '3D Wind Turbine & Generator',
    summary: 'Feather 3D airfoil blades, inspect the spinning nacelle gearbox & generator, and unleash a storm without feathering to test blade shear limits.',
    engine: 'threejs',
    controlsHint: 'Drag to orbit · Pinch/Scroll to zoom · Tap Next for Betz Law · Push Wind > 32 m/s at 0° pitch to shear a blade',
    challengePrompt: 'Raise Wind Speed past 34 m/s while Pitch is 5° to watch tower resonance and blade shear — then rebuild and feather the pitch to survive the storm!',
    modelId: 'gemini-4-hydrogen',
    createdAt: _demoDate,
    htmlCode: '''
$_sharedCss
<div id="stage"></div>
<div class="hint-pill">Drag: Orbit · Scroll/Pinch: Zoom</div>

<div class="hud-top">
  <div class="hud-row">
    <span class="step-pill" id="stepNum">Step 1/5</span>
    <div class="step-title" id="stepTitle">Cubic Wind Power Law</div>
    <div class="step-nav">
      <button class="btn-mini" id="prevBtn">Prev</button>
      <button class="btn-mini primary" id="nextBtn">Next</button>
    </div>
  </div>
  <div class="step-desc" id="stepDesc"></div>
  <div class="formula-bar">
    <span class="formula-eq" id="formulaEq"></span>
    <span class="formula-val" id="formulaVal"></span>
  </div>
</div>

<div class="alert-banner" id="alertBanner"></div>

<div class="dock" id="dock">
  <div class="dock-head">
    <div class="meter-wrap">
      <span class="meter-lbl" id="mwLbl">1.85 MW · 14 RPM</span>
      <div class="meter-track"><div class="meter-fill" id="turbFill"></div></div>
    </div>
    <button class="btn-mini danger" id="repairBtn" style="display:none">Rebuild Turbine</button>
    <button class="btn-mini" id="toggleDockBtn">Controls ▾</button>
  </div>
  <div class="dock-body">
    <div class="ctrl">
      <div class="ctrl-top"><span>Wind Speed (v)</span><span id="wOut">12 m/s</span></div>
      <input type="range" id="wSlider" min="0" max="45" step="1" value="12">
    </div>
    <div class="ctrl">
      <div class="ctrl-top"><span>Blade Pitch (β Feather)</span><span id="pOut">8°</span></div>
      <input type="range" id="pSlider" min="0" max="85" step="1" value="8">
    </div>
    <div class="ctrl">
      <div class="ctrl-top"><span>Air Density (ρ)</span><span id="rhoOut">1.22 kg/m³</span></div>
      <input type="range" id="rhoSlider" min="0.90" max="1.40" step="0.02" value="1.22">
    </div>
    <div class="ctrl">
      <div class="ctrl-top"><span>Grid Load Torque</span><span id="loadOut">50%</span></div>
      <input type="range" id="loadSlider" min="10" max="100" step="5" value="50">
    </div>
  </div>
  <div class="toggles">
    <button class="chip-btn on" id="cutBtn">Nacelle X-Ray</button>
    <button class="chip-btn" id="brakeBtn">Brake: OFF</button>
    <button class="chip-btn" id="stormBtn">Test Storm Shear!</button>
  </div>
</div>

<script>
(() => { try {
  $_sharedHelpersJs
  const S = createStudio(document.getElementById('stage'));
  const seg = S.LOW ? 14 : 22;

  const towerMat = new THREE.MeshStandardMaterial({ color: 0xDDE4FA, metalness: 0.35, roughness: 0.45 });
  const bladeMat = new THREE.MeshStandardMaterial({ color: 0xF5F7FF, metalness: 0.2, roughness: 0.38 });
  const tipMat = new THREE.MeshStandardMaterial({ color: 0xFF6FA5, metalness: 0.25, roughness: 0.4 });
  const nacelleMat = new THREE.MeshPhongMaterial({ color: 0x7E96FF, transparent: true, opacity: 0.28, side: THREE.DoubleSide });
  const gearMat = new THREE.MeshStandardMaterial({ color: 0xFFCF33, metalness: 0.72, roughness: 0.28, emissive: 0x000000 });
  const genMat = new THREE.MeshStandardMaterial({ color: 0x3B3BF5, metalness: 0.55, roughness: 0.32, emissive: 0x000000 });

  // Foundation
  const base = new THREE.Mesh(new THREE.CylinderGeometry(1.4, 1.8, 0.55, seg), new THREE.MeshStandardMaterial({ color: 0x293054, roughness: 0.8 }));
  base.position.y = -1.92;
  S.scene.add(base);

  // Swaying tower assembly
  const towerPivot = new THREE.Group();
  towerPivot.position.y = -1.7;
  S.scene.add(towerPivot);

  const tower = new THREE.Mesh(new THREE.CylinderGeometry(0.28, 0.52, 5.2, seg), towerMat);
  tower.position.y = 2.6;
  towerPivot.add(tower);

  // Nacelle & Cutaway Drivetrain
  const nacelle = new THREE.Group();
  nacelle.position.y = 5.25;
  towerPivot.add(nacelle);

  const housing = new THREE.Mesh(new THREE.BoxGeometry(1.15, 1.05, 2.55), nacelleMat);
  housing.position.z = -0.35;
  nacelle.add(housing);

  const mainShaft = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.11, 1.5, 12), new THREE.MeshStandardMaterial({ color: 0xAEB6D8, metalness: 0.8 }));
  mainShaft.rotation.x = Math.PI / 2; mainShaft.position.z = 0.25;
  nacelle.add(mainShaft);

  const gearBig = new THREE.Mesh(new THREE.CylinderGeometry(0.38, 0.38, 0.22, 16), gearMat);
  gearBig.rotation.x = Math.PI / 2; gearBig.position.z = -0.25;
  nacelle.add(gearBig);

  const generator = new THREE.Mesh(new THREE.CylinderGeometry(0.34, 0.34, 0.85, seg), genMat);
  generator.rotation.x = Math.PI / 2; generator.position.z = -0.95;
  nacelle.add(generator);

  // Rotor Hub + 3 Pitchable Blades
  const rotor = new THREE.Group();
  rotor.position.set(0, 0, 1.05);
  nacelle.add(rotor);

  const nose = new THREE.Mesh(new THREE.ConeGeometry(0.42, 0.92, seg), towerMat);
  nose.rotation.x = Math.PI / 2; nose.position.z = 0.35;
  rotor.add(nose);

  const blades = [];
  for (let i = 0; i < 3; i++) {
    const arm = new THREE.Group();
    arm.rotation.z = (i * 2 * Math.PI) / 3;
    const pitchGroup = new THREE.Group();
    const airfoil = new THREE.Mesh(new THREE.BoxGeometry(0.32, 2.75, 0.08), bladeMat);
    airfoil.position.y = 1.48;
    const tip = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.45, 0.075), tipMat);
    tip.position.y = 2.95;
    pitchGroup.add(airfoil);
    pitchGroup.add(tip);
    arm.add(pitchGroup);
    rotor.add(arm);
    blades.push({ arm, pitchGroup });
  }

  // Detached flying blade mesh (visible only after storm shear!)
  const shearedBlade = new THREE.Group();
  const sbBody = new THREE.Mesh(new THREE.BoxGeometry(0.32, 2.75, 0.08), bladeMat);
  const sbTip = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.45, 0.075), tipMat);
  sbTip.position.y = 1.45;
  shearedBlade.add(sbBody); shearedBlade.add(sbTip);
  shearedBlade.visible = false;
  S.scene.add(shearedBlade);

  // 24 animated 3D wind streamline streaks
  const W_COUNT = S.LOW ? 16 : 26;
  const wGeo = new THREE.BoxGeometry(0.04, 0.04, 1.3);
  const wMat = new THREE.MeshBasicMaterial({ color: 0x7BA4FF, transparent: true, opacity: 0.45 });
  const winds = [];
  for (let i = 0; i < W_COUNT; i++) {
    const m = new THREE.Mesh(wGeo, wMat);
    m.position.set((Math.random()-0.5)*9, 1.2 + Math.random()*5.5, -5 + Math.random()*10);
    S.scene.add(m);
    winds.push(m);
  }

  const st = {
    wind: 12, pitch: 8, rho: 1.22, load: 50,
    omega: 1.6, rpm: 15, cp: 0.44, powerMw: 1.8, tsr: 6.5, emfV: 690,
    stress: 0.25, xray: true, brake: false, broken: false,
    sbPos: new THREE.Vector3(), sbVel: new THREE.Vector3(),
    step: 0,
  };

  const steps = [
    {
      title: 'Cubic Wind Power Law',
      desc: 'Available wind power grows with the CUBE of wind speed (v³)! Doubling wind speed multiplies available kinetic energy by 8×.',
      eq: 'P_wind = ½ · ρ · A · v³',
      val: () => 'P_avail = ' + (0.5 * st.rho * 5026 * Math.pow(st.wind, 3) / 1e6).toFixed(2) + ' MW',
      cam: { yaw: 0.72, pitch: 0.24, radius: 11.4, ty: 2.8 },
    },
    {
      title: 'Betz Limit & Blade Pitch',
      desc: 'No turbine can capture more than 59.3% of wind energy (Betz Limit). Feathering Blade Pitch (β → 85°) spills excess storm wind safely.',
      eq: 'P_out = ½·ρ·A·v³·C_p(β)',
      val: () => 'P_out = ' + st.powerMw.toFixed(2) + ' MW · C_p = ' + st.cp.toFixed(2),
      cam: { yaw: 0.25, pitch: 0.16, radius: 9.2, ty: 3.4 },
    },
    {
      title: 'Tip-Speed Ratio (λ)',
      desc: 'Aerodynamic efficiency peaks when blade tip speed is ~6–8× the incoming wind speed. Adjust Grid Load and Pitch to tune λ.',
      eq: 'λ = (ω · R) / v',
      val: () => 'λ = ' + st.tsr.toFixed(1) + ' · Rotor = ' + st.rpm.toFixed(1) + ' RPM',
      cam: { yaw: 1.18, pitch: 0.18, radius: 9.8, ty: 3.6 },
    },
    {
      title: 'Nacelle Gearbox & Faraday EMF',
      desc: 'Look through the translucent nacelle: the golden gearbox steps up rotor speed to spin the blue copper generator and induce voltage E.',
      eq: 'E = N · B · A · ω_gen',
      val: () => 'E = ' + st.emfV.toFixed(0) + ' V · ' + st.powerMw.toFixed(2) + ' MW',
      cam: { yaw: 2.25, pitch: 0.28, radius: 6.2, ty: 3.55 },
    },
    {
      title: 'Storm Overspeed & Blade Shear!',
      desc: 'Centrifugal blade tension scales with ω². Push Wind past 32 m/s with low Pitch (< 20°) to trigger tower resonance, gearbox heat, and BLADE SHEAR!',
      eq: 'F_c = m · ω² · R',
      val: () => 'Stress = ' + Math.round(st.stress * 100) + '% · ' + (st.broken ? 'BLADE SHEARED!' : 'ONLINE'),
      cam: { yaw: 0.55, pitch: 0.18, radius: 11.8, ty: 3.0 },
    },
  ];

  const el = (id) => document.getElementById(id);
  function applyStep(i) {
    st.step = (i + steps.length) % steps.length;
    const s = steps[st.step];
    el('stepNum').textContent = 'Step ' + (st.step + 1) + '/' + steps.length;
    el('stepTitle').textContent = s.title;
    el('stepDesc').textContent = s.desc;
    el('formulaEq').textContent = s.eq;
    S.cam.tYaw = s.cam.yaw; S.cam.tPitch = s.cam.pitch;
    S.cam.tRadius = s.cam.radius; S.cam.tTarget.set(0, s.cam.ty, 0);
  }
  applyStep(0);

  el('prevBtn').onclick = () => applyStep(st.step - 1);
  el('nextBtn').onclick = () => applyStep(st.step + 1);
  el('toggleDockBtn').onclick = () => {
    const c = el('dock').classList.toggle('collapsed');
    el('toggleDockBtn').textContent = c ? 'Controls ▴' : 'Controls ▾';
  };
  el('wSlider').oninput = (e) => { st.wind = +e.target.value; el('wOut').textContent = st.wind + ' m/s'; };
  el('pSlider').oninput = (e) => { st.pitch = +e.target.value; el('pOut').textContent = st.pitch + '°'; };
  el('rhoSlider').oninput = (e) => { st.rho = +e.target.value; el('rhoOut').textContent = st.rho.toFixed(2) + ' kg/m³'; };
  el('loadSlider').oninput = (e) => { st.load = +e.target.value; el('loadOut').textContent = st.load + '%'; };
  el('cutBtn').onclick = () => {
    st.xray = !st.xray;
    nacelleMat.opacity = st.xray ? 0.28 : 0.90;
    el('cutBtn').classList.toggle('on', st.xray);
  };
  el('brakeBtn').onclick = () => {
    st.brake = !st.brake;
    el('brakeBtn').textContent = st.brake ? 'Brake: ENGAGED' : 'Brake: OFF';
    el('brakeBtn').classList.toggle('on', st.brake);
  };
  el('stormBtn').onclick = () => {
    st.wind = 40; st.pitch = 4; st.brake = false; st.load = 15;
    el('wSlider').value = 40; el('wOut').textContent = '40 m/s';
    el('pSlider').value = 4; el('pOut').textContent = '4°';
    el('loadSlider').value = 15; el('loadOut').textContent = '15%';
    el('brakeBtn').textContent = 'Brake: OFF'; el('brakeBtn').classList.remove('on');
    applyStep(4);
  };
  el('repairBtn').onclick = () => {
    st.broken = false; st.wind = 12; st.pitch = 8; st.load = 50; st.omega = 1.4;
    el('wSlider').value = 12; el('wOut').textContent = '12 m/s';
    el('pSlider').value = 8; el('pOut').textContent = '8°';
    el('loadSlider').value = 50; el('loadOut').textContent = '50%';
    el('repairBtn').style.display = 'none';
    blades[0].arm.visible = true;
    shearedBlade.visible = false;
  };

  let tAcc = 0, last = performance.now();
  function animate(now) {
    requestAnimationFrame(animate);
    if (document.hidden) { last = now; return; }
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;
    tAcc += dt;

    // Aerodynamics & Betz Cp curve
    const pitchRad = (st.pitch * Math.PI) / 180;
    const capture = Math.max(0, Math.cos(pitchRad));
    st.cp = Math.min(0.52, 0.48 * Math.pow(capture, 1.35) * (1 - Math.abs(st.pitch - 6) * 0.004));
    const driveOmega = (st.brake || st.broken) ? 0 : (st.wind * 0.28 * capture * (1.25 - st.load * 0.0055));
    st.omega += (driveOmega - st.omega) * Math.min(1, dt * (st.brake ? 2.6 : 1.3));
    st.rpm = (st.omega * 60) / (2 * Math.PI) * 1.6;

    const R = 40; // 40m real turbine radius -> A = 5026 m²
    st.tsr = st.wind > 0.5 ? ((st.omega * 1.6 * R) / (st.wind * 3.2)) : 0;
    const availW = 0.5 * st.rho * (Math.PI * R * R) * Math.pow(st.wind, 3);
    st.powerMw = st.broken ? 0 : Math.min(8.5, (availW * st.cp * (st.load / 100)) / 1e6);
    st.emfV = st.broken ? 0 : Math.min(1400, st.omega * 380);
    st.stress = Math.min(1.5, Math.pow(st.omega / 6.2, 2));

    // Trigger Storm Overspeed Blade Shear!
    if (!st.broken && st.omega > 6.6) {
      st.broken = true;
      blades[0].arm.visible = false;
      shearedBlade.visible = true;
      st.sbPos.set(0.2, 5.2, 1.1);
      st.sbVel.set(5.5, 4.2, -2.5);
      S.cam.shake = 0.58;
      el('repairBtn').style.display = 'inline-block';
      for (let k = 0; k < 24; k++) {
        S.emitParticle(0, 3.55, 0.2, (Math.random()-0.5)*7, 1.5+Math.random()*5, (Math.random()-0.5)*7, 'spark');
      }
    }

    // Rotate rotor, gears & pitch blades visibly
    rotor.rotation.z -= st.omega * dt;
    gearBig.rotation.y += st.omega * 4.5 * dt;
    blades.forEach((b) => { b.pitchGroup.rotation.y = pitchRad; });

    // Tower harmonic wobble under storm load
    const sway = (st.stress > 0.55 && !st.broken) ? Math.sin(tAcc * 14) * (st.stress - 0.5) * 0.08 : 0;
    towerPivot.rotation.z = sway;
    towerPivot.rotation.x = -Math.min(0.06, st.wind * 0.0012 * capture);

    // Gearbox heat & generator glow
    const gHot = st.broken ? 0.95 : Math.max(0, Math.min(1, (st.stress - 0.55) / 0.6));
    gearMat.emissive.setRGB(gHot * 0.95, gHot * 0.22, 0);
    const pGlow = Math.min(0.8, st.powerMw / 4.5);
    genMat.emissive.setRGB(pGlow * 0.15, pGlow * 0.45, pGlow * 0.95);
    if ((st.broken || st.stress > 0.85) && Math.random() < 0.3) {
      S.emitParticle(0, 3.8, -0.3, (Math.random()-0.5)*0.8, 1.5, (Math.random()-0.5)*0.8, 'smoke');
    }

    // Animate flying sheared blade
    if (shearedBlade.visible) {
      st.sbVel.y -= 9.81 * dt;
      st.sbPos.addScaledVector(st.sbVel, dt);
      if (st.sbPos.y < -1.9) {
        st.sbPos.y = -1.9; st.sbVel.set(0, 0, 0);
      } else {
        shearedBlade.rotation.x += 5 * dt;
        shearedBlade.rotation.z += 7 * dt;
      }
      shearedBlade.position.copy(st.sbPos);
    }

    // Animate wind streamlines
    const wSpd = Math.max(1.5, st.wind * 0.55);
    winds.forEach((w) => {
      w.position.z -= wSpd * dt;
      if (w.position.z < -6) w.position.z = 6;
      w.scale.z = 0.6 + st.wind * 0.04;
    });
    wMat.opacity = Math.min(0.7, 0.12 + st.wind * 0.014);

    // HUD updates
    el('formulaVal').textContent = steps[st.step].val();
    const pct = Math.min(100, Math.round(st.stress * 100));
    el('turbFill').style.width = Math.max(6, pct) + '%';
    el('turbFill').style.background = st.broken ? '#FF3B30' : (st.stress > 0.78 ? '#FF9500' : '#5FDDB0');
    el('mwLbl').textContent = st.powerMw.toFixed(2) + ' MW · ' + st.rpm.toFixed(0) + ' RPM';

    const banner = el('alertBanner');
    if (st.broken) {
      banner.textContent = '⚠ BLADE SHEARED OFF: Storm overspeed exceeded rotor tensile limit!';
      banner.className = 'alert-banner show';
    } else if (st.stress > 0.78) {
      banner.textContent = '⚠ STORM OVERSPEED — Feather Blade Pitch (> 45°) or engage Brake!';
      banner.className = 'alert-banner warn show';
    } else {
      banner.className = 'alert-banner';
    }

    S.stepParticles(dt);
    S.stepCamera(dt);
    S.renderer.render(S.scene, S.camera);
  }
  requestAnimationFrame(animate);
} catch (e) { console.error(e); } })();
</script>
''',
  );
}
