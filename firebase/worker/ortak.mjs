// Worker uçlarının ortak parçaları: kimlik doğrulama, JSON gövde, HMAC.
export const db = env => env.VERITABANI || "https://ates-hatti-830-58578-default-rtdb.europe-west1.firebasedatabase.app"
export const KIMLIK = /^[A-Za-z0-9_-]{12,64}$/
export const json = (v, status = 200) => new Response(JSON.stringify(v), {status, headers: {"content-type": "application/json", "cache-control": "no-store"}})
export const hata = (ne, status = 400) => json({hata: ne}, status)
const yazi = new TextEncoder()

// Belirteci Firebase doğrular: veritabanı yalnız geçerli belirteçle profil okutur. Dönen: {uid, ad, avatar} ya da null.
export async function oyuncu(request, env) {
 const token = request.headers.get("Authorization")?.match(/^Bearer ([A-Za-z0-9_.-]{50,4096})$/)?.[1]
 if (!token) return null
 let uid
 try { uid = JSON.parse(atob(token.split(".")[1].replace(/-/g, "+").replace(/_/g, "/"))).sub } catch { return null }
 if (typeof uid !== "string" || !KIMLIK.test(uid)) return null
 const r = await fetch(db(env) + "/players/" + uid + ".json?" + (env.VERITABANI_EK || "") + "auth=" + encodeURIComponent(token), {redirect: "manual"})
 if (!r.ok) return null
 const p = await r.json()
 return {uid, ad: String(p?.name ?? "").slice(0, 16), avatar: Number(p?.avatar) || 0}
}

// Gövdeyi sınırı aşmadan okur; JSON nesnesi değilse null.
export async function govde(request, sinir) {
 if (Number(request.headers.get("content-length") ?? 0) > sinir || !request.body) return null
 const v = await oku(request.body, sinir)
 try {
  const j = JSON.parse(new TextDecoder().decode(v))
  return j && typeof j === "object" && !Array.isArray(j) ? j : null
 } catch { return null }
}

// Akışı en çok `sinir` bayta kadar okur (sıkıştırma bombasına karşı da); aşarsa null.
export async function oku(akis, sinir) {
 const parca = [], r = akis.getReader()
 let n = 0
 try {
  for (;;) {
   const {done, value} = await r.read()
   if (done) break
   n += value.byteLength
   if (n > sinir) { await r.cancel(); return null }
   parca.push(value)
  }
 } catch { return null }
 const v = new Uint8Array(n)
 n = 0
 for (const p of parca) { v.set(p, n); n += p.byteLength }
 return v
}

const onalti = v => [...new Uint8Array(v)].map(b => b.toString(16).padStart(2, "0")).join("")
export const ozet = async v => onalti(await crypto.subtle.digest("SHA-256", typeof v === "string" ? yazi.encode(v) : v))
export const b64coz = s => Uint8Array.from(atob(s), c => c.charCodeAt(0))
export function b64(v) {
 let s = ""
 for (let i = 0; i < v.length; i += 32768) s += String.fromCharCode(...v.subarray(i, i + 32768))
 return btoa(s)
}
const anahtar = (gizli, is) => crypto.subtle.importKey("raw", yazi.encode(gizli), {name: "HMAC", hash: "SHA-256"}, false, [is])
export const imzala = async (gizli, metin) => onalti(await crypto.subtle.sign("HMAC", await anahtar(gizli, "sign"), yazi.encode(metin)))
export async function imzaTutar(gizli, metin, imza) {
 if (!/^[0-9a-f]{64}$/.test(imza)) return false
 return crypto.subtle.verify("HMAC", await anahtar(gizli, "verify"), Uint8Array.from(imza.match(/../g), h => parseInt(h, 16)), yazi.encode(metin))
}

// Aynı çalışma kopyasında kişi başına dakikada `n` istek.
const sayac = new Map()
export function sik(kim, n, simdi = Date.now()) {
 if (sayac.size > 5000) sayac.clear()
 const s = sayac.get(kim)
 if (!s || simdi - s.bas > 60000) { sayac.set(kim, {bas: simdi, n: 1}); return false }
 return ++s.n > n
}
