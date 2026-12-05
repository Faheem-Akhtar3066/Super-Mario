import re, os
def load(lst='/tmp/mario.lst'):
    """label name -> memory offset (listing offset + ORG 100h; .bss after the file)."""
    syms = {}
    size = os.path.getsize('MARIO.COM')
    bss_base = ((size + 0x100) + 3) & ~3
    in_bss = False
    pending = []
    for line in open(lst, errors='ignore'):
        if re.search(r'section\s+\.bss', line): in_bss = True
        m = re.match(r'\s*\d+\s+([0-9A-F]{8})\s', line)
        addr = None
        if m:
            addr = int(m.group(1), 16) + (bss_base if in_bss else 0x100)
        lab = re.match(r'\s*\d+\s+(?:[0-9A-F]{8}\s+)?(?:(?:[0-9A-F\[\]]+|<res\s+[0-9A-Fh]+>)\s+)?(?:<\d+>\s+)?([A-Za-z_][A-Za-z0-9_]*):?(?:\s|$)', line)
        name = lab.group(1) if lab else None
        if name in ('db','dw','dd','times','resb','resw','section','mov','org','bits','cpu','call','jmp'): name = None


        if name and addr is not None and not re.search(r'\s'+re.escape(name)+r':?\s*$', line.split(';')[0]) :
            syms.setdefault(name, addr)
        elif name and addr is None:
            pending.append(name)
        elif name and addr is not None:
            syms.setdefault(name, addr)
        elif addr is not None and pending:
            for p in pending: syms.setdefault(p, addr)
            pending = []
    return syms
