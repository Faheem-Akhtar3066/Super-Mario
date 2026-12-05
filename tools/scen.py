import sys; sys.path.insert(0,'tools')
from emu_test import *
import syms, struct
S = syms.load()
def sw(v): return v-65536 if v>=32768 else v
class G:
    def __init__(s):
        s.e = Emu(); s.e.run_chunk(300000)
        s.e.run(6, per_tick=300000, key_events={3:[0x1C],5:[0x9C]})
    def g(s,n): return s.e.peek16(S[n])
    def b(s,n): return s.e.peek8(S[n])
    def poke16(s,n,v): s.e.uc.mem_write(CODE_SEG*16+S[n], struct.pack('<H',v&0xFFFF))
    def poke8(s,n,v): s.e.uc.mem_write(CODE_SEG*16+S[n], bytes([v&255]))
    def tile(s,c,r): return s.e.uc.mem_read(CODE_SEG*16+S['map_work']+r*60+c,1)[0]
    def enemy(s,i):
        d = s.e.uc.mem_read(CODE_SEG*16+S['enemy_table']+i*16,16)
        t,st,x,xf,yf,y,vx,vy,tm,dr,gr = struct.unpack('<BBHBBhhhHBB',d)
        return dict(type=t,state=st,x=x,y=y,vx=vx,vy=vy,timer=tm,dir=dr,grace=gr)
    def run(s,n=1,keys=None): s.e.run(n, per_tick=300000, key_events=keys)
    def info(s):
        return f"x={s.g('mario_x')} y={s.g('mario_y')} vx={sw(s.g('mario_vx'))} vy={sw(s.g('mario_vy'))} og={s.b('on_ground')} st={s.b('game_state')} score={s.g('score_hi')*65536+s.g('score_lo')} coins={s.b('coins')} lives={s.b('lives')} hp={s.b('hp')} cam={s.g('camera_x')} time={s.g('time_left')}"
