(() => {
  const MIN_CM = 62.0;
  const MAX_CM = 127.0;
  const SIT_CM = 73.0;
  const STAND_CM = 110.0;
  const SPEED_CM_PER_SEC = 18.0; // Accelerated slightly for snappy web preview

  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");

  const header = document.getElementById("site-header");
  const menubarText = document.getElementById("menubar-height-text");
  const heightValueEl = document.getElementById("sim-height-value");
  const heightUnitEl = document.getElementById("sim-height-unit");
  const moveStateEl = document.getElementById("sim-move-state");
  const statusTextEl = document.getElementById("sim-status-text");
  const gaugeFill = document.getElementById("sim-gauge-fill");
  const gaugeThumb = document.getElementById("sim-gauge-thumb");
  const deskMovingGroup = document.getElementById("svg-desk-moving");
  const innerLeft = document.getElementById("svg-inner-left");
  const innerRight = document.getElementById("svg-inner-right");
  const stopBtn = document.getElementById("sim-stop");
  const upBtn = document.getElementById("sim-up");
  const downBtn = document.getElementById("sim-down");
  const toggleBtn = document.getElementById("sim-toggle");
  const toggleLabel = document.getElementById("sim-toggle-label");
  const presetButtons = Array.from(document.querySelectorAll(".preset-tile"));
  const shortcutRows = Array.from(document.querySelectorAll(".shortcut-row"));
  const unitInputs = Array.from(document.querySelectorAll('input[name="unit"]'));

  let currentCm = SIT_CM;
  let targetCm = null;
  let jogDir = 0; // -1 down, 0 idle, +1 up
  let unit = "cm";
  let rafId = null;
  let lastFrameTime = 0;

  function formatNumber(cm) {
    return unit === "inch" ? (cm / 2.54).toFixed(1) : cm.toFixed(1);
  }

  function formatFull(cm) {
    const suffix = unit === "inch" ? "in" : "cm";
    return `${formatNumber(cm)} ${suffix}`;
  }

  function updateHeaderScroll() {
    if (!header) return;
    header.classList.toggle("is-scrolled", window.scrollY > 12);
  }

  function render() {
    const ratio = Math.min(Math.max((currentCm - MIN_CM) / (MAX_CM - MIN_CM), 0), 1);

    // SVG desk tabletop Y range: 154 (lowest 62cm) up to 54 (highest 127cm)
    const deskY = 154 - ratio * 100;
    if (deskMovingGroup) {
      deskMovingGroup.setAttribute("transform", `translate(0, ${deskY.toFixed(1)})`);
    }
    const innerTop = deskY + 90;
    const innerHeight = Math.max(10, 276 - innerTop);
    if (innerLeft) {
      innerLeft.setAttribute("y", innerTop.toFixed(1));
      innerLeft.setAttribute("height", innerHeight.toFixed(1));
    }
    if (innerRight) {
      innerRight.setAttribute("y", innerTop.toFixed(1));
      innerRight.setAttribute("height", innerHeight.toFixed(1));
    }

    const numText = formatNumber(currentCm);
    const suffix = unit === "inch" ? "in" : "cm";

    if (heightValueEl) heightValueEl.textContent = numText;
    if (heightUnitEl) heightUnitEl.textContent = suffix;
    if (menubarText) menubarText.textContent = `${numText} ${suffix}`;

    const pct = `${(ratio * 100).toFixed(1)}%`;
    if (gaugeFill) gaugeFill.style.width = pct;
    if (gaugeThumb) gaugeThumb.style.left = pct;

    const moving = targetCm !== null || jogDir !== 0;
    if (stopBtn) stopBtn.classList.toggle("is-moving", moving);

    if (moveStateEl) {
      if (jogDir > 0) {
        moveStateEl.textContent = "Moving up";
      } else if (jogDir < 0) {
        moveStateEl.textContent = "Moving down";
      } else if (targetCm !== null) {
        moveStateEl.textContent = `Going to ${formatFull(targetCm)}`;
      } else {
        moveStateEl.textContent = "Ready";
      }
    }

    if (statusTextEl) {
      statusTextEl.textContent = moving ? "Adjusting desk height" : "Bluetooth connected";
    }

    presetButtons.forEach((btn) => {
      const presetVal = parseFloat(btn.dataset.preset || "0");
      const valSpan = btn.querySelector(".preset-val");
      if (valSpan) {
        valSpan.textContent = formatFull(presetVal);
      }
      btn.classList.toggle("is-active", Math.abs(currentCm - presetVal) <= 0.35);
    });

    if (toggleLabel) {
      const closerToSit = Math.abs(currentCm - SIT_CM) <= Math.abs(currentCm - STAND_CM);
      const nextName = closerToSit ? "Stand" : "Sit";
      const nextHeight = closerToSit ? STAND_CM : SIT_CM;
      toggleLabel.textContent = `Switch to ${nextName} · ${formatFull(nextHeight)}`;
    }
  }

  function stopMotion() {
    targetCm = null;
    jogDir = 0;
    if (rafId !== null) {
      cancelAnimationFrame(rafId);
      rafId = null;
    }
    render();
  }

  function stepAnimation(now) {
    if (!lastFrameTime) lastFrameTime = now;
    const dt = Math.min((now - lastFrameTime) / 1000, 0.06);
    lastFrameTime = now;

    if (jogDir !== 0) {
      currentCm = Math.min(Math.max(currentCm + jogDir * SPEED_CM_PER_SEC * dt, MIN_CM), MAX_CM);
      if ((jogDir > 0 && currentCm >= MAX_CM) || (jogDir < 0 && currentCm <= MIN_CM)) {
        stopMotion();
        return;
      }
      render();
      rafId = requestAnimationFrame(stepAnimation);
      return;
    }

    if (targetCm !== null) {
      const delta = targetCm - currentCm;
      const step = SPEED_CM_PER_SEC * dt;
      if (Math.abs(delta) <= step) {
        currentCm = targetCm;
        stopMotion();
        return;
      }
      currentCm += Math.sign(delta) * step;
      render();
      rafId = requestAnimationFrame(stepAnimation);
      return;
    }

    rafId = null;
  }

  function moveTo(cm) {
    const clamped = Math.min(Math.max(cm, MIN_CM), MAX_CM);
    jogDir = 0;
    if (reducedMotion.matches) {
      currentCm = clamped;
      stopMotion();
      return;
    }
    targetCm = clamped;
    lastFrameTime = 0;
    if (rafId === null) {
      rafId = requestAnimationFrame(stepAnimation);
    }
    render();
  }

  function startJog(dir) {
    targetCm = null;
    jogDir = dir;
    lastFrameTime = 0;
    if (rafId === null) {
      rafId = requestAnimationFrame(stepAnimation);
    }
    render();
  }

  function toggleSitStand() {
    const closerToSit = Math.abs(currentCm - SIT_CM) <= Math.abs(currentCm - STAND_CM);
    moveTo(closerToSit ? STAND_CM : SIT_CM);
  }

  presetButtons.forEach((btn) => {
    btn.addEventListener("click", () => {
      const cm = parseFloat(btn.dataset.preset || "73");
      moveTo(cm);
    });
  });

  if (stopBtn) {
    stopBtn.addEventListener("click", stopMotion);
  }

  if (toggleBtn) {
    toggleBtn.addEventListener("click", toggleSitStand);
  }

  function bindJogButton(btn, dir) {
    if (!btn) return;
    btn.addEventListener("pointerdown", (e) => {
      e.preventDefault();
      startJog(dir);
    });
    const endJog = () => {
      if (jogDir === dir) stopMotion();
    };
    btn.addEventListener("pointerup", endJog);
    btn.addEventListener("pointerleave", endJog);
    btn.addEventListener("pointercancel", endJog);
    btn.addEventListener("keydown", (e) => {
      if (e.key === " " || e.key === "Enter") {
        e.preventDefault();
        moveTo(currentCm + dir * 4.0);
      }
    });
  }

  bindJogButton(upBtn, 1);
  bindJogButton(downBtn, -1);

  unitInputs.forEach((input) => {
    input.addEventListener("change", () => {
      if (input.checked) {
        unit = input.value;
        render();
      }
    });
  });

  shortcutRows.forEach((row) => {
    row.addEventListener("click", () => {
      const action = row.dataset.simAction;
      if (action === "stand") moveTo(STAND_CM);
      else if (action === "sit") moveTo(SIT_CM);
      else if (action === "toggle") toggleSitStand();
      else if (action === "stop") stopMotion();
      document.getElementById("preview")?.scrollIntoView({
        behavior: reducedMotion.matches ? "auto" : "smooth",
        block: "center"
      });
    });
  });

  window.addEventListener("scroll", updateHeaderScroll, { passive: true });
  updateHeaderScroll();
  render();
})();
