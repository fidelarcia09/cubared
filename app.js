const menuButton = document.querySelector(".menu-toggle");
const nav = document.querySelector("#main-nav");

if (menuButton && nav) {
  menuButton.addEventListener("click", () => {
    const isOpen = menuButton.getAttribute("aria-expanded") === "true";
    menuButton.setAttribute("aria-expanded", String(!isOpen));
    menuButton.setAttribute("aria-label", isOpen ? "Abrir menú" : "Cerrar menú");
    nav.classList.toggle("is-open", !isOpen);
  });

  nav.querySelectorAll("a").forEach((link) => {
    link.addEventListener("click", () => {
      menuButton.setAttribute("aria-expanded", "false");
      menuButton.setAttribute("aria-label", "Abrir menú");
      nav.classList.remove("is-open");
    });
  });

  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape" && nav.classList.contains("is-open")) {
      menuButton.setAttribute("aria-expanded", "false");
      menuButton.setAttribute("aria-label", "Abrir menú");
      nav.classList.remove("is-open");
      menuButton.focus();
    }
  });
}

const year = document.querySelector("#year");
if (year) year.textContent = new Date().getFullYear();

// Sincroniza la navegación con la sesión de CubaRed.
(() => {
  const URL = "https://auocjrjxauoeyrbrmxhy.supabase.co";
  const KEY = "sb_publishable_4erIFajLhkb8T0iRuNFhxw__o8h8jjQ";
  const client = window.supabase?.createClient(URL, KEY);
  if (!client) return;
  const login = document.querySelector("#nav-login");
  const account = document.querySelector("#nav-account");
  const create = document.querySelector("#nav-create");
  const heroCreate = document.querySelector("#hero-create");
  const sync = (session) => {
    const active = Boolean(session?.user);
    if (login) login.hidden = active;
    if (account) account.hidden = !active;
    if (create) create.hidden = active;
    if (heroCreate) heroCreate.hidden = active;
  };
  client.auth.getSession().then(({ data }) => sync(data.session));
  client.auth.onAuthStateChange((_event, session) => sync(session));
})();
