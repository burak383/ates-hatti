import { DurableObject } from "cloudflare:workers"
import { kosu, Kosu } from "./kosu.mjs"
import { yedek, Kasa } from "./kasa.mjs"
import { satin } from "./satin.mjs"
import { db } from "./ortak.mjs"
export { Kosu, Kasa }
const fail = status => new Response(null,{status})
const page=(title,body,status=200)=>new Response(`<!doctype html><html lang="tr"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Ateş Hattı • ${title}</title><style>body{background:#071628;color:#e9f4ff;max-width:38rem;margin:5vh auto;padding:1.6rem;font:17px/1.55 system-ui}h1{color:#ffd483}a{color:#76e0de}label,input{display:block}input,button{font:inherit;padding:.6rem;border-radius:.35rem;border:0;margin:.3rem 0 1rem}input{width:92%}button{background:#75ebcd;font-weight:bold;color:#071628}</style><b>ATEŞ HATTI</b><h1>${title}</h1>${body}</html>`,{status,headers:{"content-type":"text/html; charset=utf-8","cache-control":"no-store","referrer-policy":"no-referrer","content-security-policy":"default-src 'none';style-src 'unsafe-inline';form-action 'self';frame-ancestors 'none'"}})
async function deletion(request,env){
 if(request.method==="GET")return page("Hesap silme talebi",`<p>Oyunun yüklüyse Ağ Oyunu → Çevrimiçi → Profil → Hesabı Sil yolunu kullan. Cihazına erişemiyorsan buradan inceleme isteyebilirsin.</p>
 <p>Gönderim tek başına hesabı silmez. Hesap sahipliği doğrulanırsa çevrimiçi kimlik, profil, arkadaşlık, davet ve oda kayıtları silinir. Tek oyunculu kayıtlar cihazında kalır. Anonim hesapta sahiplik doğrulanamazsa işlem yapılamayabilir.</p>
 <p>Destek için <a href="mailto:ateshattigame@gmail.com">ateshattigame@gmail.com</a> adresine yazabilirsin.</p><form method="post" action="/delete"><label>8 haneli arkadaş kodu<input required name="code" maxlength="8" pattern="[A-Fa-f0-9]{8}" autocomplete="off"></label><label>Yanıt e-postası<input required type="email" maxlength="160" name="email"></label>
 <p>Kod ve e-posta yalnızca başvuruyu incelemek için Cloudflare üzerinde en fazla 30 gün saklanır. Şifre veya oturum anahtarı gönderme.</p><button>Silme talebini gönder</button></form>`)
 if(request.method!=="POST"||request.headers.get("Origin")!==new URL(request.url).origin||!request.headers.get("content-type")?.startsWith("application/x-www-form-urlencoded")||Number(request.headers.get("content-length")??9999)>1024)return fail(403)
 const data=await request.formData(),code=String(data.get("code")||"").toUpperCase(),email=String(data.get("email")||"").trim()
 if(!/^[A-F0-9]{8}$/.test(code)||email.length>160||!/^\S+@[^\s@]+\.[^\s@]+$/.test(email))return page("Bilgileri kontrol et",'<a href="/delete">Forma dön</a>',400)
 const stub=env.ROOM.get(env.ROOM.idFromName("erase-requests-v1"))
 if(!await stub.submitErase(code,email,request.headers.get("CF-Connecting-IP")||""))return page("Tekrar dene","Kısa sürede çok sayıda başvuru alındı. Lütfen daha sonra tekrar dene.",429)
 return page("Talebin alındı","Hesap henüz silinmedi. Doğrulama için yanıt e-postanı kontrol et.")
}

export default {
 async fetch(request, env) {
  const path = new URL(request.url).pathname
  if(path==="/delete") return deletion(request,env)
  if(path.startsWith("/kosu/")) return kosu(request,env,path)
  if(path.startsWith("/yedek/")||path.startsWith("/tasima/")) return yedek(request,env,path)
  if(path.startsWith("/satin/")) return satin(request,env,path)
  const join = /^\/join\/(\d{6})$/.exec(path)
  if(join) return new Response(`<!doctype html><html lang="tr"><meta name="viewport" content="width=device-width,initial-scale=1"><meta charset="utf-8"><title>Ateş Hattı</title><style>body{background:#071528;color:#ffd15a;text-align:center;font:18px system-ui;padding:12vh 6vw}b{display:block;font:bold 48px monospace;letter-spacing:6px;margin:36px}a{color:white;background:#ba391e;padding:16px 28px;border-radius:10px;display:inline-block}p{color:#c6ddf6}</style><h1>ATEŞ HATTI</h1>Özel oda daveti<b>${join[1]}</b><a href="ateshatti://join/${join[1]}">Oyunda aç</a><p>Açılmazsa Ağ Oyunu → Çevrimiçi ekranına kodu gir.</p></html>`,{headers:{"content-type":"text/html; charset=utf-8","referrer-policy":"no-referrer","cache-control":"no-store","content-security-policy":"default-src 'none';style-src 'unsafe-inline';frame-ancestors 'none'"}})
  const m = /^\/play\/(\d{6})$/.exec(path)
  if(!m || request.headers.get("Upgrade")?.toLowerCase()!=="websocket") return fail(404)
  const token=request.headers.get("Authorization")?.match(/^Bearer ([A-Za-z0-9_.-]{50,4096})$/)?.[1]
  if(!token) return fail(401)
  // Firebase validates the token and restricts reads to the two participants.
  const response=await fetch(db(env)+"/rooms/"+m[1]+".json?"+(env.VERITABANI_EK||"")+"auth="+encodeURIComponent(token),{redirect:"manual"})
  if(!response.ok) return fail(403)
  const r=await response.json()
  let uid
  try {uid=JSON.parse(atob(token.split(".")[1].replace(/-/g,"+").replace(/_/g,"/"))).sub} catch {return fail(403)}
  if(!r?.ticket || !r.guest || !uid || ![r.host,r.guest].includes(uid) || Date.now()-r.at>7200000) return fail(403)
  const role=uid===r.host?"host":"guest"
  const stub=env.ROOM.get(env.ROOM.idFromName(m[1]+"-"+r.at))
  return stub.fetch("https://room/"+role,{headers:{Upgrade:"websocket"}})
 }
}
export class Room extends DurableObject {
 // Aynı adresten saatte 3, toplam dakikada 10 ve günde 300 başvuru. Adres yalnız bellekte tutulur.
 async submitErase(code,email,ip){
  const db=this.ctx.storage.sql,now=Date.now()
  this.recent=(this.recent||[]).filter(r=>r.at>now-3600000)
  if(this.recent.filter(r=>r.ip===ip).length>=3)return false
  db.exec("CREATE TABLE IF NOT EXISTS requests (code TEXT, email TEXT, created_ms INTEGER, PRIMARY KEY(code,email))")
  const count=since=>db.exec("SELECT COUNT(*) AS n FROM requests WHERE created_ms>?",now-since).one().n
  if(count(60000)>=10||count(86400000)>=300)return false
  this.recent.push({at:now,ip})
  await this.ctx.storage.setAlarm(Math.min((await this.ctx.storage.getAlarm())??Infinity,now+2592000000))
  db.exec("INSERT OR IGNORE INTO requests VALUES(?,?,?)",code,email,now)
  return true
 }
 async alarm(){
  const db=this.ctx.storage.sql
  db.exec("DELETE FROM requests WHERE created_ms<=?",Date.now()-2592000000)
  const next=db.exec("SELECT MIN(created_ms) AS t FROM requests").one().t
  if(next!==null)await this.ctx.storage.setAlarm(next+2592000000)
 }

 async fetch(request) {
  const role = new URL(request.url).pathname.slice(1)
  const [client,socket]=Object.values(new WebSocketPair())
  for(const old of this.ctx.getWebSockets(role)) old.close(4000,"Replaced")
  this.ctx.acceptWebSocket(socket,[role])
  socket.serializeAttachment({role,start:Date.now(),time:Date.now(),n:0})
  const other=this.other(role)
  if(other){other.send("OK");socket.send("OK")}
  return new Response(null,{status:101,webSocket:client})
 }
 other(role){return this.ctx.getWebSockets(role==="host"?"guest":"host").find(s=>s.readyState===1)}
 webSocketMessage(ws,data){
  const a=ws.deserializeAttachment(), now=Date.now()
  if(now-a.time>=1000){a.time=now;a.n=0}
  if(!(data instanceof ArrayBuffer)||!data.byteLength||data.byteLength>1400||++a.n>180||now-a.start>7200000){ws.close(1008,"Limit");return}
  ws.serializeAttachment(a)
  const peer=this.other(a.role)
  if(peer)peer.send(data)
 }
 webSocketClose(ws,code){const {role}=ws.deserializeAttachment();if(code!==4000&&!this.ctx.getWebSockets(role).some(s=>s!==ws&&s.readyState===1)) this.other(role)?.send("WAIT")}
}
