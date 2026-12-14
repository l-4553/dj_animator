// DJ Animator landing page: the intro curtain, a beat clock, scroll-driven stages and tap reactions.
(() => {
  "use strict";
  const BPM = 124;
  const ASPECT = 16 / 9;
  const reduceMotion = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const startTime = performance.now();
  const beatNow = () => ((performance.now() - startTime) / 1000) * (BPM / 60);

  // ---------- Stages ----------
  const acts = [...document.querySelectorAll(".act")].map((section) => {
    const stage = section.querySelector(".stage");
    const frame = section.querySelector(".frame");
    const scenes = section.dataset.scenes.split(",").map((entry, index) => {
      const [id, title, focus] = entry.split(":");
      const data = window.SCENES[id];
      const el = document.createElement("div");
      el.className = "scene" + (index === 0 ? " is-on" : "");
      const bg = document.createElement("img");
      bg.className = "bg";
      bg.src = `scenes/${id}/${data.bg}`;
      bg.alt = "";
      bg.decoding = "async";
      if (index > 0 || section !== document.querySelector(".act")) bg.loading = "lazy";
      el.append(bg);
      const actors = data.crew.map((c, i) => {
        const button = document.createElement("button");
        button.className = "actor";
        button.type = "button";
        button.tabIndex = -1;
        button.setAttribute("aria-label", "Make this character jump");
        Object.assign(button.style, {
          left: `${c.x * 100}%`, top: `${c.y * 100}%`, width: `${c.w * 100}%`, height: `${c.h * 100}%`,
        });
        const img = document.createElement("img");
        img.src = `scenes/${id}/${c.src}`;
        img.alt = "";
        img.decoding = "async";
        button.append(img);
        el.append(button);
        // Alternate on- and off-beat dancers, each with a little bounce of its own.
        return { button, img, flip: c.flip, phase: i % 2 ? 0.5 : 0, amp: 4 + ((i * 7) % 5) };
      });
      frame.append(el);
      return { id, title, focus: parseFloat(focus), el, actors };
    });
    return {
      section, stage, frame, scenes,
      words: section.dataset.words.split(","),
      label: section.querySelector(".label-scene"),
      beats: [...section.querySelectorAll(".beats i")],
      current: 0, progress: 0, visible: false,
      size: { w: 0, h: 0, x: 0, y: 0 },
    };
  });
  const firstAct = acts[0];
  const hero = document.querySelector(".hero");
  const hint = document.querySelector(".hint");

  // The frame covers the stage like the app's output; on narrow screens it pans across the scene with scrolling.
  function layout() {
    const vw = innerWidth, vh = innerHeight;
    for (const act of acts) {
      let w, h;
      if (vw / vh > ASPECT) { w = vw; h = vw / ASPECT; } else { h = vh; w = vh * ASPECT; }
      act.size = { w, h, vw, vh };
      act.frame.style.width = `${w}px`;
      act.frame.style.height = `${h}px`;
    }
  }

  function scroll() {
    const vh = innerHeight;
    for (const act of acts) {
      const r = act.section.getBoundingClientRect();
      act.visible = r.bottom > 0 && r.top < vh;
      const span = Math.max(1, r.height - vh);
      act.progress = Math.min(1, Math.max(0, -r.top / span));
      const next = act.progress < 0.5 ? 0 : 1;
      if (next !== act.current) {
        act.scenes[act.current].el.classList.remove("is-on");
        act.scenes[next].el.classList.add("is-on");
        act.current = next;
        act.label.textContent = act.scenes[next].title;
      }
    }
    const heroAway = Math.min(1, Math.max(0, firstAct.progress / 0.12));
    hero.style.opacity = String(1 - heroAway);
    hero.style.transform = `translateY(${-heroAway * 30}px)`;
  }

  // ---------- Beat loop: dancers bob, the beat lights blink, the camera pumps and drifts ----------
  function frameLoop() {
    const beat = beatNow();
    const inBar = Math.floor(beat) % 4;
    const pump = reduceMotion ? 0 : Math.exp(-(beat % 1) * 6);
    for (const act of acts) {
      if (!act.visible) continue;
      act.beats.forEach((dot, i) => dot.classList.toggle("is-on", i === inBar));
      const { w, h, vw, vh } = act.size;
      const scene = act.scenes[act.current];
      // Slow camera: a gentle push-in over the act and a pan around the scene's crowd.
      const p = act.progress;
      const zoom = reduceMotion ? 1 : 1 + 0.07 * p + 0.006 * pump;
      const sweep = reduceMotion ? 0 : (p % 0.5) * 2 - 0.5; // -0.5…0.5 within each scene
      const narrow = vw / vh < ASPECT;
      const focusX = scene.focus + sweep * (narrow ? 0.3 : 0.04);
      let x = vw / 2 - focusX * w;
      x = Math.min(0, Math.max(vw - w, x));
      const y = (vh - h) * 0.7;
      act.frame.style.transform = `translate3d(${x}px, ${y}px, 0) scale(${zoom})`;
      if (reduceMotion) continue;
      for (const a of scene.actors) {
        const t = (beat + a.phase) % 1;
        const lift = Math.abs(Math.sin(Math.PI * t)) * a.amp;
        const squash = 1 - 0.04 * Math.exp(-t * 8);
        a.img.style.transform = `translateY(${-lift}%) scale(${a.flip ? -1 : 1}, ${squash})`;
      }
    }
    requestAnimationFrame(frameLoop);
  }

  // Flips without the beat loop (reduced motion).
  if (reduceMotion) {
    for (const act of acts) for (const s of act.scenes) for (const a of s.actors) if (a.flip) a.img.style.transform = "scaleX(-1)";
  }

  // ---------- Reactions ----------
  function jump(actor, delay = 0) {
    if (actor.button.dataset.jumping) return;
    actor.button.dataset.jumping = "1";
    const spin = !reduceMotion && Math.random() < 0.35;
    const keyframes = reduceMotion
      ? [{ transform: "translateY(0)" }, { transform: "translateY(-25%)" }, { transform: "translateY(0)" }]
      : [
          { transform: "translateY(0) rotate(0)" },
          { transform: `translateY(-70%) rotate(${spin ? 180 : 0}deg)`, offset: 0.45 },
          { transform: `translateY(-70%) rotate(${spin ? 270 : 0}deg)`, offset: 0.55 },
          { transform: `translateY(0) rotate(${spin ? 360 : 0}deg)` },
        ];
    const anim = actor.button.animate(keyframes, { duration: 700, delay, easing: "cubic-bezier(0.3, 0.7, 0.4, 1)" });
    anim.onfinish = () => delete actor.button.dataset.jumping;
  }

  function everybodyJump(act) {
    act.scenes[act.current].actors.forEach((a, i) => jump(a, (i % 5) * 50));
  }

  function burst(act, clientX, clientY) {
    const r = act.stage.getBoundingClientRect();
    const word = document.createElement("p");
    word.className = "burst";
    word.textContent = act.words[Math.floor(Math.random() * act.words.length)];
    word.style.left = `${clientX - r.left}px`;
    word.style.top = `${clientY - r.top}px`;
    act.stage.append(word);
    const tilt = (Math.random() - 0.5) * 18;
    word.animate(
      [
        { transform: `scale(0.2) rotate(${tilt}deg)`, opacity: 0 },
        { transform: `scale(1.15) rotate(${tilt}deg)`, opacity: 1, offset: 0.25 },
        { transform: `scale(1) rotate(${tilt}deg)`, opacity: 1, offset: 0.7 },
        { transform: `scale(1.05) translateY(-20px) rotate(${tilt}deg)`, opacity: 0 },
      ],
      { duration: reduceMotion ? 900 : 1100, easing: "ease-out" }
    ).onfinish = () => word.remove();
    if (!reduceMotion) fireworks(clientX, clientY);
  }

  for (const act of acts) {
    act.stage.addEventListener("click", (e) => {
      if (e.target.closest(".label, .hero, .hint")) return;
      hint?.classList.add("is-done");
      const button = e.target.closest(".actor");
      const scene = act.scenes[act.current];
      const actor = button && scene.actors.find((a) => a.button === button);
      if (actor) jump(actor); else burst(act, e.clientX, e.clientY);
    });
    act.section.querySelector(".jump-all").addEventListener("click", () => everybodyJump(act));
  }
  addEventListener("keydown", (e) => {
    if (e.key.toLowerCase() !== "j" || e.metaKey || e.ctrlKey || e.altKey) return;
    const act = acts.find((a) => a.visible);
    if (act) everybodyJump(act);
  });

  // ---------- Fireworks (one canvas over the page) ----------
  const canvas = document.getElementById("sparks");
  const ctx = canvas.getContext("2d");
  const sparks = [];
  const colors = ["#ffc81f", "#ff4f7b", "#4fe3ff", "#fff4dc", "#ff8a1f"];
  function fireworks(x, y) {
    const color = colors[Math.floor(Math.random() * colors.length)];
    for (let i = 0; i < 36; i++) {
      const a = (i / 36) * Math.PI * 2, speed = 3 + Math.random() * 4;
      sparks.push({ x, y, vx: Math.cos(a) * speed, vy: Math.sin(a) * speed, life: 1, color: Math.random() < 0.3 ? "#fff4dc" : color });
    }
    if (sparks.length === 36) requestAnimationFrame(drawSparks);
  }
  function drawSparks() {
    const dpr = devicePixelRatio || 1;
    if (canvas.width !== innerWidth * dpr) { canvas.width = innerWidth * dpr; canvas.height = innerHeight * dpr; }
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, innerWidth, innerHeight);
    for (let i = sparks.length - 1; i >= 0; i--) {
      const s = sparks[i];
      s.x += s.vx; s.y += s.vy; s.vy += 0.12; s.vx *= 0.97; s.life -= 0.02;
      if (s.life <= 0) { sparks.splice(i, 1); continue; }
      ctx.globalAlpha = s.life;
      ctx.fillStyle = s.color;
      ctx.beginPath(); ctx.arc(s.x, s.y, 3.2, 0, Math.PI * 2); ctx.fill();
    }
    ctx.globalAlpha = 1;
    if (sparks.length) requestAnimationFrame(drawSparks); else ctx.clearRect(0, 0, innerWidth, innerHeight);
  }

  // ---------- Intro: the red curtain, the title drops in, falls away, the curtain opens ----------
  const intro = document.getElementById("intro");
  const title = document.getElementById("intro-title");
  title.innerHTML = [...title.textContent].map((c) => `<span class="ch">${c === " " ? "&nbsp;" : c}</span>`).join("");
  const letters = [...title.querySelectorAll(".ch")];
  const timers = [];
  const later = (ms, fn) => timers.push(setTimeout(fn, ms));
  let opened = false;

  function open() {
    if (opened) return;
    opened = true;
    timers.forEach(clearTimeout);
    letters.forEach((l) => l.classList.add("is-down"));
    title.classList.remove("is-hanging");
    title.classList.add("is-falling");
    setTimeout(() => intro.classList.add("is-open"), reduceMotion ? 0 : 250);
    setTimeout(() => {
      document.body.classList.remove("is-intro");
      intro.classList.add("is-gone");
    }, reduceMotion ? 300 : 2200);
  }

  function playIntro() {
    if (reduceMotion) {
      letters.forEach((l) => (l.style.transform = "none"));
      later(1400, open);
      return;
    }
    // Letters drop in one after another, like the app's curtain title typing itself out.
    letters.forEach((l, i) => later(500 + i * 85, () => l.classList.add("is-down")));
    later(500 + letters.length * 85 + 700, () => title.classList.add("is-hanging"));
    later(3600, open);
  }
  intro.addEventListener("click", open);
  addEventListener("keydown", (e) => { if (!opened && (e.key === "Enter" || e.key === " " || e.key === "Escape")) open(); });

  // Start once the first scene is ready behind the curtain (or after 2.5 s at the latest).
  const firstBg = firstAct.scenes[0].el.querySelector(".bg");
  let started = false;
  const start = () => { if (!started) { started = true; playIntro(); } };
  if (firstBg.complete) start(); else { firstBg.addEventListener("load", start); firstBg.addEventListener("error", start); }
  setTimeout(start, 2500);
  if (location.hash && location.hash !== "#top") open(); // deep links skip the show

  layout();
  scroll();
  addEventListener("resize", () => { layout(); scroll(); });
  addEventListener("scroll", scroll, { passive: true });
  requestAnimationFrame(frameLoop);
})();
