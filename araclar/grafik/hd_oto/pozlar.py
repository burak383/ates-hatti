"""12.25, 12.26: patronların saldırıya özel hazırlık ve vuruş pozları -> assets/v57/patron/<ad>/iskelet.json ("hareket").
   python3 araclar/grafik/hd_oto/pozlar.py     (aynı adlı pozların üstüne yazar)
Kısa yazım: kemik=(rot°, x, y, sx, sy, f, faz); sondaki sıfırlar yazılmaz; f > 0 ise saniyede f kez salınır.
Bir kemiğe birden çok terim için liste verilir. "rest" molada yapılan harekettir. "tut": saldırı sürerken kalan pay."""
import json, os

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'assets/v57/patron')
ALAN = ('rot', 'x', 'y', 'sx', 'sy', 'f', 'faz')

POZ = {
    'biyo_cekirdek': dict(
        hazirla_nefes=dict(kure=(0, 0, 3, -.10, -.11), cekirdek=(0, 0, 0, -.35, -.35), boru_s=(7,), boru_r=(-7,), boru_u=(0, 0, 4)),
        saldiri_nefes=dict(kure=(0, 0, -3, .13, .14), cekirdek=(0, 0, 0, .45, .45), boru_s=(-9,), boru_r=(9,), boru_u=(0, 0, -5)),
        hazirla_hucre=dict(tup_s=(0, 0, 6, .1, -.2), tup_r=(0, 0, 6, .1, -.2), kure=(0, 0, 3)),
        saldiri_hucre=dict(tup_s=(-6, 0, -8, 0, .2), tup_r=(6, 0, -8, 0, .2), kure=(0, 0, -2)),
        hazirla_lazer=dict(cekirdek=(0, 0, 0, .1, -.55), kure=(0, 5, 0)), saldiri_lazer=dict(cekirdek=(0, 0, 0, .5, .5), kure=(0, -5, 0)),
        hazirla_yagmur=dict(boru_u=(0, 0, 6), boru_s=(5,), boru_r=(-5,)), saldiri_yagmur=dict(boru_u=(0, 0, -9), boru_s=(-9,), boru_r=(9,)),
        hazirla_cagir=dict(boru_s=(10,), boru_r=(10,)), saldiri_cagir=dict(boru_s=(-10,), boru_r=(-10,), cekirdek=(0, 0, 0, .2, .2)),
        hazirla_kukre=dict(kure=(0, 0, 4, -.12, -.12), cekirdek=(0, 0, 0, -.4, -.4)),
        saldiri_kukre=dict(kure=(0, 0, -4, .18, .18), cekirdek=(0, 0, 0, .6, .6), boru_s=(-14,), boru_r=(14,), boru_u=(0, 0, -8), tup_s=(-8, 0, -4), tup_r=(8, 0, -4)),
        tut=dict(nefes=.3, hucre=.1, lazer=.6)),
    'yorunge_lazeri': dict(
        hazirla_tarama=dict(namlu=(-7, -4), kule=(-2, -2)), saldiri_tarama=dict(namlu=(12, -5), kule=(2.5, -3)),
        hazirla_yorunge=dict(namlu=(-17, -3), kule=(-5, -2), lamba=(0, 0, 0, .4, .4)), saldiri_yorunge=dict(namlu=(-20, -9), kule=(-6, -5), lamba=(0, 0, 0, .7, .7)),
        hazirla_lazer=dict(namlu=(0, 6)), saldiri_lazer=dict(namlu=(0, -15), kule=(0, -5)),
        hazirla_yelpaze=dict(kule=(1.5, 2), kabin=(2,)), saldiri_yelpaze=dict(kule=(-2, -6, 0, .03, .03), kabin=(-3,), namlu=(3,)),
        hazirla_cagir=dict(lamba=(0, 0, 3, .3, -.2)), saldiri_cagir=dict(lamba=(0, 0, -4, .8, .8), kabin=(-3,)),
        hazirla_kukre=dict(kule=(3, 3), namlu=(8,)), saldiri_kukre=dict(kule=(-5, -7), namlu=(-14, -5), kabin=(-4,), lamba=(0, 0, 0, .9, .9)),
        tut=dict(tarama=.85, yorunge=.9, lazer=.5)),
    'kaf_kapisi': dict(
        hazirla_gecit=dict(kapi=(0, 0, 2, -.05, 0), yaprak_s=(7,), yaprak_r=(-7,), goz=(0, 0, 0, -.3, -.3)),
        saldiri_gecit=dict(kapi=(0, 0, 0, .13, .02), yaprak_s=(-12,), yaprak_r=(12,), goz=(0, 0, 0, .5, .5)),
        hazirla_halka=dict(goz=(35, 0, 0, .1, .1), kapi=(0, 0, 3, 0, -.03)), saldiri_halka=dict(goz=(-35, 0, 0, .55, .55), kapi=(0, 0, -3, .05, .04), yaprak_s=(-6,), yaprak_r=(6,)),
        hazirla_ates=dict(top_u=(-4, 5)), saldiri_ates=dict(top_u=(3, -13)),
        hazirla_bomba=dict(top_a=(6, 4)), saldiri_bomba=dict(top_a=(-12, -11)),
        hazirla_lazer=dict(goz=(0, 0, 0, .2, -.6)), saldiri_lazer=dict(goz=(0, 0, 0, .6, .6), kapi=(0, 0, 0, .04, 0)),
        hazirla_yelpaze=dict(goz=(60,)), saldiri_yelpaze=dict(goz=(-60, 0, 0, .4, .4)),
        hazirla_kukre=dict(kapi=(0, 0, 4, -.06, -.04), yaprak_s=(8,), yaprak_r=(-8,)),
        saldiri_kukre=dict(kapi=(0, 0, -3, .14, .05), goz=(0, 0, 0, .7, .7), yaprak_s=(-18,), yaprak_r=(18,), top_u=(-10, -6), top_a=(10, -6)),
        tut=dict(gecit=.5, halka=.6, lazer=.6)),
    'lokomotif': dict(
        hazirla_ray=dict(sasi=(-3.2, -5), palet=(3.2,), baca=(-12, 0, 0, .1, .1), burun=(-4, -2)), saldiri_ray=dict(sasi=(2.6, 7, 0, .03, -.02), burun=(2, 6), baca=(-18,), palet=(-2.6, 3)),
        hazirla_komur=dict(baca=(0, 0, 5, .16, -.32), sasi=(0, 0, 0, 0, -.02)), saldiri_komur=dict(baca=(-4, 0, -4, -.08, .42), sasi=(0, 0, 0, 0, .015)),
        hazirla_ates=dict(sasi=(-1, -2)), saldiri_ates=dict(sasi=(-1.8, -6), baca=(6,)),
        hazirla_lazer=dict(burun=(0, 5)), saldiri_lazer=dict(burun=(0, -7), sasi=(.8,)),
        hazirla_kukre=dict(baca=(0, 0, 4, .1, -.25), sasi=(1, 0, 2)), saldiri_kukre=dict(baca=(-6, 0, -4, 0, .4), sasi=(-2.6, -4), burun=(-3,)),
        tut=dict(ray=.9)),
    'kurbaga_kral': dict(
        hazirla_dil=dict(kalca=(-3, -4, 2), govde=(-11,), bas=(-3,), kol_s=(16,), kol_r=(-6,)),
        saldiri_dil=dict(kalca=(4, 4, 1), govde=(15, 0, 0, 0, -.04), bas=(15, 4, 1), kol_s=(-26,), kol_r=(5,), mizrak=(-8,)),
        hazirla_gayzer=dict(kalca=(-2,), govde=(-8, 0, -2, 0, .04), bas=(-10,), kol_r=(-11, 0, -4), mizrak=(-3, 0, -5), kol_s=(-16,)),
        saldiri_gayzer=dict(kalca=(3, 2, 5), govde=(13, 0, 2, 0, -.07), bas=(10, 3, 2), kol_r=(8, 3, 6), mizrak=(5, 3, 7), kol_s=(-18,), bacak_s=(0, 0, 0, 0, -.12), bacak_r=(0, 0, 0, 0, -.12)),
        hazirla_sicra=dict(kalca=(0, 0, 12), govde=(9, 0, 0, 0, -.1), bas=(-6,), kol_s=(20,), bacak_s=(16, 0, 0, 0, -.35), bacak_r=(-16, 0, 0, 0, -.35)),
        hazirla_hucum=dict(govde=(-9,), kol_r=(-10, -4), mizrak=(18, -5)),
        hazirla_ates=dict(govde=(-6,), kol_r=(-8, -5), mizrak=(4, -10)), saldiri_ates=dict(govde=(7,), kol_r=(6, 5), mizrak=(-3, 13), kol_s=(14,)),
        hazirla_yelpaze=dict(bas=(10, 0, 3), govde=(6,), kol_s=(12,)), saldiri_yelpaze=dict(bas=(-12, 0, -4), govde=(-8, 0, 0, 0, .05), kol_s=(-42,), mizrak=(-6, 0, -5)),
        hazirla_kukre=dict(kalca=(0, 0, 6), govde=(8, 0, 0, .05, -.06), bas=(8,)),
        saldiri_kukre=dict(kalca=(0, 0, -3), govde=(-11, 0, 0, .1, .06), bas=(-16, 0, -2), kol_s=(-48,), kol_r=(-14, 0, -6), mizrak=(-4, 0, -5)),
        tut=dict(dil=.95, gayzer=.6, kukre=.7)),
    'karakoncolos': dict(
        hazirla_savur=dict(kalca=(-2, 0, 2), govde=(-6, 0, 0, 0, .05), bas=(-14,), kol_s=(46,), yumruk_s=(34,), kol_r=(-46,), yumruk_r=(-34,)),
        saldiri_savur=dict(kalca=(5, 6, 3), govde=(17, 0, 0, 0, -.05), bas=(10, 4), kol_s=(-40,), yumruk_s=(-30,), kol_r=(-44,), yumruk_r=(-26,), bacak_s=(8,), bacak_r=(-6,)),
        hazirla_gok=dict(kalca=(0, 0, 17), govde=(10, 0, 0, .06, -.12), bas=(6, 0, 4), kol_s=(28,), kol_r=(-20,), bacak_s=(20, 0, 0, 0, -.45), bacak_r=(-20, 0, 0, 0, -.45)),
        saldiri_gok=dict(kalca=(0, 0, -6), govde=(0, 0, 0, -.05, .12), bas=(-8,), kol_s=(44,), yumruk_s=(26,), kol_r=(-44,), yumruk_r=(-26,)),
        hazirla_hucum=dict(kalca=(0, -5, 5), govde=(14,), bas=(-6,), kol_s=(34,), kol_r=(30,), yumruk_s=(10,), yumruk_r=(10,)),
        hazirla_yelpaze=dict(bas=(-16, -2), govde=(-7,), kol_s=(14,), kol_r=(-14,)), saldiri_yelpaze=dict(bas=(18, 6, 1), govde=(10,), kol_s=(22,), kol_r=(24,)),
        hazirla_ates=dict(govde=(6, 0, 0, -.05, 0), kol_s=(-26,), kol_r=(26,), yumruk_s=(-30,), yumruk_r=(30,)),
        saldiri_ates=dict(govde=(-6, 0, 0, .1, .03), bas=(-8,), kol_s=(38,), kol_r=(-38,)),
        hazirla_kukre=dict(kalca=(0, 0, 7), govde=(10, 0, 0, 0, -.07), bas=(10,), kol_s=(-20,), kol_r=(20,)),
        saldiri_kukre=dict(kalca=(0, 0, -2), govde=(-9, 0, 0, .08, .06), bas=(-16, 0, -3), kol_s=(48,), yumruk_s=(38,), kol_r=(-48,), yumruk_r=(-38,)),
        tut=dict(savur=.35, gok=.8, kukre=.8, ates=.5)),
    'iki_ayakli': dict(
        hazirla_dose=dict(kalca=(0, 0, 6), govde=(9, 0, 0, 0, -.06), kule=(6,), bacak_s=(12, 0, 0, 0, -.25), bacak_r=(-12, 0, 0, 0, -.25)),
        saldiri_dose=dict(kalca=(0, 0, -3), govde=(-14, -2, 0, 0, .05), kule=(-12, 0, -6), kol_s=(-12,), kol_r=(-16,)),
        hazirla_alev=dict(govde=(-7, -3), kol_r=(14, -5)), saldiri_alev=dict(govde=(8, 3), kol_r=(-4, 5)), yuru2=dict(govde=(7, 2), kol_r=(-3, 4)),
        hazirla_ates=dict(govde=(3,), kol_r=(0, 4)), saldiri_ates=dict(govde=(-6, -3), kol_r=(-4, -9), kule=(-3,)),
        hazirla_yelpaze=dict(kule=(-10,), govde=(-6,)), saldiri_yelpaze=dict(kule=(10, 2, -2), govde=(9,), kol_s=(-14,), kol_r=(-14,)),
        hazirla_sicra=dict(kalca=(0, 0, 10), govde=(6, 0, 0, 0, -.1), bacak_s=(20, 0, 0, 0, -.4), bacak_r=(-20, 0, 0, 0, -.4)),
        hazirla_hucum=dict(kalca=(0, -4, 3), govde=(13,), kol_r=(-10, -4)),
        hazirla_kukre=dict(kalca=(0, 0, 8), govde=(6, 0, 0, 0, -.08), bacak_s=(16, 0, 0, 0, -.3), bacak_r=(-16, 0, 0, 0, -.3)),
        saldiri_kukre=dict(kalca=(0, 0, -3), govde=(-12, 0, 0, .05, .06), kule=(-10, 0, -4), kol_s=(-26,), kol_r=(-26,)),
        tut=dict(alev=.7, kukre=.7)),
    'ele_gecmis_avci': dict(
        hazirla_perde=dict(govde=(-6, -4), pod=(0, 0, -4), kanat=(-6,)), saldiri_perde=dict(govde=(4, 2), pod=(0, 0, 6, 0, .16), kanat=(5,), motor=(0, -3, 0, .2, 0)),
        hazirla_spor=dict(pod=(0, 0, -5), kubbe=(0, 0, 2)), saldiri_spor=dict(pod=(0, 0, 7, .06, .1), kubbe=(0, 0, -3, .1, .15), govde=(-2, 0, -2)),
        hazirla_yelpaze=dict(pod=(4, 6)), saldiri_yelpaze=dict(pod=(-5, -12), govde=(-2.5, -2)),
        hazirla_fuze=dict(kubbe=(0, 0, 4, 0, -.2), govde=(-3,)), saldiri_fuze=dict(kubbe=(0, 0, -7, .1, .2), govde=(3.5,), burun=(-5,)),
        hazirla_dalis=dict(govde=(-10, -5), kanat=(-10,)), saldiri_dalis=dict(govde=(9, 5)),
        hazirla_bomba=dict(motor=(0, 4), govde=(3,)), saldiri_bomba=dict(motor=(0, -7, 0, .2, .2), govde=(-3,)),
        hazirla_kukre=dict(govde=(6,), kanat=(6,)), saldiri_kukre=dict(govde=(-9, 0, -3), kanat=(-14,), burun=(-5,), pod=(-6, -4), kubbe=(0, 0, -4, .1, .2)),
        tut=dict(perde=.85, dalis=.5, kukre=.6)),
    'savas_gemisi': dict(
        hazirla_borda=dict(govde=(-4, 0, 3), kanat=(-5, 0, 2)), saldiri_borda=dict(govde=(2, 0, -6), kanat=(7, 0, 4), ust_ray=(0, 0, -2)),
        hazirla_hali=dict(govde=(-7, -6), motor=(0, -2, 0, .4, .2), kanat=(-6,)), saldiri_hali=dict(govde=(5, 6), motor=(0, -5, 0, .5, .3), kanat=(5,)),
        hazirla_fuze=dict(ust_ray=(0, 8), kubbe=(0, 0, 2)), saldiri_fuze=dict(ust_ray=(-2, -14), kubbe=(0, 0, -5), govde=(2,)),
        hazirla_dalis=dict(govde=(-9, -5),), saldiri_dalis=dict(govde=(8, 5)),
        hazirla_cagir=dict(kubbe=(0, 0, 2)), saldiri_cagir=dict(kubbe=(0, 0, -5, .1, .2), ust_ray=(0, 0, -4)),
        hazirla_kukre=dict(govde=(5,)), saldiri_kukre=dict(govde=(-7, 0, -3), burun=(-5,), kanat=(8,), ust_ray=(-4, -4)),
        tut=dict(hali=.8, borda=.3, kukre=.6)),
    'kovan_zihni': dict(
        hazirla_zihin=dict(beyin=(0, 0, 4, -.07, -.08), yuz=(0, 0, 3), kol_s=(-12,), kol_r=(12,)),
        saldiri_zihin=dict(beyin=[(0, 0, -4, .08, .09), (0, 0, 0, .035, .035, 3)], yuz=(0, 0, -3), kol_s=(26,), uc_s=(18,), kol_r=(-26,), uc_r=(-18,)),
        hazirla_pence=dict(kok=(0, 0, -7), kol_s=(38,), uc_s=(28,), kol_r=(-38,), uc_r=(-28,), yuz=(-5,)),
        saldiri_pence=dict(kok=(0, 0, 4, .02, -.03), kol_s=[(-12,), (13, 0, 0, 0, 0, 2.8)], kol_r=[(12,), (13, 0, 0, 0, 0, 2.8, .5)], uc_s=(-10,), uc_r=(10,), yuz=(6, 3, 2)),
        hazirla_ates=dict(yuz=(-7, -3, -3), beyin=(-2,)), saldiri_ates=dict(yuz=(9, 5, 4), beyin=(2, 2), uc_s=(-12,), uc_r=(12,)),
        hazirla_lazer=dict(yuz=(0, 0, 3, -.08, -.08), beyin=(0, 0, 3, -.05, -.05)), saldiri_lazer=dict(yuz=(5, 5, 2, .09, .09), beyin=(0, 0, 0, .03, .03, 4), kol_s=(18,), kol_r=(-18,)),
        hazirla_fuze=dict(beyin=(0, 0, 5, .06, -.1)), saldiri_fuze=dict(beyin=(0, 0, -5, -.04, .12), kol_s=(14,), kol_r=(-14,)),
        hazirla_bomba=dict(beyin=(0, 0, 6, .08, -.12), kol_s=(-10,), kol_r=(10,)), saldiri_bomba=dict(beyin=(0, 0, -6, -.05, .14)),
        hazirla_yelpaze=dict(yuz=(-10,), beyin=(-4,)), saldiri_yelpaze=dict(yuz=(12, 3), beyin=(5,), kol_s=(20,), kol_r=(-20,)),
        hazirla_yagmur=dict(kol_s=(-16,), kol_r=(16,), beyin=(0, 0, 3)), saldiri_yagmur=dict(kol_s=(40,), uc_s=(22,), kol_r=(-40,), uc_r=(-22,), beyin=(0, 0, -3, .04, .05)),
        hazirla_kukre=dict(kok=(0, 0, 4), beyin=(0, 0, 4, -.08, -.08), yuz=(6, 0, 3)),
        saldiri_kukre=dict(kok=(0, 0, -5), beyin=[(0, 0, -3, .1, .1), (0, 0, 0, .04, .04, 5)], yuz=(-10, 0, -4), kol_s=(44,), uc_s=(30,), kol_r=(-44,), uc_r=(-30,)),
        hazirla_rest=dict(yuz=(9, 0, 0, 0, 0, 1.3), uc_s=(16, 0, 0, 0, 0, 1.6), uc_r=(16, 0, 0, 0, 0, 1.6, .5)),
        tut=dict(zihin=.6, pence=.8, lazer=.6, kukre=.8)),
    'demir_zihin': dict(
        hazirla_yumruk=dict(kok=(-2, -5), kafa=(-4, -2), kol_r=(16, -6, -4, 0, .06), kol_s=(12,)),
        saldiri_yumruk=dict(kok=(1, -4), kafa=(4, 3), kol_r=(-34, 2, -8, -.1, -.4), kol_s=(18,)),
        hazirla_izgara=dict(kol_s=(-8,), kol_r=(8,), kafa=(0, 0, 4)),
        saldiri_izgara=dict(kol_s=(46,), kol_r=(-46,), kafa=[(0, 0, -5), (0, 1.2, 0, 0, 0, 9)], anten_s=(-14,), anten_r=(14,)),
        hazirla_yelpaze=dict(kafa=(-9, -3), kol_s=(8,)), saldiri_yelpaze=dict(kafa=(11, 5, 2), kol_s=(24,), kol_r=(-24,)),
        hazirla_lazer=dict(kafa=(0, 0, 4, -.05, -.05)), saldiri_lazer=dict(kafa=(6, 6, 3, .06, .06), kol_s=(12,), kol_r=(-12,)),
        hazirla_yagmur=dict(kol_s=(-10,), kol_r=(10,), kok=(0, 0, 4)), saldiri_yagmur=dict(kol_s=(52,), kol_r=(-52,), kok=(0, 0, -4), kafa=(-6, 0, -3)),
        hazirla_fuze=dict(kok=(0, 0, 5), kafa=(6, 0, 2)), saldiri_fuze=dict(kok=(0, -4, -3), kafa=(-8, 0, -3), kol_s=(-14,), kol_r=(14,)),
        hazirla_bomba=dict(kok=(3,), kol_s=(-12,)), saldiri_bomba=dict(kok=(-4, -4), kol_s=(34,), kol_r=(-16,)),
        hazirla_kukre=dict(kok=(0, 0, 6), kafa=(6, 0, 4), kol_s=(-14,), kol_r=(14,)),
        saldiri_kukre=dict(kok=(0, 0, -4), kafa=[(-8, 0, -4), (3, 0, 0, 0, 0, 7)], kol_s=(54,), kol_r=(-54,), anten_s=(-20,), anten_r=(20,)),
        hazirla_rest=dict(kafa=(9, 0, 0, 0, 0, .9), kol_r=(-10, 0, 0, 0, 0, 1.8), anten_s=(10, 0, 0, 0, 0, 3), anten_r=(10, 0, 0, 0, 0, 3, .5)),
        tut=dict(yumruk=.85, izgara=.8, lazer=.6, kukre=.8)),
    'derin_kraken': dict(
        hazirla_kamci=dict(kok=(0, 0, -7), dok_s=(-12,), dok_r=(12,), alt_s=(-6, 0, 0, 0, -.05), alt_o=(0, 0, -3, 0, -.09), alt_r=(6, 0, 0, 0, -.05)),
        saldiri_kamci=dict(kok=(0, 0, 6, .02, -.02), dok_s=(22,), dok_r=(-22,), alt_s=[(8,), (7, 0, 0, 0, 0, 1.5)], alt_o=(0, 0, 0, 0, .06, 1.5), alt_r=[(-8,), (7, 0, 0, 0, 0, 1.5, .5)]),
        hazirla_dalga=dict(kok=(-6, -10, -3), dok_s=(-16,), dok_r=(-16,), alt_s=(10,), alt_o=(10,), alt_r=(10,)),
        saldiri_dalga=dict(kok=(7, 10, 2), dok_s=(24,), dok_r=(24,), alt_s=(-13,), alt_o=(-13,), alt_r=(-13,)),
        hazirla_bomba=dict(dok_s=(-14,), dok_r=(14,), kok=(0, 0, 3)), saldiri_bomba=dict(dok_s=(26,), dok_r=(-26,), kok=(0, 0, -4)),
        hazirla_ates=dict(dok_r=(16,), kok=(-2, -3)), saldiri_ates=dict(dok_r=(-24,), dok_s=(10,), kok=(3, 4)),
        hazirla_yelpaze=dict(kok=(0, 0, 4, -.03, -.03), alt_s=(-6,), alt_r=(6,)), saldiri_yelpaze=dict(kok=(0, 0, -5, .04, .04), alt_s=(12,), alt_r=(-12,), dok_s=(14,), dok_r=(-14,)),
        hazirla_lazer=dict(kok=(-3, 0, 3)), saldiri_lazer=dict(kok=(4, 3, -2, .03, .03), alt_s=(9,), alt_o=(0, 0, 0, 0, .05), alt_r=(-9,)),
        hazirla_kukre=dict(kok=(0, 0, 7, -.03, -.04)), saldiri_kukre=dict(kok=(0, 0, -7, .05, .05), dok_s=[(30,), (8, 0, 0, 0, 0, 5)], dok_r=[(-30,), (8, 0, 0, 0, 0, 5, .5)], alt_s=(14,), alt_r=(-14,)),
        hazirla_rest=dict(dok_s=(13, 0, 0, 0, 0, 1.2), dok_r=(13, 0, 0, 0, 0, 1.2, .35), alt_o=(6, 0, 0, 0, 0, .9)),
        tut=dict(kamci=.7, dalga=.35, lazer=.7, kukre=.8)),
    'tohum_kovani': dict(
        hazirla_filiz=dict(kok=(0, 0, 4, .02, -.03), agiz=(0, 0, 0, -.18, -.28), anten_s=(-10,), anten_r=(10,)),
        saldiri_filiz=dict(kok=(0, 0, -3, -.01, .02), agiz=(0, 0, 3, .26, .3), lob_s=(5,), lob_r=(-5,)),
        hazirla_suru=dict(lob_s=(-4, 2), lob_r=(4, -2), kure=(0, 0, 2, -.06, -.06), anten_s=(12,), anten_r=(-12,)),
        saldiri_suru=dict(lob_s=[(16, -5), (3, 0, 0, 0, 0, 9)], lob_r=[(-16, 5), (3, 0, 0, 0, 0, 9, .5)], kure=(0, 0, 0, .08, .08), anten_s=(-16,), anten_r=(16,)),
        hazirla_ates=dict(lob_s=(-3,), lob_r=(3,)), saldiri_ates=dict(lob_s=(9, -2), lob_r=(-9, 2), kok=(0, 0, 3)),
        hazirla_bomba=dict(kok=(0, 0, 5, .03, -.04)), saldiri_bomba=dict(kok=(0, 0, -5, -.02, .04), agiz=(0, 0, 0, .15, .2)),
        hazirla_yelpaze=dict(kure=(0, 0, 0, -.16, -.16)), saldiri_yelpaze=dict(kure=(0, 0, 0, .24, .24), lob_s=(7,), lob_r=(-7,)),
        hazirla_yagmur=dict(anten_s=(16,), anten_r=(-16,), kok=(0, 0, 3)), saldiri_yagmur=dict(anten_s=(-24,), anten_r=(24,), lob_s=(8,), lob_r=(-8,), kok=(0, 0, -4)),
        hazirla_kukre=dict(kok=(0, 0, 6, .03, -.04), agiz=(0, 0, 0, -.1, -.2)),
        saldiri_kukre=dict(kok=(0, 0, -5, .02, .03), agiz=(0, 0, 4, .3, .4), lob_s=[(18, -5), (3, 0, 0, 0, 0, 8)], lob_r=[(-18, 5), (3, 0, 0, 0, 0, 8, .5)], dok_s=(16,), dok_r=(-16,)),
        hazirla_rest=dict(anten_s=(16, 0, 0, 0, 0, 1.6), anten_r=(16, 0, 0, 0, 0, 1.6, .3), agiz=(0, 0, 0, .08, .12, 1.4), dok_s=(8, 0, 0, 0, 0, 1.1)),
        tut=dict(filiz=.3, suru=.85, kukre=.8)),
    'arcura': dict(
        hazirla_kokler=dict(kok=(0, 0, -8, 0, .03), kafa=(0, 0, -4), kol_s=(34,), kol_r=(-34,), dal_s=(8,), dal_r=(-8,)),
        saldiri_kokler=dict(kok=(0, 0, 9, .02, -.04), kafa=(0, 0, 6), kol_s=(-26,), kol_r=(26,), koklar=[(0, 0, 3, .09, 0), (0, 0, 0, .03, 0, 4)], dal_s=(-9,), dal_r=(9,)),
        hazirla_firtina=dict(kok=(-6, -7), dal_s=(-12,), dal_r=(-10,), kol_s=(-14,), kol_r=(-14,)),
        saldiri_firtina=dict(kok=[(6, 7), (2, 0, 0, 0, 0, 1.1)], dal_s=[(12,), (8, 0, 0, 0, 0, 2)], dal_r=[(12,), (8, 0, 0, 0, 0, 2, .4)], kol_s=(24,), kol_r=(-30,), kafa=(5, 3)),
        hazirla_ates=dict(kol_r=(20,), kok=(-3,)), saldiri_ates=dict(kol_r=(-24,), kol_s=(-12,), kok=(4, 4)),
        hazirla_bomba=dict(kok=(0, 0, 5), dal_s=(-8,), dal_r=(8,)), saldiri_bomba=dict(kok=(0, 0, -5), dal_s=(14,), dal_r=(-14,), kafa=(0, 0, -4)),
        hazirla_yelpaze=dict(kafa=(-8, 0, 3), kol_s=(-16,), kol_r=(16,)), saldiri_yelpaze=dict(kafa=(8, 3, 3), kol_s=(28,), kol_r=(-28,)),
        hazirla_dalis=dict(kok=(-10, -5, -6), kol_s=(26,), kol_r=(-26,)), saldiri_dalis=dict(kok=(9, 5, 3), kol_s=(-24,), kol_r=(24,), koklar=(0, 0, 0, -.06, .06)),
        hazirla_kukre=dict(kok=(0, 0, 7), kafa=(0, 0, 5)), saldiri_kukre=dict(kok=(0, 0, -6), kafa=[(0, 0, -5, .08, .1), (4, 0, 0, 0, 0, 6)], dal_s=(18,), dal_r=(-18,), kol_s=(38,), kol_r=(-38,)),
        hazirla_rest=dict(kafa=(8, 0, 0, 0, 0, 1.1), kol_r=(14, 0, 0, 0, 0, 1.5), dal_s=(8, 0, 0, 0, 0, 1)),
        tut=dict(kokler=.55, firtina=.85, dalis=.6, kukre=.8)),
    'kovan_muhafizi': dict(
        hazirla_isinlan=dict(kalca=(0, 0, -4), govde=(0, 0, 0, -.09, .05), bas=(0, 0, 3), kol_s=(-18,), yumruk_s=(-24,), kol_r=(18,), yumruk_r=(24,)),
        saldiri_isinlan=dict(kalca=(0, 0, 9), govde=(6, 0, 0, .05, -.05), kol_s=(42,), yumruk_s=(20,), kol_r=(-42,), yumruk_r=(-20,), bacak_s=(14, 0, 0, 0, -.22), bacak_r=(-14, 0, 0, 0, -.22)),
        hazirla_direkler=dict(kalca=(0, 0, 9), govde=(13, 0, 0, 0, -.05), kol_s=(-14,), kol_r=(16,), bacak_s=(14, 0, 0, 0, -.24), bacak_r=(-14, 0, 0, 0, -.24)),
        saldiri_direkler=dict(govde=(-9, 0, 0, .04, .03), bas=(-10,), kol_s=[(44,), (5, 0, 0, 0, 0, 6)], yumruk_s=(30,), kol_r=[(-44,), (5, 0, 0, 0, 0, 6)], yumruk_r=(-30,)),
        hazirla_ates=dict(govde=(-7,), kol_r=(14, -4)), saldiri_ates=dict(govde=(9, 3), kol_r=(-38,), yumruk_r=(-14,), kol_s=(12,)),
        hazirla_hucum=dict(kalca=(0, -5, 6), govde=(14,), bas=(-8,), kol_s=(32,), kol_r=(26,)), saldiri_hucum=dict(kalca=(0, 5, 3), govde=(20,), bas=(-10,), kol_s=(38,), kol_r=(34,)),
        hazirla_yelpaze=dict(kol_s=(-16,), kol_r=(16,), govde=(5,)), saldiri_yelpaze=dict(kol_s=(36,), kol_r=(-36,), govde=(-6, 0, 0, .05, 0), bas=(-6,)),
        hazirla_lazer=dict(bas=(8, 0, 3), govde=(5,)), saldiri_lazer=dict(bas=(-4, 3, -2), govde=(6, 3), kol_s=(20,), kol_r=(-20,), kalca=(0, 0, 4)),
        hazirla_kukre=dict(kalca=(0, 0, 8), govde=(10, 0, 0, 0, -.06), bas=(10,)), saldiri_kukre=dict(govde=(-10, 0, 0, .07, .05), bas=[(-14, 0, -2), (4, 0, 0, 0, 0, 7)], kol_s=(46,), yumruk_s=(34,), kol_r=(-46,), yumruk_r=(-34,)),
        hazirla_rest=dict(bas=(12, 0, 0, 0, 0, 1), yumruk_s=(18, 0, 0, 0, 0, 2.2), yumruk_r=(18, 0, 0, 0, 0, 2.2, .5)),
        tut=dict(isinlan=.4, direkler=.8, lazer=.6, hucum=.9, kukre=.8)),
    'kar_mekanigi': dict(
        hazirla_kar_topu=dict(kalca=(-2, -6, 7), govde=(-10,), bas=(6,), kol_s=(20,), kol_r=(24,), yumruk_r=(14,), bacak_s=(10, 0, 0, 0, -.18), bacak_r=(-10, 0, 0, 0, -.18)),
        saldiri_kar_topu=dict(kalca=(0, 8, 3), govde=(19,), bas=(-8,), kol_s=(-30,), kol_r=(-44,), yumruk_r=(-18,)),
        hazirla_ates=dict(govde=(-7,), kol_r=(12,)), saldiri_ates=dict(govde=(8, 3), kol_r=(-36,), bas=(4,)),
        hazirla_yagmur=dict(kalca=(0, 0, 8), kol_s=(-12,), kol_r=(12,), govde=(8,)), saldiri_yagmur=dict(govde=(-10,), bas=(-12,), kol_s=(48,), yumruk_s=(28,), kol_r=(-48,), yumruk_r=(-28,)),
        hazirla_hucum=dict(kalca=(0, -5, 6), govde=(13,), kol_s=(30,), kol_r=(24,)), saldiri_hucum=dict(kalca=(0, 4, 3), govde=(18,), kol_s=(36,), kol_r=(-20,)),
        hazirla_sicra=dict(kalca=(0, 0, 12), govde=(8, 0, 0, 0, -.08), bacak_s=(18, 0, 0, 0, -.36), bacak_r=(-18, 0, 0, 0, -.36), kol_s=(20,), kol_r=(-20,)),
        hazirla_kukre=dict(kalca=(0, 0, 8), govde=(9,), bas=(8,)), saldiri_kukre=dict(govde=(-9, 0, 0, .06, .05), bas=[(-12,), (4, 0, 0, 0, 0, 7)], kol_s=(44,), kol_r=(-44,), yumruk_s=(26,), yumruk_r=(-26,)),
        hazirla_rest=dict(bas=(11, 0, 0, 0, 0, 1.1), kol_r=(-16, 0, 0, 0, 0, 1.6), yumruk_r=(20, 0, 0, 0, 0, 1.6, .2)),
        tut=dict(kar_topu=.5, yagmur=.5, kukre=.8)),
    'son_muhafiz': dict(
        hazirla_yarma=dict(kalca=(0, -9, 10), govde=(17,), bas=(-10,), kol_s=(34,), yumruk_s=(16,), kol_r=(28,), yumruk_r=(16,), bacak_s=(20, 0, 0, 0, -.3), bacak_r=(-12, 0, 0, 0, -.26)),
        saldiri_yarma=dict(kalca=(0, 8, 5), govde=(27,), bas=(-14,), kol_s=(46,), kol_r=(-40,), yumruk_r=(-16,), bacak_s=(26,), bacak_r=(-20,)),
        hazirla_ates=dict(govde=(-6,), kol_r=(12,), kol_s=(12,)), saldiri_ates=dict(govde=(7,), kol_r=(-40,), kol_s=(-26,), yumruk_r=(-12,)),
        hazirla_fuze=dict(bas=(10, 0, 3), govde=(6,)), saldiri_fuze=dict(bas=(-12, 0, -3), govde=(-8,), kol_s=(16,), kol_r=(-16,)),
        hazirla_yagmur=dict(kalca=(0, 0, 8), kol_s=(-14,), kol_r=(14,)), saldiri_yagmur=dict(govde=(-8, 0, 0, .04, .03), kol_s=(50,), kol_r=(-50,), yumruk_s=(20,), yumruk_r=(-20,)),
        hazirla_sicra=dict(kalca=(0, 0, 13), govde=(9, 0, 0, 0, -.08), bacak_s=(18, 0, 0, 0, -.38), bacak_r=(-18, 0, 0, 0, -.38), kol_s=(26,), kol_r=(-14,)),
        hazirla_kukre=dict(kalca=(0, 0, 9), govde=(11,), bas=(8,)), saldiri_kukre=dict(govde=(-11, 0, 0, .07, .05), bas=[(-14,), (4, 0, 0, 0, 0, 8)], kol_s=(48,), kol_r=(-48,), yumruk_s=(36,), yumruk_r=(-36,)),
        hazirla_rest=dict(kalca=(0, 0, 3, 0, 0, 1.4), yumruk_s=(22, 0, 0, 0, 0, 2.8), yumruk_r=(22, 0, 0, 0, 0, 2.8, .5), bas=(8, 0, 0, 0, 0, .8)),
        tut=dict(yarma=.95, kukre=.8, yagmur=.5)),
    'tepegoz': dict(
        hazirla_bakis=dict(gogus=(-7, -3, -3), kol_s=(12,), kol_r=(-12,)), saldiri_bakis=dict(gogus=(9, 5, 3, .02, 0), kol_s=(26,), kol_r=(-26,), kok=(0, 0, 2)),
        hazirla_deprem=dict(kok=(-2, 0, -10), gogus=(-4,), kol_s=(42,), kol_r=(-42,), bacak_r=(-15, 0, -7, 0, -.18)),
        saldiri_deprem=dict(kok=(1, 0, 6, .03, -.04), gogus=(7, 0, 3), kol_s=(-12,), kol_r=(12,), bacak_s=(5, 0, 0, 0, -.08), bacak_r=(-5, 0, 0, 0, -.08)),
        hazirla_hucum=dict(kok=(0, -5, 4), gogus=(8,), kol_s=(26,), kol_r=(22,)), saldiri_hucum=dict(kok=(3, 4), gogus=(12,), kol_s=(34,), kol_r=(-28,)),
        hazirla_ates=dict(gogus=(-5,), kol_r=(14,)), saldiri_ates=dict(gogus=(7, 3), kol_r=(-34,)),
        hazirla_sicra=dict(kok=(0, 0, 9), gogus=(6, 0, 4), bacak_s=(12, 0, 0, 0, -.24), bacak_r=(-12, 0, 0, 0, -.24), kol_s=(-14,), kol_r=(14,)),
        hazirla_yelpaze=dict(gogus=(0, 0, 4, -.03, -.03), kol_s=(-14,), kol_r=(14,)), saldiri_yelpaze=dict(gogus=(0, 0, -4, .04, .04), kol_s=(38,), kol_r=(-38,)),
        hazirla_lazer=dict(gogus=(-4, 0, 2)), saldiri_lazer=dict(gogus=(8, 5, 2), kol_s=(14,), kol_r=(-14,)),
        hazirla_kukre=dict(kok=(0, 0, 6), gogus=(7, 0, 4)), saldiri_kukre=dict(kok=(0, 0, -3), gogus=[(-8, 0, -4, .05, .04), (2, 0, 0, 0, 0, 7)], kol_s=(50,), kol_r=(-50,)),
        hazirla_rest=dict(gogus=(5, 0, 0, 0, 0, .8), kol_r=(-14, 0, 0, 0, 0, 1.5)),
        tut=dict(bakis=.95, deprem=.15, lazer=.6, hucum=.9, kukre=.8)),
    'buzul_tanki': dict(
        hazirla_parcali=dict(sasi=(-1.5, 2), kule=(-3, 3), top=(-9, 5)), saldiri_parcali=dict(sasi=(2.4, -9, 0, 0, -.02), kule=(3, -6), top=(-4, -18), anten=(-24,)),
        hazirla_lazer=dict(top=(0, 8), kule=(0, 3)), saldiri_lazer=dict(top=(0, -8), kule=(1, -3), anten=(8, 0, 0, 0, 0, 6)),
        hazirla_bomba=dict(kule=(0, 0, 4, .02, -.05)), saldiri_bomba=dict(kule=(0, 0, -5, -.01, .07), sasi=(0, 0, 3), anten=(-14,)),
        hazirla_fuze=dict(sasi=(1.5, 0, 2), anten=(10,)), saldiri_fuze=dict(sasi=(-2, 5, 0), kule=(-2,), anten=(-16,)),
        hazirla_cagir=dict(anten=(0, 0, 0, 0, -.3)), saldiri_cagir=dict(anten=[(0, 0, 0, 0, .3), (14, 0, 0, 0, 0, 5)]),
        hazirla_kukre=dict(sasi=(0, -4, 2)), saldiri_kukre=dict(sasi=[(0, 6, -2), (.9, 0, 0, 0, 0, 7)], kule=(0, 0, -5, .03, .04), top=(-12,), anten=(-26,)),
        hazirla_rest=dict(kule=(1.6, 0, 0, 0, 0, .8), top=(5, 0, 0, 0, 0, .8), palet=(0, 0, 0, .008, 0, 6)),
        tut=dict(lazer=.6, kukre=.8, cagir=.5)),
    'hucumbotu': dict(
        hazirla_torpido=dict(sasi=(-3, -4, 2), etek=(0, 0, 0, .02, .04)), saldiri_torpido=dict(sasi=(3.4, -7, 3), etek=(0, 0, 0, .05, -.06), anten=(-16,)),
        hazirla_yelpaze=dict(kule=(4, 5)), saldiri_yelpaze=dict(kule=(-7, -8), sasi=(1.4, -3)),
        hazirla_fuze=dict(sasi=(2, 0, 2)), saldiri_fuze=dict(sasi=(-2.4, 5, 2), kule=(4,), anten=(14,)),
        hazirla_bomba=dict(sasi=(0, 0, 4)), saldiri_bomba=dict(sasi=(0, 0, -4), etek=(0, 0, 0, -.02, .06)),
        hazirla_hucum=dict(sasi=(-5, -7), etek=(0, 0, 0, .06, .05)), saldiri_hucum=dict(sasi=(3.5, 7), etek=(0, 0, 0, .08, -.05), anten=(-20,)),
        hazirla_ates=dict(kule=(0, 6)), saldiri_ates=dict(kule=(0, -10), sasi=(.8, -2)),
        hazirla_cagir=dict(anten=(0, 0, 0, 0, -.3)), saldiri_cagir=dict(anten=[(0, 0, 0, 0, .3), (14, 0, 0, 0, 0, 5)]),
        hazirla_kukre=dict(sasi=(-3, -5)), saldiri_kukre=dict(sasi=[(4, 6, -2), (1, 0, 0, 0, 0, 6)], kule=(-10,), anten=(-24,)),
        hazirla_rest=dict(kule=(6, 0, 0, 0, 0, .7), sasi=(1.6, 0, 1, 0, 0, .9)),
        tut=dict(hucum=.8, kukre=.8)),
    'yuruyen_kovan': dict(
        hazirla_keseler=dict(kok=(0, 0, 6), gogus=(9, 0, 3), beyin=(0, 0, 3, .1, -.16), bacak_s=(10, 0, 0, 0, -.16), bacak_r=(-10, 0, 0, 0, -.16)),
        saldiri_keseler=dict(kok=(0, 0, -3), gogus=(-8, 0, -2), beyin=(0, 0, -4, -.06, .24), kol_s=(26,), kol_r=(-26,)),
        hazirla_ates=dict(gogus=(-5,), kol_r=(16,)), saldiri_ates=dict(gogus=(6, 3), kol_r=(-36,)),
        hazirla_bomba=dict(gogus=(6, 0, 2), beyin=(0, 0, 2, .06, -.1)), saldiri_bomba=dict(gogus=(-6,), beyin=(0, 0, -3, -.04, .16)),
        hazirla_yelpaze=dict(kol_s=(-16,), kol_r=(16,)), saldiri_yelpaze=dict(kol_s=(38,), kol_r=(-38,), gogus=(0, 0, -3, .04, .03)),
        hazirla_hucum=dict(kok=(0, -5, 5), gogus=(10,), kol_s=(28,), kol_r=(22,)), saldiri_hucum=dict(kok=(2, 5), gogus=(14,), kol_s=(36,), kol_r=(-22,)),
        hazirla_sicra=dict(kok=(0, 0, 11), gogus=(6, 0, 0, 0, -.06), bacak_s=(16, 0, 0, 0, -.3), bacak_r=(-16, 0, 0, 0, -.3)),
        hazirla_kukre=dict(kok=(0, 0, 7), beyin=(0, 0, 2, -.08, -.1)), saldiri_kukre=dict(gogus=(-9, 0, -2, .05, .04), beyin=[(0, 0, -3, .12, .16), (0, 0, 0, .05, .05, 5)], kol_s=(46,), kol_r=(-46,)),
        hazirla_rest=dict(beyin=(0, 0, 0, .06, .09, 1.6), kol_r=(-14, 0, 0, 0, 0, 1.3), gogus=(3, 0, 0, 0, 0, .8)),
        tut=dict(keseler=.35, hucum=.9, kukre=.8)),
    'ana_yengec': dict(
        hazirla_kopukler=dict(kok=(0, 0, 6, .02, -.05), agiz=(0, 0, 0, -.1, -.22), kol_s=(12,), kol_r=(-12,)),
        saldiri_kopukler=dict(kok=(0, 0, -4, 0, .02), agiz=[(0, 0, 2, .12, .3), (0, 0, 0, .06, .12, 3.7)], kol_s=(-18,), kol_r=(18,), ic_s=(-8,), ic_r=(8,)),
        hazirla_hucum=dict(kok=(-2, -6, 4), kol_s=(-14,), kol_r=(14,), ic_s=(-14,), ic_r=(14,)), saldiri_hucum=dict(kok=(3, 6, 2), kol_s=(16,), kol_r=(-8,), ic_s=(18,), ic_r=(-18,)),
        hazirla_ates=dict(kol_s=(-9,), kol_r=(9,), ic_s=(-12,), ic_r=(12,)), saldiri_ates=dict(kol_s=(8,), kol_r=(-8,), ic_s=(20,), ic_r=(-20,), kok=(0, 0, 3)),
        hazirla_sicra=dict(kok=(0, 0, 11, .02, -.07), bacak_s=(0, 0, 0, .06, -.18), bacak_r=(0, 0, 0, .06, -.18), kol_s=(14,), kol_r=(-14,)),
        hazirla_yagmur=dict(kok=(0, 0, 6), kol_s=(14,), kol_r=(-14,)), saldiri_yagmur=dict(kok=(0, 0, -5), kol_s=(-20,), kol_r=(20,), ic_s=(-16,), ic_r=(16,), agiz=(0, 0, 0, .08, .16)),
        hazirla_yelpaze=dict(agiz=(0, 0, 0, -.1, -.2), kok=(0, 0, 4)), saldiri_yelpaze=dict(agiz=(0, 0, 2, .14, .3), kok=(0, 0, -3), kol_s=(-10,), kol_r=(10,)),
        hazirla_kukre=dict(kok=(0, 0, 7, .02, -.05)), saldiri_kukre=dict(kok=(0, 0, -6), agiz=(0, 0, 3, .16, .36), kol_s=[(-20,), (4, 0, 0, 0, 0, 6)], kol_r=[(20,), (4, 0, 0, 0, 0, 6)], ic_s=(-20,), ic_r=(20,)),
        hazirla_rest=dict(ic_s=(18, 0, 0, 0, 0, 1.9), ic_r=(18, 0, 0, 0, 0, 1.9, .5), agiz=(0, 0, 0, .05, .1, 2.4)),
        tut=dict(kopukler=.8, hucum=.8, kukre=.8)),
    'bataklik_yaratigi': dict(
        hazirla_balcik=dict(kalca=(0, 0, 3), govde=(-7, 0, 0, .02, .04), bas=(-14, -4, -3), kol_s=(8,), kol_r=(-8,)),
        saldiri_balcik=dict(govde=(8, 3, 0, .03, -.05), bas=(15, 6, 1), dil=(0, 0, 4, .1, .35), kol_s=(-8,), kol_r=(8,)),
        hazirla_hucum=dict(kalca=(0, -5, 4), govde=(-6,), bas=(-8, -3), kol_s=(14,), kol_r=(14,)), saldiri_hucum=dict(kalca=(0, 6, 1), govde=(10,), bas=(8, 5), kol_s=(20,), kol_r=(-22,)),
        hazirla_yelpaze=dict(bas=(0, 0, 4), govde=(0, 0, 3, .03, -.05)), saldiri_yelpaze=dict(bas=(0, 3, -5), govde=(0, 0, -3, -.01, .06), dil=(0, 0, 3, 0, .3), kol_s=(14,), kol_r=(-14,)),
        hazirla_sicra=dict(kalca=(0, 0, 7), govde=(0, 0, 4, .05, -.12), bas=(0, 0, 4), kol_s=(16,), kol_r=(-16,)),
        hazirla_cagir=dict(govde=(0, 0, 3, .02, -.04)), saldiri_cagir=dict(govde=[(0, 0, -4, .03, .08), (0, 0, 0, .02, .03, 5)], bas=(0, 0, 4)),
        hazirla_kukre=dict(govde=(6, 0, 3, .03, -.06), bas=(8, 0, 3)), saldiri_kukre=dict(govde=(-10, 0, -3, .02, .08), bas=[(-14, 0, -4), (4, 0, 0, 0, 0, 7)], dil=(0, 0, 4, .1, .4), kol_s=(24,), kol_r=(-24,)),
        hazirla_rest=dict(bas=(8, 0, 0, 0, 0, 1.2), dil=(10, 0, 0, 0, .15, 2.4), govde=(0, 0, 0, .025, .035, 1.2)),
        tut=dict(balcik=.35, hucum=.8, kukre=.8)),
    'dev_salyangoz': dict(
        hazirla_hortum=dict(govde=(-3, -3), bas=(-14, -7, -2), boynuz_a=(-12,), boynuz_b=(-16,), kabuk=(-3, -2, 0, .03, -.03)),
        saldiri_hortum=dict(govde=(2, 3), bas=[(6, 7, 1), (8, 0, 0, 0, 0, .5)], boynuz_a=(14,), boynuz_b=(18,), kabuk=(0, 0, 0, .02, .02, 3)),
        hazirla_bomba=dict(bas=(8, -3, 3), kabuk=(4, 0, 2)), saldiri_bomba=dict(bas=(-15, 5, -4), boynuz_a=(10,), boynuz_b=(14,), kabuk=(-4,)),
        hazirla_yelpaze=dict(bas=(-8, -5)), saldiri_yelpaze=dict(bas=(10, 8), boynuz_a=(-14,), boynuz_b=(14,), bez=(0, 0, 0, .06, .1)),
        hazirla_hucum=dict(govde=(0, -5, 1, -.06, .06), bas=(-6, -8), kabuk=(5, -4)), saldiri_hucum=dict(govde=(0, 5, 0, .06, -.05), bas=(4, 10), kabuk=(-6, -4)),
        hazirla_kukre=dict(bas=(10, -5, 3), kabuk=(3, 0, 2)), saldiri_kukre=dict(bas=[(-14, 4, -4), (4, 0, 0, 0, 0, 7)], boynuz_a=(24,), boynuz_b=(-24,), kabuk=(-5, 0, -3, .05, .05)),
        hazirla_rest=dict(boynuz_a=(18, 0, 0, 0, 0, 1.2), boynuz_b=(18, 0, 0, 0, 0, 1.5, .3), bas=(5, 0, 0, 0, 0, .8)),
        tut=dict(hortum=.95, hucum=.7, kukre=.8)),
    'avci_gemisi': dict(
        hazirla_dikis=dict(govde=(-6, -4, -2), top=(0, 6), kanat=(-6,)), saldiri_dikis=dict(govde=(9, 2, 3), top=[(0, -5), (0, 2.5, 0, 0, 0, 11)], kanat=(6,)),
        hazirla_dalis=dict(govde=(-10, -5), kanat=(-8,)), saldiri_dalis=dict(govde=(9, 5), kanat=(8,), motor=(0, -4, 0, .3, .2)),
        hazirla_fuze=dict(kubbe=(0, 0, 3, 0, -.15), govde=(-3,)), saldiri_fuze=dict(kubbe=(0, 0, -4, .1, .2), govde=(4, -3)),
        hazirla_ates=dict(top=(0, 7)), saldiri_ates=dict(top=(0, -9), govde=(-2, -3)),
        hazirla_bomba=dict(govde=(3, 0, 2)), saldiri_bomba=dict(govde=(-5, 0, -4), motor=(0, -3, 0, .3, .2), kanat=(-6,)),
        hazirla_kukre=dict(govde=(6,)), saldiri_kukre=dict(govde=[(-10, 0, -3), (2, 0, 0, 0, 0, 6)], kanat=(-14,), motor=(0, -6, 0, .4, .3)),
        hazirla_rest=dict(govde=(5, 0, 2, 0, 0, .9), kanat=(6, 0, 0, 0, 0, .9, .2)),
        tut=dict(dikis=.95, dalis=.6, kukre=.7)),
}
POZ['albasti'] = POZ['bataklik_yaratigi']


# 12.30: bükülmeyen parçalar (IskeletSerit "katı parça"): kemik=(ebeveyn, eksen, kutular, açı aralığı, bağlı
# hasar parçasının sırası, eş). Eş: parçanın yerini aldığı eski kemik; ağırlığı 0 olur, itişi (x, y) parçaya geçer.
# Kutunun altında gövde çizimi varsa kesme: yerinde delik kalır (Kaf Kapısı'nın taretleri bu yüzden burada yok).
PARCA = {
    'yorunge_lazeri': dict(namlu_u=('kule', (173, 162), [(168, 149, 248, 175)], (-20, 40), None, 'namlu'),
                           namlu_a=('kule', (173, 198), [(168, 185, 248, 212)], (-20, 40), None, 'namlu')),
    'buzul_tanki': dict(namlu=('kule', (164, 146), [(158, 137, 171, 154.5), (171, 137, 183, 153.3), (183, 137, 201, 155), (201, 137, 232, 156.5)], (-25, 8), 0, 'top')),
    'lokomotif': dict(taret=('sasi', (134, 106), [(119, 98, 172, 114)], (-60, 25), 0, None)),
    'ele_gecmis_avci': dict(top=('govde', (110, 148), [(78, 135, 93, 162), (93, 136.5, 116, 162), (116, 132.5, 184, 162)], (-5, 38), 1, 'pod')),
    'avci_gemisi': dict(namlu=('govde', (147, 96), [(147, 91, 164, 101)], (-10, 40), 0, 'top')),
    'muhafiz': dict(namlu_u=('govde', (157, 115), [(157, 107, 196, 123)], (-18, 14), 0, 'top_ust'),
                    namlu_o=('govde', (157, 132), [(157, 124, 196, 140)], (-18, 14), 0, 'top_ust'),
                    namlu_a=('govde', (157, 148), [(157, 141, 196, 156)], (-18, 14), 0, 'top_alt')),
    'iki_ayakli': dict(namlu=('govde', (72, 55), [(74, 48, 88, 62)], (-20, 18), 0, 'kol_r')),
}


def yaz(t):
    return {a: v for a, v in zip(ALAN, t) if v}


for ad in {**POZ, **PARCA}:
    pozlar = POZ.get(ad, {})
    yol = os.path.join(KOK, ad, 'iskelet.json')
    d = json.load(open(yol, encoding='utf8'))
    kemik = {k['ad'] for k in d['kemikler']}
    for poz, kemikler in pozlar.items():
        if poz == 'tut':
            d['tut'] = {'saldiri_' + k: v for k, v in kemikler.items()}
            continue
        assert set(kemikler) <= kemik, (ad, poz, set(kemikler) - kemik)
        d['hareket'][poz] = {k: [yaz(u) for u in t] if isinstance(t, list) else yaz(t) for k, t in kemikler.items()}
    parca = PARCA.get(ad, {})
    d['kemikler'] = [k for k in d['kemikler'] if k['ad'] not in parca]
    for yeni, (ebeveyn, eksen, kutu, aralik, hasar, es) in parca.items():
        k = dict(ad=yeni, ebeveyn=ebeveyn, konum=eksen, aci=0, uzunluk=20, etki=1, agirlik=0, parca=kutu, aralik=aralik)
        d['kemikler'].append(k if hasar is None else dict(k, hasar=hasar))
        for e in d['kemikler']:
            if e['ad'] == es:
                e['agirlik'] = 0
        for poz in d['hareket'].values():
            poz.pop(yeni, None)
            t = poz.get(es, {})
            t = [{a: v for a, v in u.items() if a != 'rot'} for u in (t if isinstance(t, list) else [t]) if u.get('x') or u.get('y')]
            if t:
                poz[yeni] = t
        if es is None:
            d['hareket']['saldiri'][yeni] = {'x': -4.0}
    with open(yol, 'w', encoding='utf8') as f:
        json.dump(d, f, ensure_ascii=False, indent='\t')
        f.write('\n')
    print(ad, len(pozlar), 'poz')
