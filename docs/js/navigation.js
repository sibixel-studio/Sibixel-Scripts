(() => {
  // Inject consistent Lucide-style outline icons into primary navigation links
  const NAV_ICONS = {
    "index.html": '<svg class="nav-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" aria-hidden="true"><path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><polyline points="9 22 9 12 15 12 15 22"/></svg>',
    "features.html": '<svg class="nav-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" aria-hidden="true"><rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/></svg>',
    "download.html": '<svg class="nav-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" aria-hidden="true"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>',
    "releases.html": '<svg class="nav-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" aria-hidden="true"><path d="M20.59 13.41l-7.17 7.17a2 2 0 0 1-2.83 0L2 12V2h10l8.59 8.59a2 2 0 0 1 0 2.82z"/><line x1="7" y1="7" x2="7.01" y2="7"/></svg>',
    "docs.html": '<svg class="nav-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" aria-hidden="true"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg>',
    "faq.html": '<svg class="nav-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M9.09 9a3 3 0 0 1 5.83 1c0 2-3 3-3 3"/><line x1="12" y1="17" x2="12.01" y2="17"/></svg>',
    "about.html": '<svg class="nav-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" aria-hidden="true"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg>'
  };

  document.querySelectorAll(".nav-link").forEach((link) => {
    const href = (link.getAttribute("href") || "").replace(/^\.\//, "");
    if (NAV_ICONS[href] && !link.querySelector(".nav-icon")) {
      link.insertAdjacentHTML("afterbegin", NAV_ICONS[href]);
    }
  });

  const navToggle = document.getElementById("nav-toggle");
  const primaryNav = document.getElementById("primary-nav");

  const setDrawerState = (open) => {
    if (!navToggle || !primaryNav) return;
    primaryNav.classList.toggle("is-open", open);
    navToggle.setAttribute("aria-expanded", String(open));
    document.body.style.overflow = open ? "hidden" : "";
  };

  if (navToggle && primaryNav) {
    navToggle.addEventListener("click", () => {
      const isOpen = !primaryNav.classList.contains("is-open");
      setDrawerState(isOpen);
    });

    primaryNav.querySelectorAll("a").forEach((link) => {
      link.addEventListener("click", () => setDrawerState(false));
    });

    document.addEventListener("keydown", (e) => {
      if (e.key === "Escape" && primaryNav.classList.contains("is-open")) {
        setDrawerState(false);
        navToggle.focus();
      }
    });

    document.addEventListener("click", (e) => {
      if (
        primaryNav.classList.contains("is-open") &&
        !primaryNav.contains(e.target) &&
        !navToggle.contains(e.target)
      ) {
        setDrawerState(false);
      }
    });
  }

  // Smooth page transition for internal relative .html links + bfcache restore
  const pageShell = document.querySelector(".page-shell");
  const prefersReduced =
    window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  window.addEventListener("pageshow", () => {
    if (pageShell) pageShell.classList.remove("is-leaving");
    setDrawerState(false);
  });

  if (pageShell && !prefersReduced) {
    document.querySelectorAll('a[href$=".html"]').forEach((link) => {
      link.addEventListener("click", (e) => {
        if (
          e.defaultPrevented ||
          e.metaKey ||
          e.ctrlKey ||
          e.shiftKey ||
          e.altKey ||
          link.target === "_blank"
        ) {
          return;
        }
        const href = link.getAttribute("href");
        if (!href || href.startsWith("http")) return;

        e.preventDefault();
        pageShell.classList.add("is-leaving");
        setTimeout(() => {
          window.location.href = href;
        }, 150);
      });
    });
  }

  // Global scroll progress indicator (reuses #reading-progress if present)
  let progressBar = document.getElementById("reading-progress");
  if (!progressBar) {
    progressBar = document.createElement("div");
    progressBar.className = "reading-progress";
    progressBar.setAttribute("aria-hidden", "true");
    document.body.appendChild(progressBar);
  }

  // Floating Back-to-Top button
  const backToTop = document.createElement("button");
  backToTop.type = "button";
  backToTop.className = "back-to-top";
  backToTop.setAttribute("aria-label", "Back to top");
  backToTop.innerHTML = `<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><polyline points="18 15 12 9 6 15" stroke-linecap="round" stroke-linejoin="round"/></svg>`;
  document.body.appendChild(backToTop);

  backToTop.addEventListener("click", () => {
    window.scrollTo({
      top: 0,
      behavior: prefersReduced ? "auto" : "smooth",
    });
  });

  // Reusable Share This Page button in footer
  const footerLinks = document.querySelector(".footer-links");
  if (footerLinks && !document.getElementById("share-page-btn")) {
    const shareBtn = document.createElement("button");
    shareBtn.type = "button";
    shareBtn.id = "share-page-btn";
    shareBtn.className = "btn btn-sm btn-secondary";
    shareBtn.style.padding = "0.25rem 0.65rem";
    shareBtn.style.fontSize = "0.8rem";
    shareBtn.textContent = "Share Page";
    shareBtn.setAttribute("aria-label", "Share this page");

    shareBtn.addEventListener("click", async () => {
      const shareUrl = window.location.href;
      const isHttp = /^https?:$/i.test(window.location.protocol);
      const shareData = {
        title: document.title,
        url: shareUrl,
      };

      const setFeedback = (msg) => {
        shareBtn.textContent = msg;
        setTimeout(() => { shareBtn.textContent = "Share Page"; }, 2000);
      };

      if (
        window.isSecureContext &&
        isHttp &&
        typeof navigator.share === "function" &&
        (typeof navigator.canShare !== "function" || navigator.canShare(shareData))
      ) {
        try {
          await navigator.share(shareData);
          return;
        } catch (err) {
          if (err && err.name === "AbortError") {
            return;
          }
        }
      }

      if (window.isSecureContext && navigator.clipboard && typeof navigator.clipboard.writeText === "function") {
        try {
          await navigator.clipboard.writeText(shareUrl);
          setFeedback("Link copied");
          return;
        } catch {
          setFeedback("Copy failed");
          return;
        }
      }

      setFeedback("Copy unavailable");
    });
    footerLinks.appendChild(shareBtn);
  }

  let cachedDocHeight = document.documentElement.scrollHeight - window.innerHeight;
  let scrollRaf = 0;

  window.addEventListener("resize", () => {
    cachedDocHeight = document.documentElement.scrollHeight - window.innerHeight;
  }, { passive: true });

  window.addEventListener(
    "scroll",
    () => {
      if (scrollRaf) return;
      scrollRaf = requestAnimationFrame(() => {
        scrollRaf = 0;
        const pct = cachedDocHeight > 0 ? Math.min(100, (window.scrollY / cachedDocHeight) * 100) : 0;
        progressBar.style.width = `${pct}%`;
        backToTop.classList.toggle("is-visible", window.scrollY > 360);
      });
    },
    { passive: true }
  );

  // Docs TOC active state
  const docSections = Array.from(document.querySelectorAll(".doc-section[id]"));
  const tocLinks = Array.from(document.querySelectorAll(".docs-toc a"));

  if ("IntersectionObserver" in window && docSections.length > 0 && tocLinks.length > 0) {
    const tocObserver = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            const id = entry.target.getAttribute("id");
            tocLinks.forEach((a) => {
              a.classList.toggle("is-active", a.getAttribute("href") === `#${id}`);
            });
          }
        });
      },
      { rootMargin: "-25% 0px -65% 0px" }
    );
    docSections.forEach((sec) => tocObserver.observe(sec));
  }
})();
