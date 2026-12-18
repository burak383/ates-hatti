import { DurableObject } from "cloudflare:workers"
const db = "https://ates-hatti-830-58578-default-rtdb.europe-west1.firebasedatabase.app"
const fail = status => new Response(null,{status})
export default {
 async fetch(request, env) {
  const path = new URL(request.url).pathname
  const join = /^\/join\/(\d{6})$/.exec(path)
  if(join) return new Response(`<!doctype html><html lang="tr"><meta name="viewport" content="width=device-width,initial-scale=1"><meta charset="utf-8"><title>Ateş Hattı</title><style>body{background:#071528;color:#ffd15a;text-align:center;font:18px system-ui;padding:12vh 6vw}b{display:block;font:bold 48px monospace;letter-spacing:6px;margin:36px}a{color:white;background:#ba391e;padding:16px 28px;border-radius:10px;display:inline-block}p{color:#c6ddf6}</style><h1>ATEŞ HATTI</h1>Özel oda daveti<b>${join[1]}</b><a href="ateshatti://join/${join[1]}">Oyunda aç</a><p>Açılmazsa Ağ Oyunu → Çevrimiçi ekranına kodu gir.</p></html>`,{headers:{"content-type":"text/html; charset=utf-8","referrer-policy":"no-referrer","cache-control":"no-store","content-security-policy":"default-src 'none';style-src 'unsafe-inline';frame-ancestors 'none'"}})
  const m = /^\/play\/(\d{6})$/.exec(path)
  if(!m || request.headers.get("Upgrade")?.toLowerCase()!=="websocket") return fail(404)
  const token=request.headers.get("Authorization")?.match(/^Bearer ([A-Za-z0-9_.-]{50,4096})$/)?.[1]
  if(!token) return fail(401)
  // Firebase validates the token and restricts reads to the two participants.
  const response=await fetch(db+"/rooms/"+m[1]+".json?auth="+encodeURIComponent(token),{redirect:"manual"})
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
