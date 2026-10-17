"""5x7 pixel font with Turkish letters, plus a 2x scaled title variant.
Writes assets/font.png (one row of 8x8 cells, white glyphs on transparent)
and assets/font.json (char -> cell index)."""
import json
from PIL import Image

G = {
    'A': ".XXX.|X...X|X...X|XXXXX|X...X|X...X|X...X",
    'B': "XXXX.|X...X|X...X|XXXX.|X...X|X...X|XXXX.",
    'C': ".XXX.|X...X|X....|X....|X....|X...X|.XXX.",
    'Ç': ".XXX.|X...X|X....|X....|X....|X...X|.XXX.|..X..",
    'D': "XXXX.|X...X|X...X|X...X|X...X|X...X|XXXX.",
    'E': "XXXXX|X....|X....|XXXX.|X....|X....|XXXXX",
    'F': "XXXXX|X....|X....|XXXX.|X....|X....|X....",
    'G': ".XXX.|X...X|X....|X.XXX|X...X|X...X|.XXXX",
    'Ğ': "XXXXX|.....|.XXX.|X....|X.XXX|X...X|.XXX.",
    'H': "X...X|X...X|X...X|XXXXX|X...X|X...X|X...X",
    'I': ".XXX.|..X..|..X..|..X..|..X..|..X..|.XXX.",
    'İ': "..X..|.....|.XXX.|..X..|..X..|..X..|.XXX.",
    'J': "..XXX|...X.|...X.|...X.|...X.|X..X.|.XX..",
    'K': "X...X|X..X.|X.X..|XX...|X.X..|X..X.|X...X",
    'L': "X....|X....|X....|X....|X....|X....|XXXXX",
    'M': "X...X|XX.XX|X.X.X|X.X.X|X...X|X...X|X...X",
    'N': "X...X|XX..X|X.X.X|X..XX|X...X|X...X|X...X",
    'O': ".XXX.|X...X|X...X|X...X|X...X|X...X|.XXX.",
    'Ö': "X...X|.....|.XXX.|X...X|X...X|X...X|.XXX.",
    'P': "XXXX.|X...X|X...X|XXXX.|X....|X....|X....",
    'Q': ".XXX.|X...X|X...X|X...X|X.X.X|X..X.|.XX.X",
    'R': "XXXX.|X...X|X...X|XXXX.|X.X..|X..X.|X...X",
    'S': ".XXXX|X....|X....|.XXX.|....X|....X|XXXX.",
    'Ş': ".XXXX|X....|X....|.XXX.|....X|....X|XXXX.|..X..",
    'T': "XXXXX|..X..|..X..|..X..|..X..|..X..|..X..",
    'U': "X...X|X...X|X...X|X...X|X...X|X...X|.XXX.",
    'Ü': "X...X|.....|X...X|X...X|X...X|X...X|.XXX.",
    'V': "X...X|X...X|X...X|X...X|X...X|.X.X.|..X..",
    'W': "X...X|X...X|X...X|X.X.X|X.X.X|X.X.X|.X.X.",
    'X': "X...X|X...X|.X.X.|..X..|.X.X.|X...X|X...X",
    'Y': "X...X|X...X|.X.X.|..X..|..X..|..X..|..X..",
    'Z': "XXXXX|....X|...X.|..X..|.X...|X....|XXXXX",
    '0': ".XXX.|X...X|X..XX|X.X.X|XX..X|X...X|.XXX.",
    '1': "..X..|.XX..|..X..|..X..|..X..|..X..|.XXX.",
    '2': ".XXX.|X...X|....X|...X.|..X..|.X...|XXXXX",
    '3': "XXXX.|....X|....X|.XXX.|....X|....X|XXXX.",
    '4': "...X.|..XX.|.X.X.|X..X.|XXXXX|...X.|...X.",
    '5': "XXXXX|X....|XXXX.|....X|....X|X...X|.XXX.",
    '6': ".XXX.|X....|X....|XXXX.|X...X|X...X|.XXX.",
    '7': "XXXXX|....X|...X.|..X..|..X..|..X..|..X..",
    '8': ".XXX.|X...X|X...X|.XXX.|X...X|X...X|.XXX.",
    '9': ".XXX.|X...X|X...X|.XXXX|....X|....X|.XXX.",
    '.': ".....|.....|.....|.....|.....|.XX..|.XX..",
    ',': ".....|.....|.....|.....|.XX..|..X..|.X...",
    '!': "..X..|..X..|..X..|..X..|..X..|.....|..X..",
    '?': ".XXX.|X...X|....X|...X.|..X..|.....|..X..",
    ':': ".....|.XX..|.XX..|.....|.XX..|.XX..|.....",
    '-': ".....|.....|.....|XXXXX|.....|.....|.....",
    '+': ".....|..X..|..X..|XXXXX|..X..|..X..|.....",
    "'": "..X..|..X..|.X...|.....|.....|.....|.....",
    '"': ".X.X.|.X.X.|.....|.....|.....|.....|.....",
    '/': "....X|...X.|...X.|..X..|.X...|.X...|X....",
    '(': "...X.|..X..|.X...|.X...|.X...|..X..|...X.",
    ')': ".X...|..X..|...X.|...X.|...X.|..X..|.X...",
    '%': "XX..X|XX.X.|...X.|..X..|.X...|.X.XX|X..XX",
    '*': ".....|X.X.X|.XXX.|XXXXX|.XXX.|X.X.X|.....",
    '>': ".X...|..X..|...X.|....X|...X.|..X..|.X...",
    '<': "...X.|..X..|.X...|X....|.X...|..X..|...X.",
    '=': ".....|.....|XXXXX|.....|XXXXX|.....|.....",
    '#': ".X.X.|.X.X.|XXXXX|.X.X.|XXXXX|.X.X.|.X.X.",
    '_': ".....|.....|.....|.....|.....|.....|XXXXX",
    '&': ".XX..|X..X.|.XX..|.X...|X.X.X|X..X.|.XX.X",
    '[': ".XXX.|.X...|.X...|.X...|.X...|.X...|.XXX.",
    ']': ".XXX.|...X.|...X.|...X.|...X.|...X.|.XXX.",
    '@': ".XXX.|X...X|X.XXX|X.X.X|X.XXX|X....|.XXXX",
    ' ': ".....|.....|.....|.....|.....|.....|.....",
}


def build(out_png, out_json):
    chars = list(G.keys())
    im = Image.new('RGBA', (len(chars) * 8, 8), (0, 0, 0, 0))
    px = im.load()
    for i, ch in enumerate(chars):
        for y, row in enumerate(G[ch].split('|')):
            for x, c in enumerate(row):
                if c == 'X':
                    px[i * 8 + x, y] = (255, 255, 255, 255)
    im.save(out_png)
    json.dump({ch: i for i, ch in enumerate(chars)}, open(out_json, 'w'), ensure_ascii=False)


if __name__ == '__main__':
    import os
    here = os.path.dirname(os.path.abspath(__file__))
    build(os.path.join(here, '../../assets/font.png'), os.path.join(here, '../../assets/font.json'))
    print('ok', len(G))
