// Oyunu yerel worker ile denemek için: Firebase öykünücüsü açıkken
//   node firebase/worker/test/sunucu.mjs [KAYIT.ahk ...]      (kayıtlar dünün listesine konur)
//   godot --path . -- --firebase-test --lan-dene ev /tmp --sunucu-adres http://127.0.0.1:8787
import { readFileSync } from "node:fs"
import { gunzipSync } from "node:zlib"
import { kur } from "./ortam.mjs"
import { gunu, tohumu } from "../kosu_kural.mjs"

const mf = await kur({VERITABANI: "http://127.0.0.1:19000", VERITABANI_EK: "ns=demo-ates830-default-rtdb&", KOSU_ANAHTARI: "gizli", YONETICI_ANAHTARI: "yonetici-gizli"}, {port: 8787})
await mf.ready
const dun = gunu(Date.now()) - 1
const ns = await mf.getDurableObjectNamespace("KOSU")
const d = ns.get(ns.idFromName("gun-" + dun))
let i = 0
for (const yol of process.argv.slice(2)) {
 const kayit = readFileSync(yol), v = gunzipSync(kayit), h = JSON.parse(v.subarray(8, 8 + v.readUInt32LE(4)))
 const uid = "dunku_oyuncu_" + ++i
 await d.bilet(uid, "b" + i, Date.now())
 console.log(await d.sonuc({uid, no: "b" + i, ad: ["Ayşe", "Bora", "Can", "Deniz"][i % 4], avatar: i, puan: h.puan, kare: h.kare, surum: h.surum, ozet: "x" + i, kayit: new Uint8Array(kayit)}))
}
console.log("HAZIR gun=" + dun, "tohum=" + await tohumu("gizli", dun))
