#!/usr/bin/env python3
"""Generates src/sprite_data.inc (character-art sprites) and src/level.inc (level text).
Art is written as 16-character rows; the program translates letters to palette
indices at start-up (SpritesInit), so the .inc files stay human-readable."""
import sys

def chk(name, rows, h=16):
    assert len(rows) == h, (name, len(rows))
    for i, r in enumerate(rows):
        assert len(r) == 16, (name, i, len(r), r)
    return rows

def pad_top(rows):               # bottom-align art that is shorter than 16 rows
    return ['.' * 16] * (16 - len(rows)) + rows

E = '.' * 16
mario_stand = chk('ms', [
 "....RRRRR.......", "...RRRRRRRRR....", "...NNNSSNS......", "..NSNSSSNSSS....",
 "..NSNNSSSNSSS...", "..NNSSSSNNNN....", "....SSSSSSS.....", "...RRBRRRR......",
 "..RRRBRRBRRR....", ".RRRRBBBBRRRR...", ".SSRBYBBYBRSS...", ".SSSBBBBBBSSS...",
 ".SSBBBBBBBBSS...", "...BBB..BBB.....", "..NNN....NNN....", ".NNNN....NNNN..."])
mario_run = chk('mr', mario_stand[:13] + ["..BBBB..BBBB....", "..NNN...NNNNN...", ".NNN.......NNN.."])
mario_jump = chk('mj', mario_stand[:7] + [
 "..SRRBRRRRS.....", ".SSRRBRRBRRSS...", ".SSRRBBBBRRSS...", "...RBYBBYBR.....",
 "..BBBBBBBBBB....", ".BBBBBBBBBBBB...", "BBBB......BBBB..", "NNN........NNN..", "NNN........NNN.."])
goomba = chk('g', [
 ".....NNNNNN.....", "....NNNNNNNN....", "...NNNNNNNNNN...", "..NNNNNNNNNNNN..",
 ".NNWWNNNNNNWWNN.", ".NWWKNNNNNNKWWN.", ".NWWKNNNNNNKWWN.", ".NNWWNNNNNNWWNN.",
 "..NNNNNNNNNNNN..", "...NNNWWWWNNN...", "....WWWWWWWW....", "....WWWWWWWW....",
 "...KKWWWWWWKK...", "..KKKK....KKKK..", "..KKKKK..KKKKK..", E])
goomba_flat = chk('gf', ['.' * 16] * 12 + ["..NNNNNNNNNNNN..", ".NWKNNNNNNKWNNN.", ".KKKKKKKKKKKKKK.", E])
koopa = chk('k', pad_top([
 ".....LLL........", "....LLLLL.......", "....LWKLL.......", "....LLLLL.......",
 ".....LLL........", "....GGGGGG......", "...GGLLLLGG.....", "..GGLLGGLLGG....",
 "..GLLGGGGLLG....", "..GLLGGGGLLG....", "..GGLLGGLLGG....", "...GGLLLLGG.....",
 "....GGGGGG......", "....YYYYYY......", "....YY..YY......", "...KKK..KKK....."]))
shell = chk('sh', pad_top([
 "......GGGG......", "....GGLLLLGG....", "...GLLGGGGLLG...", "..GLLGGGGGGLLG..",
 "..GLGGGLLGGGLG..", "..GGGGGGGGGGGG..", "..WWWWWWWWWWWW..", "...WWWWWWWWWW...",
 "....wwwwwwww...."]))
mushroom = chk('mu', pad_top([
 "......rrrr......", "....rrrrrrrr....", "...rrWWrrrrWWr..", "..rrWWWWrrWWWWr.",
 "..rrWWWWrrWWWWrr", "..rrrWWrrrrWWrrr", ".rrrrrrrrrrrrrr.", "....WWWWWWWW....",
 "....WWKWWKWW....", "....WWKWWKWW....", "....WWWWWWWW....", ".....WWWWWW....."]))
coin_rows = [E,
 "......OOOO......", ".....OYYYYO.....", "....OYYWYYYO....", "....OYYWYYYO....",
 "....OYYWYYOO....", "....OYYWYYOO....", "....OYYWYYOO....", "....OYYWYYOO....",
 "....OYYWYYOO....", "....OYYWYYOO....", "....OYYYYYYO....", "....OYYYYYYO....",
 ".....OYYYYO.....", "......OOOO......", E]
coin = chk('c', coin_rows)
pennant = chk('pn', ['.' * 16] * 3 + [
 "......GGGG......".replace('G', '.'), ".....LLLL.......".replace('L', '.')] + [E] * 11)
pennant = chk('pn', [
 "................", "......GG........", ".....GGG........", "....GGGG........",
 "...GGGGG........", "..GGGGGG........", ".GGGGGGG........", "..GGGGGG........",
 "...GGGGG........", "....GGGG........", ".....GGG........", "......GG........",
 E, E, E, E])

# ---- tiles (bevelled: H/U light edge, Z/V/D dark edge) ----
import random
random.seed(7)
def dirt_row(i):
    row = ['N'] * 16
    for c in random.sample(range(16), 3): row[c] = 'D'
    for c in random.sample(range(16), 2): row[c] = 'T'
    return ''.join(row)
ground = ["LLLLLLLLLLLLLLLL", "LGLLGLLLGLLGLLGL", "GGGGGGGGGGGGGGGG"] + [dirt_row(i) for i in range(13)]
chk('ground', ground)
def brick():
    rows = []
    for r in range(16):
        if r % 4 == 0: rows.append('K' * 16)
        else:
            off = 0 if (r // 4) % 2 == 0 else 8
            kind = 'H' if r % 4 == 1 else ('Z' if r % 4 == 3 else 'O')
            line = [kind] * 16
            line[0 if off else 0] = line[0]
            for c in ((7 + off) % 16, (15 + off) % 16): line[c] = 'K'
            rows.append(''.join(line))
    return rows
brick_t = chk('brick', brick())
q = ["KKKKKKKKKKKKKKKK", "KUUUUUUUUUUUUUVK", "KUYYYYYYYYYYYYVK", "KUYYYYWWWWYYYYVK",
     "KUYYYWWYYWWYYYVK", "KUYYYWWYYWWYYYVK", "KUYYYYYYYWWYYYVK", "KUYYYYYYWWYYYYVK",
     "KUYYYYYWWYYYYYVK", "KUYYYYYWWYYYYYVK", "KUYYYYYYYYYYYYVK", "KUYYYYYWWYYYYYVK",
     "KUYYYYYWWYYYYYVK", "KUYYYYYYYYYYYYVK", "KVVVVVVVVVVVVVVK", "KKKKKKKKKKKKKKKK"]
q[1] = "KUUUUUUUUUUUUUUK"; q[2] = "KUKYYYYYYYYYYKVK"; q[13] = "KUKYYYYYYYYYYKVK"
chk('q', q)
empty = ["KKKKKKKKKKKKKKKK"] + ["KTNNNNNNNNNNNNDK"] * 14 + ["KKKKKKKKKKKKKKKK"]
empty[1] = "KTTTTTTTTTTTTTDK"; empty[14] = "KDDDDDDDDDDDDDDK"
empty[2] = "KTKNNNNNNNNNNKDK"; empty[13] = "KTKNNNNNNNNNNKDK"
chk('empty', empty)
stair = ["KKKKKKKKKKKKKKKK"] + ["KUTTTTTTTTTTTTDK"] * 14 + ["KKKKKKKKKKKKKKKK"]
stair[1] = "KUUUUUUUUUUUUUUK"; stair[14] = "KDDDDDDDDDDDDDDK"
chk('stair', stair)
ptl = ["KKKKKKKKKKKKKKKK"] + ["KLLLLGGGGGGGGGGG"] * 14 + ["KKKKKKKKKKKKKKKK"]
ptr = ["KKKKKKKKKKKKKKKK"] + ["GGGGGGGGGGEEEEEK"] * 14 + ["KKKKKKKKKKKKKKKK"]
pbl = [".KLLLGGGGGGGGGGG"] * 16
pbr = ["GGGGGGGGGGEEEEK."] * 16
pole = [".......KK......."] + [".......GL......."] * 15
for t in (ptl, ptr, pbl, pbr, pole): chk('pipe', t)

sprites = [
 ('spr_mario_stand', mario_stand), ('spr_mario_run', mario_run), ('spr_mario_jump', mario_jump),
 ('spr_super_stand', [r for r in mario_stand for _ in (0, 1)]),
 ('spr_super_run', [r for r in mario_run for _ in (0, 1)]),
 ('spr_super_jump', [r for r in mario_jump for _ in (0, 1)]),
 ('spr_goomba', goomba), ('spr_goomba_flat', goomba_flat), ('spr_koopa', koopa),
 ('spr_shell', shell), ('spr_mushroom', mushroom), ('spr_coin', coin), ('spr_pennant', pennant),
 ('tile_ground', ground), ('tile_brick', brick_t), ('tile_q', q), ('tile_empty', empty),
 ('tile_stair', stair), ('tile_pipe_tl', ptl), ('tile_pipe_tr', ptr), ('tile_pipe_bl', pbl),
 ('tile_pipe_br', pbr), ('tile_pole', pole)]

with open('src/sprite_data.inc', 'w') as f:
    f.write("; GENERATED by tools/gen_assets.py - character art, translated to palette\n")
    f.write("; indices at start-up by SpritesInit (see sprites.asm).\n")
    f.write("sprite_data_begin:\n")
    for name, rows in sprites:
        f.write(f"{name}:\n")
        for r in rows: f.write(f'        db      "{r}"\n')
    f.write("sprite_data_end:\n")

# ---- level (60 x 12) ----
W, H = 60, 12
g = [['.'] * W for _ in range(H)]
def put(r, c, ch): g[r][c] = ch
for c in range(W):
    if c in (22, 23, 24, 48, 49): continue          # two pits (3 and 2 tiles wide)
    put(10, c, 'G'); put(11, c, 'G')
put(6, 9, 'M')                                       # early mushroom block
for c, ch in zip(range(14, 19), "B?B?B"): put(6, c, ch)   # brick group 1 + two coin blocks
put(6, 28, '?')                                      # third coin block
for c, ch in zip(range(35, 40), "BBMBB"): put(6, c, ch)   # brick group 2 + mushroom block
for c in (22, 23, 24): put(7, c, 'o')                # coins above pit 1
for (r, c) in [(5, 26), (5, 31), (7, 41), (7, 42), (7, 43), (7, 48), (7, 49)]: put(r, c, 'o')
put(8, 31, '<'); put(8, 32, '>'); put(9, 31, '['); put(9, 32, ']')            # pipe, 2 high
put(7, 44, '<'); put(7, 45, '>')
for r in (8, 9): put(r, 44, '['); put(r, 45, ']')                               # pipe, 3 high
for i, c in enumerate(range(52, 56)):                                           # 4 stair steps
    for r in range(9 - i, 10): put(r, c, 'S')
for r in range(2, 9): put(r, 57, 'F')                                           # flag pole (7 tiles)
put(9, 57, 'S')                                                                 # base block
with open('src/level.inc', 'w') as f:
    f.write("; GENERATED by tools/gen_assets.py - level 1-1, 60 x 12 tiles (one text row per map row)\n")
    f.write("; . sky  G ground  B brick  ? coin block  M mushroom block  E empty  < > [ ] pipe\n")
    f.write("; S stair  o coin  F flag pole\n")
    f.write("level_text:\n")
    for r in g:
        assert len(r) == 60
        f.write('        db      "' + ''.join(r) + '"\n')
print("ok")
