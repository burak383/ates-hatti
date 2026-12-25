// Worker'ı gerçek Durable Object ile yerelde çalıştırır (kurulum: ortam.mjs başı).
//   MINIFLARE=... node --test firebase/worker/test/*.test.mjs
import test from "node:test"
import assert from "node:assert/strict"
import { kayit } from "./kosu.test.mjs"
import { kur, sahteFirebase } from "./ortam.mjs"

const bekle = sn => new Promise(r => setTimeout(r, sn * 1000))
const belirtec = uid => "a".repeat(40) + "." + Buffer.from(JSON.stringify({sub: uid})).toString("base64url") + "." + "s".repeat(20)
const adlar = {}
const fb = await sahteFirebase(adlar)
let mf
try { mf = await kur({VERITABANI: "http://127.0.0.1:" + fb.address().port, KOSU_ANAHTARI: "gizli", YONETICI_ANAHTARI: "yonetici-gizli"}) } catch { fb.close() }

test("uçtan uca", {skip: mf ? false : "miniflare yok"}, async t => {
 const url = await mf.ready
 t.after(async () => { await mf.dispose(); fb.close() })
 const oyuncu = (n, ad) => { const uid = "oyuncu_numara_" + n; adlar[uid] = {name: ad, avatar: n % 6, at: 1}; return uid }
 const iste = async (uid, yol, g = {}, ek = {}) => {
  const r = await fetch(new URL(yol, url), {method: "POST", headers: {"content-type": "application/json", ...(uid ? {Authorization: "Bearer " + belirtec(uid)} : {}), ...ek}, body: JSON.stringify(g)})
  return {kod: r.status, ...(await r.json().catch(() => ({})))}
 }
 const a = oyuncu(1, "Ayşe"), b = oyuncu(2, "Bora"), c = oyuncu(3, "Can")
 const kos = async (uid, puan, bilet, ek = {}) => iste(uid, "/kosu/sonuc", {bilet: bilet.bilet, puan, kare: 120 + puan % 7, kayit: kayit({gun: bilet.gun, tohum: bilet.tohum, puan, kim: uid, ...ek}, 120 + puan % 7)})

 await t.test("koşu, sıralama, tek kullanımlık bilet", async () => {
  assert.equal((await iste(null, "/kosu/bilet")).kod, 403)
  assert.equal((await iste("yok_boyle_biri_x", "/kosu/bilet")).kod, 403)
  const [ba, bb] = [await iste(a, "/kosu/bilet"), await iste(b, "/kosu/bilet")]
  assert.equal(ba.hak, 4)
  assert.equal(ba.tohum, bb.tohum)
  assert.equal((await kos(a, 900, ba)).hata, "sure")
  await bekle(2.6)
  assert.equal((await kos(b, 900, ba)).hata, "bilet")
  assert.deepEqual((({sira, puan, hak}) => ({sira, puan, hak}))(await kos(a, 900, ba)), {sira: 1, puan: 900, hak: 4})
  assert.equal((await kos(a, 950, ba)).hata, "bilet_kullanildi")
  assert.equal((await kos(b, 1200, bb)).sira, 1)
  // Aynı tuşlar başka hesapta: kopya
  const bc = await iste(c, "/kosu/bilet")
  await bekle(2.6)
  assert.equal((await kos(c, 900, bc)).hata, "kopya")
  const l = await iste(a, "/kosu/liste", {kimler: [b]})
  assert.deepEqual(l.dunya.map(s => [s.sira, s.ad, s.puan]), [[1, "Bora", 1200], [2, "Ayşe", 900]])
  assert.deepEqual([l.ben.sira, l.toplam, l.arkadas.length, l.cevre.length], [2, 2, 2, 2])
  assert.equal("kayit" in l.dunya[0], false)
 })
 await t.test("günde 5 hak", async () => {
  for (let i = 3; i >= 0; i--) assert.equal((await iste(a, "/kosu/bilet")).hak, i)
  const son = await iste(a, "/kosu/bilet")
  assert.deepEqual([son.bilet, son.hak], ["", 0])
 })
 await t.test("bugünün kaydı kapalı, yönetim anahtarla açık", async () => {
  const gun = Math.floor(Date.now() / 86400000)
  assert.equal((await iste(a, "/kosu/kayit", {gun, kim: b})).hata, "gun_acik")
  assert.equal((await iste(null, "/kosu/yonetim", {gun})).kod, 404)
  assert.equal((await iste(null, "/kosu/yonetim", {gun}, {"X-Yonetici": "yanlis"})).kod, 404)
  const y = {"X-Yonetici": "yonetici-gizli"}
  const l = await iste(null, "/kosu/yonetim", {gun}, y)
  assert.equal(l.liste.length, 2)
  assert.ok(l.liste[0].kayit.length > 50 && /^[0-9a-f]{64}$/.test(l.liste[0].ozet))
  assert.equal((await iste(null, "/kosu/yonetim", {gun, kim: a, karar: "onay"}, y)).tamam, true)
  assert.equal((await iste(null, "/kosu/yonetim", {gun, kim: b, karar: "sil"}, y)).tamam, true)
  const s = await iste(a, "/kosu/liste")
  assert.deepEqual(s.dunya.map(r => [r.ad, r.durum]), [["Ayşe", 1]])
  const bb = await iste(b, "/kosu/bilet")
  await bekle(2.6)
  assert.equal((await kos(b, 1300, bb)).hata, "yasak")
 })
 await t.test("hesap silme koşuyu da siler", async () => {
  assert.equal((await iste(a, "/kosu/sil")).kod, 200)
  assert.equal((await iste(c, "/kosu/liste")).toplam, 0)
 })
 await t.test("yedek, çakışma, taşıma kodu", async () => {
  const c1 = "a".repeat(32), c2 = "b".repeat(32), kod = "c".repeat(64)
  assert.equal((await iste(null, "/yedek/oku")).kod, 403)
  assert.equal((await iste(a, "/yedek/oku")).var, false)
  assert.equal((await iste(a, "/yedek/yaz", {cihaz: "x", veri: "v", ozet: "o"})).kod, 400)
  assert.equal((await iste(a, "/yedek/yaz", {cihaz: c1, veri: "v1", ozet: "o1"})).kod, 200)
  assert.equal((await iste(a, "/yedek/yaz", {cihaz: c1, veri: "v2", ozet: "o2"})).kod, 200)
  const cak = await iste(a, "/yedek/yaz", {cihaz: c2, veri: "v3", ozet: "o3"})
  assert.deepEqual([cak.kod, cak.hata, cak.ozet], [409, "cakisma", "o2"])
  assert.equal((await iste(a, "/yedek/oku")).veri, "v2")
  assert.equal((await iste(a, "/yedek/yaz", {cihaz: c2, veri: "v3", ozet: "o3", zorla: true})).kod, 200)
  assert.equal((await iste(b, "/yedek/oku")).var, false)
  assert.equal((await iste(a, "/tasima/kur", {ozet: kod, paket: "gizli-paket"})).sn, 900)
  assert.equal((await iste(null, "/tasima/al", {ozet: "d".repeat(64)})).kod, 404)
  assert.equal((await iste(null, "/tasima/al", {ozet: kod})).paket, "gizli-paket")
  assert.equal((await iste(null, "/tasima/al", {ozet: kod})).kod, 404)          // tek kullanımlık
  let son
  for (let i = 0; i < 9; i++) son = await iste(null, "/tasima/al", {ozet: "e".repeat(64)})
  assert.equal(son.kod, 429)                                                   // saatte 10 deneme
  for (let i = 0; i < 4; i++) assert.equal((await iste(a, "/tasima/kur", {ozet: kod, paket: "p"})).kod, 200)
  assert.equal((await iste(a, "/tasima/kur", {ozet: kod, paket: "p"})).kod, 429)
  assert.equal((await iste(a, "/yedek/sil")).kod, 200)
  assert.equal((await iste(a, "/yedek/oku")).var, false)
 })
 await t.test("satın alma: anahtar yoksa yapılandırılmadı, uydurma JWS geçersiz, işlem tek hesapta", async () => {
  assert.equal((await iste(c, "/satin/dogrula", {magaza: "google", urun: "kredi_500", token: "t".repeat(30)})).durum, "yapilandirilmadi")
  assert.equal((await iste(c, "/satin/dogrula", {magaza: "apple", urun: "kredi_500", islem: "2000000"})).durum, "yapilandirilmadi")
  assert.equal((await iste(c, "/satin/dogrula", {magaza: "apple", urun: "kredi_500", jws: "a.b.c"})).durum, "gecersiz")
  assert.equal((await iste(c, "/satin/dogrula", {magaza: "apple", urun: "olmayan"})).kod, 400)
  const ns = await mf.getDurableObjectNamespace("KASA"), d = ns.get(ns.idFromName("islem"))
  assert.equal(await d.islemYaz("n1", a, "kredi_500", 1), true)
  assert.equal(await d.islemYaz("n1", a, "kredi_500", 1), true)
  assert.equal(await d.islemYaz("n1", b, "kredi_500", 1), false)
  for (let i = 0; i < 5; i++) assert.equal(await d.islemYaz("n2", "u" + i, "tam_surum", 5), true)
  assert.equal(await d.islemYaz("n2", "u5", "tam_surum", 5), false)
  await d.islemAyir(a)
  assert.equal(await d.islemYaz("n1", b, "kredi_500", 1), false)
 })
})
