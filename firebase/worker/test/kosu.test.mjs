// node --test firebase/worker/test/kosu.test.mjs      (bağımlılık yok)
import test from "node:test"
import assert from "node:assert/strict"
import { gzipSync } from "node:zlib"
import { SINIR, biletVer, tohumu, denetle, gunu } from "../kosu_kural.mjs"

const GIZLI = "deneme-anahtari", UID = "oyuncu_deneme_1"
export function kayit(bas, kare, ek = 0) {
 const h = Buffer.from(JSON.stringify({surum: "AH1243", bolum: 1, sonuc: "game_over", iz: Array.from({length: Math.ceil(kare / 300)}, (_, i) => [i * 1000, 0, 0]), ...bas, kare}))
 const b = Buffer.alloc(8)
 b.write("AHK1")
 b.writeUInt32LE(h.length, 4)
 return gzipSync(Buffer.concat([b, h, Buffer.alloc((kare + ek) * 6, 1)])).toString("base64")
}
async function kosu({puan = 3000, kare = 900, once = 20000, bas = {}, uid = UID, ek = 0} = {}) {
 const simdi = Date.now(), {bilet} = await biletVer(GIZLI, UID, simdi - once), gun = gunu(simdi - once)
 return denetle(GIZLI, uid, {bilet, puan, kare, kayit: kayit({gun, tohum: await tohumu(GIZLI, gun), puan, ...bas}, kare, ek)}, simdi)
}

test("doğru koşu geçer", async () => {
 const s = await kosu()
 assert.equal(s.hata, undefined)
 assert.equal(s.puan, 3000)
 assert.match(s.ozet, /^[0-9a-f]{64}$/)
})
test("bitirme bonusu yalnız bitirene", async () => {
 assert.equal((await kosu({puan: 20000, bas: {sonuc: "clear"}})).hata, undefined)
 assert.equal((await kosu({puan: 20000})).hata, "hizli_puan")
})
test("başkasının, bozuk ve eski bilet reddedilir", async () => {
 assert.equal((await kosu({uid: "baska_oyuncu_22"})).hata, "bilet")
 assert.equal((await kosu({once: SINIR.bilet + 1000})).hata, "bilet_eski")
 const {bilet} = await biletVer("baska-anahtar", UID, Date.now() - 20000)
 assert.equal((await denetle(GIZLI, UID, {bilet, puan: 1, kare: 900, kayit: ""}, Date.now())).hata, "bilet")
 assert.equal((await denetle(GIZLI, UID, {}, Date.now())).hata, "bilet")
})
test("gerçek süreden uzun koşu reddedilir", async () => assert.equal((await kosu({once: 10000})).hata, "sure"))
test("puan ve başlık tutmazsa reddedilir", async () => {
 assert.equal((await kosu({bas: {puan: 2999}})).hata, "baslik")
 assert.equal((await kosu({bas: {tohum: 5}})).hata, "baslik")
 assert.equal((await kosu({bas: {surum: "x"}})).hata, "baslik")
 assert.equal((await kosu({puan: SINIR.tavan + 1})).hata, "puan")
 assert.equal((await kosu({puan: 1.5})).hata, "puan")
 assert.equal((await kosu({puan: 140000, bas: {iz: [[0], [0], [0]]}})).hata, "hizli_puan")
 assert.equal((await kosu({bas: {iz: [[0], [90000], [90001]]}})).hata, "iz")
 assert.equal((await kosu({bas: {iz: [[500], [400], [600]]}})).hata, "iz")
 assert.equal((await kosu({bas: {iz: [[0]]}})).hata, "iz")
})
test("adım sayısı tutmayan, bozuk ve bomba kayıt reddedilir", async () => {
 assert.equal((await kosu({ek: 1})).hata, "kayit")
 const simdi = Date.now(), {bilet} = await biletVer(GIZLI, UID, simdi - 60000)
 for (const k of ["", "!!", Buffer.from("bozuk").toString("base64"), gzipSync(Buffer.alloc(40e6)).toString("base64")])
  assert.equal((await denetle(GIZLI, UID, {bilet, puan: 10, kare: 900, kayit: k}, simdi)).hata, "kayit")
})
