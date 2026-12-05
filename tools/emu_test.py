#!/usr/bin/env python3
"""Headless test harness: runs MARIO.COM in a 16-bit Unicorn CPU with minimal BIOS/DOS
emulation (INT 10h/16h/21h), injects timer (IRQ0) and keyboard (IRQ1) interrupts and
dumps video memory to PNG.  Used only for development testing."""
import sys, zlib, struct
from unicorn import *
from unicorn.x86_const import *

CODE_SEG = 0x1000
FB_SEG = 0x3000
VIDEO = 0xA0000

def png(path, pix, pal, w=320, h=200, scale=2):
    rows = []
    for y in range(h):
        row = bytearray()
        for x in range(w):
            r, g, b = pal[pix[y*w+x]]
            row += bytes((r, g, b)) * scale
        rows += [b'\x00' + bytes(row)] * scale
    raw = b''.join(rows)
    def chunk(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t+d) & 0xffffffff)
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w*scale, h*scale, 8, 2, 0, 0, 0)) +
                           chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))

class Emu:
    def __init__(self, com='MARIO.COM'):
        self.uc = Uc(UC_ARCH_X86, UC_MODE_16)
        uc = self.uc
        uc.mem_map(0, 0x100000)
        data = open(com, 'rb').read()
        uc.mem_write(CODE_SEG*16 + 0x100, data)
        uc.mem_write(CODE_SEG*16, b'\xCD\x20')
        # BIOS stubs: IRET at F000:0100 ; font table at F000:2000
        uc.mem_write(0xF0100, b'\xCF')
        self.vec = {i: (0x0100, 0xF000) for i in range(256)}
        self.font = self.make_font()
        uc.mem_write(0xF2000, self.font)
        self.pal = [(0, 0, 0)] * 256
        self.keyq = []
        self.cur_scan = 0
        self.exited = None
        self.ticks = 0
        self.pit = []
        self.fb_alloc = False
        self.log = []
        self.files = {}
        self.handles = {}
        self.spk = []
        for r, v in ((UC_X86_REG_CS, CODE_SEG), (UC_X86_REG_DS, CODE_SEG), (UC_X86_REG_ES, CODE_SEG),
                     (UC_X86_REG_SS, CODE_SEG), (UC_X86_REG_SP, 0xFFFE), (UC_X86_REG_IP, 0x100)):
            uc.reg_write(r, v)
        uc.reg_write(UC_X86_REG_EFLAGS, 0x202)
        uc.hook_add(UC_HOOK_INTR, self.on_int)
        uc.hook_add(UC_HOOK_INSN, self.on_in, None, 1, 0, UC_X86_INS_IN)
        uc.hook_add(UC_HOOK_INSN, self.on_out, None, 1, 0, UC_X86_INS_OUT)

    def make_font(self):
        from PIL import Image, ImageDraw, ImageFont
        f = ImageFont.load_default()
        out = bytearray()
        for c in range(128):
            img = Image.new('1', (8, 8), 0)
            d = ImageDraw.Draw(img)
            ch = chr(c) if 32 <= c < 127 else ' '
            d.text((0, -1), ch, font=f, fill=1)
            for y in range(8):
                v = 0
                for x in range(8):
                    if img.getpixel((x, y)): v |= 0x80 >> x
                out.append(v)
        # heart glyph at index 3
        heart = [0x00, 0x66, 0xFF, 0xFF, 0xFF, 0x7E, 0x3C, 0x18]
        out[24:32] = bytes(heart)
        return bytes(out)

    def reg(self, r): return self.uc.reg_read(r)
    def setreg(self, r, v): self.uc.reg_write(r, v)

    def on_in(self, uc, port, size, ud):
        return self.cur_scan if port == 0x60 else 0
    def on_out(self, uc, port, size, val, ud):
        if port == 0x40: self.pit.append(val)
        if port == 0x42: self.spk.append(('div',val))
        if port == 0x61: self.spk.append(('p61',val))

    def on_int(self, uc, intno, ud):
        ax = self.reg(UC_X86_REG_AX); ah = ax >> 8; al = ax & 255
        if intno == 0x10:
            if ax == 0x1130: self.setreg(UC_X86_REG_ES, 0xF000); self.setreg(UC_X86_REG_BP, 0x2000)
            elif ax == 0x1012:
                es = self.reg(UC_X86_REG_ES); dx = self.reg(UC_X86_REG_DX)
                bx = self.reg(UC_X86_REG_BX); cx = self.reg(UC_X86_REG_CX)
                d = uc.mem_read(es*16+dx, cx*3)
                for i in range(cx):
                    self.pal[bx+i] = tuple(min(255, d[i*3+k]*4) for k in range(3))
            elif ah == 0: self.log.append(('mode', al))
        elif intno == 0x21:
            if ah == 0x4C: self.exited = al; uc.emu_stop()
            elif ah == 0x35:
                o, s = self.vec[al]; self.setreg(UC_X86_REG_BX, o); self.setreg(UC_X86_REG_ES, s)
            elif ah == 0x25:
                self.vec[al] = (self.reg(UC_X86_REG_DX), self.reg(UC_X86_REG_DS))
                uc.mem_write(al*4, struct.pack('<HH', *self.vec[al]))
            elif ah == 0x4A: self.setflag_cf(False)
            elif ah == 0x48:
                self.setreg(UC_X86_REG_AX, FB_SEG); self.setflag_cf(False); self.fb_alloc = True
            elif ah == 0x09: self.log.append('print')
            elif ah in (0x3D, 0x3C, 0x3F, 0x40, 0x3E): self.dos_file(ah)
        elif intno == 0x16: pass

    def dos_file(self, ah):
        uc = self.uc
        ds = self.reg(UC_X86_REG_DS); dx = self.reg(UC_X86_REG_DX)
        bx = self.reg(UC_X86_REG_BX); cx = self.reg(UC_X86_REG_CX)
        def name():
            n = b''
            while True:
                c = uc.mem_read(ds*16+dx+len(n), 1)[0]
                if c == 0: return n.decode()
                n += bytes([c])
        if ah == 0x3D:
            n = name()
            if n in self.files: self.handles[5] = [n, 0]; self.setreg(UC_X86_REG_AX, 5); self.setflag_cf(False)
            else: self.setreg(UC_X86_REG_AX, 2); self.setflag_cf(True)
        elif ah == 0x3C:
            n = name(); self.files[n] = b''; self.handles[5] = [n, 0]
            self.setreg(UC_X86_REG_AX, 5); self.setflag_cf(False)
        elif ah == 0x3F:
            n, pos = self.handles[bx]; d = self.files[n][pos:pos+cx]
            uc.mem_write(ds*16+dx, d); self.handles[bx][1] += len(d)
            self.setreg(UC_X86_REG_AX, len(d)); self.setflag_cf(False)
        elif ah == 0x40:
            n, pos = self.handles[bx]; self.files[n] += bytes(uc.mem_read(ds*16+dx, cx))
            self.setreg(UC_X86_REG_AX, cx); self.setflag_cf(False)
        elif ah == 0x3E: self.setflag_cf(False)

    def setflag_cf(self, c):
        # the CPU pushed nothing for hooked INT, so flags are live
        fl = self.reg(UC_X86_REG_EFLAGS)
        fl = (fl | 1) if c else (fl & ~1)
        self.setreg(UC_X86_REG_EFLAGS, fl)

    def irq(self, n, scan=None):
        uc = self.uc
        fl = self.reg(UC_X86_REG_EFLAGS)
        if not (fl & 0x200): return False
        if scan is not None: self.cur_scan = scan
        sp = self.reg(UC_X86_REG_SP); ss = self.reg(UC_X86_REG_SS)
        cs = self.reg(UC_X86_REG_CS); ip = self.reg(UC_X86_REG_IP)
        sp = (sp - 6) & 0xFFFF
        uc.mem_write(ss*16+sp, struct.pack('<HHH', ip, cs, fl & 0xFFFF))
        self.setreg(UC_X86_REG_SP, sp)
        o, s = self.vec[n]
        self.setreg(UC_X86_REG_CS, s); self.setreg(UC_X86_REG_IP, o)
        self.setreg(UC_X86_REG_EFLAGS, fl & ~0x200)
        return True

    def run_chunk(self, n=20000):
        if self.exited is not None: return
        cs = self.reg(UC_X86_REG_CS); ip = self.reg(UC_X86_REG_IP)
        try:
            self.uc.emu_start(cs*16+ip, 0xFFFFF, count=n)
        except UcError as e:
            cs = self.reg(UC_X86_REG_CS); ip = self.reg(UC_X86_REG_IP)
            raise RuntimeError(f'CPU error {e} at {cs:04X}:{ip:04X}')

    def run(self, ticks, per_tick=40000, key_events=None):
        """Run for `ticks` game ticks; key_events: {tick: [scancodes]} injected before that tick."""
        key_events = key_events or {}
        for t in range(ticks):
            for sc in key_events.get(t, []):
                for _ in range(200):
                    if self.irq(9, sc): break
                    self.run_chunk(50)
                self.run_chunk(200)
            for _ in range(200):
                if self.irq(8): break
                self.run_chunk(50)
            self.run_chunk(per_tick)
            if self.exited is not None: return

    def shot(self, path):
        pix = bytes(self.uc.mem_read(VIDEO, 64000))
        png(path, pix, self.pal)

    def peek16(self, off): return struct.unpack('<H', self.uc.mem_read(CODE_SEG*16+off, 2))[0]
    def peek8(self, off): return self.uc.mem_read(CODE_SEG*16+off, 1)[0]
