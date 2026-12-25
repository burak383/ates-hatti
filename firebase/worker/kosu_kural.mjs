// Koşu bileti ve puan denetimi (saf işlevler; firebase/worker/test/kosu.test.mjs).
import { imzala, imzaTutar, b64coz, oku, ozet } from "./ortak.mjs"

// Sınırlar game/gun_kosu.gd ile aynı olmalı (SURE, IZ_ARA, EN_COK_KAYIT, puan_hesap).
export const SINIR = {
 hak: 5,                    // günde koşu
 enAzKare: 120, sure: 480, enCokKare: 480 * 60 + 600,
 kayit: 200000,             // sıkıştırılmış bayt
 izAra: 300,                // denetim noktası aralığı (adım)
 bilet: 45 * 60000,         // ms
 puanSn: 900,              // koşu ortalaması, saniyede en çok (ölçülen en çok 250; hızlı oyuncu payıyla)
 izPuan: 30000,             // iki denetim noktası (5 sn) arasında en çok (bölüm sonu patronu tek başına 17500 verdi)
 can: 12,
 tavan: 150000
}
export const gunu = an => Math.floor(an / 86400000)
export const tohumu = async (gizli, gun) => parseInt((await imzala(gizli, "tohum|" + gun)).slice(0, 7), 16)

export async function biletVer(gizli, uid, an) {
 const no = crypto.randomUUID()
 const g = [gunu(an), uid, no, an].join(".")
 return {bilet: g + "." + await imzala(gizli, "bilet|" + g), no, an}
}

// Dönen: {gun, no, puan, kare, surum, ozet, kayit} ya da {hata}.
export async function denetle(gizli, uid, g, simdi) {
 const b = typeof g.bilet === "string" && g.bilet.length < 300 ? g.bilet.split(".") : []
 if (b.length !== 5 || !await imzaTutar(gizli, "bilet|" + b.slice(0, 4).join("."), b[4])) return {hata: "bilet"}
 const gun = Number(b[0]), an = Number(b[3])
 if (b[1] !== uid) return {hata: "bilet"}
 if (simdi - an > SINIR.bilet) return {hata: "bilet_eski"}
 const {puan, kare} = g
 if (!Number.isInteger(puan) || puan < 0 || puan > SINIR.tavan || !Number.isInteger(kare) || kare < SINIR.enAzKare || kare > SINIR.enCokKare) return {hata: "puan"}
 // Oyun saniyede 60 adım döner: biletten beri geçen süreden uzun koşu olamaz.
 if (simdi - an < kare / 60 * 970) return {hata: "sure"}
 let ham
 try { ham = b64coz(String(g.kayit)) } catch { return {hata: "kayit"} }
 if (ham.length > SINIR.kayit) return {hata: "kayit"}
 const v = await oku(new Blob([ham]).stream().pipeThrough(new DecompressionStream("gzip")), SINIR.enCokKare * 6 + 65536)
 if (!v || v.length < 8 || String.fromCharCode(...v.subarray(0, 4)) !== "AHK1") return {hata: "kayit"}
 const boy = new DataView(v.buffer).getUint32(4, true)
 if (boy > 65536 || v.length !== 8 + boy + kare * 6) return {hata: "kayit"}
 let h
 try { h = JSON.parse(new TextDecoder().decode(v.subarray(8, 8 + boy))) } catch { return {hata: "kayit"} }
 if (h?.gun !== gun || h.tohum !== await tohumu(gizli, gun) || h.puan !== puan || h.kare !== kare || !/^AH\d{4}$/.test(h.surum)) return {hata: "baslik"}
 // Denetim noktaları: puan azalmaz, iki nokta arasında akla sığar; bonus yalnız bitirene.
 const iz = h.iz
 if (!Array.isArray(iz) || iz.length !== Math.ceil(kare / SINIR.izAra)) return {hata: "iz"}
 let son = 0
 for (const n of iz) {
  if (!Array.isArray(n) || !Number.isInteger(n[0]) || n[0] < son || n[0] - son > SINIR.izPuan) return {hata: "iz"}
  son = n[0]
 }
 const bonus = h.sonuc === "clear" ? Math.max(0, SINIR.sure * 60 - kare) / 2 + SINIR.can * 2000 : 0
 if (puan < son || puan - son > SINIR.izPuan + bonus || puan - bonus > SINIR.puanSn * kare / 60) return {hata: "hizli_puan"}
 return {gun, no: b[2], puan, kare, surum: h.surum, ozet: await ozet(v.subarray(8 + boy)), kayit: ham}
}
