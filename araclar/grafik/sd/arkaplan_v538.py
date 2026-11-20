"""v5.38: 2. bölüm (demir) arka planı. Eskiden 1. katman düz mor opak bir
levhaydı ve gökyüzünü örtüyordu; şimdi SD çelikhane sahnesi (kaynak/
b2_celikhane_v538.png, istem: "wide panoramic background of a huge industrial
steel mill at dusk, blast furnaces glowing ...") 1. katmanda, yatayda dikişsiz.
2. katman (mor duman) boş; 3-5 koyu silüetler önde kalır.
Kullanım: python3 arkaplan_v538.py [onizle]"""
import sys
from arkaplan import opak
from arkaplan_v516 import koyu, bos, yaz, ONIZLE, TAM

ONIZLE['demir'] = [('fabrika', [('gok', 0, 0), ('1', -84, .04), ('3', -84, .18), ('4', -84, .27), ('5', -84, .36)])]


def demir(onizle=False):
    k = {}
    k['1'] = koyu(opak('kaynak/b2_celikhane_v538.png', TAM, (576, 324)), (26, 14, 44), .28)
    k['2'] = bos((576, 324))
    yaz('demir', k, onizle)


if __name__ == '__main__':
    demir('onizle' in sys.argv)
