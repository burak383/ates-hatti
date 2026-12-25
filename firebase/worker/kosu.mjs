// 12.43 günün koşusu ve dünya sıralaması. Her gün (UTC) ayrı bir Durable Object'tir; dokuz gün sonra kendini siler.
// Koşu başında tek kullanımlık bilet verilir, bitişte puan ve girdi kaydı bu biletle gelir.
import { DurableObject } from "cloudflare:workers"
import { SINIR, biletVer, tohumu, denetle, gunu } from "./kosu_kural.mjs"
import { json, hata, oyuncu, govde, b64, sik, KIMLIK, imzaTutar, imzala } from "./ortak.mjs"

const gunluk = (env, gun) => env.KOSU.get(env.KOSU.idFromName("gun-" + gun))
const tamsayi = (v, a, b) => Number.isInteger(v) && v >= a && v <= b

export async function kosu(request, env, yol) {
 if (request.method !== "POST") return hata("yontem", 405)
 if (!env.KOSU_ANAHTARI) return hata("yapilandirilmadi", 503)
 const bugun = gunu(Date.now())
 if (yol === "/kosu/yonetim") return yonetim(request, env, bugun)
 const kim = await oyuncu(request, env)
 if (!kim) return hata("kimlik", 403)
 if (sik("k" + kim.uid, 40)) return hata("yavas", 429)
 const g = await govde(request, 300000)
 if (!g) return hata("govde")
 if (yol === "/kosu/bilet") {
  if (!kim.ad) return hata("profil", 409)
  const {bilet, no, an} = await biletVer(env.KOSU_ANAHTARI, kim.uid, Date.now())
  const kalan = await gunluk(env, bugun).bilet(kim.uid, no, an)
  const tohum = await tohumu(env.KOSU_ANAHTARI, bugun)
  return json(kalan < 0 ? {gun: bugun, tohum, bilet: "", hak: 0} : {gun: bugun, tohum, bilet, hak: kalan})
 }
 if (yol === "/kosu/sonuc") {
  const s = await denetle(env.KOSU_ANAHTARI, kim.uid, g, Date.now())
  if (s.hata) return hata(s.hata, 422)
  const r = await gunluk(env, s.gun).sonuc({...s, uid: kim.uid, ad: kim.ad, avatar: kim.avatar})
  return r.hata ? hata(r.hata, 422) : json({gun: s.gun, ...r})
 }
 if (yol === "/kosu/liste") {
  const gun = tamsayi(g.gun, bugun - 7, bugun) ? g.gun : bugun
  const kimler = (Array.isArray(g.kimler) ? g.kimler : []).filter(k => typeof k === "string" && KIMLIK.test(k)).slice(0, 100)
  return json({gun, bugun, tohum: await tohumu(env.KOSU_ANAHTARI, gun), kalan_sn: Math.ceil(((bugun + 1) * 86400000 - Date.now()) / 1000),
   ...await gunluk(env, gun).liste(kim.uid, kimler)})
 }
 if (yol === "/kosu/kayit") {
  // Gün kapanmadan kayıt verilmez: birincinin tuşları kopyalanıp aynı gün kullanılmasın.
  if (!tamsayi(g.gun, bugun - 7, bugun - 1)) return hata("gun_acik", 403)
  const r = await gunluk(env, g.gun).kayit(String(g.kim))
  return r ? json({...r, kayit: b64(new Uint8Array(r.kayit))}) : hata("yok", 404)
 }
 if (yol === "/kosu/itiraz") {
  if (!tamsayi(g.gun, bugun - 7, bugun - 1)) return hata("gun_acik", 403)
  await gunluk(env, g.gun).itiraz(kim.uid, String(g.kim))
  return json({})
 }
 if (yol === "/kosu/sil") {
  for (let gun = bugun - 9; gun <= bugun; gun++) await gunluk(env, gun).sil(kim.uid)
  return json({})
 }
 return hata("yok", 404)
}

// Denetim aracı (araclar/kosu_denetle.py): ilk 10'un kayıtları ve kararlar. Gizli değişken yoksa uç kapalıdır.
async function yonetim(request, env, bugun) {
 const a = request.headers.get("X-Yonetici") ?? ""
 if (!env.YONETICI_ANAHTARI || !await imzaTutar(env.YONETICI_ANAHTARI, "yonetici", await imzala(a || "-", "yonetici"))) return hata("yok", 404)
 const g = await govde(request, 10000)
 if (!g || !tamsayi(g.gun, bugun - 9, bugun)) return hata("govde")
 const d = gunluk(env, g.gun)
 if (g.karar) return json({tamam: await d.karar(String(g.kim), g.karar)})
 const r = await d.ilk10()
 return json({liste: r.map(s => ({...s, kayit: s.kayit ? b64(new Uint8Array(s.kayit)) : ""}))})
}

const SIRALI = "ORDER BY puan DESC, an ASC"
const ALAN = "uid AS kim, ad, avatar, puan, kare, durum"
export class Kosu extends DurableObject {
 constructor(ctx, env) {
  super(ctx, env)
  this.sql = ctx.storage.sql
  this.kur()
 }
 kur() {
  this.sql.exec(`CREATE TABLE IF NOT EXISTS bilet (no TEXT PRIMARY KEY, uid TEXT, an INTEGER, bitti INTEGER DEFAULT 0);
   CREATE TABLE IF NOT EXISTS sonuc (uid TEXT PRIMARY KEY, ad TEXT, avatar INTEGER, puan INTEGER, kare INTEGER, an INTEGER, surum TEXT, ozet TEXT, kayit BLOB, durum INTEGER DEFAULT 0);
   CREATE TABLE IF NOT EXISTS itiraz (kim TEXT, eden TEXT, PRIMARY KEY(kim, eden));
   CREATE TABLE IF NOT EXISTS yasak (uid TEXT PRIMARY KEY);
   CREATE INDEX IF NOT EXISTS sirala ON sonuc (puan DESC, an ASC)`)
 }
 satirlar(sorgu, ...a) { return this.sql.exec(sorgu, ...a).toArray() }
 hak(uid) { return Math.max(0, SINIR.hak - this.sql.exec("SELECT COUNT(*) AS n FROM bilet WHERE uid=?", uid).one().n) }
 sira(uid) {
  const s = this.satirlar("SELECT puan, an, kare FROM sonuc WHERE uid=?", uid)[0]
  return s ? {sira: 1 + this.sql.exec("SELECT COUNT(*) AS n FROM sonuc WHERE puan>? OR (puan=? AND an<?)", s.puan, s.puan, s.an).one().n, puan: s.puan, kare: s.kare} : null
 }
 async bilet(uid, no, an) {
  const kalan = this.hak(uid)
  if (kalan < 1) return -1
  this.sql.exec("INSERT INTO bilet (no, uid, an) VALUES (?,?,?)", no, uid, an)
  if (await this.ctx.storage.getAlarm() === null) await this.ctx.storage.setAlarm(an + 9 * 86400000)
  return kalan - 1
 }
 sonuc(s) {
  // Bilet her durumda yanar: aynı biletle ikinci deneme yok.
  const b = this.satirlar("UPDATE bilet SET bitti=1 WHERE no=? AND uid=? AND bitti=0 RETURNING no", s.no, s.uid)
  if (!b.length) return {hata: "bilet_kullanildi"}
  if (this.satirlar("SELECT uid FROM yasak WHERE uid=?", s.uid).length) return {hata: "yasak"}
  if (this.satirlar("SELECT uid FROM sonuc WHERE ozet=? AND uid<>?", s.ozet, s.uid).length) return {hata: "kopya"}
  const eski = this.sira(s.uid)
  if (!eski || s.puan > eski.puan) {
   this.sql.exec("INSERT OR REPLACE INTO sonuc (uid, ad, avatar, puan, kare, an, surum, ozet, kayit, durum) VALUES (?,?,?,?,?,?,?,?,?,0)",
    s.uid, s.ad, s.avatar, s.puan, s.kare, Date.now(), s.surum, s.ozet, s.kayit)
   this.sql.exec("DELETE FROM itiraz WHERE kim=?", s.uid)
   // Kayıt yalnız ilk 50'de durur; ötekilerde özet kalır.
   this.sql.exec(`UPDATE sonuc SET kayit=NULL WHERE kayit IS NOT NULL AND uid NOT IN (SELECT uid FROM sonuc ${SIRALI} LIMIT 50)`)
  }
  return {...this.sira(s.uid), son: s.puan, hak: this.hak(s.uid)}
 }
 liste(uid, kimler) {
  const itirazli = new Set(this.satirlar("SELECT kim FROM itiraz GROUP BY kim HAVING COUNT(*)>=3").map(r => r.kim))
  const ben = this.sira(uid)
  const n = this.sql.exec("SELECT COUNT(*) AS n FROM sonuc").one().n
  const ver = (bas, satir) => satir.map((r, i) => ({...r, sira: bas ? bas + i : this.sira(r.kim).sira, durum: itirazli.has(r.kim) && r.durum !== 1 ? 2 : r.durum}))
  const cevre = ben ? Math.max(0, ben.sira - 6) : 0
  return {hak: this.hak(uid), toplam: n, ben,
   dunya: ver(1, this.satirlar(`SELECT ${ALAN} FROM sonuc ${SIRALI} LIMIT 50`)),
   cevre: ben ? ver(cevre + 1, this.satirlar(`SELECT ${ALAN} FROM sonuc ${SIRALI} LIMIT 11 OFFSET ?`, cevre)) : [],
   arkadas: ver(0, this.satirlar(`SELECT ${ALAN} FROM sonuc WHERE uid IN (${["?", ...kimler.map(() => "?")].join(",")}) ${SIRALI}`, uid, ...kimler))}
 }
 ilk10() { return this.satirlar(`SELECT ${ALAN}, surum, ozet, kayit FROM sonuc ${SIRALI} LIMIT 10`) }
 kayit(kim) {
  const s = this.ilk10().find(r => r.kim === kim)
  return s?.kayit ? s : null
 }
 itiraz(eden, kim) {
  if (eden !== kim && this.sira(kim)?.sira <= 10) this.sql.exec("INSERT OR IGNORE INTO itiraz VALUES (?,?)", kim, eden)
 }
 karar(kim, ne) {
  if (ne === "onay") return this.satirlar("UPDATE sonuc SET durum=1 WHERE uid=? RETURNING uid", kim).length > 0
  if (ne !== "sil") return false
  this.sql.exec("INSERT OR IGNORE INTO yasak VALUES (?)", kim)
  return this.satirlar("DELETE FROM sonuc WHERE uid=? RETURNING uid", kim).length > 0
 }
 sil(uid) {
  for (const t of ["bilet", "sonuc", "yasak"]) this.sql.exec(`DELETE FROM ${t} WHERE uid=?`, uid)
  this.sql.exec("DELETE FROM itiraz WHERE kim=? OR eden=?", uid, uid)
 }
 async alarm() {
  await this.ctx.storage.deleteAll()
  this.kur()                 // nesne bellekte kalırsa sonraki istek tablo bulsun
 }
}
