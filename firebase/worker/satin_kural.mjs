// Mağaza satın almalarının denetimi (saf işlevler; test/satin.test.mjs). Hiçbir anahtar burada durmaz.
// Workers, verify ve sign içinde KeyObject kabul etmez: anahtarlar PEM verilir.
import { X509Certificate, createHash, verify, sign } from "node:crypto"

export const PAKET = "com.burak383.ateshatti"
export const URUNLER = {tam_surum: "kalici", tum_karakterler: "kalici", kredi_500: "tuketim", kredi_1500: "tuketim", kredi_4000: "tuketim"}
// Apple Root CA - G3 (https://www.apple.com/certificateauthority/) SHA-256 parmak izi
export const APPLE_KOK = "63343ABFB89A6A03EBB57E9B3F5FA7BE7C4F5C756F3017B3A8C488C3653E9179"
const coz = s => Buffer.from(s, "base64url")
// Apple'ın yalnız App Store imza sertifikasına koyduğu uzantılar (DER kodlu OID)
const UC = Buffer.from("060a2a864886f76364060b01", "hex"), ARA = Buffer.from("060a2a864886f76364060201", "hex")

// StoreKit 2 JWS'ini Apple köküne kadar doğrular; içeriği döndürür, tutmazsa hata atar.
export function appleJws(jws, kok = APPLE_KOK) {
 const p = String(jws).split(".")
 if (p.length !== 3) throw Error("biçim")
 const h = JSON.parse(coz(p[0])), v = JSON.parse(coz(p[1]))
 if (h.alg !== "ES256" || !Array.isArray(h.x5c) || h.x5c.length !== 3) throw Error("başlık")
 const [uc, ara, tepe] = h.x5c.map(c => new X509Certificate(Buffer.from(c, "base64")))
 if (tepe.fingerprint256.replaceAll(":", "") !== kok) throw Error("kök")
 if (!uc.verify(ara.publicKey) || !ara.verify(tepe.publicKey) || !tepe.verify(tepe.publicKey)) throw Error("zincir")
 if (!ara.ca || uc.ca || !uc.raw.includes(UC) || !ara.raw.includes(ARA)) throw Error("sertifika türü")
 const an = Number(v.signedDate)
 if (!an || an > Date.now() + 86400000) throw Error("tarih")
 for (const c of [uc, ara, tepe]) if (an < Date.parse(c.validFrom) || an > Date.parse(c.validTo)) throw Error("süre")
 if (!verify("sha256", Buffer.from(p[0] + "." + p[1]), {key: uc.publicKey.export({type: "spki", format: "pem"}), dsaEncoding: "ieee-p1363"}, coz(p[2]))) throw Error("imza")
 return v
}
// İşlem bizim uygulamanın, istenen ürünün ve iade edilmemiş mi. Dönen: işlem numarası.
export function appleIslem(v, urun) {
 if (v.bundleId !== PAKET || v.productId !== urun || v.revocationDate || !v.originalTransactionId) throw Error("işlem")
 return "apple-" + (URUNLER[urun] === "kalici" ? v.originalTransactionId : v.transactionId)
}

const b64u = v => Buffer.from(typeof v === "string" ? v : JSON.stringify(v)).toString("base64url")
export function jwt(bas, govde, pem) {
 const m = b64u(bas) + "." + b64u(govde)
 return m + "." + sign("sha256", Buffer.from(m), {key: pem, dsaEncoding: "ieee-p1363"}).toString("base64url")
}
// Eski StoreKit eklentisi yalnız işlem numarası verir: JWS'i App Store Server API'den alır.
export async function appleGetir(env, no, getir = fetch) {
 const an = Math.floor(Date.now() / 1000)
 const t = jwt({alg: "ES256", kid: env.APPLE_ANAHTAR_NO, typ: "JWT"}, {iss: env.APPLE_YAYINCI, iat: an, exp: an + 600, aud: "appstoreconnect-v1", bid: PAKET}, env.APPLE_ANAHTAR)
 for (const kok of ["https://api.storekit.itunes.apple.com", "https://api.storekit-sandbox.itunes.apple.com"]) {
  const r = await getir(kok + "/inApps/v1/transactions/" + encodeURIComponent(no), {headers: {Authorization: "Bearer " + t}})
  if (r.ok) return (await r.json()).signedTransactionInfo
  if (r.status !== 404 && r.status !== 400) return undefined       // sunucu ya da anahtar sorunu: karar verme
 }
 return null
}
// Google Play: servis hesabıyla satın alma belirtecini sorar. Dönen: işlem numarası, null (geçersiz) ya da undefined (sorulamadı).
export async function googleSor(env, urun, token, getir = fetch) {
 const h = JSON.parse(env.GOOGLE_HESAP), an = Math.floor(Date.now() / 1000)
 const o = await getir("https://oauth2.googleapis.com/token", {method: "POST", headers: {"content-type": "application/x-www-form-urlencoded"},
  body: "grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Ajwt-bearer&assertion=" + jwt({alg: "RS256", typ: "JWT"},
   {iss: h.client_email, scope: "https://www.googleapis.com/auth/androidpublisher", aud: "https://oauth2.googleapis.com/token", iat: an, exp: an + 600}, h.private_key)})
 if (!o.ok) return undefined
 const r = await getir(`https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${PAKET}/purchases/products/${urun}/tokens/${encodeURIComponent(token)}`,
  {headers: {Authorization: "Bearer " + (await o.json()).access_token}})
 if ([400, 404, 410].includes(r.status)) return null
 if (!r.ok) return undefined
 const v = await r.json()
 if (v.purchaseState !== 0) return null
 if (v.orderId) return "google-" + v.orderId
 // Promosyon koduyla alınan üründe sipariş numarası gelmeyebilir: işlem, belirtecin özetiyle tanınır.
 return v.purchaseType === 1 ? "google-kod-" + createHash("sha256").update(token).digest("hex") : null
}
