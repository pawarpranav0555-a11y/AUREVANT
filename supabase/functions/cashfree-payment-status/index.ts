import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import {createClient} from "npm:@supabase/supabase-js@2";
const cors={"Access-Control-Allow-Origin":"https://aurevant.onrender.com","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS","Content-Type":"application/json"};
const out=(s:number,b:Record<string,unknown>)=>new Response(JSON.stringify(b),{status:s,headers:cors});
Deno.serve(async(req:Request)=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:cors});
 if(req.method!=="POST")return out(405,{error:"Method not allowed"});
 const url=Deno.env.get("SUPABASE_URL")!,anon=Deno.env.get("SUPABASE_ANON_KEY")??Deno.env.get("SUPABASE_PUBLISHABLE_KEY")!,service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,id=Deno.env.get("CASHFREE_CLIENT_ID"),secret=Deno.env.get("CASHFREE_CLIENT_SECRET"),env=(Deno.env.get("CASHFREE_ENV")??"sandbox").toLowerCase(),version=Deno.env.get("CASHFREE_API_VERSION")??"2025-01-01";
 if(!url||!anon||!service||!id||!secret)return out(503,{error:"Payment status service is not configured."});
 const auth=req.headers.get("Authorization")??"",token=auth.replace(/^Bearer\s+/i,"");if(!token||token===auth)return out(401,{error:"Sign in required."});
 const {order_id}=await req.json().catch(()=>({order_id:null}));if(typeof order_id!=="string"||order_id.length>64)return out(400,{error:"Valid order_id required."});
 const userClient=createClient(url,anon,{auth:{persistSession:false},global:{headers:{Authorization:`Bearer ${token}`}}}),{data:u,error:ue}=await userClient.auth.getUser(token);if(ue||!u.user)return out(401,{error:"Invalid session."});
 const db=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
 const {data:p,error:pe}=await db.from("payments").select("id,brand_id,campaign_id,payment_status,charged_amount_minor,charged_currency,provider_order_id").eq("provider","cashfree").eq("provider_order_id",order_id).maybeSingle();
 if(pe||!p)return out(404,{error:"Payment order not found."});
 const {data:m}=await db.from("advertiser_members").select("brand_id").eq("brand_id",p.brand_id).eq("user_id",u.user.id).maybeSingle();if(!m)return out(403,{error:"Not authorized to view this payment."});
 if(p.payment_status==="succeeded")return out(200,{status:"SUCCESS",verified:true});
 const host=env==="production"?"https://api.cashfree.com/pg":"https://sandbox.cashfree.com/pg";
 const res=await fetch(`${host}/orders/${encodeURIComponent(order_id)}/payments`,{headers:{"x-client-id":id,"x-client-secret":secret,"x-api-version":version}});
 const payments=await res.json().catch(()=>[]);if(!res.ok||!Array.isArray(payments))return out(502,{error:"Could not reconcile payment with Cashfree."});
 const success=payments.find((x:any)=>String(x.payment_status).toUpperCase()==="SUCCESS");
 if(success){
  const paise=Math.round(Number(success.payment_amount)*100);
  const {error}=await db.rpc("confirm_cashfree_winner_payment",{p_provider_order_id:order_id,p_provider_payment_id:String(success.cf_payment_id),p_amount_minor:paise,p_currency:String(success.payment_currency??"INR"),p_event_payload_sha256:"server-reconciliation"});
  if(error)return out(409,{status:"REVIEW_REQUIRED",verified:false});
  return out(200,{status:"SUCCESS",verified:true});
 }
 const failed=payments.some((x:any)=>["FAILED","USER_DROPPED"].includes(String(x.payment_status).toUpperCase()));
 return out(200,{status:failed?"FAILED":"PENDING",verified:false});
});
