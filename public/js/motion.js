/* Motion layer for the public website: scroll-linked parallax, masked heading reveals, magnetic buttons,
   3D card tilt, scroll-speed marquees, a cursor ring and a header that tucks away while scrolling down.
   Purely visual: it never changes content, routes or behaviour, skips the signed-in portal, and switches itself off
   for visitors who ask their device for reduced motion. */
(function () {
  'use strict';
  var mq = function (q) { return window.matchMedia && window.matchMedia(q).matches; };
  if (mq('(prefers-reduced-motion: reduce)')) return;
  var fine = mq('(hover: hover) and (pointer: fine)');
  var root = document.documentElement, vh = window.innerHeight, sy = window.scrollY, lastY = sy, vel = 0, queued = false;
  var par = [], sc = [], mqs = [];
  var clamp = function (v, a, b) { return Math.max(a, Math.min(b, v)); };
  var isPortal = function () { return !!document.querySelector('.portal'); };

  /* ---------- 1. headings: words rise out of a mask when they scroll into view ---------- */
  var HEAD = '.sec-head h2,.ph h1,.cta-band h2,.price h2,.qz-l h2';
  var io = 'IntersectionObserver' in window ? new IntersectionObserver(function (es) {
    es.forEach(function (e) { if (e.isIntersecting) { e.target.classList.add('m-in'); io.unobserve(e.target); } });
  }, { threshold: 0.2, rootMargin: '0px 0px -8% 0px' }) : null;
  function split(h) {
    var n = 0;
    (function walk(node) {
      Array.prototype.slice.call(node.childNodes).forEach(function (c) {
        if (c.nodeType === 3) {
          if (!c.nodeValue.trim()) return;
          var f = document.createDocumentFragment();
          c.nodeValue.split(/(\s+)/).forEach(function (t) {
            if (!t) return;
            if (/^\s+$/.test(t)) { f.appendChild(document.createTextNode(' ')); return; }
            var o = document.createElement('span'), i = document.createElement('span');
            o.className = 'mw'; i.textContent = t; i.style.setProperty('--w', n++); o.appendChild(i); f.appendChild(o);
          });
          c.parentNode.replaceChild(f, c);
        } else if (c.nodeType === 1 && c.tagName !== 'SCRIPT' && c.tagName !== 'STYLE') walk(c);
      });
    })(h);
  }

  /* ---------- 2. scan: find what to animate after every page render ---------- */
  function scan() {
    if (isPortal()) { root.classList.remove('m-on'); return; }
    root.classList.add('m-on');
    document.querySelectorAll(HEAD).forEach(function (h) {
      if (h.dataset.m) return; h.dataset.m = '1';
      if (h.closest('.hx2')) return;
      split(h); h.classList.add('m-split');
      if (io) io.observe(h); else h.classList.add('m-in');
    });
    par = []; sc = [];
    var add = function (sel, speed, abs) { document.querySelectorAll(sel).forEach(function (el) { par.push({ el: el, s: speed, abs: !!abs, y: 0 }); }); };
    add('.hx2 .mesh i:nth-child(1)', 0.28, 1); add('.hx2 .mesh i:nth-child(2)', 0.42, 1); add('.hx2 .mesh i:nth-child(3)', -0.16, 1);
    add('.hx2-l', 0.07, 1); add('.hx2 .o6', 0.13, 1);
    add('.grid-bg', 0.1); add('.cta-band .o1', 0.14); add('.cta-band .o2', -0.1);
    document.querySelectorAll('.cta-band,.price,.qcard,.stats2,.sh-card').forEach(function (el) { sc.push({ el: el, v: 1 }); });
    mqs = Array.prototype.slice.call(document.querySelectorAll('.mq .mt'));
    queue();
  }

  /* ---------- 3. one scroll loop drives everything ---------- */
  function frame() {
    queued = false; sy = window.scrollY; vel += (sy - lastY - vel) * 0.25; lastY = sy;
    var nav = document.querySelector('header.nav');
    if (nav) {
      var open = nav.querySelector('.nav-links.open');
      var hide = !open && sy > 520 && vel > 2.5; var show = vel < -2.5 || sy < 520 || !!open;
      if (hide) nav.classList.add('m-hide'); else if (show) nav.classList.remove('m-hide');
    }
    par.forEach(function (p) {
      var el = p.el; if (!el.isConnected) return;
      var y;
      if (p.abs) { if (sy > vh * 1.6) return; y = sy * p.s; }
      else { var r = el.getBoundingClientRect(); var c = r.top - p.y + r.height / 2; if (c < -vh || c > vh * 2) return; y = (c - vh / 2) * -p.s; }
      p.y = y; el.style.translate = '0 ' + y.toFixed(1) + 'px';
    });
    sc.forEach(function (s) {
      var el = s.el; if (!el.isConnected) return;
      var r = el.getBoundingClientRect(); if (r.bottom < -80 || r.top > vh + 80) return;
      var p = clamp((vh - r.top) / (vh * 0.55), 0, 1), v = 0.9 + 0.1 * (1 - Math.pow(1 - p, 3));
      if (Math.abs(v - s.v) > 0.0005) { s.v = v; el.style.scale = v.toFixed(4); }
    });
    var rate = 1 + Math.min(7, Math.abs(vel) * 0.45);
    mqs.forEach(function (m) { var a = m.getAnimations && m.getAnimations()[0]; if (a) a.playbackRate = rate; });
    if (Math.abs(vel) > 0.05) queue(); else vel = 0;
  }
  function queue() { if (!queued) { queued = true; requestAnimationFrame(frame); } }
  window.addEventListener('scroll', queue, { passive: true });
  window.addEventListener('resize', function () { vh = window.innerHeight; queue(); });

  /* ---------- 4. pointer effects (mouse / trackpad only) ---------- */
  if (fine) {
    /* tilt + glare on cards */
    var TILT = '.pc,.bn,.mcard,.tl-s,.pf,.sc-card,.price';
    var tilted = null;
    document.addEventListener('pointermove', function (e) {
      if (isPortal()) return;
      var el = e.target.closest && e.target.closest(TILT);
      if (tilted && tilted !== el) { tilted.style.transform = ''; tilted.style.removeProperty('--gx'); tilted = null; }
      if (!el || el.matches('.price')) return;
      var r = el.getBoundingClientRect(), x = (e.clientX - r.left) / r.width, y = (e.clientY - r.top) / r.height;
      el.style.transform = 'perspective(900px) rotateX(' + ((0.5 - y) * 7).toFixed(2) + 'deg) rotateY(' + ((x - 0.5) * 9).toFixed(2) + 'deg) translateY(-6px)';
      el.style.setProperty('--gx', (x * 100).toFixed(1) + '%'); el.style.setProperty('--gy', (y * 100).toFixed(1) + '%');
      el.classList.add('m-tilt'); tilted = el;
    }, { passive: true });
    document.addEventListener('pointerleave', function () { if (tilted) { tilted.style.transform = ''; tilted = null; } }, true);

    /* magnetic buttons */
    var MAG = '.hx-ctas .btn,.cta-band .btn,.price .btn,.fq-btns .btn';
    var mag = null;
    document.addEventListener('pointermove', function (e) {
      var b = e.target.closest && e.target.closest(MAG);
      if (mag && mag !== b) { mag.style.translate = ''; mag = null; }
      if (!b) return;
      var r = b.getBoundingClientRect();
      b.style.translate = (((e.clientX - r.left) / r.width - 0.5) * 12).toFixed(1) + 'px ' + (((e.clientY - r.top) / r.height - 0.5) * 9).toFixed(1) + 'px';
      mag = b;
    }, { passive: true });

    /* hero depth: medallion layers follow the pointer */
    document.addEventListener('pointermove', function (e) {
      var o = document.querySelector('.hx2 .o6'); if (!o) return;
      var r = o.getBoundingClientRect(); if (r.bottom < 0 || r.top > vh) return;
      o.style.setProperty('--px', clamp((e.clientX - (r.left + r.width / 2)) / (r.width / 2), -1.2, 1.2).toFixed(3));
      o.style.setProperty('--py', clamp((e.clientY - (r.top + r.height / 2)) / (r.height / 2), -1.2, 1.2).toFixed(3));
    }, { passive: true });

    /* cursor ring */
    var ring = document.createElement('div'); ring.className = 'm-cur'; ring.setAttribute('aria-hidden', 'true'); document.body.appendChild(ring);
    var tx = -100, ty = -100, cx = -100, cy = -100, run = false;
    var HOV = 'a,button,[role=button],.pc,.bn,.btn,summary,label,select';
    var loop = function () { cx += (tx - cx) * 0.2; cy += (ty - cy) * 0.2; ring.style.transform = 'translate(' + cx.toFixed(1) + 'px,' + cy.toFixed(1) + 'px) translate(-50%,-50%)'; if (Math.abs(tx - cx) + Math.abs(ty - cy) > 0.3) requestAnimationFrame(loop); else run = false; };
    document.addEventListener('pointermove', function (e) {
      if (e.pointerType && e.pointerType !== 'mouse') return;
      tx = e.clientX; ty = e.clientY; ring.classList.add('on');
      var t = e.target;
      ring.classList.toggle('hov', !!(t.closest && t.closest(HOV)));
      ring.classList.toggle('txt', !!(t.closest && t.closest('input,textarea')));
      if (!run) { run = true; requestAnimationFrame(loop); }
    }, { passive: true });
    document.addEventListener('pointerdown', function () { ring.classList.add('dn'); });
    document.addEventListener('pointerup', function () { ring.classList.remove('dn'); });
    document.documentElement.addEventListener('mouseleave', function () { ring.classList.remove('on'); });
  }

  /* ---------- 5. soft page-out when following an internal link ---------- */
  document.addEventListener('click', function (e) {
    if (e.defaultPrevented || e.button || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
    var a = e.target.closest && e.target.closest('a[href]'); if (!a || a.target || a.hasAttribute('download')) return;
    var h = a.getAttribute('href'); if (!h || h[0] === '#' || /^(mailto:|tel:|javascript:|https?:\/\/(?!(?:www\.)?(?:localhost|360skills\.finsang\.in)))/i.test(h)) return;
    var u; try { u = new URL(a.href, location.href); } catch (x) { return; }
    if (u.origin !== location.origin || (u.pathname === location.pathname && u.search === location.search) || /^\/(api|uploads)\//.test(u.pathname)) return;
    e.preventDefault(); root.classList.add('m-out');
    setTimeout(function () { location.href = u.href; }, 220);
    setTimeout(function () { root.classList.remove('m-out'); }, 3000); /* safety: never leave the page faded out */
  });
  window.addEventListener('pageshow', function (e) { if (e.persisted) root.classList.remove('m-out'); });

  /* ---------- start: after every (re)render of the app ---------- */
  var app = document.getElementById('app');
  if (app) new MutationObserver(function () { clearTimeout(scan.t); scan.t = setTimeout(scan, 60); }).observe(app, { childList: true });
  scan();
})();
