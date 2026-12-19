import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";
const cors = {"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization,x-client-info,apikey,content-type","Access-Control-Allow-Methods":"GET,POST,OPTIONS"};
const json = (body: unknown, status=200) => new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}});
Deno.serve(async (req:Request)=>{
 if(req.method==="OPTIONS") return new Response("ok",{headers:cors});
 if(req.method!=="GET"&&req.method!=="POST") return json({error:"Method not allowed"},405);
 const url=Deno.env.get("SUPABASE_URL")!, anon=Deno.env.get("SUPABASE_ANON_KEY")!, service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
 const authHeader=req.headers.get("Authorization")||"";
 const caller=createClient(url,anon,{global:{headers:{Authorization:authHeader}},auth:{persistSession:false}});
 const {data:authData,error:authError}=await caller.auth.getUser();
 if(authError||!authData.user) return json({error:"Unauthorized"},401);
 if(authData.user.app_metadata?.role!=="admin") return json({error:"Forbidden"},403);
 const admin=createClient(url,service,{auth:{persistSession:false}});
 if(req.method==="POST"){
  const body=await req.json().catch(()=>({})), userId=typeof body.user_id==="string"?body.user_id:"", action=body.action;
  if(!userId||userId===authData.user.id) return json({error:"Usuario no válido"},400);
  if(action==="set_eligibility"){
   if(!["pending","approved","rejected"].includes(body.status)) return json({error:"Estado no válido"},400);
   const {error}=await admin.from("cr_profiles").update({eligibility_status:body.status,updated_at:new Date().toISOString()}).eq("user_id",userId);
   if(error)return json({error:"No se pudo actualizar la aprobación"},500);
   return json({success:true});
  }
  if(action==="set_suspended"){
   const suspended=body.suspended===true;
   const {error}=await admin.from("cr_profiles").update({is_suspended:suspended,updated_at:new Date().toISOString()}).eq("user_id",userId);
   if(error)return json({error:"No se pudo actualizar el perfil"},500);
   const {error:authUpdateError}=await admin.auth.admin.updateUserById(userId,{ban_duration:suspended?"876000h":"none"});
   if(authUpdateError)return json({error:"No se pudo cambiar el acceso de Auth"},500);
   return json({success:true});
  }
  return json({error:"Acción no permitida"},400);
 }
 const {data,error}=await admin.auth.admin.listUsers({page:1,perPage:1000});
 if(error)return json({error:"No se pudieron cargar los usuarios"},500);
 const ids=(data.users||[]).map((u)=>u.id);
 const {data:profiles,error:profileError}=await admin.from("cr_profiles").select("user_id,full_name,province,municipality,eligibility_status,is_suspended").in("user_id",ids);
 if(profileError)return json({error:"No se pudieron cargar los perfiles"},500);
 const profileMap=new Map((profiles||[]).map((p)=>[p.user_id,p]));
 const users=(data.users||[]).map((u)=>{
  const p=profileMap.get(u.id);
  return {id:u.id,email:u.email||"",created_at:u.created_at,last_sign_in_at:u.last_sign_in_at||null,email_confirmed_at:u.email_confirmed_at||null,role:u.app_metadata?.role==="admin"?"admin":"user",full_name:p?.full_name||u.user_metadata?.full_name||"",province:p?.province||"",municipality:p?.municipality||"",eligibility_status:p?.eligibility_status||"pending",is_suspended:p?.is_suspended||false};
 });
 return json({users,total:users.length,page_size:1000});
});