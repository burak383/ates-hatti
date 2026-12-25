#!/usr/bin/env python3
"""telsiz_basarim_kaynak.txt -> assets/dil/telsiz.json  (TR kaynaktan, EN burada).
Kullanım: python3 araclar/metin/telsiz_uret.py   (proje kökünden)
EN satırları kaynaktaki replik sırasıyla (bölüm 1..21, GİRİŞ sonra ÇIKIŞ, sonra ara/final/gizli) verilir."""
import json, os, re, sys

KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
KAYNAK = os.path.join(KOK, "araclar", "metin", "telsiz_basarim_kaynak.txt")
CIKTI = os.path.join(KOK, "assets", "dil", "telsiz.json")

EN = """
The border post's defense systems opened fire on us. They don't recognize our codes.
So our own guns turned on us.
Commander, request permission to take the post back.
Poison Tank is down. The post is clear.
Nice work. But the attack order came from a single source.
Iron Mind never shut down the production line. Three shifts, nonstop war machines.
Then let's send the factory home early.
First we have to get past the presses.
Steel Giant is scrap.
Production network cut. But the power flow is heading to the underground Magma facility.
Temperatures at the Magma facility are past safety limits. Iron Mind is pushing the reactors.
We're in a vertical lava shaft. I can't see the bottom.
I can. I don't like it one bit.
Giga-Drake destroyed. The reactors are shutting down.
Iron Mind wasn't using that much power just to build soldiers.
Every comm tower in the city is under enemy control.
You want us to climb towers in the middle of a storm?
If there were another way, I'd have mentioned it first.
Black Vulture is down. The towers are ours again.
For the first time we can pull data from Iron Mind's network.
Iron Mind has reactivated the research base up north.
The blizzard has us blind past ten meters.
If the enemy can't see us either, we're even.
Glacier Tank is left frozen solid. We helped a little.
The records from the base show secret shipments to the desert refinery.
The refinery is running at four times its normal capacity. All of the fuel goes to the machine army.
We can't get close to the oil lines.
The flame jets don't want us close either.
Sand Worm has gone quiet. The refinery is offline.
Good. Iron Mind's supply chain is starting to crack.
The gas vents at the swamp facility are releasing abnormal compounds.
This isn't a factory. Something is growing here.
We'll find the Bio Core and shut it down.
Bio Core is shattered. Gas production has stopped.
The samples aren't what we expected. Iron Mind may not have designed these.
The road is closed. Iron Mind has taken out every bridge on the river.
Who's driving the boat?
You shoot. I'll handle the steering.
The gunboat is sunk. The river is open.
There's a moving armored train ahead. Iron Mind is carrying something important.
The train's route leads straight to the orbital launch facility.
We have to stop it while it's moving.
I hope they don't check tickets when we board.
Locomotive destroyed. The shipment has stopped.
The cargo logs show a signal transmitter sent into orbit.
Iron Mind has turned the station into a giant weapon aimed at Earth.
Gravity is low. At least we'll have some time on the way down.
We have to stop the laser before it fires.
Orbital Laser destroyed. Earth is safe.
We've located Iron Mind's main core. All units are pulling back. The final assault is yours.
Eleven operations we've waited for this moment. The main core is right in front of you.
Iron Mind ends here.
This time it won't be able to restart.
You did it! Every machine unit is shutting down. IRON MIND IS DESTROYED!
Commander... just before the core died, it sent a signal into space.
The screen goes dark for a moment. A single signal drifts away from Earth's orbit. On the distance gauge, an unknown reply appears.
Iron Mind's last signal has been answered. A massive object has entered the atmosphere.
Square tracks in an eight-bit forest. I can follow those.
No. This thing is alive.
Seed Hive destroyed. But thousands of spores were scattered.
The wind is carrying them to the city. Quarantine has been ordered.
The spores don't only threaten people. They're taking over machines too.
I see buildings walking in the streets.
The quarantine line won't hold long. We're going in.
Walking Hive is down. But the city is fully infected.
I saw the Karakoncolos files too. Old legends are now in intelligence reports.
The spores have seeped into the sewer network. The tunnels under the city are turning into a living organism.
The walls are moving.
A pipe just looked at me.
Shahmaran destroyed. The main channel is clean.
Some of the spores reached the underwater base.
The last record from the sunken base reports massive movement inside.
We don't know how our weapons will behave underwater.
There's a fast way to find out.
Deep Kraken isn't moving anymore.
Good. A Hive tunnel was found on the seabed. You have to enter the cave.
This is no natural cave. The walls are growing and repairing themselves.
There's heavy movement inside.
That thing isn't waiting for us. It's producing new creatures.
Mother Crab destroyed. The movement in the cave has stopped.
The Hive's roots extend into the forest. It's changing the creatures there too.
Satellite images show the forest's edge expanding every hour.
Something is following us between the trees.
This forest is no longer under nature's control.
Arcura has vanished. The forest is calming down.
Traces of the spores lead to ancient ruins. The Hive is looking for something there.
We can't determine the age of these structures. The Hive spores have seeped into the stone itself.
Tepegoz has been reported moving.
I hear two short taps from the third ring.
Ancient Guardian has fallen. The ruins are silent.
We've detected the Hive taking over a structure reaching into space. You're heading for the orbital elevator.
The Hive has infected the elevator's defenses. The gate blocks the way to orbit.
We are in the future. The Kaf Gate still stands.
Whatever its name, we're opening it.
The Gate of Qaf is broken. Heading to orbit.
The Hive's mothership is in view. Its power source is far bigger than we estimated.
You're aboard the mothership. Contact with the outside may drop at any moment.
The Hive is copying our signal. Do not answer.
We're closing in on the ship's heart.
Hive Core destroyed. But the ship is still alive.
Because the real mind isn't in the core. It's deeper.
This is the final operation. If the Hive Mind is destroyed, the entire infection network collapses.
If you hear one tap, run for the gate!
We end this war here.
The Hive Mind has fallen silent. Commander, do you copy?
I copy, soldier. All Hive signals on Earth have been cut. Come home.
As the Hive ship collapses, the sun rises. A rescue helicopter approaches.
Five Mind Fragments have joined. We can decode Iron Mind's last signal.
So it didn't summon the Hive by chance.
Everything was prepared in advance.
There's one more coordinate inside the signal. It may point to a backup Iron Mind never told us about.
The screen goes dark. An old military data file opens. A single coordinate blinks.
""".strip().split("\n")


def temiz(s):
    return s.strip()


def ayristir():
    satirlar = [temiz(s) for s in open(KAYNAK, encoding="utf-8").read().split("\n")]
    # telsiz bölümü: BAŞARIMLAR'a kadar
    bit = next(i for i, s in enumerate(satirlar) if s.startswith("BAŞARIMLAR"))
    satirlar = satirlar[:bit]
    sonuc = {}
    ara11 = None
    final21 = None
    gizli = []
    bolum = None
    kip = None
    for s in satirlar:
        m = re.match(r"^(\d\d) ", s)
        if m:
            bolum = int(m.group(1))
            kip = None
            sonuc[str(bolum)] = {"giris": [], "cikis": []}
            continue
        if s.startswith("GİZLİ SON"):
            bolum = None
            kip = "gizli"
            continue
        if s.startswith("GİRİŞ"):
            kip = "giris"
            continue
        if s.startswith("ÇIKIŞ"):
            kip = "cikis"
            continue
        if not s:
            continue
        if s.startswith("ARA SAHNE:"):
            ara11 = s.split(":", 1)[1].strip()
            continue
        if s.startswith("FİNAL:"):
            final21 = s.split(":", 1)[1].strip()
            continue
        m = re.match(r"^(KOMUTAN|MAVİ|KIZIL): (.*)$", s)
        if m:
            sat = [m.group(1), m.group(2).strip()]
            if kip == "gizli":
                gizli.append(sat)
            elif bolum and kip:
                sonuc[str(bolum)][kip].append(sat)
            continue
        if kip == "gizli":  # sahne tarifi (konuşansız)
            gizli.append(["", s])
    return sonuc, ara11, final21, gizli


def main():
    sonuc, ara11, final21, gizli = ayristir()
    # EN sırası: bölümler (giriş, çıkış), ara11 (11. çıkıştan sonra), final21, gizli
    sira = []
    for b in range(1, 22):
        for k in ("giris", "cikis"):
            sira.append(("b", b, k))
    toplam_tr = sum(len(sonuc[str(b)][k]) for b in range(1, 22) for k in ("giris", "cikis"))
    toplam_tr += 1 + 1 + len(gizli)
    if len(EN) != toplam_tr:
        sys.exit("EN satır sayısı %d != TR %d" % (len(EN), toplam_tr))
    i = 0
    for b in range(1, 22):
        for k in ("giris", "cikis"):
            for sat in sonuc[str(b)][k]:
                sat.append(EN[i])
                i += 1
        if b == 11:
            ara11 = [ara11, EN[i]]
            i += 1
        if b == 21:
            final21 = [final21, EN[i]]
            i += 1
    for sat in gizli:
        sat.append(EN[i])
        i += 1
    cikti = dict(sonuc)
    cikti["ara11"] = ara11
    cikti["final21"] = final21
    cikti["gizli"] = gizli
    yer = None      # 12.51: 3. perde kendi dosyasında, iki dil yan yana
    for l in open(os.path.join(KOK, "araclar", "metin", "telsiz_perde3.txt"), encoding="utf-8"):
        l = l.rstrip("\n")
        if not l or l[0] == "#":
            continue
        p = [x.strip() for x in l.split("|")]
        if len(p) == 1:
            b = l.split()
            yer = cikti.setdefault(b[0], {} if len(b) > 1 else [])
            if len(b) > 1:
                yer = yer.setdefault(b[1], [])
        elif p[0]:
            yer.append(p)
        else:
            yer.extend(p[1:])
    os.makedirs(os.path.dirname(CIKTI), exist_ok=True)
    with open(CIKTI, "w", encoding="utf-8") as f:
        json.dump(cikti, f, ensure_ascii=False, indent=1)
    print("yazıldı:", CIKTI, i, "satır")


main()
