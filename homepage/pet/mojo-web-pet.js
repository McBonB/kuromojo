/* KuroMojo Interactive 60fps Live Web Pet Controller (kurocat.cc parity)
 * Supports global 2.5D head/eye tracking, real physical keyboard typing on the 3D mechanical keyboard,
 * head/belly petting (^ ^), fast-typing fierce bursts, rapid-shake dizzy (@ @), drag scruff-lift (o),
 * Mayday blue-sea concert lightstick cheering, gamepad demo, instant 12-doll switching, and Floating Corner Dock!
 */
(function () {
  'use strict';

  var KR = window.KuroRenderer;
  var MR = window.MojoLiveRenderer;
  if (!KR || !MR) return;

  var canvas = document.getElementById('livePetCanvas');
  var homeMount = document.getElementById('petHomeMount');
  var floatMount = document.getElementById('petFloatMount');
  var canvasBox = document.getElementById('petCanvasBox');
  var floatDock = document.getElementById('floatingPetDock');
  var floatToggleBtn = document.getElementById('petFloatToggle');
  var dockBackBtn = document.getElementById('petDockBackBtn');
  var floatDockBtn = document.getElementById('floatDockBtn');
  var floatNextDollBtn = document.getElementById('floatNextDollBtn');
  var keyCounterEl = document.getElementById('petKeyCounter');
  if (!canvas) return;

  var ctx = canvas.getContext('2d');
  var LOGICAL_W = 360;
  var LOGICAL_H = 320;
  var isSmall = !!(window.matchMedia && window.matchMedia('(max-width: 819px)').matches);
  var RES = isSmall ? 2 : Math.min(3, Math.max(2, Math.ceil((window.devicePixelRatio || 1) * 1.5)));
  canvas.width = LOGICAL_W * RES;
  canvas.height = LOGICAL_H * RES;

  // Lightweight standard skin stub for KuroRenderer.triggerKeyTap / stepPhysicsExtras
  var standardStub = {
    renderStyle: 'standard',
    typingStyle: 'standard',
    shape: { build: 'standard', bodyWidth: 1, headScale: 1, armSpacing: 1, armRootY: 0, armLength: 1 }
  };

  var dollIds = MR.DOLL_IDS;
  var activeDollId = 'bubu-orange';
  var activeKbTheme = 'maydayBlueSea';
  var state = KR.createDefaultState();
  state.forceStarry = false;
  state.coverEyes = 0;
  state.shrimpUncoil = 0;
  state.skinSwap = null;

  var pressedCaps = new Map();
  var totalKeys = 0;
  var forcedPose = 'idle'; // 'idle' | 'typing' | 'petHead' | 'music' | 'fierce' | 'dizzy' | 'cover' | 'drag' | 'sleep' | 'gamepad'
  var autoTypeTimer = 0;
  var nextBlinkTime = 2.2;
  var nextEarTwitch = 2.8;
  var isUndocked = false;
  var yawnPhase = 0; // > 0 while playing the 1.35s open-mouth yawn right before lying down

  var live = {
    lastActivity: performance.now(),
    lastKeyTime: -10000,
    lastMouseClickTime: -10000,
    petHead: 0,
    petBody: 0,
    huntEnergy: 0,
    shakeEnergy: 0,
    pointerActive: false,
    yaw: 0,
    pitch: 0,
    gazeX: 0,
    gazeY: 0,
    prevClientX: null,
    prevClientY: null,
    prevMoveTime: 0,
    draggingCat: null,
    dragOffsetX: 0,
    dragOffsetY: 0,
    dockOffsetX: 0,
    dockOffsetY: 0
  };

  function clamp(v, lo, hi) { return v < lo ? lo : (v > hi ? hi : v); }

  var springVel = {};
  function spring(key, target, dt, stiffness, damping) {
    var v = springVel[key] || 0;
    var x = state[key] || 0;
    var h = dt * 0.5;
    for (var n = 0; n < 2; n++) {
      v += (stiffness * (target - x) - damping * v) * h;
      x += v * h;
    }
    springVel[key] = v;
    state[key] = x;
  }

  // Demo gamepad beat
  var demoPad = { t: 0, keys: 0, next: 0, release: 0, layout: 0 };
  var DEMO_KEYS = [0, 1, 2, 3, 0, 1, 2, 3];
  function demoGamepadInput(dt) {
    demoPad.t += dt;
    if (demoPad.t >= demoPad.next) {
      var key = DEMO_KEYS[Math.floor(Math.random() * DEMO_KEYS.length)];
      demoPad.keys = 1 << key;
      demoPad.release = demoPad.t + 0.14 + Math.random() * 0.08;
      demoPad.next = demoPad.t + 0.24 + Math.random() * 0.28;
    }
    if (demoPad.t >= demoPad.release) demoPad.keys = 0;
    return {
      keys: demoPad.keys,
      x: Math.sin(demoPad.t * 1.9) * 0.9,
      y: Math.sin(demoPad.t * 2.5 + 1) * 0.5,
      lt: 0,
      rt: 0
    };
  }

  function emit(name, detail) {
    try { window.dispatchEvent(new CustomEvent(name, { detail: detail })); } catch (err) { /* noop */ }
  }

  function updateKeyCounter() {
    if (keyCounterEl) keyCounterEl.textContent = 'KEYS ' + totalKeys;
    emit('mojo:keys', { total: totalKeys });
  }

  function applyPose(pose) {
    var next = pose || 'idle';
    if (next === 'gamepad' && forcedPose !== 'gamepad') {
      demoPad.layout = 1;
      demoPad.t = 0; demoPad.next = 0.25; demoPad.keys = 0;
    }
    if (next === 'sleep' && forcedPose !== 'sleep') {
      yawnPhase = 1.35; // play cute open-mouth yawn with pink tongue before curling down!
    } else if (next !== 'sleep') {
      yawnPhase = 0;
    }
    forcedPose = next;
    state.forceStarry = (forcedPose === 'music');
    document.querySelectorAll('[data-pet-pose]').forEach(function (btn) {
      var on = btn.getAttribute('data-pet-pose') === forcedPose;
      btn.classList.toggle('active', on);
      btn.setAttribute('aria-pressed', on ? 'true' : 'false');
    });
    live.lastActivity = performance.now();
    emit('mojo:pose', { pose: forcedPose });
  }

  function togglePose(pose) {
    applyPose(forcedPose === pose ? 'idle' : pose);
  }

  function selectDoll(id, skipSwapAnim) {
    if (!MR.DOLL_PALETTES[id]) return;
    var prevId = activeDollId;
    activeDollId = id;
    if (!skipSwapAnim && prevId && prevId !== id) {
      state.skinSwap = { fromId: prevId, elapsed: 0 };
    }
    state.earTwitch = (Math.random() < 0.5 ? -1 : 1) * 1.8;
    live.lastActivity = performance.now();
    document.querySelectorAll('[data-doll-id]').forEach(function (btn) {
      var on = btn.getAttribute('data-doll-id') === id;
      btn.classList.toggle('active', on);
    });
    var meta = MR.DOLL_PALETTES[id];
    emit('mojo:doll', { id: id, zh: meta.zh, en: meta.en, no: meta.no });
  }

  function setUndocked(undock) {
    isUndocked = !!undock;
    if (isUndocked && floatMount && floatDock && canvasBox) {
      floatMount.appendChild(canvas);
      canvasBox.classList.add('is-undocked');
      floatDock.classList.add('active');
      if (floatToggleBtn) {
        floatToggleBtn.classList.add('active');
        floatToggleBtn.setAttribute('aria-pressed', 'true');
      }
    } else if (homeMount && floatDock && canvasBox) {
      homeMount.appendChild(canvas);
      canvasBox.classList.remove('is-undocked');
      floatDock.classList.remove('active');
      floatDock.style.transform = '';
      live.dockOffsetX = 0;
      live.dockOffsetY = 0;
      if (floatToggleBtn) {
        floatToggleBtn.classList.remove('active');
        floatToggleBtn.setAttribute('aria-pressed', 'false');
      }
    }
    emit('mojo:undock', { undocked: isUndocked });
  }

  // Bind controls
  document.querySelectorAll('[data-pet-pose]').forEach(function (btn) {
    btn.addEventListener('click', function () {
      togglePose(btn.getAttribute('data-pet-pose'));
    });
  });
  if (floatToggleBtn) floatToggleBtn.addEventListener('click', function () { setUndocked(!isUndocked); });
  if (dockBackBtn) dockBackBtn.addEventListener('click', function () { setUndocked(false); });
  if (floatDockBtn) floatDockBtn.addEventListener('click', function () { setUndocked(false); });
  if (floatNextDollBtn) {
    floatNextDollBtn.addEventListener('click', function () {
      var idx = dollIds.indexOf(activeDollId);
      selectDoll(dollIds[(idx + 1) % dollIds.length]);
    });
  }

  function clientToCanvasPos(clientX, clientY) {
    var rect = canvas.getBoundingClientRect();
    if (!rect.width || !rect.height) return { x: 180, y: 160 };
    return {
      x: ((clientX - rect.left) / rect.width) * LOGICAL_W,
      y: ((clientY - rect.top) / rect.height) * LOGICAL_H
    };
  }

  // Global pointer tracking (2.5D head turn + gaze + shake dizzy + head petting + scruff drag!)
  window.addEventListener('pointermove', function (e) {
    if (e.pointerType === 'touch' && !live.draggingCat) return;
    var now = performance.now();
    var rect = canvas.getBoundingClientRect();
    if (rect.width > 0 && rect.height > 0) {
      var cx = rect.left + rect.width * 0.5;
      var cy = rect.top + rect.height * 0.44;
      var nx = clamp((e.clientX - cx) / Math.max(220, window.innerWidth * 0.40), -1, 1);
      var ny = clamp((e.clientY - cy) / Math.max(180, window.innerHeight * 0.40), -1, 1);
      live.pointerActive = true;
      live.yaw = nx;
      live.pitch = ny * 0.85;
      live.gazeX = nx;
      live.gazeY = ny;

      if (live.prevClientX !== null && now - live.prevMoveTime < 120) {
        var dist = Math.hypot(e.clientX - live.prevClientX, e.clientY - live.prevClientY);
        var dtSec = Math.max(0.008, (now - live.prevMoveTime) / 1000);
        var speed = dist / dtSec;
        if (speed > 650) {
          live.huntEnergy = clamp(live.huntEnergy + (speed - 550) / 2600, 0, 1);
          live.lastActivity = now;
        }
        if (speed > 1050) {
          live.shakeEnergy = clamp(live.shakeEnergy + (speed - 850) / 2200, 0, 1);
          live.lastActivity = now;
        }
      }
      live.prevClientX = e.clientX;
      live.prevClientY = e.clientY;
      live.prevMoveTime = now;
    }

    if (live.draggingCat && e.pointerId === live.draggingCat.pointerId) {
      var dx = e.clientX - live.draggingCat.startX;
      var dy = e.clientY - live.draggingCat.startY;
      if (!live.draggingCat.engaged && Math.hypot(dx, dy) > 6) {
        live.draggingCat.engaged = true;
        canvas.classList.add('is-dragging');
        if (forcedPose !== 'idle' && forcedPose !== 'music') applyPose('idle');
      }
      if (live.draggingCat.engaged) {
        live.lastActivity = now;
        if (isUndocked && floatDock) {
          live.dockOffsetX = live.draggingCat.baseDockX + dx;
          live.dockOffsetY = live.draggingCat.baseDockY + dy;
          floatDock.style.transform = 'translate3d(' + live.dockOffsetX.toFixed(1) + 'px,' + live.dockOffsetY.toFixed(1) + 'px,0)';
        } else {
          live.dragOffsetX = clamp(dx * 0.35, -34, 34);
          live.dragOffsetY = clamp(dy * 0.35, -24, 20);
        }
        var vx = clamp(-(e.clientX - live.draggingCat.lastX) * 0.065, -0.95, 0.95);
        var vy = clamp(-(e.clientY - live.draggingCat.lastY) * 0.055, -0.78, 0.78);
        state.dragSwingTarget = clamp((state.dragSwingTarget || 0) * 0.65 + vx * 0.65, -0.95, 0.95);
        state.dragSwingYTarget = clamp((state.dragSwingYTarget || 0) * 0.65 + vy * 0.65, -0.78, 0.78);
        live.draggingCat.lastX = e.clientX;
        live.draggingCat.lastY = e.clientY;
      }
      return;
    }

    if (e.target === canvas && live.shakeEnergy < 0.35 && (state.dizzyIntensity || 0) < 0.20) {
      var pos = clientToCanvasPos(e.clientX, e.clientY);
      var hit = MR.hitTest(pos, state);
      if (hit === 'head') {
        live.petHead = Math.min(1, live.petHead + 0.14);
        live.lastActivity = now;
      } else if (hit === 'body') {
        live.petBody = Math.min(1, live.petBody + 0.10);
        live.lastActivity = now;
      }
    }
  }, { passive: true });

  var touchTap = null;
  canvas.addEventListener('pointerdown', function (e) {
    var now = performance.now();
    live.lastActivity = now;
    var pos = clientToCanvasPos(e.clientX, e.clientY);
    var hit = MR.hitTest(pos, state);
    if (e.pointerType === 'touch') {
      touchTap = { pointerId: e.pointerId, startX: e.clientX, startY: e.clientY, startT: now, hit: hit, pos: pos };
      return;
    }
    if (hit === 'head' || hit === 'body') {
      canvas.setPointerCapture(e.pointerId);
      live.draggingCat = {
        pointerId: e.pointerId,
        startX: e.clientX, startY: e.clientY,
        lastX: e.clientX, lastY: e.clientY,
        baseDockX: live.dockOffsetX, baseDockY: live.dockOffsetY,
        hit: hit, engaged: false
      };
      return;
    }
    if (pos.x < 108 && pos.y > 215) {
      if (forcedPose !== 'idle' && forcedPose !== 'music') applyPose('idle');
      live.lastMouseClickTime = now;
      KR.triggerMouseClick(state, standardStub, e.button === 2);
      totalKeys += 1; updateKeyCounter();
    } else if (pos.y > 205) {
      if (forcedPose !== 'idle' && forcedPose !== 'music') applyPose('idle');
      var cap = KR.findNearestKeycap(pos, standardStub);
      live.lastKeyTime = now;
      KR.triggerKeyTap(state, standardStub, cap);
      totalKeys += 1; updateKeyCounter();
    }
  });

  function endDrag(e) {
    if (touchTap && e.pointerId === touchTap.pointerId) {
      var tap = touchTap; touchTap = null;
      if (e.type === 'pointerup') {
        var moved = Math.hypot(e.clientX - tap.startX, e.clientY - tap.startY);
        if (moved < 12 && (performance.now() - tap.startT) < 400) {
          var now = performance.now(); live.lastActivity = now;
          if (tap.hit === 'head') live.petHead = 1.0;
          else if (tap.hit === 'body') live.petBody = 0.9;
          else if (tap.pos.x < 108 && tap.pos.y > 215) {
            live.lastMouseClickTime = now;
            KR.triggerMouseClick(state, standardStub, false);
            totalKeys += 1; updateKeyCounter();
          } else if (tap.pos.y > 205) {
            live.lastKeyTime = now;
            KR.triggerKeyTap(state, standardStub, KR.findNearestKeycap(tap.pos, standardStub));
            totalKeys += 1; updateKeyCounter();
          }
        }
      }
      return;
    }
    if (!live.draggingCat || e.pointerId !== live.draggingCat.pointerId) return;
    var wasEngaged = live.draggingCat.engaged;
    var hit = live.draggingCat.hit;
    live.draggingCat = null;
    canvas.classList.remove('is-dragging');
    if (!wasEngaged) {
      if (hit === 'head') live.petHead = 1.0;
      else live.petBody = 0.9;
      emit('mojo:pet', { hit: hit });
    }
  }
  canvas.addEventListener('pointerup', endDrag);
  canvas.addEventListener('pointercancel', endDrag);

  // Real physical keyboard listening anywhere on the webpage!
  window.addEventListener('keydown', function (e) {
    var tag = (e.target && e.target.tagName) ? e.target.tagName.toLowerCase() : '';
    if (tag === 'input' || tag === 'textarea' || (e.target && e.target.isContentEditable)) return;
    if (e.metaKey || e.ctrlKey || e.altKey) return;
    var now = performance.now();
    live.lastActivity = now;
    live.lastKeyTime = now;
    if (forcedPose !== 'idle' && forcedPose !== 'typing' && forcedPose !== 'music' && forcedPose !== 'fierce') {
      applyPose('idle');
    }
    var cap = KR.mapKeyboardEventToCap(e);
    if (!e.repeat) {
      pressedCaps.set(e.code || e.key, cap);
      KR.triggerKeyTap(state, standardStub, cap);
      totalKeys += 1;
      updateKeyCounter();
    }
  });
  window.addEventListener('keyup', function (e) { pressedCaps.delete(e.code || e.key); });
  window.addEventListener('blur', function () { pressedCaps.clear(); });

  // Main 60fps Animation Loop
  var lastFrameMs = performance.now();
  var canvasOnScreen = true;
  if ('IntersectionObserver' in window) {
    new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) { canvasOnScreen = entry.isIntersecting; });
    }, { rootMargin: '120px' }).observe(canvas);
  }

  function tick(nowMs) {
    var dt = Math.min(0.05, Math.max(0.001, (nowMs - lastFrameMs) / 1000));
    lastFrameMs = nowMs;

    if (!document.hidden && (isUndocked || canvasOnScreen)) {
      state.time += dt;
      if (state.skinSwap) {
        state.skinSwap.elapsed += dt;
        if (state.skinSwap.elapsed >= 0.96) state.skinSwap = null;
      }

      var isPointerDragging = !!(live.draggingCat && live.draggingCat.engaged);
      var isDraggingNow = isPointerDragging || forcedPose === 'drag';

      if (!isUndocked) {
        if (isPointerDragging) {
          canvas.style.transform = 'translate3d(' + live.dragOffsetX.toFixed(1) + 'px,' + live.dragOffsetY.toFixed(1) + 'px,0)';
        } else if (Math.abs(live.dragOffsetX) > 0.3 || Math.abs(live.dragOffsetY) > 0.3) {
          var sk = Math.min(1, dt * 13);
          live.dragOffsetX += (0 - live.dragOffsetX) * sk;
          live.dragOffsetY += (0 - live.dragOffsetY) * sk;
          canvas.style.transform = 'translate3d(' + live.dragOffsetX.toFixed(1) + 'px,' + live.dragOffsetY.toFixed(1) + 'px,0)';
        } else if (canvas.style.transform) {
          live.dragOffsetX = 0; live.dragOffsetY = 0; canvas.style.transform = '';
        }
      } else if (canvas.style.transform) {
        canvas.style.transform = '';
      }

      live.petHead = Math.max(0, live.petHead - dt * 0.55);
      live.petBody = Math.max(0, live.petBody - dt * 0.55);
      live.huntEnergy = Math.max(0, live.huntEnergy - dt * 0.72);
      live.shakeEnergy = Math.max(0, live.shakeEnergy - dt * 0.85);

      var heldCaps = Array.from(pressedCaps.values());
      for (var i = 0; i < heldCaps.length; i++) state.keyGlow[heldCaps[i].id] = 1.0;
      var glowKeys = Object.keys(state.keyGlow);
      for (var g = 0; g < glowKeys.length; g++) {
        var gk = glowKeys[g];
        var stillHeld = heldCaps.some(function (c) { return c.id === gk; });
        if (!stillHeld) {
          state.keyGlow[gk] = Math.max(0, state.keyGlow[gk] - dt * 3.8);
          if (state.keyGlow[gk] <= 0.01) delete state.keyGlow[gk];
        }
      }

      if (state.time >= nextEarTwitch) {
        state.earTwitch = (Math.random() < 0.5 ? -1 : 1) * 1.6;
        nextEarTwitch = state.time + 2.4 + Math.random() * 4.0;
      }

      var idleSec = (nowMs - live.lastActivity) / 1000;
      var isSleeping = !isDraggingNow && heldCaps.length === 0 && forcedPose === 'idle' && idleSec > 24;
      if (isSleeping && idleSec < 25.4 && yawnPhase <= 0 && (state.sleepiness || 0) < 0.25) {
        yawnPhase = 1.35;
      }
      if (yawnPhase > 0) yawnPhase = Math.max(0, yawnPhase - dt);
      var curYawn = yawnPhase > 0 ? Math.sin(clamp((1.35 - yawnPhase) / 1.35, 0, 1) * Math.PI) : 0;

      if (!isSleeping && forcedPose !== 'sleep' && live.petHead < 0.35) {
        if (state.time >= nextBlinkTime) {
          var el = state.time - nextBlinkTime;
          if (el < 0.08) state.blinkProgress = el / 0.08;
          else if (el < 0.17) state.blinkProgress = 1 - (el - 0.08) / 0.09;
          else {
            state.blinkProgress = 0;
            nextBlinkTime = state.time + 2.4 + Math.random() * 2.4;
          }
        }
      } else {
        state.blinkProgress += (0 - state.blinkProgress) * Math.min(1, dt * 10);
      }

      var tYaw = live.pointerActive ? live.yaw : Math.sin(state.time * 0.8) * 0.16;
      var tPitch = live.pointerActive ? live.pitch : 0;
      var tHunt = 0, tPetH = 0, tPetB = 0, tSleep = 0, tEarFold = 0, tSquash = 1, tHeadY = 0, tCover = 0;
      var effectivePose = 'idle';

      if (isDraggingNow) {
        effectivePose = 'drag';
        tYaw = 0; tPitch = 0;
        state.leftPawActive = false; state.rightPawActive = false;
      } else if (forcedPose === 'petHead') {
        effectivePose = 'petHead';
        tPetH = 1; tEarFold = 0.72; tSquash = 0.94; tHeadY = 3;
        state.leftPawActive = false; state.rightPawActive = false;
      } else if (forcedPose === 'cover') {
        effectivePose = 'cover';
        tCover = 1; tYaw = 0; tPitch = 0.16; tEarFold = 0.52; tSquash = 0.96; tHeadY = 2;
        state.leftPawActive = false; state.rightPawActive = false;
      } else if (forcedPose === 'gamepad') {
        KR.stepGamepad(state, demoGamepadInput(dt), demoPad.layout || 1, dt);
        tYaw = (state.gamepad.x || 0) * 0.36;
        tPitch = 0.22 + (state.gamepad.y || 0) * 0.20;
      } else if (forcedPose === 'dizzy') {
        effectivePose = 'dizzy';
        tYaw = 0; tPitch = 0.15; tEarFold = 0.45;
        state.leftPawActive = false; state.rightPawActive = false;
      } else if (forcedPose === 'sleep') {
        effectivePose = curYawn > 0.08 ? 'idle' : 'sleep';
        tSleep = curYawn > 0.08 ? 0.55 : 1;
        tPitch = curYawn > 0.08 ? -0.10 : 0.35;
        tHeadY = curYawn > 0.08 ? 1 : 6;
        tEarFold = 0.35;
        state.leftPawActive = false; state.rightPawActive = false;
      } else if (forcedPose === 'fierce') {
        effectivePose = 'anger';
        autoTypeTimer += dt;
        if (autoTypeTimer > 0.105) {
          autoTypeTimer = 0;
          KR.triggerKeyTap(state, standardStub);
          totalKeys += 1; updateKeyCounter();
        }
        tPitch = 0.28; tSquash = 0.95; tEarFold = 0.35;
      } else if (forcedPose === 'typing') {
        effectivePose = 'typing';
        autoTypeTimer += dt;
        if (autoTypeTimer > 0.19) {
          autoTypeTimer = 0;
          KR.triggerKeyTap(state, standardStub);
          totalKeys += 1; updateKeyCounter();
        }
        tPitch = 0.24;
      } else {
        var recentKey = heldCaps.length > 0 || (nowMs - live.lastKeyTime < 220);
        var recentMouse = nowMs - live.lastMouseClickTime < 340;
        if (recentKey) {
          effectivePose = 'typing';
          tPitch = Math.max(tPitch, 0.22);
          tSquash = 0.97;
        }
        if (!recentKey && !recentMouse) {
          state.leftPawActive = false; state.rightPawActive = false;
        } else if (recentMouse && !recentKey) {
          state.rightPawActive = false;
        }
        if (live.petHead > 0.08) {
          tPetH = live.petHead; tEarFold = Math.max(tEarFold, live.petHead * 0.72);
          tSquash = Math.min(tSquash, 1 - live.petHead * 0.05); tHeadY = Math.max(tHeadY, live.petHead * 3);
        }
        if (live.petBody > 0.08) {
          tPetB = live.petBody; tEarFold = Math.max(tEarFold, live.petBody * 0.45);
          tSquash = Math.min(tSquash, 1 - live.petBody * 0.04);
        }
        if (live.huntEnergy > 0.12 && live.petHead < 0.25) {
          tHunt = live.huntEnergy;
          tSquash = Math.min(tSquash, 1 - live.huntEnergy * 0.08);
          tHeadY = Math.max(tHeadY, live.huntEnergy * 5);
          tEarFold = Math.max(tEarFold, live.huntEnergy * 0.38);
        }
        if (isSleeping) {
          tSleep = curYawn > 0.08 ? 0.55 : Math.min(1, (idleSec - 24) / 3.0);
          tPitch = curYawn > 0.08 ? -0.08 : 0.35 * tSleep;
          tHeadY = curYawn > 0.08 ? 1 : 6 * tSleep;
          tEarFold = 0.32 * tSleep;
        }
      }

      if (forcedPose !== 'gamepad' && state.gamepad && state.gamepad.layout) {
        KR.stepGamepad(state, {}, 0, dt);
      }

      // Music / Mayday Blue-Sea Concert Lightstick cheering!
      var wantMusic = forcedPose === 'music' ? 1 : 0;
      var mi = state.musicIntensity || 0;
      mi += (wantMusic - mi) * Math.min(1, dt * (wantMusic > mi ? 7.5 : 3.2));
      state.musicIntensity = (mi < 0.002 && !wantMusic) ? 0 : mi;
      if (state.musicIntensity > 0.005) state.musicPhase = ((state.musicPhase || 0) + dt * 5.86) % 6283.18;
      var rhythm = state.musicIntensity * (1 - Math.min(1, (state.sleepiness || 0) * 1.1));
      var musicNod = Math.abs(Math.sin(state.musicPhase || 0)) * 0.14 * rhythm;
      var musicSway = Math.sin((state.musicPhase || 0) * 0.5) * 0.068 * rhythm;

      state.huntLocked = true;
      state.shakeHunt = live.shakeEnergy;
      // Make rapid mouse shaking trigger dizzy smoothly (~1.8s of vigorous shaking)
      if (!isDraggingNow && live.shakeEnergy > 0.42 && (state._dizzyTimer || 0) <= 0) {
        state._fastMouseDuration = (state._fastMouseDuration || 0) + dt * 1.1;
      }
      var k = Math.min(1, dt * 9);
      var lerp = function (a, b) { return a + (b - a) * k; };
      spring('headYaw', clamp(tYaw, -1, 1), dt, 105, 15.5);
      spring('headPitch', clamp(tPitch + musicNod, -1, 1), dt, 105, 15.5);
      spring('bodyTilt', tYaw * 0.04, dt, 90, 14);
      spring('headTilt', (state.bodyTilt || 0) * 0.45 + (state.headYaw || 0) * 0.12 + musicSway, dt, 130, 16);
      spring('eyeGazeX', (live.pointerActive ? live.gazeX : tYaw) * 0.88, dt, 220, 21);
      spring('eyeGazeY', (live.pointerActive ? live.gazeY : tPitch) * 0.85, dt, 220, 21);
      state.petHead = lerp(state.petHead || 0, tPetH);
      state.petBody = lerp(state.petBody || 0, tPetB);
      state.huntIntensity = lerp(state.huntIntensity || 0, tHunt);
      state.coverEyes = lerp(state.coverEyes || 0, tCover);
      state.sleepiness = lerp(state.sleepiness || 0, tSleep);
      state.earFold = lerp(state.earFold || 0, tEarFold);
      state.earTwitch = lerp(state.earTwitch || 0, 0);
      state.bodySquash = lerp(state.bodySquash || 1, tSquash);
      state.headOffsetY = lerp(state.headOffsetY || 0, tHeadY);

      KR.stepPhysicsExtras(state, standardStub, effectivePose, dt);
      // Smooth slow roll onto the keyboard (matches desktop slow tumble!)
      var dzTarget = state.dizzyIntensity || 0;
      var dzCur = state.dizzyVisual || 0;
      var dzRate = dzTarget > dzCur ? 1.45 : 2.4;
      state.dizzyVisual = dzCur + (dzTarget - dzCur) * Math.min(1, dt * dzRate);
      // Smooth 60fps uncoiling spine for Golden Shrimp tail typing (fast uncoil, elastic recoil!)
      var isShrimpTyping = activeDollId === 'golden-shrimp'
        && (effectivePose === 'typing' || effectivePose === 'anger' || state.leftPawActive || state.rightPawActive)
        && (state.coverEyes || 0) < 0.05 && (state.dizzyIntensity || 0) < 0.35;
      var suTarget = isShrimpTyping ? 1 : 0;
      var suCur = state.shrimpUncoil || 0;
      var suRate = suTarget > suCur ? 22.0 : 11.0;
      state.shrimpUncoil = suCur + (suTarget - suCur) * Math.min(1, dt * suRate);
      if (state.shrimpUncoil < 0.002 && suTarget === 0) state.shrimpUncoil = 0;
      // Restore animated open-mouth yawn right after stepPhysicsExtras (upstream zeroes yawnAmount)
      state.yawnAmount = curYawn;
      if (forcedPose === 'fierce') {
        state.angerIntensity = Math.min(1, (state.angerIntensity || 0) + dt * 6);
      }

      if (KR.holdsGamepad && KR.holdsGamepad(state)) {
        var sx = KR.SEAT_ANCHOR.x + (state.bodyShiftX || 0);
        var gpLiftL = (state.gamepad.leftLift || 0) * 3.5;
        var gpLiftR = (state.gamepad.rightLift || 0) * 3.5;
        state.leftPaw = { x: sx - 41, y: 235 + (state.gamepad.y || 0) * 2.5 - gpLiftL };
        state.rightPaw = { x: sx + 41, y: 235 - gpLiftR };
        state.leftPawActive = true; state.rightPawActive = true;
      }
      if (!state.leftPawActive) {
        state.leftPaw.x = lerp(state.leftPaw.x, KR.LEFT_PAW_REST.x);
        state.leftPaw.y = lerp(state.leftPaw.y, KR.LEFT_PAW_REST.y);
      }
      if (!state.rightPawActive) {
        state.rightPaw.x = lerp(state.rightPaw.x, KR.RIGHT_PAW_REST.x);
        state.rightPaw.y = lerp(state.rightPaw.y, KR.RIGHT_PAW_REST.y);
      }

      MR.drawScene(ctx, activeDollId, state, { kbTheme: activeKbTheme });
    }

    window.requestAnimationFrame(tick);
  }

  // Render frame 1 immediately so headless screenshots & initial paint are never blank!
  MR.drawScene(ctx, activeDollId, state, { kbTheme: activeKbTheme });

  window.MojoWebPet = {
    canvas: canvas,
    selectDoll: selectDoll,
    getDollId: function () { return activeDollId; },
    setPose: applyPose,
    togglePose: togglePose,
    getPose: function () { return forcedPose; },
    setKbTheme: function (name) { activeKbTheme = name || 'maydayBlueSea'; },
    setUndocked: setUndocked,
    isUndocked: function () { return isUndocked; },
    getKeyCount: function () { return totalKeys; },
    tapKey: function () {
      KR.triggerKeyTap(state, standardStub);
      totalKeys += 1; updateKeyCounter();
    }
  };
  emit('mojo:ready', { id: activeDollId });
  window.requestAnimationFrame(tick);
})();
