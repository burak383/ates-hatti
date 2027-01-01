// node --test firebase/worker/test/satin.test.mjs      (openssl gerekir)
import test from "node:test"
import assert from "node:assert/strict"
import { execFileSync } from "node:child_process"
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { X509Certificate, createPrivateKey, sign, generateKeyPairSync, verify } from "node:crypto"
import { appleJws, appleIslem, appleGetir, googleSor, jwt, PAKET, APPLE_KOK } from "../satin_kural.mjs"

// Apple'ınkiyle aynı biçimde deneme zinciri: kök -> ara (1.2.840.113635.100.6.2.1) -> uç (…6.11.1)
const d = mkdtempSync(tmpdir() + "/zincir-"), ssl = (...a) => execFileSync("openssl", a, {cwd: d, stdio: "pipe"})
function zincir(ad, ucUzanti = "1.2.840.113635.100.6.11.1=DER:0500") {
 const cnf = (dosya, ...s) => writeFileSync(`${d}/${dosya}`, s.join("\n"))
 cnf(ad + "ca.cnf", "basicConstraints=critical,CA:TRUE")
 cnf(ad + "ara.cnf", "basicConstraints=critical,CA:TRUE", "1.2.840.113635.100.6.2.1=DER:0500")
 cnf(ad + "uc.cnf", "basicConstraints=critical,CA:FALSE", ucUzanti)
 for (const k of ["kok", "ara", "uc"]) {
  ssl("ecparam", "-name", "prime256v1", "-genkey", "-noout", "-out", ad + k + ".key")
  ssl("req", "-new", "-key", ad + k + ".key", "-subj", "/CN=" + k, "-out", ad + k + ".csr")
 }
 ssl("x509", "-req", "-in", ad + "kok.csr", "-signkey", ad + "kok.key", "-days", "30", "-extfile", ad + "ca.cnf", "-out", ad + "kok.pem")
 ssl("x509", "-req", "-in", ad + "ara.csr", "-CA", ad + "kok.pem", "-CAkey", ad + "kok.key", "-CAcreateserial", "-days", "30", "-extfile", ad + "ara.cnf", "-out", ad + "ara.pem")
 ssl("x509", "-req", "-in", ad + "uc.csr", "-CA", ad + "ara.pem", "-CAkey", ad + "ara.key", "-CAcreateserial", "-days", "30", "-extfile", ad + "uc.cnf", "-out", ad + "uc.pem")
 const c = k => new X509Certificate(readFileSync(`${d}/${ad}${k}.pem`))
 return {x5c: ["uc", "ara", "kok"].map(k => c(k).raw.toString("base64")), kok: c("kok").fingerprint256.replaceAll(":", ""), anahtar: readFileSync(`${d}/${ad}uc.key`, "utf8")}
}
const z = zincir("a"), b = zincir("b"), y = zincir("c", "1.2.3.4=DER:0500")
const islem = {bundleId: PAKET, productId: "tam_surum", transactionId: "2000", originalTransactionId: "1000", signedDate: Date.now(), environment: "Sandbox"}
const jws = (v = islem, x = z, bas = {alg: "ES256", x5c: x.x5c}) => jwt(bas, v, x.anahtar)

test("doğru zincir ve imza geçer", () => {
 const v = appleJws(jws(), z.kok)
 assert.equal(appleIslem(v, "tam_surum"), "apple-1000")
 assert.equal(appleIslem({...v, productId: "kredi_500"}, "kredi_500"), "apple-2000")
})
test("başka kök, yanlış tür, bozuk imza, değişmiş içerik reddedilir", () => {
 assert.throws(() => appleJws(jws()), /kök/)                                       // gerçek Apple kökü değil
 assert.throws(() => appleJws(jws(islem, b), z.kok), /kök/)
 assert.throws(() => appleJws(jws(islem, y), y.kok), /sertifika türü/)
 assert.throws(() => appleJws(jws(islem, {...b, x5c: z.x5c}), z.kok), /imza/)       // zincir bizim, imzalayan başka anahtar
 assert.throws(() => appleJws(jws(islem, {...b, x5c: [b.x5c[0], b.x5c[1], z.x5c[2]]}), z.kok), /zincir/)
 assert.throws(() => appleJws(jws(islem, z, {alg: "none", x5c: z.x5c}), z.kok), /başlık/)
 const p = jws().split(".")
 p[1] = Buffer.from(JSON.stringify({...islem, productId: "tum_karakterler"})).toString("base64url")
 assert.throws(() => appleJws(p.join("."), z.kok), /imza/)
 assert.throws(() => appleJws(jws({...islem, signedDate: Date.now() - 400 * 86400000}), z.kok), /süre/)
 for (const k of ["", "a.b.c", null]) assert.throws(() => appleJws(k, z.kok))
})
test("başka uygulama, başka ürün ve iade reddedilir", () => {
 assert.throws(() => appleIslem({...islem, bundleId: "x"}, "tam_surum"))
 assert.throws(() => appleIslem(islem, "tum_karakterler"))
 assert.throws(() => appleIslem({...islem, revocationDate: 1}, "tam_surum"))
})
test("Apple kökünün parmak izi", {skip: !process.env.APPLE_KOK_DOSYA}, () =>
 assert.equal(new X509Certificate(readFileSync(process.env.APPLE_KOK_DOSYA)).fingerprint256.replaceAll(":", ""), APPLE_KOK))
test("işlem numarasıyla App Store Server API", async () => {
 const env = {APPLE_ANAHTAR: createPrivateKey(z.anahtar).export({type: "pkcs8", format: "pem"}), APPLE_ANAHTAR_NO: "K1", APPLE_YAYINCI: "Y1"}, giden = []
 const sahte = kodlar => async (u, o) => { giden.push([u, o.headers.Authorization]); const k = kodlar.shift(); return new Response(JSON.stringify({signedTransactionInfo: "J"}), {status: k}) }
 assert.equal(await appleGetir(env, "2000", sahte([404, 200])), "J")
 assert.match(giden[1][0], /sandbox/)
 const [h, g, i] = giden[0][1].slice(7).split(".")
 assert.ok(verify("sha256", Buffer.from(h + "." + g), {key: new X509Certificate(Buffer.from(z.x5c[0], "base64")).publicKey, dsaEncoding: "ieee-p1363"}, Buffer.from(i, "base64url")))
 assert.equal(await appleGetir(env, "2000", sahte([404, 404])), null)
 assert.equal(await appleGetir(env, "2000", sahte([401])), undefined)
})
test("Google Play sorgusu", async () => {
 const {privateKey} = generateKeyPairSync("rsa", {modulusLength: 2048})
 const env = {GOOGLE_HESAP: JSON.stringify({client_email: "a@b", private_key: privateKey.export({type: "pkcs8", format: "pem"})})}
 const sahte = (kod, v) => async u => u.includes("oauth2") ? Response.json({access_token: "T"}) : new Response(JSON.stringify(v), {status: kod})
 assert.equal(await googleSor(env, "kredi_500", "t", sahte(200, {purchaseState: 0, orderId: "GPA.1"})), "google-GPA.1")
 assert.equal(await googleSor(env, "kredi_500", "t", sahte(200, {purchaseState: 1, orderId: "GPA.1"})), null)
 const kod = await googleSor(env, "kredi_500", "t", sahte(200, {purchaseState: 0, purchaseType: 1}))
 assert.match(kod, /^google-kod-[0-9a-f]{64}$/)                                     // promosyon kodu: sipariş numarası yok
 assert.notEqual(await googleSor(env, "kredi_500", "u", sahte(200, {purchaseState: 0, purchaseType: 1})), kod)
 assert.equal(await googleSor(env, "kredi_500", "t", sahte(200, {purchaseState: 1, purchaseType: 1})), null)
 assert.equal(await googleSor(env, "kredi_500", "t", sahte(200, {purchaseState: 0})), null)
 assert.equal(await googleSor(env, "kredi_500", "t", sahte(404, {})), null)
 assert.equal(await googleSor(env, "kredi_500", "t", sahte(500, {})), undefined)
})
