"""v5.33: patron / ara patron şarkılarını SONGS'a kaydeden köprü (muzik.py içe aktarır)."""
from muzik_patron import PATRON_SONGS, QUALITY, EXTRA, kaydet
from muzik_patron_temalar import BOSS
import muzik_patron_temalar_b      # noqa: F401  (BOSS[5..21] eklenir)
from muzik_patron_ara import ARA

kaydet(BOSS, 'patron%02d', sting=True, ofke=True)
kaydet(ARA, '', sting=False, ofke=False)
