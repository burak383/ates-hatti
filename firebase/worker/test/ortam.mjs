// Yerel worker ortamı (miniflare). Testler ve test/sunucu.mjs kullanır; depoya kurulmaz:
//   npm i --prefix /tmp/mf miniflare@4        MINIFLARE=/tmp/mf/node_modules/miniflare/dist/src/index.js
import { readdirSync } from "node:fs"
import http from "node:http"

export const kok = new URL("..", import.meta.url).pathname
export async function kur(bindings, ek = {}) {
 const M = await import(process.env.MINIFLARE || "miniflare")
 return new M.Miniflare({
  modules: readdirSync(kok).filter(f => f.endsWith(".mjs")).sort(f => f === "index.mjs" ? -1 : 1).map(f => ({type: "ESModule", path: kok + f})),
  modulesRoot: kok, compatibilityDate: "2026-04-01", compatibilityFlags: ["nodejs_compat"],
  durableObjects: Object.fromEntries([["ROOM", "Room"], ["KOSU", "Kosu"], ["KASA", "Kasa"]].map(([b, className]) => [b, {className, useSQLite: true}])),
  bindings, ...ek
 })
}
// Firebase yerine: profil okumayı yalnız "sahte" geçmeyen belirtece ve kayıtlı oyuncuya açar.
export async function sahteFirebase(adlar) {
 const s = http.createServer((q, r) => {
  const m = /^\/players\/(.+)\.json\?auth=(.+)$/.exec(q.url)
  const ok = m && !m[2].includes("sahte") && adlar[m[1]] !== undefined
  r.writeHead(ok ? 200 : 401).end(ok ? JSON.stringify(adlar[m[1]]) : "{}")
 }).listen(0, "127.0.0.1")
 await new Promise(r => s.once("listening", r))
 return s
}
