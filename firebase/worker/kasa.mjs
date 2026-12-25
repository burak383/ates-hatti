// 12.47 bulut kayıt, taşıma kodu ve satın alma işlemleri. Kasa nesnesinin üç kullanımı vardır:
//   "yedek-<uid>"  oyuncunun tek yedeği     "tasima"  bekleyen taşıma kodları     "islem"  mağaza işlem numaraları
import { DurableObject } from "cloudflare:workers"
import { json, hata, oyuncu, govde, sik } from "./ortak.mjs"

const kasa = (env, ad) => env.KASA.get(env.KASA.idFromName(ad))
const OZET = /^[0-9a-f]{64}$/, CIHAZ = /^[0-9a-f]{32}$/
const metin = (v, n) => typeof v === "string" && v.length > 0 && v.length <= n
export const SURE = 15 * 60000          // taşıma kodunun ömrü

export async function yedek(request, env, yol) {
 if (request.method !== "POST") return hata("yontem", 405)
 if (yol === "/tasima/al") {
  // Yeni telefonun kimliği henüz yok: deneme sınırı adres başınadır (saatte 10). Kod 59 bit, sunucu yalnız özetini görür.
  const g = await govde(request, 1000)
  if (!g || !OZET.test(g.ozet)) return hata("govde")
  const r = await kasa(env, "tasima").kodAl(g.ozet, request.headers.get("CF-Connecting-IP") || "-")
  return r.hata ? hata(r.hata, r.hata === "yavas" ? 429 : 404) : json(r)
 }
 const kim = await oyuncu(request, env)
 if (!kim) return hata("kimlik", 403)
 if (sik("y" + kim.uid, 20)) return hata("yavas", 429)
 const g = await govde(request, 150000)
 if (!g) return hata("govde")
 const y = kasa(env, "yedek-" + kim.uid)
 if (yol === "/yedek/yaz") {
  if (!CIHAZ.test(g.cihaz) || !metin(g.veri, 100000) || !metin(g.ozet, 1000)) return hata("govde")
  const r = await y.yaz(g.cihaz, g.veri, g.ozet, g.zorla === true)
  return r.hata ? json(r, 409) : json(r)
 }
 if (yol === "/yedek/oku") return json(await y.oku())
 if (yol === "/yedek/sil") {
  await y.sil()
  await kasa(env, "tasima").kodSil(kim.uid)
  await kasa(env, "islem").islemAyir(kim.uid)
  return json({})
 }
 if (yol === "/tasima/kur") {
  if (!OZET.test(g.ozet) || !metin(g.paket, 8000)) return hata("govde")
  return await kasa(env, "tasima").kodKur(kim.uid, g.ozet, g.paket) ? json({sn: SURE / 1000}) : hata("yavas", 429)
 }
 return hata("yok", 404)
}

export class Kasa extends DurableObject {
 constructor(ctx, env) {
  super(ctx, env)
  this.sql = ctx.storage.sql
  this.sql.exec(`CREATE TABLE IF NOT EXISTS yedek (tek INTEGER PRIMARY KEY, cihaz TEXT, an INTEGER, ozet TEXT, veri TEXT);
   CREATE TABLE IF NOT EXISTS kod (ozet TEXT PRIMARY KEY, uid TEXT, paket TEXT, an INTEGER);
   CREATE TABLE IF NOT EXISTS deneme (kim TEXT, an INTEGER);
   CREATE TABLE IF NOT EXISTS islem (no TEXT, uid TEXT, urun TEXT, an INTEGER, PRIMARY KEY (no, uid))`)
 }
 satir(sorgu, ...a) { return this.sql.exec(sorgu, ...a).toArray()[0] }

 // Yedeği yalnız son yazan cihaz sessizce günceller; başka cihaz önce oyuncuya sorar (zorla).
 yaz(cihaz, veri, ozet, zorla) {
  const v = this.satir("SELECT cihaz, an, ozet FROM yedek WHERE tek=1")
  if (v && v.cihaz !== cihaz && !zorla) return {hata: "cakisma", an: v.an, ozet: v.ozet}
  const an = Date.now()
  this.sql.exec("INSERT OR REPLACE INTO yedek VALUES (1,?,?,?,?)", cihaz, an, ozet, veri)
  return {an}
 }
 oku() {
  const v = this.satir("SELECT cihaz, an, ozet, veri FROM yedek WHERE tek=1")
  return v ? {var: true, ...v} : {var: false}
 }
 sil() { this.sql.exec("DELETE FROM yedek") }

 sinir(kim, n, simdi) {
  this.sql.exec("DELETE FROM deneme WHERE an<?", simdi - 3600000)
  if (this.satir("SELECT COUNT(*) AS n FROM deneme WHERE kim=?", kim).n >= n) return true
  this.sql.exec("INSERT INTO deneme VALUES (?,?)", kim, simdi)
  return false
 }
 // Hesap başına tek geçerli kod, saatte en çok 5 yeni kod.
 async kodKur(uid, ozet, paket) {
  const simdi = Date.now()
  if (this.sinir("u" + uid, 5, simdi)) return false
  this.sql.exec("DELETE FROM kod WHERE uid=? OR an<?", uid, simdi - SURE)
  this.sql.exec("INSERT OR REPLACE INTO kod VALUES (?,?,?,?)", ozet, uid, paket, simdi)
  await this.ctx.storage.setAlarm(simdi + 3600000)
  return true
 }
 kodAl(ozet, adres) {
  const simdi = Date.now()
  if (this.sinir("a" + adres, 10, simdi)) return {hata: "yavas"}
  const k = this.satir("DELETE FROM kod WHERE ozet=? RETURNING paket, an", ozet)
  return k && simdi - k.an <= SURE ? {paket: k.paket} : {hata: "kod"}
 }
 kodSil(uid) { this.sql.exec("DELETE FROM kod WHERE uid=?", uid) }
 // Adresler ve süresi geçmiş kodlar bir saatten uzun durmaz.
 async alarm() {
  const simdi = Date.now()
  this.sql.exec("DELETE FROM kod WHERE an<?", simdi - SURE)
  this.sql.exec("DELETE FROM deneme WHERE an<?", simdi - 3600000)
  if (this.satir("SELECT (SELECT COUNT(*) FROM kod)+(SELECT COUNT(*) FROM deneme) AS n").n) await this.ctx.storage.setAlarm(simdi + 3600000)
 }

 // Kredi paketi tek hesapta kullanılır; kalıcı ürün telefon değiştirene de açılsın diye en çok 5 hesapta.
 islemYaz(no, uid, urun, enCok) {
  if (this.satir("SELECT 1 AS n FROM islem WHERE no=? AND uid=?", no, uid)) return true
  if (this.satir("SELECT COUNT(*) AS n FROM islem WHERE no=?", no).n >= enCok) return false
  this.sql.exec("INSERT INTO islem VALUES (?,?,?,?)", no, uid, urun, Date.now())
  return true
 }
 // Hesap silinince işlem numarası kalır (aynı ödeme yeniden kullanılmasın), kime ait olduğu silinir.
 islemAyir(uid) { this.sql.exec("UPDATE islem SET uid='silindi-'||hex(randomblob(8)) WHERE uid=?", uid) }
}
