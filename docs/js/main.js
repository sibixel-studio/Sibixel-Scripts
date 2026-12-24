(() => {
  // Subtle stagger on panels and doc sections
  document.querySelectorAll(".features-bento .panel.reveal, .bento-stack .panel.reveal, .doc-section.reveal").forEach((el, index) => {
    el.style.transitionDelay = `${Math.min(index * 45, 270)}ms`;
  });

  // Sibixel Orbital Cursor & Glass Card Spotlight (desktop fine-pointer + mobile touch)
  const finePointer = window.matchMedia && (
    window.matchMedia("(any-pointer: fine)").matches ||
    window.matchMedia("(pointer: fine)").matches
  );
  const hasPointer = "PointerEvent" in window;
  if (finePointer || hasPointer) {
    const dot = document.createElement("div");
    dot.className = "orbital-dot";
    dot.setAttribute("aria-hidden", "true");
    const ring = document.createElement("div");
    ring.className = "orbital-ring";
    ring.setAttribute("aria-hidden", "true");
    document.body.appendChild(dot);
    document.body.appendChild(ring);
    if (finePointer) {
      document.documentElement.classList.add("has-orbital-cursor");
    }

    let mx = -100, my = -100, rx = -100, ry = -100, visible = false, rafId = 0;
    let touchActive = false, touchFadeTimer = 0;
    const renderOrbital = () => {
      rafId = 0;
      if (!visible) return;
      rx += (mx - rx) * 0.22;
      ry += (my - ry) * 0.22;
      dot.style.transform = `translate3d(${mx}px, ${my}px, 0)`;
      ring.style.transform = `translate3d(${rx}px, ${ry}px, 0)`;
      if (Math.abs(mx - rx) > 0.1 || Math.abs(my - ry) > 0.1) {
        rafId = requestAnimationFrame(renderOrbital);
      }
    };

    document.addEventListener("pointermove", (e) => {
      if (e.pointerType === "touch") {
        if (!touchActive) return;
        mx = e.clientX;
        my = e.clientY;
        if (!rafId) rafId = requestAnimationFrame(renderOrbital);
        return;
      }
      mx = e.clientX;
      my = e.clientY;
      const panel = e.target.closest && e.target.closest(".panel");
      if (panel) {
        const rect = panel.getBoundingClientRect();
        panel.style.setProperty("--spot-x", `${mx - rect.left}px`);
        panel.style.setProperty("--spot-y", `${my - rect.top}px`);
      }
      if (!visible) {
        visible = true;
        rx = mx;
        ry = my;
        dot.style.opacity = "1";
        ring.style.opacity = "1";
      }
      if (!rafId) rafId = requestAnimationFrame(renderOrbital);
    }, { passive: true });

    document.documentElement.addEventListener("mouseleave", () => {
      visible = false;
      if (rafId) { cancelAnimationFrame(rafId); rafId = 0; }
      dot.style.opacity = "0";
      ring.style.opacity = "0";
    });

    document.addEventListener("pointerover", (e) => {
      if (e.pointerType === "touch") return;
      const target = e.target.closest("a, button, .panel, .release-card, .explorer-tab, .faq-trigger");
      ring.classList.toggle("is-hover", Boolean(target));
    }, { passive: true });

    document.addEventListener("visibilitychange", () => {
      document.body.classList.toggle("is-page-hidden", document.hidden);
      if (document.hidden) {
        visible = false;
        if (rafId) { cancelAnimationFrame(rafId); rafId = 0; }
        dot.style.opacity = "0";
        ring.style.opacity = "0";
      }
    });

    const endTouchCursor = () => {
      if (!touchActive) return;
      touchActive = false;
      ring.classList.remove("is-click");
      if (touchFadeTimer) clearTimeout(touchFadeTimer);
      touchFadeTimer = setTimeout(() => {
        visible = false;
        if (rafId) { cancelAnimationFrame(rafId); rafId = 0; }
        dot.style.opacity = "0";
        ring.style.opacity = "0";
      }, 180);
    };

    document.addEventListener("pointerdown", (e) => {
      if (e.pointerType === "touch") {
        if (touchFadeTimer) { clearTimeout(touchFadeTimer); touchFadeTimer = 0; }
        touchActive = true;
        mx = rx = e.clientX;
        my = ry = e.clientY;
        visible = true;
        dot.style.transform = `translate3d(${mx}px, ${my}px, 0)`;
        ring.style.transform = `translate3d(${rx}px, ${ry}px, 0)`;
        dot.style.opacity = "1";
        ring.style.opacity = "1";
        ring.classList.add("is-click");
        return;
      }
      ring.classList.add("is-click");
    }, { passive: true });
    document.addEventListener("pointerup", (e) => {
      if (e.pointerType === "touch") {
        endTouchCursor();
        return;
      }
      ring.classList.remove("is-click");
    }, { passive: true });
    document.addEventListener("pointercancel", (e) => {
      if (e.pointerType === "touch") endTouchCursor();
    }, { passive: true });
  }

  // Scroll reveal via IntersectionObserver
  const revealEls = document.querySelectorAll(".reveal");
  if ("IntersectionObserver" in window && revealEls.length > 0) {
    const observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add("is-visible");
            observer.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.1 }
    );
    revealEls.forEach((el) => observer.observe(el));
  } else {
    revealEls.forEach((el) => el.classList.add("is-visible"));
  }
})();
