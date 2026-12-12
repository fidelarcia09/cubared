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
  const SUPABASE_URL = "https://auocjrjxauoeyrbrmxhy.supabase.co";
  const KEY = "sb_publishable_4erIFajLhkb8T0iRuNFhxw__o8h8jjQ";
  window.cubaRedSupabase = window.cubaRedSupabase || window.supabase?.createClient(SUPABASE_URL, KEY);
  const client = window.cubaRedSupabase;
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
    if (heroCreate) heroCreate.hidden = false;
  };
  client.auth.getSession().then(({ data }) => sync(data.session));
  client.auth.onAuthStateChange((_event, session) => sync(session));
})();

/* Navegación de vistas: todo funciona dentro de index.html. */
(() => {
  const targets=[...document.querySelectorAll("[data-view-target]")];
  const panel=document.querySelector("#panel-view"), account=document.querySelector("#account-view"), planChat=document.querySelector("#plan-chat-view"), admin=document.querySelector("#admin-view");
  const footer=document.querySelector(".site-footer"), nav=[...document.querySelectorAll(".bottom-nav a")];
  function show(view){
    if(!["home","stores","panel","account","plan-chat","admin"].includes(view))view="home";
    document.body.dataset.view=view;
    const directoryHeading=document.querySelector(".store-directory-heading");
    if(directoryHeading)directoryHeading.hidden=view!=="stores";
    if(panel)panel.hidden=view!=="panel";
    if(account)account.hidden=view!=="account";
    if(planChat)planChat.hidden=view!=="plan-chat";
    if(admin)admin.hidden=view!=="admin";
    if(footer)footer.hidden=["panel","account","stores","admin","plan-chat"].includes(view);
    nav.forEach(a=>{if(a.dataset.viewTarget===view)a.setAttribute("aria-current","page");else a.removeAttribute("aria-current")});
    if(view==="stores")document.querySelector("#ver-tiendas")?.scrollIntoView({behavior:"auto",block:"start"});
    else window.scrollTo({top:0,behavior:"auto"});
    const menu=document.querySelector("#main-nav"), button=document.querySelector(".menu-toggle");
    menu?.classList.remove("is-open");button?.setAttribute("aria-expanded","false");
  }
  targets.forEach(a=>a.addEventListener("click",e=>{const v=a.dataset.viewTarget;if(!v)return;e.preventDefault();show(v)}));
  document.addEventListener("cubared:navigate",e=>show(e.detail?.view||"home"));
  window.addEventListener("hashchange",()=>{const h=location.hash;show(h==="#tiendas"?"stores":h==="#panel"?"panel":h==="#mi-cuenta"?"account":h==="#admin"?"admin":h==="#solicitud"?"plan-chat":"home")});
  const h=location.hash;show(h==="#tiendas"?"stores":h==="#panel"?"panel":h==="#mi-cuenta"?"account":h==="#admin"?"admin":h==="#solicitud"?"plan-chat":"home");
})();


/* Preferencia de tema persistente, disponible en todo index.html. */
(() => {
  const button = document.querySelector("#theme-toggle");
  if (!button) return;
  let saved = "light";
  try { saved = localStorage.getItem("cubared-theme") || "light"; } catch (_) {}
  function applyTheme(theme) {
    const dark = theme === "dark";
    document.body.dataset.theme = dark ? "dark" : "light";
    button.setAttribute("aria-pressed", String(dark));
    button.setAttribute("aria-label", dark ? "Cambiar a tema claro" : "Cambiar a tema oscuro");
    button.title = dark ? "Cambiar a tema claro" : "Cambiar a tema oscuro";
  }
  applyTheme(saved);
  button.addEventListener("click", () => {
    const next = document.body.dataset.theme === "dark" ? "light" : "dark";
    applyTheme(next);
    try { localStorage.setItem("cubared-theme", next); } catch (_) {}
  });
})();
