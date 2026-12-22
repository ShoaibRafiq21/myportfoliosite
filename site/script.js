/* script.js - light/dark theme toggle, typewriter role, and scroll reveal.
   Lightweight vanilla JavaScript; the site still works without it. */
(function () {
  "use strict";

  var root = document.documentElement;
  var toggles = document.querySelectorAll("[data-theme-toggle]");

  function currentTheme() {
    return root.getAttribute("data-theme") === "dark" ? "dark" : "light";
  }

  function updateLabels() {
    var isDark = currentTheme() === "dark";
    toggles.forEach(function (btn) {
      btn.setAttribute("aria-label", isDark ? "Switch to light theme" : "Switch to dark theme");
      btn.setAttribute("title", isDark ? "Light mode" : "Dark mode");
      btn.setAttribute("aria-pressed", String(isDark));
    });
  }

  toggles.forEach(function (btn) {
    btn.addEventListener("click", function () {
      var next = currentTheme() === "dark" ? "light" : "dark";
      root.setAttribute("data-theme", next);
      try {
        localStorage.setItem("theme", next);
      } catch (e) {
        /* private mode: theme still switches for this page view */
      }
      updateLabels();
    });
  });

  updateLabels();

  var reduceMotion =
    window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  /* ---------- Typewriter roles on the home page ---------- */
  var roleEl = document.getElementById("typed-role");
  if (roleEl && !reduceMotion) {
    var roles = [
      "Learning by building",
      "Exploring web development",
      "Growing one project at a time"
    ];
    var roleIndex = 0;
    var charIndex = roles[0].length;
    var deleting = true;

    var tick = function () {
      var current = roles[roleIndex];
      if (deleting) {
        charIndex--;
        roleEl.textContent = current.slice(0, charIndex);
        if (charIndex === 0) {
          deleting = false;
          roleIndex = (roleIndex + 1) % roles.length;
          window.setTimeout(tick, 350);
        } else {
          window.setTimeout(tick, 35);
        }
      } else {
        charIndex++;
        roleEl.textContent = current.slice(0, charIndex);
        if (charIndex === current.length) {
          deleting = true;
          window.setTimeout(tick, 1800);
        } else {
          window.setTimeout(tick, 70);
        }
      }
    };

    window.setTimeout(tick, 1800);
  }

  /* ---------- Lightweight scroll reveal ---------- */
  var revealEls = document.querySelectorAll(".reveal");

  if (reduceMotion || !("IntersectionObserver" in window)) {
    revealEls.forEach(function (el) {
      el.classList.add("is-visible");
    });
  } else {
    var observer = new IntersectionObserver(
      function (entries) {
        entries.forEach(function (entry) {
          if (entry.isIntersecting) {
            entry.target.classList.add("is-visible");
            observer.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.12, rootMargin: "0px 0px -40px 0px" }
    );
    revealEls.forEach(function (el) {
      observer.observe(el);
    });
  }
})();
