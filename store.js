(() => {
  "use strict";
  const SUPABASE_URL = "https://auocjrjxauoeyrbrmxhy.supabase.co";
  const KEY = "sb_publishable_4erIFajLhkb8T0iRuNFhxw__o8h8jjQ";
  const BUCKET = "cubared-store-media";
  const MAX_IMAGE_SIZE = 5 * 1024 * 1024;
  const ALLOWED_TYPES = ["image/jpeg", "image/png", "image/webp", "image/avif"];
  const supa = window.cubaRedSupabase || (window.supabase && window.supabase.createClient(SUPABASE_URL, KEY));
  const $ = (id) => document.getElementById(id);
  const provinces = ["Pinar del Río","Artemisa","La Habana","Mayabeque","Matanzas","Villa Clara","Cienfuegos","Sancti Spíritus","Ciego de Ávila","Camagüey","Las Tunas","Holguín","Granma","Santiago de Cuba","Guantánamo","Isla de la Juventud"];
  let currentUser = null, currentStore = null, currentProducts = [], currentPlan = {label:"Gratis",limit:5};
  const THEME_PRESETS = {
    cubared:{label:"CubaRed · Azul y rojo",primary:"#123B70",accent:"#D62839"},
    ocean:{label:"Océano · Azul y turquesa",primary:"#124E78",accent:"#16A6C7"},
    forest:{label:"Naturaleza · Verde y esmeralda",primary:"#245B45",accent:"#2FA77A"},
    graphite:{label:"Grafito · Carbón y plata",primary:"#303846",accent:"#8795A8"},
    sunset:{label:"Atardecer · Violeta y coral",primary:"#593A83",accent:"#E16A75"}
  };
  function validHex(value){return /^#[0-9A-Fa-f]{6}$/.test(String(value||""));}
  function themeColors(store){
    const preset=THEME_PRESETS[store?.theme_preset]||THEME_PRESETS.cubared;
    if(store?.theme_preset==="custom"&&validHex(store.theme_primary)&&validHex(store.theme_accent))
      return {primary:store.theme_primary,accent:store.theme_accent};
    return preset;
  }
  function themeStyle(store){
    const colors=themeColors(store);
    return "--store-primary:"+colors.primary+";--store-accent:"+colors.accent;
  }
  function allowedThemes(){
    if(currentPlan.label==="Básico")return ["cubared","ocean"];
    if(currentPlan.label==="Pro")return ["cubared","ocean","forest","graphite"];
    if(currentPlan.label==="Ultra"||currentPlan.label==="Socio")return Object.keys(THEME_PRESETS);
    return ["cubared"];
  }
  function populateThemeEditor(){
    const select=$("edit-store-theme"),note=$("edit-store-theme-note"),options=$("edit-store-theme-options");
    if(!select)return;
    const allowed=allowedThemes(),active=currentStore?.theme_preset||"cubared";
    const selected=allowed.includes(active)||(active==="custom"&&currentPlan.label==="Socio")?active:"cubared";
    select.innerHTML=Object.keys(THEME_PRESETS).map(key=>'<option value="'+key+'">'+esc(THEME_PRESETS[key].label)+'</option>').join("")+'<option value="custom">Colores personalizados · Plan Socio</option>';
    select.value=selected;
    if(options){
      const keys=allowed.slice();
      options.innerHTML=keys.map(key=>{
        const theme=THEME_PRESETS[key];
        return '<label class="store-theme-choice"><input type="radio" name="store-theme-choice" value="'+key+'" '+(selected===key?"checked":"")+'><span class="store-theme-swatches"><i style="background:'+theme.primary+'"></i><i style="background:'+theme.accent+'"></i></span><strong>'+esc(theme.label)+'</strong><small>Disponible en '+esc(currentPlan.label)+'</small></label>';
      }).join("")+(currentPlan.label==="Socio"?'<label class="store-theme-choice"><input type="radio" name="store-theme-choice" value="custom" '+(selected==="custom"?"checked":"")+'><span class="store-theme-swatches"><i style="background:var(--custom-primary,#123b70)"></i><i style="background:var(--custom-accent,#d62839)"></i></span><strong>Colores personalizados</strong><small>Elige tus propios tonos</small></label>':"");
    }
    if(note)note.textContent=currentPlan.label==="Gratis"?"Gratis incluye la identidad clásica de CubaRed.":currentPlan.label==="Básico"?"Básico incluye 2 combinaciones de colores.":currentPlan.label==="Pro"?"Pro incluye 4 combinaciones de colores.":currentPlan.label==="Ultra"?"Ultra incluye todas las combinaciones disponibles.":"Socio incluye todas las combinaciones y colores personalizados.";
    const custom=$("edit-store-custom-colors");
    if(custom)custom.hidden=select.value!=="custom";
    if($("edit-store-primary"))$("edit-store-primary").value=validHex(currentStore?.theme_primary)?currentStore.theme_primary:"#123B70";
    if($("edit-store-accent"))$("edit-store-accent").value=validHex(currentStore?.theme_accent)?currentStore.theme_accent:"#D62839";
    if(options){
      options.style.setProperty("--custom-primary",$("edit-store-primary")?.value||"#123B70");
      options.style.setProperty("--custom-accent",$("edit-store-accent")?.value||"#D62839");
    }
  }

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
    ["store-province","edit-store-province"].forEach((id) => {
      const select=$(id);
      if(!select||select.options.length>1)return;
      provinces.forEach((province)=>{
        const option=document.createElement("option");
        option.value=province;option.textContent=province;select.appendChild(option);
      });
    });
  }
  function locationText(store) { return [store.municipality,store.province].filter(Boolean).join(", "); }

  function renderProducts(products, targetId, ownerView) {
    const target = $(targetId);
    if (!target) return;
    if (!products.length) { target.innerHTML = '<div class="store-products-empty">Todavía no has añadido productos.</div>'; return; }
    target.innerHTML = products.map((product) => {
      const url = imageUrl(product.image_path);
      const frame = ["none","soft","strong"].includes(product.frame_style) ? product.frame_style : "soft";
      return '<article class="managed-product managed-product-frame-' + frame + '"' + (ownerView ? ' draggable="true" data-product-card="' + esc(product.id) + '"' : '') + '>' +
        (url ? '<img src="' + esc(url) + '" alt="' + esc(product.name) + '" loading="lazy">' : '<div class="managed-product-placeholder">CR</div>') +
        '<div class="managed-product-copy"><strong>' + esc(product.name) + '</strong><span>' + esc(product.price_label || "Consultar") + '</span>' +
        (product.description ? '<p>' + esc(product.description) + '</p>' : '') + '</div>' +
        (ownerView ? '<div class="managed-product-actions"><span class="product-drag-handle" aria-hidden="true">⠿ Mover</span><span class="product-order-controls"><button type="button" data-move-product="up" data-product-id="' + esc(product.id) + '" aria-label="Mover ' + esc(product.name) + ' arriba">↑</button><button type="button" data-move-product="down" data-product-id="' + esc(product.id) + '" aria-label="Mover ' + esc(product.name) + ' abajo">↓</button></span><button class="product-edit" type="button" data-edit-product="' + esc(product.id) + '">Editar</button><button class="product-delete" type="button" data-remove-product="' + esc(product.id) + '" aria-label="Eliminar ' + esc(product.name) + '">Eliminar</button></div>' : '') +
        '</article>';
    }).join("");
  }
  async function requireActiveSession(expectedUserId) {
    if (window.cubaRedAuthReady === false && window.cubaRedSessionReady) {
      await withTimeout(window.cubaRedSessionReady,12000);
    }
    const result = await supa.auth.getSession();
    if (result.error) throw result.error;
    const session = result.data?.session || null;
    if (!session?.user || !session.access_token || (expectedUserId && session.user.id !== expectedUserId)) {
      throw new Error("Tu sesión no está activa en este momento. Cierra sesión, vuelve a entrar y después guarda los cambios.");
    }
    observedPanelSession = session;
    window.cubaRedSession = session;
    currentUser = session.user;
    return session;
  }

  async function refreshCurrentPlan() {
    currentPlan = {label:"Gratis",limit:5};
    if (currentUser) {
      const sessionState = await supa.auth.getSession();
      const session = sessionState.data?.session || null;
      if (session?.user?.id === currentUser.id && session.access_token) {
      const subscription = await supa.from("plan_subscriptions").select("plan_code,product_limit,expires_at").eq("user_id",currentUser.id).maybeSingle();
      if (!subscription.error && subscription.data && new Date(subscription.data.expires_at) > new Date()) {
        const labels = {basico:"Básico",pro:"Pro",ultra:"Ultra",socio:"Socio"};
        const limits = {basico:20,pro:45,ultra:80,socio:5};
        currentPlan = {
          label:labels[subscription.data.plan_code] || "Gratis",
          limit:subscription.data.product_limit || limits[subscription.data.plan_code] || 5
        };
      }
      }
    }
    const planClasses = {Gratis:"plan-free",Básico:"plan-basic",Pro:"plan-pro",Ultra:"plan-ultra",Socio:"plan-partner"};
    const planClass = planClasses[currentPlan.label] || "plan-free";
    document.querySelectorAll(".store-plan-pill").forEach((pill) => {
      pill.textContent = "PLAN " + currentPlan.label.toLocaleUpperCase("es");
      pill.classList.remove("plan-free","plan-basic","plan-pro","plan-ultra","plan-partner");
      pill.classList.add(planClass);
    });
    const planLabel = $("current-plan-label");
    if (planLabel) {
      planLabel.textContent = "Plan " + currentPlan.label;
      planLabel.classList.remove("plan-free","plan-basic","plan-pro","plan-ultra","plan-partner");
      planLabel.classList.add(planClass);
    }
    const progress = $("product-progress");
    if (progress && progress.parentElement) {
      progress.parentElement.classList.remove("plan-free","plan-basic","plan-pro","plan-ultra","plan-partner");
      progress.parentElement.classList.add(planClass);
    }
    return currentPlan;
  }
  async function loadOwnedProducts() {
    if (!currentStore) return;
    const result = await supa.from("products").select("id,store_id,name,description,price_label,image_path,frame_style,display_order,created_at").eq("store_id",currentStore.id).order("display_order",{ascending:true}).order("created_at",{ascending:false});
    if (result.error) throw result.error;
    currentProducts = result.data || [];
    const productLimit = currentPlan.limit;
    const planLabel = currentPlan.label;
    $("product-count").textContent = currentProducts.length + " de " + productLimit + " productos · Plan " + planLabel;
    $("product-progress").style.width = Math.min(100,currentProducts.length / productLimit * 100) + "%";
    $("product-submit").disabled = currentProducts.length >= productLimit;
    $("product-submit").textContent = currentProducts.length >= productLimit ? "Límite de " + productLimit + " productos alcanzado" : "Añadir producto";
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
    const fields={"edit-store-name":currentStore.name,"edit-store-description":currentStore.description,"edit-store-email":currentStore.email,"edit-store-whatsapp":currentStore.whatsapp,"edit-store-province":currentStore.province,"edit-store-municipality":currentStore.municipality,"edit-store-background-color":currentStore.page_background_color||"#F5F7FA","edit-store-button-style":currentStore.button_style||"solid","edit-store-frame-style":currentStore.frame_style||"soft"};
    Object.entries(fields).forEach(([id,value])=>{if($(id))$(id).value=value||"";});
    populateThemeEditor();
    renderDesignPreview();
  }
  function renderDesignPreview(){
    if(!currentStore)return;
    const preview=$("store-design-preview");
    if(!preview)return;
    const themeValue=$("edit-store-theme")?.value||currentStore.theme_preset||"cubared";
    const colors=themeValue==="custom"
      ? {primary:$("edit-store-primary")?.value||"#123B70",accent:$("edit-store-accent")?.value||"#D62839"}
      : (THEME_PRESETS[themeValue]||themeColors(currentStore));
    const bg=$("edit-store-background-color")?.value||currentStore.page_background_color||"#F5F7FA";
    const buttonStyle=$("edit-store-button-style")?.value||currentStore.button_style||"solid";
    const frameStyle=$("edit-store-frame-style")?.value||currentStore.frame_style||"soft";
    const reviewStyle=document.querySelector('input[name="store-review-style"]:checked')?.value||currentStore.review_style||"cards";
    preview.style.setProperty("--preview-primary",colors.primary);
    preview.style.setProperty("--preview-accent",colors.accent);
    preview.style.setProperty("--preview-bg",bg);
    preview.dataset.buttonStyle=buttonStyle;
    preview.dataset.frameStyle=frameStyle;
    preview.dataset.reviewStyle=reviewStyle;
    const previewName=$("store-design-preview-name");
    if(previewName)previewName.textContent=currentStore.name||"Mi tienda";
    const label=$("store-design-preview-summary");
    if(label)label.textContent="Fondo "+bg.toUpperCase()+" · Botones "+({solid:"rellenos",outline:"contorno",pill:"redondeados"}[buttonStyle]||"rellenos");
    const swatches=$("store-design-preview-swatches");
    if(swatches)swatches.innerHTML='<i style="background:'+colors.primary+'"></i><i style="background:'+colors.accent+'"></i><i style="background:'+bg+';border:1px solid #d8e0ea"></i>';
    const previewPage=preview.querySelector(".store-design-preview-page");
    const savedBackground=currentStore.background_image_path?imageUrl(currentStore.background_image_path):"";
    if(previewPage){
      previewPage.style.backgroundImage=savedBackground?'linear-gradient(rgba(255,255,255,.82),rgba(255,255,255,.88)),url("'+savedBackground+'")':"none";
      previewPage.style.backgroundSize="cover";
      previewPage.style.backgroundPosition="center";
    }
    const backgroundFile=$("edit-store-background-image")?.files?.[0];
    if(backgroundFile&&previewPage){
      const reader=new FileReader();
      reader.onload=()=>{previewPage.style.backgroundImage='linear-gradient(rgba(255,255,255,.82),rgba(255,255,255,.88)),url("'+String(reader.result||"")+'")';};
      reader.readAsDataURL(backgroundFile);
    }
  }
  function withTimeout(promise,ms=15000){
    return new Promise((resolve,reject)=>{
      const timer=setTimeout(()=>reject(new Error("La consulta tardó demasiado.")),ms);
      Promise.resolve(promise).then(value=>{clearTimeout(timer);resolve(value);},error=>{clearTimeout(timer);reject(error);});
    });
  }
  let panelLoadVersion=0;
  let observedPanelSession=null;
  async function loadPanel(session) {
    const version=++panelLoadVersion;
    currentUser=session&&session.user?session.user:null;
    try{
      if(!currentUser){
        currentStore=null;currentProducts=[];currentPlan={label:"Gratis",limit:5};
        await refreshCurrentPlan();
        if(version===panelLoadVersion)setPanelMode("login");
        return;
      }
      setPanelMode("loading");
      await requireActiveSession(currentUser.id);
      await withTimeout(refreshCurrentPlan(),12000);
      if(version!==panelLoadVersion)return;
      const result=await withTimeout(supa.from("stores").select("id,owner_id,name,description,email,whatsapp,province,municipality,cover_image_path,background_image_path,page_background_color,button_style,frame_style,is_published,review_style,theme_preset,theme_primary,theme_accent,created_at").eq("owner_id",currentUser.id).maybeSingle(),15000);
      if(version!==panelLoadVersion)return;
      if(result.error){setPanelMode("error");showMessage("No se pudo cargar tu tienda. Comprueba tu conexión e inténtalo de nuevo.","error");return;}
      if(!result.data){currentStore=null;currentProducts=[];setPanelMode("create");return;}
      currentStore=result.data;
      setPanelMode("manage");
      renderOwnedStore();
      try{await withTimeout(loadOwnedProducts(),15000);}
      catch(error){if(version===panelLoadVersion)showMessage("La tienda cargó, pero no se pudieron consultar los productos. Puedes volver a intentarlo.","error");}
    }catch(error){
      if(version!==panelLoadVersion)return;
      setPanelMode("error");
      showMessage("La conexión tardó demasiado o no se pudo consultar tu tienda. Pulsa para volver a intentarlo.","error");
    }
  }

  let directoryStores = [];
  let directoryProducts = new Map();
  let selectedProvince = "";
  let activePublicStore = null;
  let publicCart = [];
  let cartVisible = false;


  function parseCartPrice(label) {
    const raw = String(label || "").trim();
    if (!raw || /consultar|a convenir|gratis|sin precio/i.test(raw)) return null;
    let value = raw.replace(/[^0-9,.-]/g, "");
    if (!value || !/[0-9]/.test(value)) return null;
    const comma = value.lastIndexOf(","), dot = value.lastIndexOf(".");
    if (comma >= 0 && dot >= 0) {
      const decimal = Math.max(comma, dot);
      const whole = value.slice(0, decimal).replace(/[,.]/g, "");
      const fraction = value.slice(decimal + 1).replace(/[,.]/g, "");
      value = whole + (fraction ? "." + fraction : "");
    } else if (comma >= 0 || dot >= 0) {
      const separator = comma >= 0 ? "," : ".";
      const parts = value.split(separator);
      if (parts.length > 2 || parts[parts.length - 1].length === 3) value = parts.join("");
      else value = parts[0] + "." + parts[1];
    }
    const number = Number(value);
    return Number.isFinite(number) ? number : null;
  }

  function formatCartNumber(value) {
    return new Intl.NumberFormat("es", {minimumFractionDigits:2,maximumFractionDigits:2}).format(value);
  }

  function renderPublicCart() {
    const panel = $("store-cart-panel");
    const count = $("store-cart-count");
    if (!panel) return;
    const quantity = publicCart.reduce((sum,item)=>sum+item.quantity,0);
    if (count) count.textContent = String(quantity);
    panel.hidden = !cartVisible;
    if (!activePublicStore) return;
    const items = publicCart.map(item => {
      const price = item.priceValue == null ? "Precio: " + esc(item.price_label || "Consultar") : "Precio unitario: " + esc(item.price_label || "Consultar");
      const subtotal = item.priceValue == null ? "Subtotal por confirmar" : "Subtotal: " + esc(formatCartNumber(item.priceValue * item.quantity));
      return '<div class="store-cart-item"><div><strong>' + esc(item.name) + '</strong><small>' + price + ' · ' + subtotal + '</small></div>' +
        '<div class="store-cart-controls"><button type="button" data-cart-qty="minus" data-product-id="' + esc(item.id) + '" aria-label="Restar una unidad">−</button><span>' + item.quantity + '</span><button type="button" data-cart-qty="plus" data-product-id="' + esc(item.id) + '" aria-label="Añadir una unidad">+</button><button type="button" data-cart-remove="' + esc(item.id) + '" aria-label="Quitar producto">×</button></div></div>';
    }).join("");
    const knownTotal = publicCart.every(item=>item.priceValue != null);
    const total = publicCart.reduce((sum,item)=>sum+(item.priceValue == null ? 0 : item.priceValue * item.quantity),0);
    const digits = String(activePublicStore.whatsapp || "").replace(/\D/g,"");
    const orderLines = publicCart.map((item,index) => (index+1) + ". " + item.name + " × " + item.quantity + "\n   Precio: " + (item.price_label || "Consultar") + (item.priceValue == null ? "" : "\n   Subtotal: " + formatCartNumber(item.priceValue * item.quantity))).join("\n");
    const totalLine = knownTotal ? "\n\nTotal estimado: " + formatCartNumber(total) : "\n\nTotal: por confirmar con el vendedor";
    const message = "Hola, quiero realizar este pedido en " + activePublicStore.name + ":\n\n" + orderLines + totalLine + "\n\n¿Podrían confirmarme disponibilidad y detalles de entrega? Gracias.";
    const whatsappUrl = digits ? "https://wa.me/" + digits + "?text=" + encodeURIComponent(message) : "";
    panel.innerHTML = '<div class="store-cart-head"><h3>Tu carrito</h3><button type="button" class="store-cart-close" id="store-cart-close">Cerrar</button></div>' +
      (items ? '<div class="store-cart-items">' + items + '</div><div class="store-cart-total"><span>' + (knownTotal ? 'Total estimado' : 'Total por confirmar') + '</span><strong>' + (knownTotal ? formatCartNumber(total) : 'Consultar') + '</strong></div>' +
      (whatsappUrl ? '<a class="store-cart-whatsapp" href="' + esc(whatsappUrl) + '" target="_blank" rel="noopener noreferrer">Llevar pedido a WhatsApp ↗</a>' : '<div class="store-cart-empty">Esta tienda aún no tiene un número de WhatsApp disponible.</div>') +
      '<small class="store-cart-note">El pedido se enviará como mensaje preparado. El vendedor confirmará disponibilidad, precio final y entrega.</small>' :
      '<div class="store-cart-empty">Tu carrito está vacío. Añade productos para preparar tu pedido.</div>');
  }

  async function showStoreDetail(storeId) {
    const store = directoryStores.find((item) => item.id === storeId);
    if (!store) return;
    const detail = $("store-detail"), grid = $("store-directory-grid"), empty = $("store-directory-empty");
    const directoryHeading = document.querySelector(".store-directory-heading");
    if (directoryHeading) directoryHeading.hidden = true;
    if (!activePublicStore || activePublicStore.id !== storeId) {
      publicCart = [];
      cartVisible = false;
    }
    activePublicStore = store;
    const products = directoryProducts.get(storeId) || [];
    const cover = imageUrl(store.cover_image_path);
    const background = imageUrl(store.background_image_path);
    const digits = String(store.whatsapp || "").replace(/\D/g,"");
    const wa = digits ? "https://wa.me/" + digits + "?text=" + encodeURIComponent("Hola, vi tu tienda en CubaRed.") : "";
    const style = ["cards","minimal","featured"].includes(store.review_style) ? store.review_style : "cards";
    const colors=themeColors(store);
    detail.style.setProperty("--store-primary",colors.primary);
    detail.style.setProperty("--store-accent",colors.accent);
    detail.style.backgroundColor = store.page_background_color || "#F5F7FA";
    detail.style.backgroundImage = background ? 'linear-gradient(rgba(255,255,255,.82),rgba(255,255,255,.88)),url("' + background + '")' : "none";
    detail.style.backgroundSize = "cover";
    detail.style.backgroundPosition = "center";
    detail.classList.remove("store-buttons-solid","store-buttons-outline","store-buttons-pill","store-frame-none","store-frame-soft","store-frame-strong");
    detail.classList.add("store-buttons-"+(["solid","outline","pill"].includes(store.button_style)?store.button_style:"solid"));
    detail.classList.add("store-frame-"+(["none","soft","strong"].includes(store.frame_style)?store.frame_style:"soft"));
    detail.innerHTML = '<div class="store-detail-toolbar"><button class="store-detail-back" type="button" id="store-detail-back">← Volver a las tiendas</button>' +
      '<button class="store-cart-toggle" type="button" id="store-cart-toggle" aria-expanded="false">Carrito <span class="store-cart-count" id="store-cart-count">0</span></button></div>' +
      '<section class="store-cart-panel" id="store-cart-panel" hidden></section><p class="store-cart-feedback" id="store-cart-feedback" role="status" aria-live="polite"></p>' +
      '<article class="store-detail-hero" style="' + esc(themeStyle(store)) + '">' +
      '<img class="store-detail-cover" src="' + esc(cover) + '" alt="Foto de ' + esc(store.name) + '">' +
      '<div class="store-detail-info"><div class="public-store-location">' + esc(locationText(store)) + '</div>' +
      '<div class="store-detail-title-row"><h2>' + esc(store.name) + '</h2>' + publicPlanBadge(store) + '</div><p>' + esc(store.description) + '</p>' +
      '<div class="store-detail-actions">' + (wa ? '<a class="store-contact store-contact-primary" href="' + esc(wa) + '" target="_blank" rel="noopener noreferrer">Contactar por WhatsApp ↗</a>' : '') +
      '<a class="store-contact" href="mailto:' + esc(store.email) + '">Enviar correo</a></div></div></article>' +
      '<div class="store-detail-products-heading"><h3>Productos</h3><span>' + products.length + (products.length === 1 ? ' producto' : ' productos') + '</span></div>' +
      (products.length ? '<div class="store-detail-products">' + products.map((product) => {
        const photo = imageUrl(product.image_path);
        const frame = ["none","soft","strong"].includes(product.frame_style)?product.frame_style:"soft";
        return '<article class="store-detail-product store-detail-product-frame-' + frame + '">' +
          (photo ? '<img class="store-detail-product-image" src="' + esc(photo) + '" alt="' + esc(product.name) + '" loading="lazy">' : '<div class="store-detail-product-placeholder">CR</div>') +
          '<div class="store-detail-product-copy"><h4>' + esc(product.name) + '</h4>' +
          (product.description ? '<p>' + esc(product.description) + '</p>' : '') +
          '<span class="store-detail-product-price">' + esc(product.price_label || "Consultar") + '</span>' +
          '<button class="store-product-add" type="button" data-add-to-cart="' + esc(product.id) + '">＋ Añadir al carrito</button></div></article>';
      }).join("") + '</div>' : '<div class="store-detail-empty">Esta tienda todavía no ha añadido productos.</div>') +
      '<section class="store-reviews store-reviews-style-' + style + '" id="store-reviews"><div class="store-reviews-heading"><h3>Reseñas de clientes</h3><span class="store-reviews-summary" id="store-reviews-summary">Cargando opiniones…</span></div><div id="store-review-content"></div></section>';
    grid.hidden = true;
    empty.hidden = true;
    detail.hidden = false;
    renderPublicCart();
    detail.scrollIntoView({behavior:"smooth",block:"start"});
    await loadAndRenderReviews(store);
  }

  async function loadAndRenderReviews(store) {
    const target = $("store-review-content");
    const summary = $("store-reviews-summary");
    if (!target) return;
    $("add-store-review")?.remove();

    const owner = Boolean(currentUser && currentUser.id === store.owner_id);
    const result = await supa.from("store_reviews")
      .select("id,user_id,author_name,rating,comment,created_at")
      .eq("store_id",store.id).order("created_at",{ascending:false});
    const reviews = result.error ? [] : (result.data || []);
    const average = reviews.length ? reviews.reduce((sum,item)=>sum+Number(item.rating),0)/reviews.length : 0;
    if (summary) summary.textContent = result.error ? "Opiniones temporalmente no disponibles" :
      (reviews.length ? average.toFixed(1) + " ★ · " + reviews.length + (reviews.length===1 ? " opinión" : " opiniones") : "Aún sin reseñas");

    const myReview = currentUser && !owner ? reviews.find(item=>item.user_id===currentUser.id) : null;
    let form = "";
    if (owner) {
      form = '<div class="store-review-login">Esta es tu tienda. Puedes consultar las opiniones de tus clientes, pero no publicar una reseña en tu propio negocio.</div>';
    } else {
      const fallbackName = currentUser?.user_metadata?.display_name || (currentUser?.email ? currentUser.email.split("@")[0] : "");
      const labels = {5:"Excelente",4:"Muy buena",3:"Buena",2:"Regular",1:"Puede mejorar"};
      const options = [5,4,3,2,1].map(value => '<option value="' + value + '"' + (myReview && Number(myReview.rating)===value ? " selected" : "") + '>' + "★".repeat(value) + " · " + labels[value] + "</option>").join("");
      form = '<form id="store-review-form" class="store-review-form" data-store-id="' + esc(store.id) + '"' +
        (myReview ? ' data-review-id="' + esc(myReview.id) + '"' : "") + ' hidden>' +
        "<h4>" + (myReview ? "Editar mi reseña" : "Comparte tu experiencia") + "</h4>" +
        (!currentUser ? '<p class="store-review-auth-hint">Para publicar tu opinión debes <a href="#mi-cuenta" data-view-target="account">iniciar sesión o crear una cuenta</a>.</p>' : "") +
        '<div class="store-review-form-grid">' +
        '<div class="store-review-field"><label for="review-author">Tu nombre</label><input id="review-author" name="author_name" maxlength="80" required value="' + esc(myReview ? myReview.author_name : fallbackName) + '"></div>' +
        '<div class="store-review-field"><label for="review-rating">Valoración</label><select id="review-rating" name="rating" required>' + options + "</select></div>" +
        '<div class="store-review-field store-review-field-wide"><label for="review-comment">Tu opinión</label><textarea id="review-comment" name="comment" maxlength="1000" minlength="5" placeholder="Escribe aquí tu reseña…" required>' + esc(myReview ? myReview.comment : "") + "</textarea></div></div>" +
        '<button class="account-primary store-review-submit" type="submit">' + (myReview ? "Guardar cambios" : "Publicar reseña") + '</button><span class="review-style-status" id="review-submit-status" role="status" aria-live="polite"></span></form>';
    }

    const list = reviews.length ? '<div class="store-review-list">' + reviews.map(review => {
      const stars = "★".repeat(Number(review.rating)) + "☆".repeat(5-Number(review.rating));
      const date = new Date(review.created_at).toLocaleDateString("es",{year:"numeric",month:"short",day:"numeric"});
      return '<article class="store-review-item"><div class="store-review-author"><strong>' + esc(review.author_name) + '</strong><span class="store-review-stars" aria-label="' + review.rating + ' de 5 estrellas">' + stars + '</span></div><p>' + esc(review.comment) + '</p><span class="store-review-date">' + esc(date) + "</span></article>";
    }).join("") + "</div>" : '<div class="store-reviews-empty">' + (result.error ? "No se pudieron cargar las opiniones ahora mismo." : "Sé el primero en compartir tu experiencia con esta tienda.") + "</div>";

    target.innerHTML = form + list;
    if (!owner) {
      const cta = document.createElement("button");
      cta.type = "button";
      cta.id = "add-store-review";
      cta.className = "account-primary store-review-cta";
      cta.textContent = myReview ? "Editar mi reseña" : "Añadir reseña";
      cta.addEventListener("click", () => {
        const reviewForm = target.querySelector("#store-review-form");
        if (!reviewForm) return;
        reviewForm.hidden = false;
        reviewForm.scrollIntoView({behavior:"smooth",block:"center"});
        reviewForm.classList.add("store-review-highlight");
        window.setTimeout(() => reviewForm.classList.remove("store-review-highlight"),1800);
        const field = reviewForm.querySelector("input,select,textarea");
        if (field) field.focus({preventScroll:true});
      });
      $("store-reviews")?.querySelector(".store-reviews-heading")?.insertAdjacentElement("afterend",cta);
    }
  }

  function showStoreDirectory() {
    activePublicStore = null;
    publicCart = [];
    cartVisible = false;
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
    let result;
    try{
      await requireActiveSession(currentUser.id);
      result = await supa.from("stores").update({review_style:selected.value}).eq("id",currentStore.id).eq("owner_id",currentUser.id);
    }catch(error){
      button.disabled = false; button.textContent = "Guardar diseño";
      if(status)status.textContent=error.message||"No se pudo validar tu sesión.";
      return;
    }
    button.disabled = false; button.textContent = "Guardar diseño";
    if (result.error) { if(status) status.textContent = result.error.code==="42501" ? "La sesión no está autorizada. Vuelve a entrar y prueba de nuevo." : (result.error.message||"No se pudo guardar el diseño."); return; }
    currentStore.review_style = selected.value;
    const directoryStore = directoryStores.find(item=>item.id===currentStore.id);
    if (directoryStore) directoryStore.review_style = selected.value;
    if(status) status.textContent = "Diseño guardado.";
  });

  document.addEventListener("submit",async (event) => {
    const form = event.target;
    if (!form || form.id !== "store-review-form") return;
    event.preventDefault();
    const button = form.querySelector('[type="submit"]');
    const status = $("review-submit-status");
    const activeSession = window.cubaRedSession || observedPanelSession || null;
    const verifiedUser = activeSession?.user || null;
    if (!verifiedUser) {
      currentUser = null;
      if (status) status.textContent = "Tu sesión ha expirado. Inicia sesión nuevamente para continuar.";
      return;
    }
    currentUser = verifiedUser;
    const values = new FormData(form);
    const authorName = String(values.get("author_name")||"").trim();
    const comment = String(values.get("comment")||"").trim();
    const rating = Number(values.get("rating"));
    if (authorName.length<2 || authorName.length>80 || comment.length<5 || comment.length>1000 || !Number.isInteger(rating) || rating<1 || rating>5) {
      if(status) status.textContent = "Revisa el nombre, la valoración y el comentario.";
      return;
    }
    const reviewId = form.dataset.reviewId || "";
    button.disabled = true;
    button.textContent = reviewId ? "Guardando cambios…" : "Publicando…";
    const reviewData = {author_name:authorName,rating,comment};
    const result = reviewId
      ? await supa.from("store_reviews").update(reviewData).eq("id",reviewId).eq("store_id",form.dataset.storeId).eq("user_id",currentUser.id)
      : await supa.from("store_reviews").insert({store_id:form.dataset.storeId,user_id:currentUser.id,...reviewData});
    button.disabled = false;
    button.textContent = reviewId ? "Guardar cambios" : "Publicar reseña";
    if (result.error) {
      if (result.error.code === "23505") {
        const store = directoryStores.find(item=>item.id===form.dataset.storeId);
        if (store) await loadAndRenderReviews(store);
        if ($("review-submit-status")) $("review-submit-status").textContent = "Ya tienes una reseña en esta tienda. Puedes editarla.";
        return;
      }
      const permissionError = result.error.code === "42501" ||
        /permission denied|row.level security/i.test(result.error.message || "");
      if (status) status.textContent = permissionError
        ? "No se pudo validar tu sesión. Cierra sesión, vuelve a entrar e inténtalo otra vez."
        : "No se pudo guardar la reseña. Comprueba tu conexión e inténtalo de nuevo.";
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
  function publicPlanBadge(store) {
    const labels={gratis:"Gratis",basico:"Básico",pro:"Pro",ultra:"Ultra",socio:"Socio"};
    const classes={gratis:"plan-free",basico:"plan-basic",pro:"plan-pro",ultra:"plan-ultra",socio:"plan-partner"};
    const icons={
      gratis:'<svg viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M3.5 10.2 5 5.5h14l1.5 4.7M4.5 10.2v9.3h15v-9.3M3.5 10.2c0 1.4 2.1 2 3.1.7 1.1 1.3 3.2.7 3.2-.7 0 1.4 2.1 2 3.2.7 1.1 1.3 3.2.7 3.2-.7 0 1.4 2.1 2 3.1.7M9 19.5v-5.8h6v5.8"/></svg>',
      basico:'<svg viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M12 2.8 19.2 6v5.2c0 4.6-2.8 8-7.2 10-4.4-2-7.2-5.4-7.2-10V6L12 2.8Z"/><path d="m12 7.2 1.4 2.9 3.2.5-2.3 2.2.5 3.2-2.8-1.5-2.8 1.5.5-3.2-2.3-2.2 3.2-.5L12 7.2Z"/></svg>',
      pro:'<svg viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M12 2.8 14.7 8l5.8.9-4.2 4.1 1 5.8-5.3-2.8-5.3 2.8 1-5.8-4.2-4.1 5.8-.9L12 2.8Z"/><path d="m9.3 12.2 1.8 1.8 3.7-4"/></svg>',
      ultra:'<svg viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="m12 2.8 8.8 7.1L12 21.2 3.2 9.9 12 2.8Z"/><path d="m3.2 9.9 17.6 0M8 6l4 15.2L16 6"/></svg>',
      socio:'<svg viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="m3 7 5.2 4.1L12 4l3.8 7.1L21 7l-1.8 11H4.8L3 7Z"/><path d="M5.2 21h13.6M8 15h.01M12 15h.01M16 15h.01"/></svg>'
    };
    const code=labels[store.plan_code]?store.plan_code:"gratis";
    const label=labels[code];
    return '<span class="store-tier-badge '+classes[code]+'" aria-label="Plan '+label+'" title="Plan '+label+'">'+icons[code]+'<span>Plan '+label+'</span></span>';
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
      return '<article class="public-store-card" style="' + esc(themeStyle(store)) + '" role="button" tabindex="0" data-open-store="' + esc(store.id) + '" aria-label="Ver tienda ' + esc(store.name) + '">' +
        '<img class="public-store-cover" src="' + esc(cover) + '" alt="" loading="lazy">' +
        '<div class="public-store-body">' +
        '<div class="public-store-meta-row">' +
        (store.review_count ? '<div class="public-store-rating" aria-label="Valoración media ' + Number(store.review_average).toFixed(1) + ' de 5"><span>★</span> ' + Number(store.review_average).toFixed(1) + '</div>' : '<div class="public-store-rating is-empty">Sin reseñas</div>') +
        publicPlanBadge(store) + '</div>' +
        '<div class="public-store-title-row"><h2>' + esc(store.name) + '</h2></div>' +
        '<p class="public-store-description">' + esc(store.description || "Tienda de CubaRed") + '</p>' +
        '<div class="public-store-location"><svg viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M20 10c0 5-8 11-8 11S4 15 4 10a8 8 0 1 1 16 0Z"/><circle cx="12" cy="10" r="2.5"/></svg><span>' + esc(locationText(store)) + '</span></div></div></article>';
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
    const result = await supa.from("public_store_directory").select("id,owner_id,name,description,email,whatsapp,province,municipality,cover_image_path,background_image_path,page_background_color,button_style,frame_style,review_style,created_at,plan_code,plan_label,theme_preset,theme_primary,theme_accent").order("created_at",{ascending:false});
    if (result.error) { grid.innerHTML = ""; empty.hidden = false; empty.textContent = "No se pudieron cargar las tiendas. Inténtalo de nuevo."; return; }
    directoryStores = result.data || [];
    directoryProducts = new Map();
    selectedProvince = "";
    if (directoryStores.length) {
      const ids = directoryStores.map((store) => store.id);
      const [productResult,reviewResult] = await Promise.all([
        supa.from("products").select("id,store_id,name,description,price_label,image_path,frame_style,display_order,created_at").in("store_id",ids).order("display_order",{ascending:true}).order("created_at",{ascending:false}),
        supa.from("store_reviews").select("store_id,rating").in("store_id",ids)
      ]);
      (productResult.data || []).forEach((product) => {
        if (!directoryProducts.has(product.store_id)) directoryProducts.set(product.store_id,[]);
        directoryProducts.get(product.store_id).push(product);
      });
      const ratings=new Map();
      (reviewResult.data || []).forEach((review) => {
        const current=ratings.get(review.store_id)||{sum:0,count:0};
        current.sum+=Number(review.rating)||0;
        current.count+=1;
        ratings.set(review.store_id,current);
      });
      directoryStores.forEach((store) => {
        const rating=ratings.get(store.id);
        store.review_count=rating?.count||0;
        store.review_average=rating?.count ? rating.sum/rating.count : 0;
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
    const addButton = event.target.closest("[data-add-to-cart]");
    if (addButton) {
      const productId = addButton.dataset.addToCart;
      const product = (directoryProducts.get(activePublicStore?.id) || []).find(item=>item.id===productId);
      if (product && activePublicStore) {
        const existing = publicCart.find(item=>item.id===productId);
        if (existing) existing.quantity += 1;
        else publicCart.push({...product,quantity:1,priceValue:parseCartPrice(product.price_label)});
        renderPublicCart();
        const feedback = $("store-cart-feedback");
        if (feedback) feedback.textContent = product.name + " añadido al carrito.";
      }
      return;
    }
    if (event.target.closest("#store-cart-toggle")) {
      cartVisible = !cartVisible;
      const toggle = $("store-cart-toggle");
      if (toggle) toggle.setAttribute("aria-expanded",String(cartVisible));
      renderPublicCart();
      return;
    }
    if (event.target.closest("#store-cart-close")) {
      cartVisible = false;
      const toggle = $("store-cart-toggle");
      if (toggle) toggle.setAttribute("aria-expanded","false");
      renderPublicCart();
      return;
    }
    const quantityButton = event.target.closest("[data-cart-qty]");
    if (quantityButton) {
      const item = publicCart.find(entry=>entry.id===quantityButton.dataset.productId);
      if (item) {
        if (quantityButton.dataset.cartQty === "plus") item.quantity += 1;
        else item.quantity -= 1;
        if (item.quantity <= 0) publicCart = publicCart.filter(entry=>entry.id!==item.id);
        renderPublicCart();
      }
      return;
    }
    const removeButton = event.target.closest("[data-cart-remove]");
    if (removeButton) {
      publicCart = publicCart.filter(entry=>entry.id!==removeButton.dataset.cartRemove);
      renderPublicCart();
      return;
    }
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
      // Si el INSERT ya creó la tienda, no la borres por un fallo posterior
      // al cargar productos o actualizar el directorio.
      if (!createdStore && uploadedPath) {
        const cleanup = await supa.storage.from(BUCKET).remove([uploadedPath]);
        if (cleanup.error) console.warn("No se pudo limpiar la portada temporal.", cleanup.error);
      }
      const message = error && error.message ? error.message : "";
      if (createdStore) {
        currentStore = createdStore;
        setPanelMode("manage");
        renderOwnedStore();
        showMessage("Tu tienda se creó correctamente, pero hubo un problema al actualizar el panel. Pulsa para volver a cargarla.","success");
      } else {
        showMessage(message.indexOf("duplicate key") >= 0 ? "Ya tienes una tienda creada en esta cuenta." : "No se pudo crear la tienda: " + (message || "comprueba tu conexión"),"error");
      }
    } finally { busy(createForm,false); }
  });

  const productForm = $("product-create-form");
  if (productForm) productForm.addEventListener("submit", async (event) => {
    event.preventDefault(); clearMessage();
    if (!currentUser || !currentStore) return;
    if (currentProducts.length >= currentPlan.limit) return showMessage("Alcanzaste el límite de " + currentPlan.limit + " productos de tu plan " + currentPlan.label + ".","error");
    const file = $("product-image-file").files[0];
    try { validateImage(file,false); } catch (error) { return showMessage(error.message,"error"); }
    const name = $("product-name").value.trim();
    const description = $("product-description").value.trim();
    const price = $("product-price").value.trim() || "Consultar";
    if (!name) return showMessage("Escribe el nombre del producto.","error");
    busy(productForm,true,"Guardando producto…");
    let uploadedPath = null;
    try {
      // Verifica que el INSERT salga con la sesión autenticada del propietario.
      // No se relajan las políticas RLS: solo se continúa si la identidad coincide.
      const activeSession=await requireActiveSession(currentUser.id);
      if(currentStore.owner_id!==activeSession.user.id)
        throw new Error("La tienda cargada no pertenece a la cuenta activa. Actualiza el panel antes de guardar.");
      if (file) {
        uploadedPath = currentUser.id + "/" + currentStore.id + "/products/" + crypto.randomUUID() + "." + extensionFor(file);
        await uploadImage(file,uploadedPath);
      }
      const result = await supa.from("products").insert({store_id:currentStore.id,name,description,price_label:price,image_path:uploadedPath,frame_style:$("product-frame-style")?.value||"soft",display_order:currentProducts.length});
      if (result.error) throw result.error;
      productForm.reset(); $("product-image-filename").textContent = "Foto opcional";
      const productPreview=$("product-image-preview");
      if(productPreview){productPreview.removeAttribute("src");productPreview.hidden=true;}
      await loadOwnedProducts(); await loadDirectory();
      showMessage("Producto añadido correctamente.","success");
    } catch (error) {
      if (uploadedPath) await supa.storage.from(BUCKET).remove([uploadedPath]);
      const message = error && error.message ? error.message : "";
      showMessage(message.indexOf("FREE_PRODUCT_LIMIT_REACHED") >= 0 ? "Alcanzaste el límite de productos de tu plan. Actualiza tu plan para ampliar tu catálogo." : "No se pudo guardar el producto: " + (message || "comprueba tu conexión"),"error");
    } finally { busy(productForm,false); }
  });


  async function saveProductOrder() {
    if(!currentStore||!currentUser)return;
    try{await requireActiveSession(currentUser.id);}catch(error){showMessage(error.message,"error");await loadOwnedProducts();return;}
    const updates=currentProducts.map((product,index)=>supa.from("products").update({display_order:index}).eq("id",product.id).eq("store_id",currentStore.id));
    const results=await Promise.all(updates);
    const failed=results.find(result=>result.error);
    if(failed){showMessage("No se pudo guardar el nuevo orden. Inténtalo otra vez.","error");await loadOwnedProducts();return;}
    currentProducts=currentProducts.map((product,index)=>({...product,display_order:index}));
    renderProducts(currentProducts,"managed-products",true);
    await loadDirectory();
    showMessage("Orden de productos guardado.","success");
  }
  const managedProducts=$("managed-products");
  let draggedProductId=null;
  managedProducts?.addEventListener("dragstart",event=>{
    const card=event.target.closest("[data-product-card]");
    if(!card)return;
    draggedProductId=card.dataset.productCard;
    card.classList.add("is-dragging");
    if(event.dataTransfer){event.dataTransfer.effectAllowed="move";event.dataTransfer.setData("text/plain",draggedProductId);}
  });
  managedProducts?.addEventListener("dragover",event=>{
    const card=event.target.closest("[data-product-card]");
    if(!card||!draggedProductId)return;
    event.preventDefault();
    managedProducts.querySelectorAll(".is-drop-target").forEach(node=>node.classList.remove("is-drop-target"));
    card.classList.add("is-drop-target");
  });
  managedProducts?.addEventListener("drop",async event=>{
    const target=event.target.closest("[data-product-card]");
    if(!target||!draggedProductId)return;
    event.preventDefault();
    const from=currentProducts.findIndex(item=>item.id===draggedProductId);
    const to=currentProducts.findIndex(item=>item.id===target.dataset.productCard);
    if(from<0||to<0||from===to)return;
    const next=[...currentProducts], [moved]=next.splice(from,1);next.splice(to,0,moved);
    currentProducts=next;draggedProductId=null;
    renderProducts(currentProducts,"managed-products",true);
    await saveProductOrder();
  });
  managedProducts?.addEventListener("dragend",()=>{
    draggedProductId=null;
    managedProducts.querySelectorAll(".is-dragging,.is-drop-target").forEach(node=>node.classList.remove("is-dragging","is-drop-target"));
  });
  managedProducts?.addEventListener("click",async event=>{
    const move=event.target.closest("[data-move-product]");
    if(!move)return;
    const index=currentProducts.findIndex(item=>item.id===move.dataset.productId);
    const nextIndex=index+(move.dataset.moveProduct==="up"?-1:1);
    if(index<0||nextIndex<0||nextIndex>=currentProducts.length)return;
    const next=[...currentProducts], [moved]=next.splice(index,1);next.splice(nextIndex,0,moved);
    currentProducts=next;renderProducts(currentProducts,"managed-products",true);
    await saveProductOrder();
  });

  $("managed-products")?.addEventListener("click",async(event)=>{
    const editButton=event.target.closest("[data-edit-product]");
    if(editButton&&currentStore){
      const product=currentProducts.find(item=>item.id===editButton.dataset.editProduct);
      if(!product)return;
      $("managed-products").querySelectorAll(".managed-product-edit").forEach(form=>form.remove());
      const card=editButton.closest(".managed-product");
      const form=document.createElement("form");
      form.className="managed-product-edit";
      form.dataset.productId=product.id;
      form.innerHTML='<div class="account-field"><label>Nombre</label><input name="name" maxlength="120" required value="'+esc(product.name)+'"></div>'+
        '<div class="account-field"><label>Descripción</label><textarea name="description" maxlength="1200" rows="3">'+esc(product.description||"")+'</textarea></div>'+
        '<div class="account-field"><label>Precio</label><input name="price_label" maxlength="60" value="'+esc(product.price_label||"Consultar")+'"></div>'+
        '<div class="account-field"><label>Marco del producto</label><select name="frame_style"><option value="soft"'+((product.frame_style||"soft")==="soft"?" selected":"")+'>Marco suave</option><option value="strong"'+(product.frame_style==="strong"?" selected":"")+'>Marco destacado</option><option value="none"'+(product.frame_style==="none"?" selected":"")+'>Sin marco</option></select></div>'+ 
        '<div class="account-field"><label>Cambiar foto (opcional)</label><input name="image" type="file" accept="image/jpeg,image/png,image/webp,image/avif"></div>'+
        '<div class="managed-product-edit-actions"><button type="submit" class="account-primary">Guardar producto</button><button type="button" class="product-edit-cancel">Cancelar</button></div>';
      card.insertAdjacentElement("afterend",form);
      form.scrollIntoView({behavior:"smooth",block:"nearest"});
      return;
    }
    if(event.target.closest(".product-edit-cancel")){
      event.target.closest(".managed-product-edit")?.remove();return;
    }
    const button=event.target.closest("[data-remove-product]");
    if(!button||!currentStore)return;
    const product=currentProducts.find(item=>item.id===button.dataset.removeProduct);
    if(!product)return;
    button.disabled=true;button.textContent="Eliminando…";
    try{await requireActiveSession(currentUser.id);}catch(error){button.disabled=false;button.textContent="Eliminar";return showMessage(error.message,"error");}
    const result=await supa.from("products").delete().eq("id",product.id).eq("store_id",currentStore.id);
    if(result.error){button.disabled=false;button.textContent="Eliminar";return showMessage("No se pudo eliminar el producto.","error");}
    if(product.image_path){
      const removed=await supa.storage.from(BUCKET).remove([product.image_path]);
      if(removed.error)console.warn("La foto del producto eliminado no pudo limpiarse.",removed.error);
    }
    await loadOwnedProducts();await loadDirectory();showMessage("Producto eliminado.","success");
  });
  $("managed-products")?.addEventListener("submit",async(event)=>{
    const form=event.target.closest(".managed-product-edit");
    if(!form)return;
    event.preventDefault();
    if(!currentStore||!currentUser)return;
    const values=new FormData(form),name=String(values.get("name")||"").trim();
    const description=String(values.get("description")||"").trim();
    const price=String(values.get("price_label")||"Consultar").trim()||"Consultar";
    const file=values.get("image");
    if(name.length<2||name.length>120)return showMessage("El nombre del producto debe tener entre 2 y 120 caracteres.","error");
    try{if(file&&file.size)validateImage(file,false);}catch(error){return showMessage(error.message,"error");}
    const product=currentProducts.find(item=>item.id===form.dataset.productId);
    if(!product)return;
    const submit=form.querySelector('[type="submit"]');submit.disabled=true;submit.textContent="Guardando…";
    let newPath=null;
    try{
      await requireActiveSession(currentUser.id);
      if(file&&file.size){
        newPath=currentUser.id+"/"+currentStore.id+"/products/"+crypto.randomUUID()+"."+extensionFor(file);
        await uploadImage(file,newPath);
      }
      const frameStyle=["none","soft","strong"].includes(values.get("frame_style"))?String(values.get("frame_style")):"soft";
      const update={name,description,price_label:price,frame_style:frameStyle};
      if(newPath)update.image_path=newPath;
      const result=await supa.from("products").update(update).eq("id",product.id).eq("store_id",currentStore.id);
      if(result.error)throw result.error;
      if(newPath&&product.image_path){
        const removed=await supa.storage.from(BUCKET).remove([product.image_path]);
        if(removed.error)console.warn("La foto anterior del producto no pudo limpiarse.",removed.error);
      }
      await loadOwnedProducts();await loadDirectory();showMessage("Producto actualizado correctamente.","success");
    }catch(error){
      if(newPath)await supa.storage.from(BUCKET).remove([newPath]);
      submit.disabled=false;submit.textContent="Guardar producto";
      showMessage(error.message||"No se pudo actualizar el producto.","error");
    }
  });

  const editStoreButton=$("toggle-store-edit");
  const storeEditForm=$("store-edit-form");
  document.querySelectorAll("[data-open-store-design]").forEach(action=>{
    action.addEventListener("click",()=>{
      const target=action.dataset.openStoreDesign;
      document.querySelector('[data-panel-nav="store"]')?.click();
      if(storeEditForm?.hidden)editStoreButton?.click();
      const field=target==="theme"?"edit-store-theme-options":target==="background"?"edit-store-background-color":"edit-store-button-style";
      window.setTimeout(()=>$(field)?.scrollIntoView({behavior:"smooth",block:"center"}),180);
    });
  });
  const storeEditFile=$("edit-store-cover");
  const storeEditBackgroundFile=$("edit-store-background-image");
  const storeEditStatus=$("store-edit-status");
  editStoreButton?.addEventListener("click",()=>{
    if(!storeEditForm)return;
    storeEditForm.hidden=!storeEditForm.hidden;
    editStoreButton.innerHTML=storeEditForm.hidden?'Editar tienda <span>→</span>':'Cerrar edición <span>×</span>';
    if(!storeEditForm.hidden){renderOwnedStore();storeEditForm.scrollIntoView({behavior:"smooth",block:"nearest"});}
  });
  ["edit-store-primary","edit-store-accent"].forEach(id=>$(id)?.addEventListener("input",()=>{
    const options=$("edit-store-theme-options");
    if(options){
      options.style.setProperty("--custom-primary",$("edit-store-primary").value);
      options.style.setProperty("--custom-accent",$("edit-store-accent").value);
    }
    renderDesignPreview();
  }));
  $("edit-store-theme-options")?.addEventListener("change",(event)=>{
    const radio=event.target.closest('input[name="store-theme-choice"]');
    if(!radio)return;
    $("edit-store-theme").value=radio.value;
    const custom=$("edit-store-custom-colors");
    if(custom)custom.hidden=radio.value!=="custom";
  });
  storeEditFile?.addEventListener("change",(event)=>{
    const file=event.target.files[0];
    $("edit-store-cover-filename").textContent=file?file.name:"Se mantiene la portada actual";
    if(storeEditStatus){storeEditStatus.textContent="";storeEditStatus.className="store-cover-edit-status";}
  });
  storeEditBackgroundFile?.addEventListener("change",(event)=>{
    const file=event.target.files[0];
    $("edit-store-background-filename").textContent=file?file.name:"Se mantiene el fondo actual";
    if(storeEditStatus){storeEditStatus.textContent="";storeEditStatus.className="store-cover-edit-status";}
    renderDesignPreview();
  });
  storeEditForm?.addEventListener("submit",async(event)=>{
    event.preventDefault();
    if(!currentUser||!currentStore)return setPanelMode("login");
    const name=$("edit-store-name").value.trim();
    const description=$("edit-store-description").value.trim();
    const email=$("edit-store-email").value.trim().toLowerCase();
    const whatsapp=$("edit-store-whatsapp").value.trim();
    const province=$("edit-store-province").value;
    const municipality=$("edit-store-municipality").value.trim();
    const theme=$("edit-store-theme").value;
    const file=storeEditFile.files[0];
    const backgroundFile=storeEditBackgroundFile.files[0];
    const allowed=allowedThemes();
    if(name.length<2||name.length>100||!description||description.length>1200||!email||!$("edit-store-email").checkValidity()||!whatsapp||!(/^[+]?[0-9 ()-]{7,24}$/.test(whatsapp))||!province||municipality.length<2)
      return setEditStatus("Revisa los datos del negocio, el correo, WhatsApp y la ubicación.","error");
    if(!allowed.includes(theme)&&!(theme==="custom"&&currentPlan.label==="Socio"))
      return setEditStatus("Esa combinación no está incluida en tu plan actual.","error");
    try{validateImage(file,false);validateImage(backgroundFile,false);}catch(error){return setEditStatus(error.message,"error");}
    const backgroundColor=$("edit-store-background-color").value;
    const buttonStyle=$("edit-store-button-style").value;
    const frameStyle=$("edit-store-frame-style").value;
    if(!validHex(backgroundColor)||!["solid","outline","pill"].includes(buttonStyle)||!["none","soft","strong"].includes(frameStyle))
      return setEditStatus("Revisa el fondo, el estilo de los botones y el marco.","error");
    const button=$("store-edit-submit");
    button.disabled=true;button.textContent="Guardando cambios…";
    let newPath=null, newBackgroundPath=null;
    const oldPath=currentStore.cover_image_path;
    const oldBackgroundPath=currentStore.background_image_path;
    try{
      // Reutiliza la sesión ya restaurada por el cliente único de Supabase.
      // No fuerza getUser/refreshSession durante el guardado.
      const activeSession=await requireActiveSession(currentUser.id);
      if(currentStore.owner_id!==activeSession.user.id)
        throw new Error("La tienda no pertenece a la cuenta que está activa. Actualiza el panel e inténtalo otra vez.");
      if(file){
        newPath=currentUser.id+"/"+currentStore.id+"/cover-"+crypto.randomUUID()+"."+extensionFor(file);
        await uploadImage(file,newPath);
      }
      if(backgroundFile){
        newBackgroundPath=currentUser.id+"/"+currentStore.id+"/background-"+crypto.randomUUID()+"."+extensionFor(backgroundFile);
        await uploadImage(backgroundFile,newBackgroundPath);
      }
      const colors=theme==="custom"?{primary:$("edit-store-primary").value,accent:$("edit-store-accent").value}:THEME_PRESETS[theme];
      if(!validHex(colors.primary)||!validHex(colors.accent))throw new Error("Selecciona dos colores válidos.");
      const values={name,description,email,whatsapp,province,municipality,theme_preset:theme,theme_primary:theme==="custom"?colors.primary:null,theme_accent:theme==="custom"?colors.accent:null,page_background_color:backgroundColor,button_style:buttonStyle,frame_style:frameStyle};
      if(newPath)values.cover_image_path=newPath;
      if(newBackgroundPath)values.background_image_path=newBackgroundPath;
      const updated=await supa.from("stores").update(values).eq("id",currentStore.id).eq("owner_id",currentUser.id)
        .select("id,owner_id,name,description,email,whatsapp,province,municipality,cover_image_path,background_image_path,page_background_color,button_style,frame_style,is_published,review_style,theme_preset,theme_primary,theme_accent,created_at").maybeSingle();
      if(updated.error)throw updated.error;
      if(!updated.data)throw new Error("No se pudo confirmar la actualización de tu tienda.");
      currentStore=updated.data;
      renderOwnedStore();
      const pathsToRemove=[];
      if(oldPath&&newPath&&oldPath!==newPath)pathsToRemove.push(oldPath);
      if(oldBackgroundPath&&newBackgroundPath&&oldBackgroundPath!==newBackgroundPath)pathsToRemove.push(oldBackgroundPath);
      if(pathsToRemove.length){
        const removed=await supa.storage.from(BUCKET).remove(pathsToRemove);
        if(removed.error)console.warn("No se pudieron limpiar algunas imágenes anteriores.",removed.error);
      }
      await loadDirectory();
      if(storeEditStatus){storeEditStatus.textContent="¡Tu tienda se actualizó correctamente!";storeEditStatus.className="store-cover-edit-status is-success";}
      showMessage("Se guardaron los datos, el diseño y la portada de tu tienda.","success");
      storeEditForm.hidden=true;
      editStoreButton.innerHTML='Editar tienda <span>→</span>';
    }catch(error){
      const failedUploads=[newPath,newBackgroundPath].filter(Boolean);
      if(failedUploads.length)await supa.storage.from(BUCKET).remove(failedUploads);
      const raw=String(error?.message||"No se pudieron guardar los cambios.");
      const denied=/permission denied|row.level security|42501/i.test(raw);
      setEditStatus(denied
        ? "Supabase rechazó el guardado porque la petición llegó sin una sesión autenticada. Cierra sesión, vuelve a entrar y prueba otra vez. No hemos abierto permisos públicos."
        : raw,"error");
    }finally{button.disabled=false;button.innerHTML='Guardar todos los cambios <span>→</span>';}
  });
  function setEditStatus(message,type){
    if(storeEditStatus){storeEditStatus.textContent=message;storeEditStatus.className="store-cover-edit-status is-"+(type||"info");}
  }

  $("store-cover-file")?.addEventListener("change",(event) => {
    const file = event.target.files[0]; $("store-cover-filename").textContent = file ? file.name : "Ninguna imagen seleccionada";
  });
  $("product-image-file")?.addEventListener("change",(event) => {
    const file = event.target.files[0];
    $("product-image-filename").textContent = file ? file.name : "Foto opcional";
    const preview=$("product-image-preview");
    if(preview){
      if(file){
        const reader=new FileReader();
        reader.onload=()=>{preview.src=String(reader.result||"");preview.hidden=false;};
        reader.readAsDataURL(file);
      }else{preview.removeAttribute("src");preview.hidden=true;}
    }
  });
  ["edit-store-theme-options","edit-store-custom-colors","edit-store-background-color","edit-store-button-style","edit-store-frame-style"].forEach(id=>{
    const node=$(id);if(!node)return;
    node.addEventListener("input",renderDesignPreview);
    node.addEventListener("change",renderDesignPreview);
  });
  document.querySelectorAll('input[name="store-review-style"]').forEach(input=>input.addEventListener("change",renderDesignPreview));

  if (!supa) { setPanelMode("login"); showMessage("No se pudo cargar el servicio de tiendas. Comprueba tu conexión.","error"); return; }
  populateProvinces();
  loadDirectory();
  // INITIAL_SESSION se emite cuando Supabase termina de restaurar la sesión persistida.
  // Evita competir con getSession() y aplicar una respuesta antigua sin usuario.
  supa.auth.onAuthStateChange((event,session) => {
    observedPanelSession=session||null;
    if(event==="TOKEN_REFRESHED")return;
    if(event==="SIGNED_OUT"){loadPanel(null);return;}
    if(session?.user){loadPanel(session);return;}
    if(event==="INITIAL_SESSION")loadPanel(session);
  });
  const refreshPanelOnEntry = () => {
    const activeSession=window.cubaRedSession||observedPanelSession||null;
    loadPanel(activeSession);
  };
  document.addEventListener("cubared:navigate", (event) => {
    if (event.detail?.view === "panel") refreshPanelOnEntry();
  });
  document.addEventListener("click", (event) => {
    if (event.target.closest('[data-view-target="panel"]')) refreshPanelOnEntry();
  });
  window.addEventListener("hashchange", () => {
    if (location.hash === "#panel") refreshPanelOnEntry();
  });
})();