(() => {
  "use strict";
  const SUPABASE_URL = "https://auocjrjxauoeyrbrmxhy.supabase.co";
  const KEY = "sb_publishable_4erIFajLhkb8T0iRuNFhxw__o8h8jjQ";
  const BUCKET = "cubared-store-media";
  const MAX_IMAGE_SIZE = 5 * 1024 * 1024;
  const ALLOWED_TYPES = ["image/jpeg", "image/png", "image/webp", "image/avif"];
  const supa = window.supabase && window.supabase.createClient(SUPABASE_URL, KEY);
  const $ = (id) => document.getElementById(id);
  const provinces = ["Pinar del Río","Artemisa","La Habana","Mayabeque","Matanzas","Villa Clara","Cienfuegos","Sancti Spíritus","Ciego de Ávila","Camagüey","Las Tunas","Holguín","Granma","Santiago de Cuba","Guantánamo","Isla de la Juventud"];
  let currentUser = null, currentStore = null, currentProducts = [];

  function esc(value) {
    return String(value == null ? "" : value).replace(/[&<>"']/g, (c) => ({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
  }
  function imageUrl(path) {
    return path ? supa.storage.from(BUCKET).getPublicUrl(path).data.publicUrl : "";
  }
  function showMessage(message, type) {
    const el = $("store-message");
    if (!el) return;
    el.textContent = message;
    el.className = "store-message is-visible " + (type || "info");
  }
  function clearMessage() {
    const el = $("store-message");
    if (el) { el.textContent = ""; el.className = "store-message"; }
  }
  function busy(form, state, label) {
    const button = form.querySelector('[type="submit"]');
    if (!button) return;
    if (state) { button.dataset.originalText = button.textContent; button.textContent = label; button.disabled = true; }
    else { button.textContent = button.dataset.originalText || button.textContent; button.disabled = false; }
  }
  function validateImage(file, required) {
    if (!file) { if (required) throw new Error("Selecciona una foto para la portada de tu tienda."); return; }
    if (ALLOWED_TYPES.indexOf(file.type) < 0) throw new Error("La imagen debe ser JPG, PNG, WEBP o AVIF.");
    if (file.size > MAX_IMAGE_SIZE) throw new Error("La imagen no puede superar los 5 MB.");
  }
  function extensionFor(file) {
    return {"image/jpeg":"jpg","image/png":"png","image/webp":"webp","image/avif":"avif"}[file.type];
  }
  async function uploadImage(file, path) {
    const result = await supa.storage.from(BUCKET).upload(path, file, {cacheControl:"3600",upsert:false,contentType:file.type});
    if (result.error) throw result.error;
    return path;
  }
  function setPanelMode(mode) {
    $("store-loading").hidden = mode !== "loading";
    $("store-login-required").hidden = mode !== "login";
    $("store-create-card").hidden = mode !== "create";
    $("store-manage").hidden = mode !== "manage";
    if (mode !== "error") clearMessage();
  }
  function populateProvinces() {
    const select = $("store-province");
    if (!select || select.options.length > 1) return;
    provinces.forEach((province) => {
      const option = document.createElement("option");
      option.value = province; option.textContent = province; select.appendChild(option);
    });
  }
  function locationText(store) { return [store.municipality,store.province].filter(Boolean).join(", "); }

  function renderProducts(products, targetId, ownerView) {
    const target = $(targetId);
    if (!target) return;
    if (!products.length) { target.innerHTML = '<div class="store-products-empty">Todavía no has añadido productos.</div>'; return; }
    target.innerHTML = products.map((product) => {
      const url = imageUrl(product.image_path);
      return '<article class="managed-product">' +
        (url ? '<img src="' + esc(url) + '" alt="' + esc(product.name) + '" loading="lazy">' : '<div class="managed-product-placeholder">CR</div>') +
        '<div class="managed-product-copy"><strong>' + esc(product.name) + '</strong><span>' + esc(product.price_label || "Consultar") + '</span>' +
        (product.description ? '<p>' + esc(product.description) + '</p>' : '') + '</div>' +
        (ownerView ? '<button class="product-delete" type="button" data-remove-product="' + esc(product.id) + '" aria-label="Eliminar ' + esc(product.name) + '">Eliminar</button>' : '') +
        '</article>';
    }).join("");
  }
  async function loadOwnedProducts() {
    if (!currentStore) return;
    const result = await supa.from("products").select("id,store_id,name,description,price_label,image_path,created_at").eq("store_id",currentStore.id).order("created_at",{ascending:false});
    if (result.error) throw result.error;
    currentProducts = result.data || [];
    $("product-count").textContent = currentProducts.length + " de 5 productos";
    $("product-progress").style.width = Math.min(100,currentProducts.length / 5 * 100) + "%";
    $("product-submit").disabled = currentProducts.length >= 5;
    $("product-submit").textContent = currentProducts.length >= 5 ? "Límite del plan Gratis alcanzado" : "Añadir producto";
    renderProducts(currentProducts,"managed-products",true);
  }
  function renderOwnedStore() {
    $("owned-store-cover").src = imageUrl(currentStore.cover_image_path);
    $("owned-store-cover").alt = "Portada de " + currentStore.name;
    $("owned-store-name").textContent = currentStore.name;
    $("owned-store-location").textContent = locationText(currentStore);
    $("owned-store-description").textContent = currentStore.description || "Sin descripción";
    const reviewStyle = currentStore.review_style || "cards";
    const choice = document.querySelector('input[name="store-review-style"][value="' + reviewStyle + '"]');
    if (choice) choice.checked = true;
  }
  async function loadPanel(session) {
    currentUser = session && session.user ? session.user : null;
    if (!currentUser) { currentStore = null; currentProducts = []; setPanelMode("login"); return; }
    setPanelMode("loading");
    const result = await supa.from("stores").select("id,owner_id,name,description,email,whatsapp,province,municipality,cover_image_path,is_published,review_style,created_at").eq("owner_id",currentUser.id).maybeSingle();
    if (result.error) { setPanelMode("error"); showMessage("No se pudo cargar tu tienda. Comprueba tu conexión e inténtalo de nuevo.","error"); return; }
    if (!result.data) { currentStore = null; currentProducts = []; setPanelMode("create"); return; }
    currentStore = result.data;
    setPanelMode("manage");
    renderOwnedStore();
    try { await loadOwnedProducts(); }
    catch (error) { showMessage("La tienda cargó, pero no se pudieron consultar los productos.","error"); }
  }

  let directoryStores = [];
  let directoryProducts = new Map();
  let selectedProvince = "";


  async function showStoreDetail(storeId) {
    const store = directoryStores.find((item) => item.id === storeId);
    if (!store) return;
    const detail = $("store-detail"), grid = $("store-directory-grid"), empty = $("store-directory-empty");
    const directoryHeading = document.querySelector(".store-directory-heading");
    if (directoryHeading) directoryHeading.hidden = true;
    const products = directoryProducts.get(storeId) || [];
    const cover = imageUrl(store.cover_image_path);
    const digits = String(store.whatsapp || "").replace(/\\D/g,"");
    const wa = digits ? "https://wa.me/" + digits + "?text=" + encodeURIComponent("Hola, vi tu tienda en CubaRed.") : "";
    const style = ["cards","minimal","featured"].includes(store.review_style) ? store.review_style : "cards";
    detail.innerHTML = '<button class="store-detail-back" type="button" id="store-detail-back">← Volver a las tiendas</button>' +
      '<article class="store-detail-hero">' +
      '<img class="store-detail-cover" src="' + esc(cover) + '" alt="Foto de ' + esc(store.name) + '">' +
      '<div class="store-detail-info"><div class="public-store-location">' + esc(locationText(store)) + '</div>' +
      '<h2>' + esc(store.name) + '</h2><p>' + esc(store.description) + '</p>' +
      '<div class="store-detail-actions">' + (wa ? '<a class="store-contact store-contact-primary" href="' + esc(wa) + '" target="_blank" rel="noopener noreferrer">Contactar por WhatsApp ↗</a>' : '') +
      '<a class="store-contact" href="mailto:' + esc(store.email) + '">Enviar correo</a></div></div></article>' +
      '<div class="store-detail-products-heading"><h3>Productos</h3><span>' + products.length + (products.length === 1 ? ' producto' : ' productos') + '</span></div>' +
      (products.length ? '<div class="store-detail-products">' + products.map((product) => {
        const photo = imageUrl(product.image_path);
        return '<article class="store-detail-product">' +
          (photo ? '<img class="store-detail-product-image" src="' + esc(photo) + '" alt="' + esc(product.name) + '" loading="lazy">' : '<div class="store-detail-product-placeholder">CR</div>') +
          '<div class="store-detail-product-copy"><h4>' + esc(product.name) + '</h4>' +
          (product.description ? '<p>' + esc(product.description) + '</p>' : '') +
          '<span class="store-detail-product-price">' + esc(product.price_label || "Consultar") + '</span></div></article>';
      }).join("") + '</div>' : '<div class="store-detail-empty">Esta tienda todavía no ha añadido productos.</div>') +
      '<section class="store-reviews store-reviews-style-' + style + '" id="store-reviews"><div class="store-reviews-heading"><h3>Reseñas de clientes</h3><span class="store-reviews-summary" id="store-reviews-summary">Cargando opiniones…</span></div><div id="store-review-content"></div></section>';
    grid.hidden = true;
    empty.hidden = true;
    detail.hidden = false;
    detail.scrollIntoView({behavior:"smooth",block:"start"});
    await loadAndRenderReviews(store);
  }

  async function loadAndRenderReviews(store) {
    const target = $("store-review-content");
    const summary = $("store-reviews-summary");
    if (!target) return;
    $("add-store-review")?.remove();
    const cta = document.createElement("button");
    cta.type = "button";
    cta.id = "add-store-review";
    cta.className = "account-primary store-review-cta";
    cta.textContent = "Añadir reseña";
    cta.addEventListener("click", () => {
      const destination = target.querySelector("#store-review-form, .store-review-login") || target;
      destination.scrollIntoView({behavior:"smooth",block:"center"});
      destination.classList.add("store-review-highlight");
      window.setTimeout(() => destination.classList.remove("store-review-highlight"),1600);
      const firstField = destination.querySelector("input,select,textarea");
      if (firstField) firstField.focus({preventScroll:true});
    });
    const heading = $("store-reviews")?.querySelector(".store-reviews-heading");
    if (heading) heading.insertAdjacentElement("afterend", cta);
    target.innerHTML = '<div class="store-reviews-empty">Cargando reseñas…</div>';
    const result = await supa.from("store_reviews").select("id,user_id,author_name,rating,comment,created_at").eq("store_id",store.id).order("created_at",{ascending:false});
    if (result.error) {
      const owner = currentUser && currentUser.id === store.owner_id;
      let fallbackForm = "";
      if (owner) {
        fallbackForm = '<div class="store-review-login">Esta es tu tienda. Puedes consultar las opiniones de tus clientes aquí.</div>';
      } else if (!currentUser) {
        fallbackForm = '<div class="store-review-login">Para dejar una reseña, <a href="#mi-cuenta" data-view-target="account">inicia sesión o crea tu cuenta</a>.</div>';
      } else {
        const fallbackName = currentUser.user_metadata?.display_name || (currentUser.email ? currentUser.email.split("@")[0] : "");
        fallbackForm = '<form id="store-review-form" class="store-review-form" data-store-id="' + esc(store.id) + '">' +
          '<h4>Comparte tu experiencia</h4><div class="store-review-form-grid">' +
          '<div class="store-review-field"><label for="review-author">Tu nombre</label><input id="review-author" name="author_name" maxlength="80" required value="' + esc(fallbackName) + '"></div>' +
          '<div class="store-review-field"><label for="review-rating">Valoración</label><select id="review-rating" name="rating" required><option value="5">★★★★★ · Excelente</option><option value="4">★★★★ · Muy buena</option><option value="3">★★★ · Buena</option><option value="2">★★ · Regular</option><option value="1">★ · Puede mejorar</option></select></div>' +
          '<div class="store-review-field store-review-field-wide"><label for="review-comment">Tu opinión</label><textarea id="review-comment" name="comment" maxlength="1000" minlength="5" placeholder="Escribe aquí tu reseña…" required></textarea></div></div>' +
          '<button class="account-primary store-review-submit" type="submit">Enviar reseña</button><span class="review-style-status" id="review-submit-status" role="status" aria-live="polite"></span></form>';
      }
      target.innerHTML = fallbackForm + '<div class="store-reviews-empty">Las opiniones no se pudieron cargar, pero puedes escribir tu reseña aquí.</div>';
      if (summary) summary.textContent = "Opiniones temporalmente no disponibles";
      return;
    }
    const reviews = result.data || [];
    const average = reviews.length ? reviews.reduce((sum,item)=>sum+Number(item.rating),0)/reviews.length : 0;
    if (summary) summary.textContent = reviews.length ? average.toFixed(1) + " ★ · " + reviews.length + (reviews.length===1?" opinión":" opiniones") : "Aún sin reseñas";
    const owner = currentUser && currentUser.id === store.owner_id;
    const myReview = currentUser ? reviews.find(item=>item.user_id===currentUser.id) : null;
    let form = "";
    if (owner) {
      form = '<div class="store-review-login">Esta es tu tienda. Puedes consultar las opiniones de tus clientes aquí.</div>';
    } else if (!currentUser) {
      form = '<div class="store-review-login">Para dejar una reseña, <a href="#mi-cuenta" data-view-target="account">inicia sesión o crea tu cuenta</a>.</div>';
    } else {
      const fallbackName = currentUser.user_metadata?.display_name || (currentUser.email ? currentUser.email.split("@")[0] : "");
      form = '<form id="store-review-form" class="store-review-form" data-store-id="' + esc(store.id) + '">' +
        '<h4>' + (myReview ? "Actualizar mi reseña" : "Comparte tu experiencia") + '</h4>' +
        '<div class="store-review-form-grid">' +
        '<div class="store-review-field"><label for="review-author">Tu nombre</label><input id="review-author" name="author_name" maxlength="80" required value="' + esc(myReview ? myReview.author_name : fallbackName) + '"></div>' +
        '<div class="store-review-field"><label for="review-rating">Valoración</label><select id="review-rating" name="rating" required><option value="5">★★★★★ · Excelente</option><option value="4">★★★★ · Muy buena</option><option value="3">★★★ · Buena</option><option value="2">★★ · Regular</option><option value="1">★ · Puede mejorar</option></select></div>' +
        '<div class="store-review-field store-review-field-wide"><label for="review-comment">Tu opinión</label><textarea id="review-comment" name="comment" maxlength="1000" minlength="5" placeholder="Cuéntales a otros clientes cómo fue tu experiencia…" required>' + esc(myReview ? myReview.comment : "") + '</textarea></div></div>' +
        '<button class="account-primary store-review-submit" type="submit">' + (myReview ? "Guardar cambios" : "Publicar reseña") + '</button><span class="review-style-status" id="review-submit-status" role="status" aria-live="polite"></span></form>';
      if (myReview) {
        const selectMarkup = '<option value="5">★★★★★ · Excelente</option><option value="4">★★★★ · Muy buena</option><option value="3">★★★ · Buena</option><option value="2">★★ · Regular</option><option value="1">★ · Puede mejorar</option>';
        form=form.replace(selectMarkup,selectMarkup.replace('value="'+myReview.rating+'"','value="'+myReview.rating+'" selected'));
      }
    }
    const list = reviews.length ? '<div class="store-review-list">' + reviews.map(review => {
      const stars = "★".repeat(Number(review.rating)) + "☆".repeat(5-Number(review.rating));
      const date = new Date(review.created_at).toLocaleDateString("es",{year:"numeric",month:"short",day:"numeric"});
      return '<article class="store-review-item"><div class="store-review-author"><strong>' + esc(review.author_name) + '</strong><span class="store-review-stars" aria-label="' + review.rating + ' de 5 estrellas">' + stars + '</span></div><p>' + esc(review.comment) + '</p><span class="store-review-date">' + esc(date) + '</span></article>';
    }).join("") + '</div>' : '<div class="store-reviews-empty">Sé el primero en compartir tu experiencia con esta tienda.</div>';
    target.innerHTML = form + list;
    const reviewButton = $("add-store-review");
    if (reviewButton) reviewButton.textContent = myReview ? "Editar mi reseña" : "Añadir reseña";
  }
  function showStoreDirectory() {
    $("store-detail").hidden = true;
    const directoryHeading = document.querySelector(".store-directory-heading");
    if (directoryHeading) directoryHeading.hidden = false;
    $("store-directory-grid").hidden = false;
    $("store-directory-empty").hidden = directoryStores.length > 0;
    $("store-directory-grid").scrollIntoView({behavior:"smooth",block:"start"});
  } 
  $("save-review-style")?.addEventListener("click",async () => {
    if (!currentStore) return;
    const selected = document.querySelector('input[name="store-review-style"]:checked');
    const status = $("review-style-status");
    if (!selected) { if(status) status.textContent = "Selecciona un diseño."; return; }
    const button = $("save-review-style");
    button.disabled = true; button.textContent = "Guardando…";
    const result = await supa.from("stores").update({review_style:selected.value}).eq("id",currentStore.id).eq("owner_id",currentUser.id);
    button.disabled = false; button.textContent = "Guardar diseño";
    if (result.error) { if(status) status.textContent = "No se pudo guardar. Inténtalo de nuevo."; return; }
    currentStore.review_style = selected.value;
    const directoryStore = directoryStores.find(item=>item.id===currentStore.id);
    if (directoryStore) directoryStore.review_style = selected.value;
    if(status) status.textContent = "Diseño guardado.";
  });

  document.addEventListener("submit",async (event) => {
    const form = event.target;
    if (!form || form.id !== "store-review-form") return;
    event.preventDefault();
    if (!currentUser) return;
    const button = form.querySelector('[type="submit"]');
    const status = $("review-submit-status");
    const values = new FormData(form);
    const authorName = String(values.get("author_name")||"").trim();
    const comment = String(values.get("comment")||"").trim();
    const rating = Number(values.get("rating"));
    if (authorName.length<2 || authorName.length>80 || comment.length<5 || comment.length>1000 || !Number.isInteger(rating) || rating<1 || rating>5) {
      if(status) status.textContent = "Revisa el nombre, la valoración y el comentario.";
      return;
    }
    button.disabled = true; button.textContent = "Publicando…";
    const result = await supa.from("store_reviews").upsert({
      store_id:form.dataset.storeId,user_id:currentUser.id,author_name:authorName,rating,comment
    },{onConflict:"store_id,user_id"});
    button.disabled = false; button.textContent = "Publicar reseña";
    if (result.error) {
      if(status) status.textContent = "No se pudo publicar. Comprueba que no sea tu propia tienda e inténtalo de nuevo.";
      return;
    }
    const store = directoryStores.find(item=>item.id===form.dataset.storeId);
    if (store) await loadAndRenderReviews(store);
  });


  function normalizeDirectoryText(value) {
    return String(value || "").toLocaleLowerCase("es").normalize("NFD").replace(/[\\u0300-\\u036f]/g,"").trim();
  }
  function renderProvinceFilters() {
    const target = $("store-province-list");
    if (!target) return;
    const counts = new Map();
    directoryStores.forEach((store) => {
      const province = String(store.province || "").trim();
      if (province) counts.set(province,(counts.get(province)||0)+1);
    });
    const ordered = provinces.filter((province) => counts.has(province));
    target.innerHTML = '<button class="store-province-filter" type="button" data-province-filter="" aria-pressed="' + (!selectedProvince) + '">Todas</button>' +
      ordered.map((province) => '<button class="store-province-filter" type="button" data-province-filter="' + esc(province) + '" aria-pressed="' + (selectedProvince===province) + '">' + esc(province) + ' · ' + counts.get(province) + '</button>').join("");
  }
  function renderDirectoryResults() {
    const grid = $("store-directory-grid"), empty = $("store-directory-empty");
    const search = normalizeDirectoryText($("store-directory-search")?.value || "");
    const filtered = directoryStores.filter((store) => {
      const provinceMatch = !selectedProvince || store.province === selectedProvince;
      const haystack = normalizeDirectoryText([store.name,store.province,store.municipality].join(" "));
      return provinceMatch && (!search || haystack.includes(search));
    });
    if (!grid || !empty) return;
    grid.innerHTML = filtered.map((store) => {
      const cover = imageUrl(store.cover_image_path);
      return '<article class="public-store-card" role="button" tabindex="0" data-open-store="' + esc(store.id) + '" aria-label="Ver tienda ' + esc(store.name) + '">' +
        '<img class="public-store-cover" src="' + esc(cover) + '" alt="" loading="lazy">' +
        '<div class="public-store-body"><h2>' + esc(store.name) + '</h2>' +
        '<div class="public-store-location">' + esc(locationText(store)) + '</div></div></article>';
    }).join("");
    grid.hidden = filtered.length === 0;
    empty.hidden = filtered.length > 0;
    empty.textContent = directoryStores.length === 0 ? "Todavía no hay tiendas publicadas." : "No encontramos tiendas con esa búsqueda. Prueba otra provincia o nombre.";
    const total = $("store-directory-total");
    if (total) total.textContent = String(directoryStores.length);
    renderProvinceFilters();
  }
  async function loadDirectory() {
    const grid = $("store-directory-grid"), empty = $("store-directory-empty");
    if (!grid || !empty || !supa) return;
    const result = await supa.from("stores").select("id,owner_id,name,description,email,whatsapp,province,municipality,cover_image_path,review_style,created_at").eq("is_published",true).order("created_at",{ascending:false});
    if (result.error) { grid.innerHTML = ""; empty.hidden = false; empty.textContent = "No se pudieron cargar las tiendas. Inténtalo de nuevo."; return; }
    directoryStores = result.data || [];
    directoryProducts = new Map();
    selectedProvince = "";
    if (directoryStores.length) {
      const ids = directoryStores.map((store) => store.id);
      const productResult = await supa.from("products").select("id,store_id,name,description,price_label,image_path,created_at").in("store_id",ids).order("created_at",{ascending:false});
      (productResult.data || []).forEach((product) => {
        if (!directoryProducts.has(product.store_id)) directoryProducts.set(product.store_id,[]);
        directoryProducts.get(product.store_id).push(product);
      });
    }
    renderDirectoryResults();
    $("store-detail").hidden = true;
  }

  // Búsqueda y filtros del directorio, sin salir de index.html.
  $("store-directory-search")?.addEventListener("input",renderDirectoryResults);
  $("store-province-list")?.addEventListener("click",(event) => {
    const button = event.target.closest("[data-province-filter]");
    if (!button) return;
    selectedProvince = button.dataset.provinceFilter || "";
    renderDirectoryResults();
  });

  // Navegación interna del directorio: permanece siempre dentro de index.html.
  document.addEventListener("click",(event) => {
    const card = event.target.closest("[data-open-store]");
    if (card) {
      event.preventDefault();
      showStoreDetail(card.dataset.openStore);
      return;
    }
    if (event.target.closest("#store-detail-back")) {
      event.preventDefault();
      showStoreDirectory();
    }
  });
  document.addEventListener("keydown",(event) => {
    if (event.key !== "Enter" && event.key !== " ") return;
    const card = event.target.closest && event.target.closest("[data-open-store]");
    if (!card) return;
    event.preventDefault();
    showStoreDetail(card.dataset.openStore);
  });

  const createForm = $("store-create-form");
  if (createForm) createForm.addEventListener("submit", async (event) => {
    event.preventDefault(); clearMessage();
    if (!currentUser) return setPanelMode("login");
    const file = $("store-cover-file").files[0];
    try { validateImage(file,true); } catch (error) { return showMessage(error.message,"error"); }
    const name = $("store-name").value.trim();
    const description = $("store-description").value.trim();
    const email = $("store-email").value.trim().toLowerCase();
    const whatsapp = $("store-whatsapp").value.trim();
    const province = $("store-province").value;
    const municipality = $("store-municipality").value.trim();
    if (!name || !description || !email || !whatsapp || !province || !municipality) return showMessage("Completa todos los datos de tu tienda.","error");
    if (!$("store-email").checkValidity()) return showMessage("Escribe un correo electrónico válido.","error");
    if (!/^[+]?[0-9 ()-]{7,24}$/.test(whatsapp)) return showMessage("Escribe un número de WhatsApp válido, con su código de país.","error");
    busy(createForm,true,"Creando tienda…");
    let createdStore = null, uploadedPath = null;
    try {
      const newStoreId = crypto.randomUUID();
      uploadedPath = currentUser.id + "/" + newStoreId + "/cover-" + crypto.randomUUID() + "." + extensionFor(file);
      await uploadImage(file,uploadedPath);
      const result = await supa.from("stores").insert({id:newStoreId,owner_id:currentUser.id,name,description,email,whatsapp,province,municipality,cover_image_path:uploadedPath})
        .select("id,owner_id,name,description,email,whatsapp,province,municipality,cover_image_path,is_published,created_at").single();
      if (result.error) throw result.error;
      createdStore = result.data;
      currentStore = result.data;
      createForm.reset(); $("store-cover-filename").textContent = "Ninguna imagen seleccionada";
      setPanelMode("manage"); renderOwnedStore(); await loadOwnedProducts(); await loadDirectory();
      showMessage("¡Tu tienda ya está creada y aparece en Tiendas!","success");
    } catch (error) {
      if (uploadedPath) await supa.storage.from(BUCKET).remove([uploadedPath]);
      if (createdStore) await supa.from("stores").delete().eq("id",createdStore.id).eq("owner_id",currentUser.id);
      const message = error && error.message ? error.message : "";
      showMessage(message.indexOf("duplicate key") >= 0 ? "Ya tienes una tienda creada en esta cuenta." : "No se pudo crear la tienda: " + (message || "comprueba tu conexión"),"error");
    } finally { busy(createForm,false); }
  });

  const productForm = $("product-create-form");
  if (productForm) productForm.addEventListener("submit", async (event) => {
    event.preventDefault(); clearMessage();
    if (!currentUser || !currentStore) return;
    if (currentProducts.length >= 5) return showMessage("El plan Gratis permite hasta 5 productos.","error");
    const file = $("product-image-file").files[0];
    try { validateImage(file,false); } catch (error) { return showMessage(error.message,"error"); }
    const name = $("product-name").value.trim();
    const description = $("product-description").value.trim();
    const price = $("product-price").value.trim() || "Consultar";
    if (!name) return showMessage("Escribe el nombre del producto.","error");
    busy(productForm,true,"Guardando producto…");
    let uploadedPath = null;
    try {
      if (file) {
        uploadedPath = currentUser.id + "/" + currentStore.id + "/products/" + crypto.randomUUID() + "." + extensionFor(file);
        await uploadImage(file,uploadedPath);
      }
      const result = await supa.from("products").insert({store_id:currentStore.id,name,description,price_label:price,image_path:uploadedPath});
      if (result.error) throw result.error;
      productForm.reset(); $("product-image-filename").textContent = "Foto opcional";
      await loadOwnedProducts(); await loadDirectory();
      showMessage("Producto añadido correctamente.","success");
    } catch (error) {
      if (uploadedPath) await supa.storage.from(BUCKET).remove([uploadedPath]);
      const message = error && error.message ? error.message : "";
      showMessage(message.indexOf("FREE_PRODUCT_LIMIT_REACHED") >= 0 ? "Alcanzaste el límite de 5 productos del plan Gratis." : "No se pudo guardar el producto: " + (message || "comprueba tu conexión"),"error");
    } finally { busy(productForm,false); }
  });

  $("managed-products")?.addEventListener("click",async (event) => {
    const button = event.target.closest("[data-remove-product]");
    if (!button || !currentStore) return;
    const product = currentProducts.find((item) => item.id === button.dataset.removeProduct);
    if (!product) return;
    button.disabled = true; button.textContent = "Eliminando…";
    if (product.image_path) {
      const removed = await supa.storage.from(BUCKET).remove([product.image_path]);
      if (removed.error) { button.disabled = false; button.textContent = "Eliminar"; return showMessage("No se pudo eliminar la foto del producto. Inténtalo de nuevo.","error"); }
    }
    const result = await supa.from("products").delete().eq("id",product.id).eq("store_id",currentStore.id);
    if (result.error) { button.disabled = false; button.textContent = "Eliminar"; return showMessage("No se pudo eliminar el producto.","error"); }
    await loadOwnedProducts(); await loadDirectory(); showMessage("Producto eliminado.","success");
  });

  $("store-cover-file")?.addEventListener("change",(event) => {
    const file = event.target.files[0]; $("store-cover-filename").textContent = file ? file.name : "Ninguna imagen seleccionada";
  });
  $("product-image-file")?.addEventListener("change",(event) => {
    const file = event.target.files[0]; $("product-image-filename").textContent = file ? file.name : "Foto opcional";
  });

  if (!supa) { setPanelMode("login"); showMessage("No se pudo cargar el servicio de tiendas. Comprueba tu conexión.","error"); return; }
  populateProvinces();
  loadDirectory();
  supa.auth.getSession().then((result) => loadPanel(result.data.session));
  supa.auth.onAuthStateChange((_event,session) => loadPanel(session));
})();