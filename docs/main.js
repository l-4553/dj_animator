// DJ Animator landing page: fade-ins, the scene picker, and videos that only play while on screen.
(() => {
  "use strict";
  document.documentElement.classList.add("js");
  const reduceMotion = matchMedia("(prefers-reduced-motion: reduce)").matches;

  // ---------- Fade-ins: the headline word by word on load, everything else as it scrolls in ----------
  const title = document.querySelector(".hero-title");
  title.querySelectorAll(".word").forEach((w, i) => { w.style.transitionDelay = `${120 + i * 70}ms`; });
  requestAnimationFrame(() => requestAnimationFrame(() => title.classList.add("is-in")));

  const revealer = new IntersectionObserver((entries) => {
    for (const e of entries) {
      if (!e.isIntersecting) continue;
      e.target.classList.add("is-in");
      revealer.unobserve(e.target);
    }
  }, { rootMargin: "0px 0px -8% 0px", threshold: 0.12 });
  document.querySelectorAll(".reveal").forEach((el) => revealer.observe(el));

  // ---------- Media that doesn't load is left out, not shown broken ----------
  function drop(el) {
    const media = el.closest(".panel-media");
    const box = media && el.closest(".panel-media figure, .thumbs button");
    (box ?? el).hidden = true;
    if (media && ![...media.querySelectorAll("img, video")].some((m) => !m.closest("[hidden]"))) media.hidden = true;
  }
  document.querySelectorAll("img, video[data-autoplay]").forEach((el) => {
    if (el.tagName === "IMG" && el.complete && el.naturalWidth === 0 && el.src) drop(el);
    el.addEventListener("error", () => drop(el));
  });

  // ---------- Videos play only while visible (and not at all with reduced motion) ----------
  const player = new IntersectionObserver((entries) => {
    for (const e of entries) {
      const v = e.target;
      if (e.isIntersecting && !reduceMotion) {
        if (v.preload === "none") v.preload = "auto";
        v.play().catch(() => {});
      } else {
        v.pause();
      }
    }
  }, { threshold: 0.25 });
  document.querySelectorAll("video[data-autoplay]").forEach((v) => {
    if (reduceMotion) v.removeAttribute("autoplay");
    player.observe(v);
  });

  // ---------- The screen: the scenes take turns ----------
  // Two stacked videos. The next scene loads in the back while the current one plays; shortly before the
  // current one ends the next starts and fades in over it, so the cut never shows. The chips jump to a scene,
  // and the turns carry on from there. Scenes whose video doesn't load are skipped.
  const FADE = 0.8; // seconds, as in the CSS
  const frame = document.querySelector(".screen-frame");
  const layers = [...frame.querySelectorAll(".screen-video")];
  const chips = [...document.querySelectorAll(".chip")];
  const scenes = chips.map((c) => c.dataset.scene);
  const broken = new Set();
  let front = layers[0], back = layers[1];
  let current = "pirates", queued = null, fading = false, visible = true;

  const label = (scene) => chips.find((c) => c.dataset.scene === scene)?.textContent ?? scene;
  const after = (scene) => {
    for (let i = 1; i <= scenes.length; i++) {
      const s = scenes[(scenes.indexOf(scene) + i) % scenes.length];
      if (!broken.has(s)) return s;
    }
    return scene;
  };
  function mark(scene) {
    chips.forEach((c) => {
      const on = c.dataset.scene === scene;
      c.classList.toggle("is-on", on);
      c.setAttribute("aria-pressed", String(on));
    });
  }
  function load(video, scene) {
    if (video.dataset.scene === scene) return;
    video.dataset.scene = scene;
    video.poster = `media/scene-${scene}.jpg`;
    video.src = `media/scene-${scene}.mp4`;
    video.load();
  }
  // Puts the next scene into the back layer, ready to go.
  function queue(scene = after(current)) {
    queued = scene;
    load(back, scene);
  }
  function show(scene) {
    if (fading) return;
    if (scene !== queued) queue(scene);
    fading = true;
    current = scene;
    mark(scene);
    back.currentTime = 0;
    const go = () => {
      if (visible && !reduceMotion) back.play().catch(() => {});
      back.classList.add("is-front");
      back.removeAttribute("aria-hidden");
      back.setAttribute("aria-label", `DJ Animator playing the ${label(scene)} act`);
      front.classList.remove("is-front");
      front.setAttribute("aria-hidden", "true");
      setTimeout(() => {
        front.pause();
        [front, back] = [back, front];
        fading = false;
        queue();
      }, FADE * 1000);
    };
    if (back.readyState >= 3) go(); else back.addEventListener("canplay", go, { once: true });
  }

  layers.forEach((v) => {
    v.addEventListener("timeupdate", () => {
      if (v !== front || fading || reduceMotion || !v.duration) return;
      if (v.currentTime >= v.duration - FADE - 0.1) show(queued ?? after(current));
    });
    // Ends before the fade started (a short clip, a slow tab): cut over right away.
    v.addEventListener("ended", () => { if (v === front && !fading) show(queued ?? after(current)); });
    v.addEventListener("error", () => {
      const scene = v.dataset.scene ?? current;
      broken.add(scene);
      const chip = chips.find((c) => c.dataset.scene === scene);
      if (chip) chip.hidden = true;
      if (v !== back) return;
      if (fading) { fading = false; current = front.dataset.scene; mark(current); }
      queue();
    });
  });
  front.dataset.scene = current;
  if (reduceMotion) { front.removeAttribute("autoplay"); front.loop = true; } else queue();

  // Plays only while on screen.
  new IntersectionObserver(([e]) => {
    visible = e.isIntersecting;
    if (reduceMotion) return;
    if (visible) front.play().catch(() => {}); else front.pause();
  }, { threshold: 0.25 }).observe(frame);

  chips.forEach((c) => c.addEventListener("click", () => {
    if (c.dataset.scene !== current) show(c.dataset.scene);
  }));
  document.querySelectorAll(".thumbs button").forEach((b) => b.addEventListener("click", () => {
    if (b.dataset.scene !== current) show(b.dataset.scene);
    document.querySelector(".screen").scrollIntoView({ behavior: reduceMotion ? "auto" : "smooth", block: "center" });
  }));
})();
