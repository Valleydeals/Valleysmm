
document.addEventListener("DOMContentLoaded", function () {

  // Initialize icons
  if (window.lucide) {
    lucide.createIcons();
  }

  // Automatic copyright year
  const year = document.getElementById("year");

  if (year) {
    year.textContent = new Date().getFullYear();
  }

  // Mobile navigation
  const menuToggle = document.getElementById("menuToggle");
  const navbar = document.querySelector(".navbar");

  if (menuToggle && navbar) {
    menuToggle.addEventListener("click", function () {
      navbar.classList.toggle("menu-open");

      const isOpen = navbar.classList.contains("menu-open");

      menuToggle.setAttribute(
        "aria-label",
        isOpen ? "Close navigation" : "Open navigation"
      );

      menuToggle.innerHTML = isOpen
        ? '<i data-lucide="x"></i>'
        : '<i data-lucide="menu"></i>';

      if (window.lucide) {
        lucide.createIcons();
      }
    });

    document.querySelectorAll(".nav-links a").forEach(link => {
      link.addEventListener("click", function () {
        navbar.classList.remove("menu-open");

        menuToggle.innerHTML = '<i data-lucide="menu"></i>';

        if (window.lucide) {
          lucide.createIcons();
        }
      });
    });
  }

});
