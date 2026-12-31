"""A mouse for card.sh, made with the wlr virtual pointer protocol.  pointer.py WIDTH HEIGHT STEP...
   STEP: X,Y moves there · down · up · a number waits those seconds"""
import os, socket, struct, sys, time

s = socket.socket(socket.AF_UNIX); s.connect(f"{os.environ['XDG_RUNTIME_DIR']}/{os.environ['WAYLAND_DISPLAY']}")
def send(obj, op, *a):
    b = b"".join(x if isinstance(x, bytes) else struct.pack("<I", x) for x in a); s.sendall(struct.pack("<II", obj, (len(b) + 8) << 16 | op) + b)
def sync(cb):
    send(1, 0, cb); buf = b""
    while True:
        buf += s.recv(65536)
        while len(buf) >= 8:
            obj, w = struct.unpack("<II", buf[:8]); n = w >> 16
            if len(buf) < n: break
            if obj == 1 and w & 0xffff == 0: sys.exit(f"wayland: {buf[8:n]}")
            if obj == cb: return
            if obj == 2: size = struct.unpack("<I", buf[12:16])[0]; found[buf[16:16 + size - 1].decode()] = struct.unpack("<I", buf[8:12])[0]
            buf = buf[n:]
found = {}; send(1, 1, 2); sync(3)
name = b"zwlr_virtual_pointer_manager_v1\0"
send(2, 0, found[name[:-1].decode()], len(name), name, 1, 4)
send(4, 0, 0, 5); sync(6); time.sleep(.3)
W, H = int(sys.argv[1]), int(sys.argv[2]); now = lambda: int(time.monotonic() * 1000) & 0xffffffff
n = 7
for a in sys.argv[3:]:
    if "," in a: x, y = map(int, a.split(",")); send(5, 1, now(), x, y, W, H)
    elif a in ("down", "up"): send(5, 2, now(), 0x110, int(a == "down"))
    else: time.sleep(float(a)); continue
    send(5, 4); sync(n); n += 1; time.sleep(.05)
