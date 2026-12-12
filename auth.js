(() => {
"use strict";
const SUPABASE_URL="https://auocjrjxauoeyrbrmxhy.supabase.co";
const KEY="sb_publishable_4erIFajLhkb8T0iRuNFhxw__o8h8jjQ";
const supa=window.cubaRedSupabase || window.supabase?.createClient(SUPABASE_URL,KEY);
const $=id=>document.getElementById(id);
const ids=["login-form","signup-form","forgot-form","recovery-form"];
const msg=$("message");
let activeUser=null;
let recovery=new URLSearchParams(location.search).get("mode")==="recovery" || new URLSearchParams(location.hash.slice(1)).get("type")==="recovery";
let profileUserId=null;
const year=$("year");if(year)year.textContent=new Date().getFullYear();

function withTimeout(promise,ms=15000){
  return new Promise((resolve,reject)=>{
    const timer=setTimeout(()=>reject(new Error("La solicitud tardó demasiado. Comprueba tu conexión e inténtalo de nuevo.")),ms);
    Promise.resolve(promise).then(value=>{clearTimeout(timer);resolve(value);},error=>{clearTimeout(timer);reject(error);});
  });
}
function navigateAccount(){
  document.dispatchEvent(new CustomEvent("cubared:navigate",{detail:{view:"account"}}));
}
function notice(t,k="info"){msg.textContent=t;msg.className="msg show "+k;}
function clear(){msg.textContent="";msg.className="msg";}
function formBusy(f,on,label){
  const b=f?.querySelector('[type="submit"]');if(!b)return;
  if(on){b.dataset.old=b.textContent;b.textContent=label;b.disabled=true;}
  else{b.textContent=b.dataset.old||b.textContent;b.disabled=false;}
}
function showForm(id){
  ids.forEach(x=>$(x).hidden=x!==id);
  $("tabs").hidden=["forgot-form","recovery-form"].includes(id);
  $("title").textContent=({"login-form":"Bienvenido de nuevo","signup-form":"Crea tu cuenta","forgot-form":"Recupera tu acceso","recovery-form":"Elige una nueva contraseña"})[id];
  $("desc").textContent=({"login-form":"Accede para continuar con tu negocio.","signup-form":"Regístrate para empezar a usar CubaRed.","forgot-form":"Te enviaremos un enlace para restablecerla.","recovery-form":"Crea una contraseña nueva y segura."})[id];
  clear();
}
function tab(id){
  const sign=id==="signup-form";
  $("login-tab").setAttribute("aria-selected",String(!sign));
  $("signup-tab").setAttribute("aria-selected",String(sign));
  showForm(id);
}
function showAccount(user,shouldNavigate=false){
  if(!user)return;
  activeUser=user;
  $("forms").hidden=true;
  $("account").hidden=false;
  $("account-view").classList.add("is-authenticated");
  let n=user.user_metadata?.display_name||user.user_metadata?.name||(user.email||"usuario").split("@")[0];
  $("account-name").textContent=n;
  $("avatar").textContent=n.trim().charAt(0).toUpperCase()||"C";
  $("account-email").textContent=user.email||"Correo no disponible";
  $("account-phone").textContent=user.user_metadata?.phone||"No añadido";
  if(shouldNavigate)navigateAccount();
  if(profileUserId===user.id)return;
  profileUserId=user.id;
  withTimeout(supa.from("profiles").select("display_name, phone").eq("id",user.id).maybeSingle(),10000)
    .then(result=>{
      if(activeUser?.id!==user.id)return;
      if(!result.error&&result.data){
        n=result.data.display_name||n;
        $("account-name").textContent=n;
        $("avatar").textContent=n.trim().charAt(0).toUpperCase()||"C";
        $("account-phone").textContent=result.data.phone||"No añadido";
      }else if(result.error){
        $("account-phone").textContent=user.user_metadata?.phone||"No disponible por el momento";
      }
    })
    .catch(()=>{if(activeUser?.id===user.id)$("account-phone").textContent=user.user_metadata?.phone||"No disponible por el momento";});
}
function showForms(){
  activeUser=null;
  profileUserId=null;
  $("forms").hidden=false;
  $("account").hidden=true;
  $("account-view").classList.remove("is-authenticated");
}
function err(e){
  const s=(e?.message||"").toLowerCase();
  if(s.includes("invalid login credentials"))return"El correo o la contraseña no son correctos.";
  if(s.includes("email not confirmed"))return"Confirma tu correo desde el enlace que te enviamos.";
  if(s.includes("user already registered"))return"Ya existe una cuenta con ese correo. Prueba iniciar sesión.";
  if(s.includes("password should be at least"))return"La contraseña debe tener al menos 8 caracteres.";
  if(s.includes("rate limit")||s.includes("too many requests"))return"El servicio de acceso ha limitado temporalmente esta operación. Espera un poco antes de volver a intentarlo; no sigas enviando solicitudes seguidas.";
  if(s.includes("reauthentication"))return"Por seguridad, vuelve a iniciar sesión y después intenta actualizar tu contraseña.";
  return e?.message||"Ha ocurrido un error. Inténtalo de nuevo.";
}
if(!supa){notice("No se pudo cargar el servicio de acceso. Comprueba tu conexión e inténtalo de nuevo.","error");return;}

$("login-tab").addEventListener("click",()=>tab("login-form"));
$("signup-tab").addEventListener("click",()=>tab("signup-form"));
$("forgot-link").addEventListener("click",()=>showForm("forgot-form"));
$("back-login").addEventListener("click",()=>tab("login-form"));

$("login-form").addEventListener("submit",async e=>{
  e.preventDefault();clear();
  const f=e.currentTarget,email=$("login-email").value.trim().toLowerCase(),password=$("login-password").value;
  if(!email||!password)return notice("Escribe tu correo y contraseña.","error");
  formBusy(f,true,"Entrando…");
  try{
    const {data,error}=await withTimeout(supa.auth.signInWithPassword({email,password}),20000);
    if(error){notice(err(error),"error");return;}
    if(data.user)showAccount(data.user,true);
  }catch(error){notice(err(error),"error");}
  finally{formBusy(f,false);}
});

$("signup-form").addEventListener("submit",async e=>{
  e.preventDefault();clear();
  const f=e.currentTarget,name=$("signup-name").value.trim(),email=$("signup-email").value.trim().toLowerCase(),phone=$("signup-phone").value.trim(),password=$("signup-password").value;
  if(!name||!email||!phone||!password)return notice("Completa todos los campos, incluido el teléfono.","error");
  if(!/^[+]?[0-9 ()-]{7,24}$/.test(phone))return notice("Escribe un número de teléfono válido e incluye el código de país.","error");
  if(password.length<8)return notice("La contraseña debe tener al menos 8 caracteres.","error");
  formBusy(f,true,"Conectando…");
  try{
    const emailRedirectTo=new URL("./index.html?verified=1",location.href).toString();
    const {data,error}=await withTimeout(supa.auth.signUp({email,password,options:{emailRedirectTo,data:{display_name:name,phone}}}),20000);
    if(error){notice(err(error),"error");return;}
    if(data.session&&data.user)showAccount(data.user,true);
    else{notice("¡Registro creado! Revisa tu correo y pulsa el enlace de confirmación para activar tu cuenta. Comprueba también spam.","success");f.reset();}
  }catch(error){
    console.error("CubaRed signup error:",error);
    notice(err(error),"error");
  }finally{formBusy(f,false);}
});

$("forgot-form").addEventListener("submit",async e=>{
  e.preventDefault();clear();
  const f=e.currentTarget,email=$("forgot-email").value.trim().toLowerCase();
  if(!email)return notice("Escribe el correo de tu cuenta.","error");
  formBusy(f,true,"Enviando…");
  try{
    const redirectTo=new URL("./index.html?mode=recovery",location.href).toString();
    const {error}=await withTimeout(supa.auth.resetPasswordForEmail(email,{redirectTo}),20000);
    if(error){notice(err(error),"error");return;}
    notice("Si existe una cuenta con ese correo, recibirás un enlace de recuperación. Revisa también spam.","success");
  }catch(error){notice(err(error),"error");}
  finally{formBusy(f,false);}
});

$("recovery-form").addEventListener("submit",async e=>{
  e.preventDefault();clear();
  const f=e.currentTarget,p=$("new-password").value,c=$("confirm-password").value;
  if(p.length<8)return notice("La contraseña debe tener al menos 8 caracteres.","error");
  if(p!==c)return notice("Las contraseñas no coinciden.","error");
  formBusy(f,true,"Guardando…");
  try{
    const {data,error}=await withTimeout(supa.auth.updateUser({password:p}),20000);
    if(error){notice(err(error),"error");return;}
    recovery=false;
    const clean=new URL(location.href);
    clean.searchParams.delete("mode");
    clean.hash="";
    history.replaceState({},document.title,clean.pathname+(clean.search||""));
    $("login-email").value=$("forgot-email").value||"";
    f.reset();
    showAccount(data?.user,true);
    notice("Contraseña actualizada. Ya estás en Mi cuenta y tu sesión sigue activa.","success");
  }catch(error){notice(err(error),"error");}
  finally{formBusy(f,false);}
});

$("logout").addEventListener("click",async()=>{
  const button=$("logout");
  button.disabled=true;button.textContent="Cerrando sesión…";
  try{
    const {error}=await withTimeout(supa.auth.signOut({scope:"local"}),10000);
    if(error){notice(err(error),"error");return;}
    showForms();tab("login-form");
    notice("Sesión cerrada correctamente. Puedes volver a entrar cuando quieras.","success");
  }catch(error){notice(err(error),"error");}
  finally{button.disabled=false;button.textContent="Cerrar sesión";}
});

$("continue").addEventListener("click",()=>document.dispatchEvent(new CustomEvent("cubared:navigate",{detail:{view:"home"}})));

function passwordNotice(t,k="info"){const el=$("password-message");el.textContent=t;el.className="msg show "+k;}
function resetPasswordVisibility(root){
  root.querySelectorAll("[data-password-toggle]").forEach(button=>{
    const input=$(button.dataset.passwordToggle);
    if(input)input.type="password";
    button.classList.remove("is-visible");
    button.setAttribute("aria-pressed","false");
    if(button.dataset.showLabel)button.setAttribute("aria-label",button.dataset.showLabel);
  });
}
document.addEventListener("click",e=>{
  const button=e.target.closest("[data-password-toggle]");if(!button)return;
  const input=$(button.dataset.passwordToggle);if(!input)return;
  const visible=input.type==="password";input.type=visible?"text":"password";
  button.classList.toggle("is-visible",visible);
  button.setAttribute("aria-pressed",String(visible));
  if(!button.dataset.showLabel){
    button.dataset.showLabel=button.getAttribute("aria-label")||"Mostrar contraseña";
    button.dataset.hideLabel=button.dataset.showLabel.replace("Mostrar","Ocultar");
  }
  button.setAttribute("aria-label",visible?button.dataset.hideLabel:button.dataset.showLabel);
});

$("change-password-form").addEventListener("submit",async e=>{
  e.preventDefault();
  const f=e.currentTarget,next=$("new-account-password").value,repeat=$("repeat-account-password").value;
  const el=$("password-message");el.textContent="";el.className="msg";
  if(!activeUser?.email)return passwordNotice("No se pudo identificar tu cuenta. Cierra sesión y vuelve a entrar.","error");
  if(next.length<8)return passwordNotice("La nueva contraseña debe tener al menos 8 caracteres.","error");
  if(next!==repeat)return passwordNotice("Las dos contraseñas nuevas no coinciden.","error");
  formBusy(f,true,"Actualizando…");
  try{
    const {data,error}=await withTimeout(supa.auth.updateUser({password:next}),20000);
    if(error){passwordNotice(err(error),"error");return;}
    if(data?.user)activeUser=data.user;
    f.reset();resetPasswordVisibility(f);
    passwordNotice("Tu contraseña se actualizó correctamente.","success");
  }catch(error){passwordNotice(err(error),"error");}
  finally{formBusy(f,false);}
});

supa.auth.onAuthStateChange((event,session)=>{
  if(event==="PASSWORD_RECOVERY"){
    recovery=true;showForms();showForm("recovery-form");navigateAccount();return;
  }
  // No se hacen llamadas a Supabase dentro del callback de Auth.
  setTimeout(()=>{
    if(session?.user&&!recovery)showAccount(session.user,event==="SIGNED_IN");
    if(!session&&!recovery){showForms();tab("login-form");}
  },0);
});

if(recovery){
  showForm("recovery-form");
  navigateAccount();
}else{
  showForms();
  if(new URLSearchParams(location.search).get("verified")==="1"){
    notice("¡Correo confirmado! Tu cuenta de CubaRed ya está activada. Puedes iniciar sesión.","success");
  }
  withTimeout(supa.auth.getSession(),12000).then(({data,error})=>{
    if(error){showForms();notice("No se pudo comprobar tu sesión. Comprueba tu conexión e inténtalo de nuevo.","error");return;}
    if(data?.session?.user)showAccount(data.session.user);
    else showForms();
  }).catch(error=>{
    showForms();
    notice(err(error),"error");
  });
}
})();