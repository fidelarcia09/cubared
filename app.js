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
  // Una sola fuente de verdad para la sesión en toda la página.
  window.cubaRedSession = null;
  window.cubaRedAuthReady = false;
  let resolveInitialCubaRedSession;
  window.cubaRedSessionReady = new Promise(resolve => { resolveInitialCubaRedSession = resolve; });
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
  client.auth.onAuthStateChange((event, session) => {
    window.cubaRedSession = session || null;
    if (event === "INITIAL_SESSION" && !window.cubaRedAuthReady) {
      window.cubaRedAuthReady = true;
      resolveInitialCubaRedSession(window.cubaRedSession);
    }
    sync(session);
  });
})();

/* Navegación de vistas: todo funciona dentro de index.html. */
(() => {
  const targets=[...document.querySelectorAll("[data-view-target]")];
  const panel=document.querySelector("#panel-view"), account=document.querySelector("#account-view"), planChat=document.querySelector("#plan-chat-view"), admin=document.querySelector("#admin-view");
  const footer=document.querySelector(".site-footer"), nav=[...document.querySelectorAll(".bottom-nav a")];
  function show(view){
    if(!["home","stores","panel","account","plan-chat","admin","plans","info"].includes(view))view="home";
    document.body.dataset.view=view;
    const directoryHeading=document.querySelector(".store-directory-heading");
    if(directoryHeading)directoryHeading.hidden=view!=="stores";
    if(panel)panel.hidden=view!=="panel";
    if(account)account.hidden=view!=="account";
    if(planChat)planChat.hidden=view!=="plan-chat";
    if(admin)admin.hidden=view!=="admin";
    if(footer)footer.hidden=["panel","account","stores","admin","plan-chat","plans","info"].includes(view);
    nav.forEach(a=>{if(a.dataset.viewTarget===view)a.setAttribute("aria-current","page");else a.removeAttribute("aria-current")});
    if(view==="stores")document.querySelector("#ver-tiendas")?.scrollIntoView({behavior:"auto",block:"start"});
    else window.scrollTo({top:0,behavior:"auto"});
    const menu=document.querySelector("#main-nav"), button=document.querySelector(".menu-toggle");
    menu?.classList.remove("is-open");button?.setAttribute("aria-expanded","false");
  }
  targets.forEach(a=>a.addEventListener("click",e=>{const v=a.dataset.viewTarget;if(!v)return;e.preventDefault();show(v)}));
  document.addEventListener("cubared:navigate",e=>show(e.detail?.view||"home"));
  window.addEventListener("hashchange",()=>{const h=location.hash;const recovering=new URLSearchParams(location.search).get("mode")==="recovery"||new URLSearchParams(h.slice(1)).get("type")==="recovery";if(recovering)return;if(h.startsWith("#info-")){show("info");document.querySelector(h)?.scrollIntoView({behavior:"smooth",block:"start"});return;}show(h==="#tiendas"?"stores":h==="#panel"?"panel":h==="#mi-cuenta"?"account":h==="#admin"?"admin":h==="#solicitud"?"plan-chat":h==="#planes"?"plans":h==="#informacion"?"info":"home")});
  const h=location.hash;if(h.startsWith("#info-")){show("info");document.querySelector(h)?.scrollIntoView({behavior:"auto",block:"start"});}else{show(h==="#tiendas"?"stores":h==="#panel"?"panel":h==="#mi-cuenta"?"account":h==="#admin"?"admin":h==="#solicitud"?"plan-chat":h==="#planes"?"plans":h==="#informacion"?"info":"home");}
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


/* Referencias de CubaRed: resumen de estrellas y reseñas públicas. */
(() => {
  const client = window.cubaRedSupabase;
  const form = document.querySelector("#platform-review-form");
  const signIn = document.querySelector("#platform-review-signin");
  const panel = document.querySelector("#platform-review-panel");
  const feed = document.querySelector("#platform-reviews-feed");
  const count = document.querySelector("#platform-reviews-total");
  const feedback = document.querySelector("#platform-review-feedback");
  const submit = document.querySelector("#platform-review-submit");
  const writeButton = document.querySelector("#platform-review-write");
  const cancelButton = document.querySelector("#platform-review-cancel");
  const average = document.querySelector("#platform-review-average");
  const averageStars = document.querySelector("#platform-review-average-stars");
  const bars = document.querySelector("#platform-review-bars");
  if (!client || !form || !feed) return;

  const escapeHTML = (value) => String(value ?? "").replace(/[&<>"']/g, (char) => ({
    "&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"
  })[char]);
  const dateLabel = (value) => new Intl.DateTimeFormat("es-CU", {
    day:"numeric",month:"short",year:"numeric"
  }).format(new Date(value));
  const stars = (rating) => "★".repeat(Number(rating)) + "☆".repeat(5-Number(rating));

  function updateSummary(reviews) {
    const total = reviews.length;
    const mean = total ? reviews.reduce((sum, item) => sum + Number(item.rating), 0) / total : 0;
    if (average) average.textContent = total ? mean.toFixed(1) : "—";
    if (averageStars) {
      averageStars.textContent = total ? stars(Math.round(mean)) : "☆☆☆☆☆";
      averageStars.setAttribute("aria-label", total ? mean.toFixed(1) + " de 5 estrellas" : "Sin valoraciones");
    }
    if (count) count.textContent = total ? total + (total === 1 ? " reseña" : " reseñas") : "Aún no hay reseñas";
    [5,4,3,2,1].forEach((rating) => {
      const row = bars?.querySelector('[data-rating="' + rating + '"]');
      if (!row) return;
      const amount = reviews.filter(item => Number(item.rating) === rating).length;
      const fill = row.querySelector("i");
      if (fill) fill.style.width = total ? (amount / total * 100) + "%" : "0%";
      if (row.lastElementChild) row.lastElementChild.textContent = String(amount);
    });
  }

  function renderReviews(reviews) {
    if (!reviews.length) {
      feed.innerHTML = '<div class="platform-reviews-empty"><strong>Sé el primero en opinar</strong>Todavía no hay reseñas publicadas. Comparte tu experiencia con CubaRed.</div>';
      return;
    }
    feed.innerHTML = reviews.map((review) => {
      const author = String(review.author_name || "Usuario CubaRed").trim() || "Usuario CubaRed";
      const initial = [...author][0]?.toLocaleUpperCase("es-CU") || "U";
      const rating = Math.min(5, Math.max(1, Number(review.rating) || 1));
      return '<article class="platform-review-item">' +
        '<div class="platform-review-item-top">' +
          '<span class="platform-review-avatar" aria-hidden="true">' + escapeHTML(initial) + '</span>' +
          '<span class="platform-review-author-wrap"><span class="platform-review-author">' + escapeHTML(author) + '</span>' +
          '<time class="platform-review-date" datetime="' + escapeHTML(review.created_at) + '">' + escapeHTML(dateLabel(review.created_at)) + '</time></span>' +
          '<span class="platform-review-stars" aria-label="' + rating + ' de 5 estrellas">' + stars(rating) + '</span>' +
        '</div><p>' + escapeHTML(review.comment) + '</p></article>';
    }).join("");
  }

  async function loadReviews() {
    const { data, error } = await client.from("platform_reviews")
      .select("id,author_name,rating,comment,created_at")
      .order("created_at", { ascending:false })
      .limit(200);
    if (error) {
      feed.innerHTML = '<div class="platform-reviews-empty">No se pudieron cargar las reseñas. Actualiza la página para intentarlo de nuevo.</div>';
      if (count) count.textContent = "Comunidad CubaRed";
      if (average) average.textContent = "—";
      return;
    }
    const reviews = data || [];
    updateSummary(reviews);
    renderReviews(reviews);
  }

  async function updateAccess(session) {
    const signedIn = Boolean(session?.user);
    form.hidden = !signedIn;
    signIn.hidden = signedIn;
    if (writeButton) writeButton.textContent = signedIn ? "✎ Escribir reseña" : "✎ Iniciar sesión para opinar";
    if (!signedIn) return;
    feedback.textContent = "";
    feedback.className = "platform-review-feedback";
    submit.disabled = false;
    submit.textContent = "Publicar reseña";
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

  writeButton?.addEventListener("click", () => {
    panel?.classList.add("open");
    panel?.scrollIntoView({ behavior:"smooth", block:"start" });
  });
  cancelButton?.addEventListener("click", () => panel?.classList.remove("open"));

  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    submit.disabled = true;
    try {
      const session = window.cubaRedAuthReady
        ? window.cubaRedSession
        : await window.cubaRedSessionReady;
      if (!session?.user) {
        await updateAccess(null);
        panel?.classList.add("open");
        return;
      }
      const comment = form.elements.comment.value.trim();
      const rating = Number(form.querySelector('input[name="platform-rating"]:checked')?.value || 5);
      if (comment.length < 10 || comment.length > 500) {
        feedback.textContent = "Escribe una reseña de entre 10 y 500 caracteres.";
        feedback.className = "platform-review-feedback is-error";
        submit.disabled = false;
        return;
      }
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
        submit.textContent = "Publicar reseña";
        return;
      }
      form.reset();
      feedback.textContent = "¡Gracias por compartir tu experiencia con CubaRed!";
      feedback.className = "platform-review-feedback is-success";
      panel?.classList.remove("open");
      await loadReviews();
      await updateAccess(session);
    } catch (_) {
      feedback.textContent = "Ocurrió un problema de conexión. Inténtalo nuevamente.";
      feedback.className = "platform-review-feedback is-error";
      submit.disabled = false;
      submit.textContent = "Publicar reseña";
    }
  });

  loadReviews().catch(() => {
    feed.innerHTML = '<div class="platform-reviews-empty">No se pudieron cargar las reseñas en este momento.</div>';
  });
  client.auth.onAuthStateChange((_event, session) => {
    setTimeout(() => { updateAccess(session).catch(() => {}); }, 0);
  });
})();
