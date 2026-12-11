import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import {createClient} from "npm:@supabase/supabase-js@2";
const out=(s:number,b:Record<string,unknown>)=>new Response(JSON.stringify(b),{status:s,headers:{"Content-Type":"application/json"}});
function b64(v:Uint8Array){let s="";for(const x of v)s+=String.fromCharCode(x);return btoa(s)}
async function sign(k:string,m:string){const key=await crypto.subtle.importKey("raw",new TextEncoder().encode(k),{name:"HMAC",hash:"SHA-256"},false,["sign"]);return b64(new Uint8Array(await crypto.subtle.sign("HMAC",key,new TextEncoder().encode(m))))}
async function digest(s:string){const d=new Uint8Array(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(s)));return [...d].map(x=>x.toString(16).padStart(2,"0")).join("")}
function constantTime(a:string,b:string){if(a.length!==b.length)return false;let x=0;for(let i=0;i<a.length;i++)x|=a.charCodeAt(i)^b.charCodeAt(i);return x===0}
Deno.serve(async(req:Request)=>{
 if(req.method!=="POST")return out(405,{error:"Method not allowed"});
 const url=Deno.env.get("SUPABASE_URL"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 const secrets=[Deno.env.get("CASHFREE_WEBHOOK_SECRET"),Deno.env.get("CASHFREE_CLIENT_SECRET_LIVE"),Deno.env.get("CASHFREE_CLIENT_SECRET_SANDBOX"),Deno.env.get("CASHFREE_CLIENT_SECRET")].filter((v):v is string=>!!v);
 if(!url||!service||secrets.length===0)return out(503,{error:"Webhook not configured."});
 const raw=await req.text(),sig=req.headers.get("x-webhook-signature")??"",ts=req.headers.get("x-webhook-timestamp")??"";
 if(!sig||!ts||!/^[0-9]+$/.test(ts))return out(400,{error:"Missing signature headers."});
 let verified=false;
 for(const secret of secrets){const expected=await sign(secret,ts+raw);if(constantTime(sig,expected)){verified=true;break}}
 if(!verified){console.warn("Cashfree webhook signature mismatch",JSON.stringify({configured_secret_candidates:secrets.length,body_length:raw.length,has_signature:!!sig,has_timestamp:!!ts}));return out(401,{error:"Invalid signature."})}
 let e:any;try{e=JSON.parse(raw)}catch{return out(400,{error:"Invalid JSON."})}
 const order=e?.data?.order?.order_id??e?.data?.order_id,p=e?.data?.payment,status=String(p?.payment_status??"").toUpperCase(),pid=String(p?.cf_payment_id??""),amount=Number(p?.payment_amount),currency=String(p?.payment_currency??"").toUpperCase();
 if(!order||!pid||!Number.isFinite(amount)||amount<=0)return out(400,{error:"Missing payment fields."});
 const db=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}}),hash=await digest(raw),eventId=`${order}:${pid}:${status}`;
 const {error:ie}=await db.from("payment_webhook_events").insert({provider:"cashfree",provider_event_id:eventId,provider_order_id:order,provider_payment_id:pid,event_type:status,signature_verified:true,processing_status:"received",payload_sha256:hash});
 if(ie?.code==="23505")return out(200,{received:true,duplicate:true});
 if(ie)return out(500,{error:"Webhook event could not be recorded."});
 const amountPaise=Math.round(amount*100);
 if(status==="SUCCESS"){
  const {data,error}=await db.rpc("confirm_cashfree_winner_payment",{p_provider_order_id:order,p_provider_payment_id:pid,p_amount_minor:amountPaise,p_currency:currency,p_event_payload_sha256:hash});
  if(error){await db.from("payment_webhook_events").update({processing_status:"needs_review",error_code:error.code??"VERIFY_FAILED",error_message:String(error.message??"").slice(0,500)}).eq("provider_event_id",eventId);return out(409,{error:"Payment needs reconciliation."})}
  await db.from("payment_webhook_events").update({processing_status:"processed",processed_at:new Date().toISOString()}).eq("provider_event_id",eventId);
  return out(200,{received:true,result:data});
 }
 if(["FAILED","USER_DROPPED"].includes(status))await db.from("payments").update({payment_status:"failed",updated_at:new Date().toISOString()}).eq("provider","cashfree").eq("provider_order_id",order).in("payment_status",["created","pending"]);
 else if(["PENDING","NOT_ATTEMPTED"].includes(status))await db.from("payments").update({payment_status:"pending",updated_at:new Date().toISOString()}).eq("provider","cashfree").eq("provider_order_id",order).in("payment_status",["created","pending"]);
 await db.from("payment_webhook_events").update({processing_status:"processed",processed_at:new Date().toISOString()}).eq("provider_event_id",eventId);
 return out(200,{received:true,status});
});