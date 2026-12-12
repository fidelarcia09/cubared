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
  window.addEventListener("hashchange",()=>{const h=location.hash;const recovering=new URLSearchParams(location.search).get("mode")==="recovery"||new URLSearchParams(h.slice(1)).get("type")==="recovery";if(recovering)return;show(h==="#tiendas"?"stores":h==="#panel"?"panel":h==="#mi-cuenta"?"account":h==="#admin"?"admin":h==="#solicitud"?"plan-chat":"home")});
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


/* Referencias de CubaRed: opiniones públicas y una reseña por cuenta cada 7 días. */
(() => {
  const client = window.cubaRedSupabase;
  const form = document.querySelector("#platform-review-form");
  const signIn = document.querySelector("#platform-review-signin");
  const feed = document.querySelector("#platform-reviews-feed");
  const count = document.querySelector("#platform-reviews-count");
  const feedback = document.querySelector("#platform-review-feedback");
  const submit = document.querySelector("#platform-review-submit");
  if (!client || !form || !feed) return;

  const escapeHTML = (value) => String(value ?? "").replace(/[&<>"']/g, (char) => ({
    "&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"
  })[char]);
  const dateLabel = (value) => new Intl.DateTimeFormat("es-CU", {
    day:"numeric",month:"short",year:"numeric"
  }).format(new Date(value));
  const stars = (rating) => "★".repeat(Number(rating)) + "☆".repeat(5-Number(rating));

  async function loadReviews() {
    const { data, error } = await client.from("platform_reviews")
      .select("id,author_name,rating,comment,created_at")
      .order("created_at", { ascending:false })
      .limit(6);
    if (error) {
      feed.innerHTML = '<p class="platform-reviews-empty">No se pudieron cargar las opiniones en este momento.</p>';
      if (count) count.textContent = "Comunidad CubaRed";
      return;
    }
    if (count) count.textContent = data.length ? "Últimas " + data.length : "Sé la primera voz";
    if (!data.length) {
      feed.innerHTML = '<p class="platform-reviews-empty">Todavía no hay reseñas. ¡Puedes compartir la primera!</p>';
      return;
    }
    feed.innerHTML = data.map((review) => (
      '<article class="platform-review-item">' +
        '<div class="platform-review-item-top"><span class="platform-review-author">' + escapeHTML(review.author_name) + '</span>' +
        '<time class="platform-review-date" datetime="' + escapeHTML(review.created_at) + '">' + escapeHTML(dateLabel(review.created_at)) + '</time></div>' +
        '<div class="platform-review-stars" aria-label="' + Number(review.rating) + ' de 5 estrellas">' + stars(review.rating) + '</div>' +
        '<p>' + escapeHTML(review.comment) + '</p>' +
      '</article>'
    )).join("");
  }

  async function updateAccess(session) {
    const signedIn = Boolean(session?.user);
    form.hidden = !signedIn;
    signIn.hidden = signedIn;
    if (!signedIn) return;
    feedback.textContent = "";
    feedback.className = "platform-review-feedback";
    submit.disabled = false;
    submit.textContent = "Publicar reseña →";
    const { data, error } = await client.from("platform_reviews")
      .select("created_at")
      .eq("user_id", session.user.id)
      .order("created_at", { ascending:false })
      .limit(1)
      .maybeSingle();
    if (error || !data) return;
    const nextAllowed = new Date(new Date(data.created_at).getTime() + 7*24*60*60*1000);
    if (nextAllowed.getTime() > Date.now()) {
      submit.disabled = true;
      submit.textContent = "Disponible más adelante";
      feedback.textContent = "Ya publicaste una reseña. Podrás añadir otra el " + dateLabel(nextAllowed) + ".";
    }
  }

  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    const { data: sessionData } = await client.auth.getSession();
    if (!sessionData.session?.user) {
      await updateAccess(null);
      return;
    }
    const comment = form.elements.comment.value.trim();
    const rating = Number(form.querySelector('input[name="platform-rating"]:checked')?.value || 5);
    if (comment.length < 10 || comment.length > 500) {
      feedback.textContent = "Escribe una reseña de entre 10 y 500 caracteres.";
      feedback.className = "platform-review-feedback is-error";
      return;
    }
    submit.disabled = true;
    submit.textContent = "Publicando…";
    feedback.textContent = "";
    const { error } = await client.from("platform_reviews").insert({ rating, comment });
    if (error) {
      feedback.textContent = error.message?.includes("cada 7 días")
        ? "Ya publicaste una reseña recientemente. Recuerda que puedes añadir una cada 7 días."
        : error.message?.includes("row-level security")
          ? "Inicia sesión nuevamente para publicar tu reseña."
          : "No se pudo publicar. Comprueba tu conexión e inténtalo otra vez.";
      feedback.className = "platform-review-feedback is-error";
      submit.disabled = false;
      submit.textContent = "Publicar reseña →";
      return;
    }
    form.elements.comment.value = "";
    feedback.textContent = "¡Gracias por compartir tu experiencia con CubaRed!";
    feedback.className = "platform-review-feedback is-success";
    await loadReviews();
    await updateAccess(sessionData.session);
  });

  loadReviews();
  client.auth.getSession().then(({ data }) => updateAccess(data.session));
  client.auth.onAuthStateChange((_event, session) => { setTimeout(() => { updateAccess(session).catch(() => {}); }, 0); });
})();
