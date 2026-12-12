(() => {
  "use strict";
  const supa=window.cubaRedSupabase;
  const $=id=>document.getElementById(id);
  if(!supa)return;
  const planNames={basico:"Básico",pro:"Pro",ultra:"Ultra",socio:"Socio"};
  const planPrices={basico:500,pro:1500,ultra:2500};
  const planDiscounts={1:0,2:5,3:7,6:10,12:12};
  let selectedPlan=null;
  const money=value=>new Intl.NumberFormat("es",{maximumFractionDigits:0}).format(value)+" CUP";
  function updateContractQuote(){
    if(!selectedPlan)return;
    const months=Number($("plan-contract-duration").value),discount=planDiscounts[months]||0,base=planPrices[selectedPlan];
    $("plan-contract-monthly").textContent=base?money(base):"Presupuesto negociado";
    $("plan-contract-discount").textContent=base?discount+" %":"A negociar";
    $("plan-contract-total").textContent=base?money(Math.round(base*months*(1-discount/100))):"A confirmar";
  }
  function openPlanContract(plan){
    if(!planNames[plan])return;
    if(!user){go("account");return;}
    selectedPlan=plan;
    const descriptions={
      basico:"Más posibilidades para presentar tu negocio y hacer crecer tu catálogo.",
      pro:"Herramientas y personalización ampliadas para negocios que siguen creciendo.",
      ultra:"La experiencia más completa entre los planes de suscripción de CubaRed.",
      socio:"Servicio personalizado. El presupuesto y las condiciones se negocian directamente con CubaRed."
    };
    const benefits={
      basico:["Todo lo incluido en Gratis","Hasta 20 productos publicados","Opciones adicionales para tu tienda"],
      pro:["Todo lo incluido en Básico","Hasta 45 productos publicados","Herramientas adicionales de gestión"],
      ultra:["Todo lo incluido en Pro","Hasta 80 productos publicados","Opciones avanzadas de diseño"],
      socio:["Tienda diseñada a tu estilo","Diseño adaptado a tu negocio","Verificación de CubaRed","Capacidad y presupuesto negociables"]
    };
    $("plan-contract-title").textContent="Plan "+planNames[plan];
    $("plan-contract-description").textContent=descriptions[plan];
    $("plan-contract-benefits").textContent="Ventajas: "+benefits[plan].join(" · ");
    $("plan-contract-duration").value="1";
    $("plan-contract-modal").hidden=false;
    updateContractQuote();
  }
  const statusNames={pending:"Pendiente",in_progress:"En gestión",approved:"Aprobada",rejected:"No aprobada",closed:"Cerrada",completed:"Completado"};
  let user=null,isAdmin=false,myRequests=[],adminRequests=[],adminUsers=[],customerActive=null,adminActive=null,polling=null,roleRefreshPromise=null,currentSubscription=null,identifiedUserId=null,pollingBusy=false;
  const esc=v=>String(v??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
  const date=v=>new Date(v).toLocaleString("es",{dateStyle:"short",timeStyle:"short"});
  function go(view){document.dispatchEvent(new CustomEvent("cubared:navigate",{detail:{view}}));}
  function statusBadge(s){return '<span class="request-status '+esc(s)+'">'+esc(statusNames[s]||s)+'</span>';}
  async function identify(session){
    let found=session?.user||null;
    try{const {data}=await supa.auth.getUser();if(data?.user)found=data.user;}catch(_){}
    user=found;identifiedUserId=found?.id||null;isAdmin=found?.app_metadata?.role==="admin";
    const adminLink=$("nav-admin");if(adminLink)adminLink.hidden=!isAdmin;
    if(isAdmin&&session?.user?.app_metadata?.role!=="admin"&&!roleRefreshPromise){roleRefreshPromise=supa.auth.refreshSession().then(refreshed=>{if(refreshed.data?.user)user=refreshed.data.user;}).catch(()=>{}).finally(()=>{roleRefreshPromise=null;});await roleRefreshPromise;}
    if(!isAdmin&&document.body.dataset.view==="admin")go("home");
    if(user){await loadMyRequests();if(isAdmin)await loadAdminRequests();}
  }
  async function loadMyRequests(){
    const {data,error}=await supa.from("plan_requests").select("id,plan_code,status,duration_months,discount_percent,total_cup,created_at,updated_at").eq("user_id",user.id).order("created_at",{ascending:false});
    if(error){$("my-plan-requests").innerHTML='<p class="workspace-muted">No se pudieron cargar tus solicitudes. Vuelve a intentarlo.</p>';return;}
    myRequests=data||[];renderMyRequests();
    const shortcut=$("my-plan-review-link");if(shortcut)shortcut.classList.toggle("is-visible",myRequests.length>0);
    const subscriptionResult=await supa.from("plan_subscriptions").select("plan_code,starts_at,expires_at").eq("user_id",user.id).maybeSingle();
    currentSubscription=subscriptionResult.data||null;
    const subBox=$("customer-subscription-status");
    if(subBox){
      const active=currentSubscription&&new Date(currentSubscription.expires_at)>new Date();
      subBox.hidden=!active;
      if(active)subBox.innerHTML="Plan "+esc(planNames[currentSubscription.plan_code]||currentSubscription.plan_code)+" activo<small>Vigencia hasta "+new Date(currentSubscription.expires_at).toLocaleDateString("es")+".</small>";
    }
    if(customerActive&&!myRequests.some(r=>r.id===customerActive))customerActive=null;
    if(!customerActive&&myRequests.length)customerActive=myRequests[0].id;
    await renderCustomerChat();
  }
  function renderMyRequests(){
    const el=$("my-plan-requests");if(!el)return;
    if(!myRequests.length){el.innerHTML='<p class="workspace-muted">Todavía no tienes solicitudes. Elige Básico, Pro, Ultra o Socio en Planes.</p>';return;}
    el.innerHTML=myRequests.map(r=>'<button type="button" class="plan-request-item '+(r.id===customerActive?'is-selected':'')+'" data-customer-request="'+r.id+'"><strong>'+esc(planNames[r.plan_code]||r.plan_code)+'</strong><small>'+date(r.created_at)+' · '+Number(r.duration_months||1)+' mes(es)</small><div class="request-item-meta">'+statusBadge(r.status)+'<small>'+(r.total_cup==null?'Presupuesto a negociar':money(r.total_cup))+'</small></div><span class="request-review-label">Revisar solicitud →</span></button>').join("");
  }
  async function createRequest(plan,months){
    if(!user){$("plan-contract-modal").hidden=true;go("account");return false;}
    const {data:profile}=await supa.from("profiles").select("display_name").eq("id",user.id).maybeSingle();
    const {data,error}=await supa.from("plan_requests").insert({user_id:user.id,plan_code:plan,duration_months:months,payment_method:"transferencia",customer_name:profile?.display_name||user.user_metadata?.display_name||user.email?.split("@")[0]||"Cliente",customer_email:user.email||""}).select("id").single();
    if(error){alert("No se pudo crear la solicitud. Comprueba tu conexión e inténtalo de nuevo.");return false;}
    customerActive=data.id;$("plan-contract-modal").hidden=true;await loadMyRequests();go("plan-chat");return true;
  }
  async function getMessages(requestId){
    const {data,error}=await supa.from("plan_chat_messages").select("id,sender_id,body,created_at").eq("request_id",requestId).order("created_at",{ascending:true});
    if(error)return null;return data||[];
  }
  function messagesMarkup(rows,request){
    if(!rows?.length)return '<p class="workspace-muted">Todavía no hay mensajes. Puedes escribir el primero.</p>';
    return rows.map(m=>'<article class="chat-message '+(m.sender_id===request.user_id?'is-customer':'is-support')+'"><p>'+esc(m.body)+'</p><small>'+(m.sender_id===request.user_id?'Cliente':'Soporte CubaRed')+' · '+date(m.created_at)+'</small></article>').join("");
  }
  async function renderCustomerChat(){
    const request=myRequests.find(r=>r.id===customerActive);
    $("customer-chat-empty").hidden=!!request;$("customer-chat-active").hidden=!request;
    if(!request)return;
    $("customer-chat-title").textContent="Plan "+(planNames[request.plan_code]||request.plan_code);
    const duration=Number(request.duration_months||1);
    $("customer-chat-status").textContent="Estado: "+(statusNames[request.status]||request.status)+" · "+duration+" mes(es) · "+(request.total_cup==null?"Presupuesto a negociar":money(request.total_cup))+" · Descuento "+Number(request.discount_percent||0)+" %";
    const rows=await getMessages(request.id);if(rows!==null){$("customer-chat-messages").innerHTML=messagesMarkup(rows,request);$("customer-chat-messages").scrollTop=$("customer-chat-messages").scrollHeight;}
    renderMyRequests();
  }
  function showAdminHome(){const home=$("admin-home"),view=$("admin-requests-view"),usersView=$("admin-users-view");if(home)home.hidden=false;if(view)view.hidden=true;if(usersView)usersView.hidden=true;}
  function showAdminRequests(){const home=$("admin-home"),view=$("admin-requests-view"),usersView=$("admin-users-view");if(home)home.hidden=true;if(view)view.hidden=false;if(usersView)usersView.hidden=true;}
  function showAdminUsers(){const home=$("admin-home"),view=$("admin-requests-view"),usersView=$("admin-users-view");if(home)home.hidden=true;if(view)view.hidden=true;if(usersView)usersView.hidden=false;}
  async function loadAdminUsers(){
    const list=$("admin-users-list");if(list)list.innerHTML='<p class="workspace-muted">Cargando usuarios…</p>';
    const {data,error}=await supa.rpc("admin_list_users");
    if(error){if(list)list.innerHTML='<p class="workspace-muted">No se pudieron cargar los usuarios. Comprueba los permisos de administración.</p>';return;}
    adminUsers=data||[];
    const count=$("admin-users-count");if(count)count.textContent=adminUsers.length;
    renderAdminUsers();
  }
  function renderAdminUsers(){
    const list=$("admin-users-list");if(!list)return;
    const term=($("admin-user-search")?.value||"").trim().toLocaleLowerCase("es");
    const filtered=adminUsers.filter(u=>[u.display_name,u.email,u.phone].some(v=>String(v||"").toLocaleLowerCase("es").includes(term)));
    if(!filtered.length){list.innerHTML='<p class="workspace-muted">'+(adminUsers.length?'No hay usuarios que coincidan con la búsqueda.':'Todavía no hay usuarios registrados.')+'</p>';return;}
    list.innerHTML=filtered.map(u=>{
      const name=u.display_name||u.email?.split("@")[0]||"Usuario";
      const initial=esc(name.trim().charAt(0).toUpperCase()||"U");
      const last=u.last_sign_in_at?date(u.last_sign_in_at):"Sin acceso registrado";
      return '<article class="admin-user-card"><div class="admin-user-card-head"><span class="admin-user-avatar">'+initial+'</span><div><h3>'+esc(name)+'</h3><p>'+esc(u.email||"Sin correo")+'</p></div></div><div class="admin-user-meta"><div><span>Teléfono</span><strong>'+esc(u.phone||"No indicado")+'</strong></div><div><span>Registrado</span><strong>'+esc(date(u.registered_at))+'</strong></div><div><span>Último acceso</span><strong>'+esc(last)+'</strong></div><div><span>Tiendas</span><strong>'+Number(u.store_count||0)+' · '+Number(u.published_store_count||0)+' publicadas</strong></div></div></article>';
    }).join("");
  }
  async function loadAdminRequests(){
    const {data,error}=await supa.from("plan_requests").select("id,user_id,plan_code,status,duration_months,discount_percent,total_cup,customer_name,customer_email,created_at,updated_at").order("created_at",{ascending:false});
    if(error){$("admin-request-list").innerHTML='<p class="workspace-muted">No se pudieron cargar las solicitudes.</p>';return;}
    adminRequests=data||[];
    $("admin-total").textContent=adminRequests.length;
    $("admin-pending").textContent=adminRequests.filter(r=>r.status==="pending").length;
    $("admin-active").textContent=adminRequests.filter(r=>r.status==="in_progress").length;
    $("admin-completed").textContent=adminRequests.filter(r=>r.status==="completed").length;
    renderAdminRequests();
    if(adminActive&&!adminRequests.some(r=>r.id===adminActive))adminActive=null;
    if(!adminActive&&adminRequests.length)adminActive=adminRequests[0].id;
    await renderAdminChat();
  }
  function renderAdminRequests(){
    const el=$("admin-request-list");if(!el)return;
    if(!adminRequests.length){el.innerHTML='<p class="workspace-muted">Aún no hay solicitudes de planes.</p>';return;}
    el.innerHTML=adminRequests.map(r=>'<button type="button" class="plan-request-item '+(r.id===adminActive?'is-selected':'')+'" data-admin-request="'+r.id+'"><strong>'+esc(r.customer_name||r.customer_email||"Cliente")+'</strong><small>'+esc(r.customer_email||"")+' · '+esc(planNames[r.plan_code]||r.plan_code)+' · '+Number(r.duration_months||1)+' mes(es)</small><div class="request-item-meta">'+statusBadge(r.status)+'<small>'+date(r.created_at)+'</small></div></button>').join("");
  }
  async function renderAdminChat(){
    const request=adminRequests.find(r=>r.id===adminActive);
    $("admin-chat-empty").hidden=!!request;$("admin-chat-active").hidden=!request;
    if(!request)return;
    $("admin-chat-title").textContent=request.customer_name||request.customer_email||"Cliente";
    $("admin-chat-subtitle").textContent=(request.customer_email||"")+" · Plan "+(planNames[request.plan_code]||request.plan_code)+" · "+Number(request.duration_months||1)+" mes(es) · "+(request.total_cup==null?"Presupuesto a negociar":money(request.total_cup))+" · Descuento "+Number(request.discount_percent||0)+" % · Transferencia CUP";
    $("admin-request-status").value=request.status;
    const approveButton=document.querySelector("[data-admin-approve]");if(approveButton)approveButton.disabled=request.status==="approved";
    const rows=await getMessages(request.id);if(rows!==null){$("admin-chat-messages").innerHTML=messagesMarkup(rows,request);$("admin-chat-messages").scrollTop=$("admin-chat-messages").scrollHeight;}
    renderAdminRequests();
  }
  async function sendMessage(requestId,inputId,formId,refresh){
    const input=$(inputId),body=input.value.trim();if(!body||!requestId)return;
    const {error}=await supa.from("plan_chat_messages").insert({request_id:requestId,sender_id:user.id,body});
    if(error){alert("No se pudo enviar el mensaje. Inténtalo otra vez.");return;}
    input.value="";await refresh();
  }
  document.addEventListener("click",async e=>{
    const plan=e.target.closest("[data-plan-request]");if(plan){openPlanContract(plan.dataset.planRequest);return;}
    if(e.target.closest("[data-close-plan-contract]")){$("plan-contract-modal").hidden=true;selectedPlan=null;return;}
    if(e.target.id==="my-plan-review-link"){if(myRequests.length){customerActive=myRequests[0].id;go("plan-chat");}return;}
    const customer=e.target.closest("[data-customer-request]");if(customer){customerActive=customer.dataset.customerRequest;await renderCustomerChat();return;}
    if(e.target.closest("[data-admin-approve]")&&isAdmin&&adminActive){
      const request=adminRequests.find(r=>r.id===adminActive);
      if(request&&request.status!=="approved"){
        const {error}=await supa.from("plan_requests").update({status:"approved",updated_at:new Date().toISOString()}).eq("id",adminActive);
        if(error){alert("No se pudo aprobar. Comprueba que tu cuenta tenga permisos de administrador.");await loadAdminRequests();return;}
        await loadAdminRequests();alert("Solicitud aprobada. La suscripción quedó activada automáticamente.");
      }
      return;
    }
    if(e.target.closest("[data-admin-open-requests]")&&isAdmin){showAdminRequests();await loadAdminRequests();return;}
    if(e.target.closest("[data-admin-open-users]")&&isAdmin){showAdminUsers();await loadAdminUsers();return;}
    if(e.target.closest("[data-admin-back]")&&isAdmin){showAdminHome();return;}
    const admin=e.target.closest("[data-admin-request]");if(admin&&isAdmin){adminActive=admin.dataset.adminRequest;await renderAdminChat();return;}
    if(e.target.closest("[data-return-home]"))go("home");
  });
  $("admin-user-search").addEventListener("input",renderAdminUsers);
  $("plan-contract-duration").addEventListener("change",updateContractQuote);
  $("plan-contract-submit").addEventListener("click",async()=>{
    if(!selectedPlan)return;
    const button=$("plan-contract-submit");button.disabled=true;button.textContent="Creando solicitud…";
    try{await createRequest(selectedPlan,Number($("plan-contract-duration").value));}
    finally{button.disabled=false;button.textContent="Solicitar plan y abrir chat →";}
  });
  $("plan-contract-modal").addEventListener("click",e=>{if(e.target.id==="plan-contract-modal"){$("plan-contract-modal").hidden=true;selectedPlan=null;}});
  $("customer-chat-form").addEventListener("submit",async e=>{e.preventDefault();await sendMessage(customerActive,"customer-chat-input","customer-chat-form",renderCustomerChat);});
  $("admin-chat-form").addEventListener("submit",async e=>{e.preventDefault();await sendMessage(adminActive,"admin-chat-input","admin-chat-form",renderAdminChat);});
  $("admin-request-status").addEventListener("change",async e=>{
    if(!isAdmin||!adminActive)return;
    const {error}=await supa.from("plan_requests").update({status:e.target.value,updated_at:new Date().toISOString()}).eq("id",adminActive);
    if(error){alert("No se pudo actualizar el estado.");await loadAdminRequests();return;}
    await loadAdminRequests();
  });
  document.addEventListener("cubared:navigate",async e=>{
    const view=e.detail?.view;
    if(view==="plan-chat"){if(!user){go("account");return;}await loadMyRequests();}
    if(view==="admin"){if(!isAdmin){go("home");return;}showAdminHome();await loadAdminRequests();}
  });
  supa.auth.onAuthStateChange((event,session)=>{if(event==="TOKEN_REFRESHED"&&session?.user?.id===identifiedUserId)return;setTimeout(()=>{identify(session).catch(()=>{});},0);});
  supa.auth.getSession().then(({data})=>identify(data.session)).catch(()=>{});
  polling=setInterval(async()=>{if(!user||pollingBusy)return;pollingBusy=true;try{if(document.body.dataset.view==="plan-chat")await loadMyRequests();if(isAdmin&&document.body.dataset.view==="admin")await loadAdminRequests();}catch(error){console.warn("CubaRed plan refresh:",error);}finally{pollingBusy=false;}},7000);
})();