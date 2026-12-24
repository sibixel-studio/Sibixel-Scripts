(() => {
  const FEATURES = [
    {
      id: "builtin-utilities",
      name: "Built-In Cleanup & System Utilities",
      screenshots: ["Built-In Cleanup & System Utilities.png"],
      intro: "Organized maintenance scripts for Windows, GPUs, creative suites, 3D pipelines, browsers, and developer tools.",
      description:
        "Sibixel Scripts bundles built-in batch maintenance utilities covering Windows Temp/Prefetch, Windows Update & Delivery Optimization caches, NVIDIA/AMD/DirectX shader caches, Adobe & DaVinci Resolve media caches, Blender/Unreal/Unity/ZBrush/Substance caches, web browsers, and package managers (npm, pip, NuGet, pnpm, Yarn).",
      howItWorks: [
        "Select a category from the application sidebar or search with the Command Palette.",
        "Click any utility to run it immediately, or add it to your Execution Queue.",
        "Monitor live output and final status in the Report Console."
      ],
      benefits: [
        "Eliminates manual folder hunting across AppData, LocalAppData, and system directories.",
        "Keeps system, GPU, and creative caches organized in one interface.",
        "Clearly reports whether items were cleaned, skipped, or already clean."
      ]
    },
    {
      id: "execution-queue",
      name: "Execution Queue & Presets",
      screenshots: ["Execution Queue & Presets.png"],
      intro: "Queue multiple utilities together and save reusable maintenance workflows.",
      description:
        "Instead of running cleanup scripts one by one, you can queue multiple utilities and execute them sequentially, or save your favorite combinations as Execution Presets for one-click reuse.",
      howItWorks: [
        "Select multiple utilities to build a sequential Execution Queue.",
        "Save any group of utilities as a named Preset in the Presets dialog.",
        "Run the queue and watch each script complete in order."
      ],
      benefits: [
        "Turns multi-step maintenance routines into a single repeatable workflow.",
        "Prevents overlapping disk/cache operations by running scripts sequentially.",
        "Saves time during routine system and project-cache cleanups."
      ]
    },
    {
      id: "custom-scripts",
      name: "Custom CMD & PowerShell Scripts",
      screenshots: ["Custom CMD & PowerShell Scripts.png"],
      intro: "Create, edit, and run your own maintenance scripts alongside built-in utilities.",
      description:
        "Sibixel Scripts supports custom Windows Command (.bat/.cmd) and PowerShell (.ps1) scripts with a built-in Script Editor, allowing you to manage personal or team workflows directly inside the app.",
      howItWorks: [
        "Open Custom Scripts and create a new CMD or PowerShell script.",
        "Edit the script content using the built-in Script Editor.",
        "Pin it to Favorites or include it in Execution Presets."
      ],
      benefits: [
        "Supports both CMD and PowerShell workflows in one place.",
        "No need to maintain separate desktop shortcuts for personal scripts.",
        "Included in Backup & Restore exports."
      ]
    },
    {
      id: "console-monitoring",
      name: "Real-Time Console & Health Check",
      screenshots: ["Real-Time Console & Health Check.png"],
      intro: "Live command output streaming, structured reports, and system health visibility.",
      description:
        "Every script execution streams real-time stdout/stderr output to the Report Console and records structured execution history, alongside built-in system monitoring and Health Check tools.",
      howItWorks: [
        "Run any utility or preset to open the live Report Console.",
        "Review final status indicators: SUCCESS, NOTHING TO CLEAN, PARTIAL SUCCESS, or FAILED.",
        "Inspect local logs and Health Check status anytime."
      ],
      benefits: [
        "Full transparency into what each script is doing in real time.",
        "Easy troubleshooting when a target folder is locked or requires elevation.",
        "Clear audit trail of past maintenance runs."
      ]
    },
    {
      id: "uac-elevation",
      name: "UAC Elevation Awareness",
      screenshots: [],
      intro: "Detects administrator privileges and supports elevated execution when required.",
      description:
        "Windows system services, Windows Update caches, and registry maintenance require administrator privileges. Sibixel Scripts detects your current elevation status and requests UAC elevation when needed.",
      howItWorks: [
        "Launch Sibixel Scripts normally or approve the Windows UAC prompt.",
        "The interface indicates whether administrator privileges are active.",
        "System-level utilities run safely with the required permissions."
      ],
      benefits: [
        "Prevents silent permission failures on protected Windows directories.",
        "Avoids running unnecessary elevated prompts when not needed.",
        "Clear feedback when a script requires administrator rights."
      ]
    },
    {
      id: "themes-settings",
      name: "Themes, Shortcuts & Command Palette",
      screenshots: ["Themes.png", "Shortcuts & Command Palette.png"],
      intro: "Dark and Light themes, keyboard shortcuts, and fast Command Palette navigation.",
      description:
        "Customize the interface with Dark or Light themes, toggle animation effects, navigate rapidly using the Command Palette, and configure application settings to match your workflow.",
      howItWorks: [
        "Open Settings to switch between Dark and Light themes or adjust animation preferences.",
        "Use the Command Palette to jump directly to any utility or action.",
        "Pin frequently used scripts to Favorites for instant access."
      ],
      benefits: [
        "Comfortable visual experience in both Dark and Light environments.",
        "Keyboard-friendly navigation for power users.",
        "Clean, responsive controls with tooltip and toggle refinements."
      ]
    },
    {
      id: "backup-updates",
      name: "Auto Update, Backup & Uninstall Options",
      screenshots: ["Auto Update.png", "Backup.png", "Uninstall Options.png"],
      intro: "Built-in updates, Documents-folder user data, and flexible uninstallation.",
      description:
        "Sibixel Scripts stores user data cleanly in your Windows Documents folder, supports Backup & Restore for settings/presets/custom scripts, checks for updates automatically, and offers Complete Uninstall or Keep User Preferences.",
      howItWorks: [
        "Use Auto Update to check for, download, and install new official releases.",
        "Export or restore your settings, presets, and custom scripts from Backup & Restore.",
        "Choose Complete Uninstall or Keep User Preferences in the uninstaller."
      ],
      benefits: [
        "Keeps your configuration portable and safe across updates or reinstalls.",
        "Eliminates manual update hunting.",
        "Gives you full control over your data when uninstalling."
      ]
    },
    {
      id: "marketplace",
      name: "Marketplace",
      screenshots: ["Marketplace.png"],
      intro: "Browse, download, and manage community-ready scripts, audio packs, and UI themes directly inside Sibixel Scripts.",
      description:
        "The built-in Marketplace connects to the public Sibixel Scripts distribution catalogue so you can discover and install extra maintenance & software-downloader scripts, notification audio packs, and custom UI themes without leaving the application.",
      howItWorks: [
        "Open Marketplace from the application sidebar to browse Scripts, Audios, and Themes.",
        "Select any item to view its description, version, and administrator requirements, then download or install it.",
        "Access installed extra scripts alongside your utilities, or apply downloaded themes and audio cues in Settings."
      ],
      benefits: [
        "Expands Sibixel Scripts with extra utilities, software downloaders, audio packs, and themes on demand.",
        "Keeps installed Marketplace items organized and version-tracked against the public catalogue.",
        "Requires no manual file extraction or folder hunting."
      ]
    }
  ];

  const navEl = document.getElementById("explorer-nav");
  const stageEl = document.getElementById("explorer-stage");
  if (!navEl || !stageEl) return;

  function renderNav(activeId) {
    const activeFeature = FEATURES.find((f) => f.id === activeId) || FEATURES[0];
    const isOpen = navEl.classList.contains("is-open");

    navEl.innerHTML = `
      <button
        type="button"
        class="explorer-mobile-toggle"
        id="explorer-mobile-toggle"
        aria-expanded="${isOpen ? "true" : "false"}"
        aria-controls="explorer-nav-list"
      >
        <span class="explorer-mobile-label">${activeFeature.name}</span>
        <svg class="explorer-mobile-chevron" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
          <polyline points="6 9 12 15 18 9" stroke-linecap="round" stroke-linejoin="round"/>
        </svg>
      </button>
      <div class="explorer-nav-list" id="explorer-nav-list">
        ${FEATURES.map(
          (f) => `
            <button
              type="button"
              class="explorer-tab ${f.id === activeId ? "is-active" : ""}"
              data-feature="${f.id}"
              role="tab"
              aria-selected="${f.id === activeId ? "true" : "false"}"
            >
              <span>${f.name}</span>
            </button>
          `
        ).join("")}
      </div>
    `;

    const mobileToggle = document.getElementById("explorer-mobile-toggle");
    if (mobileToggle) {
      mobileToggle.addEventListener("click", () => {
        const nowOpen = navEl.classList.toggle("is-open");
        mobileToggle.setAttribute("aria-expanded", String(nowOpen));
      });
    }

    navEl.querySelectorAll(".explorer-tab").forEach((btn) => {
      btn.addEventListener("click", () => {
        const id = btn.dataset.feature;
        navEl.classList.remove("is-open");
        if (window.location.hash !== `#${id}`) {
          history.pushState(null, "", `#${id}`);
        }
        selectFeature(id);
      });
    });
  }

  function renderStage(feature) {
    const shots = Array.isArray(feature.screenshots) ? feature.screenshots : [];
    const screenshotsHtml = shots.length
      ? `<div class="explorer-screenshots explorer-screenshots--${shots.length}">
          ${shots
            .map(
              (file) => `
                <figure class="explorer-screenshot-item">
                  <a
                    href="assets/screenshots/${encodeURIComponent(file)}"
                    target="_blank"
                    rel="noopener noreferrer"
                    aria-label="Open full-resolution screenshot: ${feature.name} — ${file.replace(/\.png$/i, "")}"
                  >
                    <img
                      src="assets/screenshots/${encodeURIComponent(file)}"
                      alt="${feature.name} — ${file.replace(/\.png$/i, "")}"
                      loading="lazy"
                      decoding="async"
                    />
                  </a>
                </figure>`
            )
            .join("")}
        </div>`
      : "";

    stageEl.innerHTML = `
      <span class="eyebrow">Feature Explorer</span>
      <h2 style="margin:0 0 0.5rem; font-size:1.6rem;">${feature.name}</h2>
      <p style="color:var(--text-primary); font-weight:500; margin:0 0 0.75rem;">${feature.intro}</p>
      <p style="color:var(--text-secondary); margin:0;">${feature.description}</p>

      ${screenshotsHtml}

      <div class="explorer-columns">
        <div class="explorer-box">
          <h3>How It Works</h3>
          <ol>
            ${feature.howItWorks.map((step) => `<li>${step}</li>`).join("")}
          </ol>
        </div>
        <div class="explorer-box">
          <h3>Key Benefits</h3>
          <ul>
            ${feature.benefits.map((b) => `<li>${b}</li>`).join("")}
          </ul>
        </div>
      </div>
    `;
  }

  function selectFeature(id) {
    const feature = FEATURES.find((f) => f.id === id) || FEATURES[0];
    renderNav(feature.id);
    stageEl.classList.add("is-switching");
    setTimeout(() => {
      renderStage(feature);
      stageEl.classList.remove("is-switching");
    }, 120);
  }

  function syncFromHash() {
    const hashId = window.location.hash ? window.location.hash.slice(1) : "";
    const match = FEATURES.find((f) => f.id === hashId);
    const target = match || FEATURES[0];
    renderNav(target.id);
    renderStage(target);
  }

  window.addEventListener("hashchange", syncFromHash);
  syncFromHash();
})();
