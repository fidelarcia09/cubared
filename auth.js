(() => {
"use strict";
const SUPABASE_URL="https://auocjrjxauoeyrbrmxhy.supabase.co";
const KEY="sb_publishable_4erIFajLhkb8T0iRuNFhxw__o8h8jjQ";
const supa=window.supabase?.createClient(SUPABASE_URL,KEY);
const $=id=>document.getElementById(id);
const ids=["login-form","signup-form","forgot-form","recovery-form"];
const msg=$("message");let recovery=new URLSearchParams(location.search).get("mode")==="recovery";
$("year").textContent=new Date().getFullYear();
function notice(t,k="info"){msg.textContent=t;msg.className="msg show "+k}
function clear(){msg.textContent="";msg.className="msg"}
function formBusy(f,on,label){const b=f.querySelector('[type="submit"]');if(on){b.dataset.old=b.textContent;b.textContent=label;b.disabled=true}else{b.textContent=b.dataset.old||b.textContent;b.disabled=false}}
function showForm(id){ids.forEach(x=>$(x).hidden=x!==id);$("tabs").hidden=["forgot-form","recovery-form"].includes(id);$("title").textContent=({"login-form":"Bienvenido de nuevo","signup-form":"Crea tu cuenta","forgot-form":"Recupera tu acceso","recovery-form":"Elige una nueva contraseña"})[id];$("desc").textContent=({"login-form":"Accede para continuar con tu negocio.","signup-form":"Regístrate para empezar a usar CubaRed.","forgot-form":"Te enviaremos un enlace para restablecerla.","recovery-form":"Crea una contraseña nueva y segura."})[id];clear()}
function tab(id){const sign=id==="signup-form";$("login-tab").setAttribute("aria-selected",String(!sign));$("signup-tab").setAttribute("aria-selected",String(sign));showForm(id)}
async function showAccount(user){$("forms").hidden=true;$("account").hidden=false;$("account-view").classList.add("is-authenticated");$("account-view").querySelector(".account-intro").hidden=true;let n=user.user_metadata?.display_name||user.user_metadata?.name||(user.email||"usuario").split("@")[0];$("account-name").textContent=n;$("avatar").textContent=n.trim().charAt(0).toUpperCase()||"C";$("account-email").textContent=user.email||"Correo no disponible";$("account-phone").textContent="Teléfono: "+(user.user_metadata?.phone||"Cargando…");const result=await supa.from("profiles").select("display_name, phone").eq("id",user.id).maybeSingle();if(!result.error&&result.data){n=result.data.display_name||n;$("account-name").textContent=n;$("avatar").textContent=n.trim().charAt(0).toUpperCase()||"C";$("account-phone").textContent="Teléfono: "+(result.data.phone||"No añadido")}else{$("account-phone").textContent="Teléfono: No disponible por el momento"}}
function showForms(){$("forms").hidden=false;$("account").hidden=true;$("account-view").classList.remove("is-authenticated");$("account-view").querySelector(".account-intro").hidden=false}
function err(e){const s=(e?.message||"").toLowerCase();if(s.includes("invalid login credentials"))return"El correo o la contraseña no son correctos.";if(s.includes("email not confirmed"))return"Confirma tu correo desde el enlace que te enviamos.";if(s.includes("user already registered"))return"Ya existe una cuenta con ese correo. Prueba iniciar sesión.";if(s.includes("password should be at least"))return"La contraseña debe tener al menos 8 caracteres.";if(s.includes("rate limit"))return"Has realizado demasiados intentos. Espera un momento.";return e?.message||"Ha ocurrido un error. Inténtalo de nuevo."}
if(!supa){notice("No se pudo cargar el servicio de acceso. Comprueba tu conexión e inténtalo de nuevo.","error");return}
$("login-tab").addEventListener("click",()=>tab("login-form"));$("signup-tab").addEventListener("click",()=>tab("signup-form"));$("forgot-link").addEventListener("click",()=>showForm("forgot-form"));$("back-login").addEventListener("click",()=>tab("login-form"));
$("login-form").addEventListener("submit",async e=>{e.preventDefault();clear();const f=e.currentTarget,email=$("login-email").value.trim().toLowerCase(),password=$("login-password").value;if(!email||!password)return notice("Escribe tu correo y contraseña.","error");formBusy(f,true,"Entrando…");const{data,error}=await supa.auth.signInWithPassword({email,password});formBusy(f,false);if(error)return notice(err(error),"error");if(data.user)showAccount(data.user)});
$("signup-form").addEventListener("submit",async e=>{
e.preventDefault();clear();
const f=e.currentTarget,name=$("signup-name").value.trim(),email=$("signup-email").value.trim().toLowerCase(),phone=$("signup-phone").value.trim(),password=$("signup-password").value;
if(!name||!email||!phone||!password)return notice("Completa todos los campos, incluido el teléfono.","error");
if(!/^[+]?[0-9 ()-]{7,24}$/.test(phone))return notice("Escribe un número de teléfono válido e incluye el código de país.","error");
if(password.length<8)return notice("La contraseña debe tener al menos 8 caracteres.","error");
formBusy(f,true,"Conectando…");
try{
const emailRedirectTo=new URL("./index.html?verified=1",location.href).toString();
const{data,error}=await supa.auth.signUp({email,password,options:{emailRedirectTo,data:{display_name:name,phone}}});
if(error){notice(err(error),"error");return}
if(data.session&&data.user)showAccount(data.user);
else{notice("¡Registro creado! Revisa tu correo y pulsa el enlace de confirmación para activar tu cuenta. Comprueba también spam.","success");f.reset()}
}catch(error){
console.error("CubaRed signup error:",error);
const timedOut=error?.name==="AbortError";
const detail=[error?.name,error?.message].filter(Boolean).join(": ").slice(0,180);
notice(timedOut?"La conexión tardó demasiado. Comprueba tu conexión antes de volver a intentarlo.":`No se pudo conectar con el servicio de registro. Detalle técnico: ${detail||"error sin detalle"}.`,"error");
}finally{formBusy(f,false)}
});
$("forgot-form").addEventListener("submit",async e=>{e.preventDefault();clear();const f=e.currentTarget,email=$("forgot-email").value.trim().toLowerCase();if(!email)return notice("Escribe el correo de tu cuenta.","error");formBusy(f,true,"Enviando…");const redirectTo=new URL("./index.html?mode=recovery",location.href).toString();const{error}=await supa.auth.resetPasswordForEmail(email,{redirectTo});formBusy(f,false);if(error)return notice(err(error),"error");notice("Si existe una cuenta con ese correo, recibirás un enlace de recuperación. Revisa también spam.","success")});
$("recovery-form").addEventListener("submit",async e=>{e.preventDefault();clear();const f=e.currentTarget,p=$("new-password").value,c=$("confirm-password").value;if(p.length<8)return notice("La contraseña debe tener al menos 8 caracteres.","error");if(p!==c)return notice("Las contraseñas no coinciden.","error");formBusy(f,true,"Guardando…");const{error}=await supa.auth.updateUser({password:p});formBusy(f,false);if(error)return notice(err(error),"error");recovery=false;showForm("login-form");notice("Contraseña actualizada. Ya puedes iniciar sesión.","success");$("login-email").value=$("forgot-email").value||""});
$("logout").addEventListener("click",async()=>{const{error}=await supa.auth.signOut();if(error)return notice(err(error),"error");showForms();tab("login-form");notice("Has cerrado sesión correctamente.","success")});
$("continue").addEventListener("click",()=>{document.dispatchEvent(new CustomEvent("cubared:navigate",{detail:{view:"home"}}))});
supa.auth.onAuthStateChange((event,session)=>{if(event==="PASSWORD_RECOVERY"){recovery=true;showForms();showForm("recovery-form");return}if(session?.user&&!recovery)showAccount(session.user);if(!session&&!recovery)showForms()});
if(new URLSearchParams(location.search).get("verified")==="1")notice("¡Correo confirmado! Tu cuenta de CubaRed ya está activada. Puedes iniciar sesión.","success");
if(recovery)showForm("recovery-form");else tab("login-form");
})();