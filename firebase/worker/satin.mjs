// 12.47 satın alma doğrulaması. Cevap: {durum: "gecerli" | "gecersiz" | "yapilandirilmadi" | "sorulamadi"}.
// İstemci yalnız "gecersiz" cevabında ürünü vermez; öteki durumlarda mağazanın cihazdaki cevabına uyar.
import { json, hata, oyuncu, govde, sik } from "./ortak.mjs"
import { URUNLER, appleJws, appleIslem, appleGetir, googleSor } from "./satin_kural.mjs"

export async function satin(request, env, yol) {
 if (request.method !== "POST" || yol !== "/satin/dogrula") return hata("yok", 404)
 const kim = await oyuncu(request, env)
 if (!kim) return hata("kimlik", 403)
 if (sik("s" + kim.uid, 20)) return hata("yavas", 429)
 const g = await govde(request, 20000)
 if (!g || !URUNLER[g.urun]) return hata("govde")
 let no
 if (g.magaza === "apple") {
  let jws = g.jws
  if (!jws) {
   if (!env.APPLE_ANAHTAR || !env.APPLE_ANAHTAR_NO || !env.APPLE_YAYINCI) return json({durum: "yapilandirilmadi"})
   if (!/^\d{6,30}$/.test(g.islem)) return json({durum: "gecersiz"})
   try { jws = await appleGetir(env, g.islem) } catch { return json({durum: "sorulamadi"}) }
   if (jws === undefined) return json({durum: "sorulamadi"})
  }
  try { no = appleIslem(appleJws(jws), g.urun) } catch { return json({durum: "gecersiz"}) }
 } else if (g.magaza === "google") {
  if (!env.GOOGLE_HESAP) return json({durum: "yapilandirilmadi"})
  if (typeof g.token !== "string" || g.token.length < 20 || g.token.length > 2000) return json({durum: "gecersiz"})
  try { no = await googleSor(env, g.urun, g.token) } catch { no = undefined }
  if (no === undefined) return json({durum: "sorulamadi"})
  if (no === null) return json({durum: "gecersiz"})
 } else return hata("govde")
 const ilk = await env.KASA.get(env.KASA.idFromName("islem")).islemYaz(no, kim.uid, g.urun, URUNLER[g.urun] === "kalici" ? 5 : 1)
 return json({durum: ilk ? "gecerli" : "gecersiz"})
}
