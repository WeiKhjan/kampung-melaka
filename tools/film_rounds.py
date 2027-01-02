#!/usr/bin/env python3
"""A film that goes round without anybody starting it again.   film_rounds.py IN.mp4 OUT.mp4 ROUNDS

A browser plays a film beside the page's own thread, but what begins it again at its end is that thread; and behind the loading
screen that one may stand still for many seconds (the engine reads the game and lays out the land on it). The film then stopped at
its end. So the table of contents of the file lists its pictures ROUNDS times over, one round after the other, while the pictures
themselves are there once: for a browser it is a film of some minutes, for the line one of some seconds.
Only for what tools/make_loading_film.sh makes: one track, no sound, every round begins with a whole picture.
"""
import struct, sys

src, out, rounds = sys.argv[1], sys.argv[2], int(sys.argv[3])
data = open(src, "rb").read()

def boxes(b):
    at = 0
    while at < len(b):
        size, kind = struct.unpack(">I4s", b[at:at + 8])
        if size < 8 or at + size > len(b):
            sys.exit(f"film_rounds.py: {src}: a box of a kind that is not expected here")
        yield kind, b[at + 8:at + size]
        at += size

def box(kind, body):
    return struct.pack(">I4s", len(body) + 8, kind) + body

top = dict(boxes(data))
start = data.index(b"mdat") + 4            # where the pictures begin in the file as it is
INSIDE = {b"moov", b"trak", b"mdia", b"minf", b"stbl", b"edts"}
was = {}

def numbers(body, per):                    # version and flags, how many, and then the rows
    n = struct.unpack(">I", body[4:8])[0]
    return [struct.unpack(f">{per}I", body[8 + k * 4 * per:8 + (k + 1) * 4 * per]) for k in range(n)]

def look(b):
    for kind, body in boxes(b):
        if kind in INSIDE:
            look(body)
        elif kind in was and kind in (b"stts", b"stco", b"tkhd"):
            sys.exit(f"film_rounds.py: {src} has more than one track")
        else:
            was[kind] = body
look(top[b"moov"])
fixed, n = struct.unpack(">II", was[b"stsz"][4:12])
sizes = [fixed] * n if fixed else [v[0] for v in (struct.unpack(">I", was[b"stsz"][12 + 4 * k:16 + 4 * k]) for k in range(n))]
runs = numbers(was[b"stsc"], 3)
chunks = [v[0] for v in numbers(was[b"stco"], 1)]
places = []                                # every picture's own place, counted from the first
for c, at in enumerate(chunks, 1):
    for _ in range([r[1] for r in runs if r[0] <= c][-1]):
        places.append(at - start)
        at += sizes[len(places) - 1]
assert len(places) == n
keys = [v[0] for v in numbers(was[b"stss"], 1)] if b"stss" in was else list(range(1, n + 1))
assert keys[0] == 1
times = numbers(was[b"stts"], 2)
assert len(times) == 1, "every picture stays equally long"

def table(rows):
    return struct.pack(">II", 0, len(rows)) + b"".join(struct.pack(f">{len(r)}I", *r) for r in rows)

def longer(body, at, much=rounds):         # the length that stands at this place, times the rounds
    v = struct.unpack(">I", body[at:at + 4])[0]
    return body[:at] + struct.pack(">I", v * much) + body[at + 4:]

def again(b, shift):
    new = b""
    for kind, body in boxes(b):
        if kind in INSIDE:
            body = again(body, shift)
        elif kind in (b"mvhd", b"mdhd", b"tkhd", b"elst") and body[0] != 0:
            sys.exit("film_rounds.py: a newer kind of header")
        elif kind in (b"mvhd", b"mdhd"):
            body = longer(body, 16)
        elif kind == b"tkhd":
            body = longer(body, 20)
        elif kind == b"elst":
            assert struct.unpack(">I", body[4:8])[0] == 1
            body = longer(body, 8)
        elif kind == b"stts":
            body = table([(times[0][0] * rounds, times[0][1])])
        elif kind == b"ctts":
            body = body[:4] + table(numbers(body, 2) * rounds)[4:]
        elif kind == b"stss":
            body = table([(k + n * r,) for r in range(rounds) for k in keys])
        elif kind == b"stsz":
            body = struct.pack(">III", 0, 0, n * rounds) + struct.pack(f">{n}I", *sizes) * rounds
        elif kind == b"stsc":
            body = table([(1, 1, 1)])
        elif kind == b"stco":
            body = table([(p + shift,) for p in places] * rounds)
        elif kind == b"udta":              # (which program made it: nobody asks)
            continue
        new += box(kind, body)
    return new

head = box(b"ftyp", top[b"ftyp"])
first = len(head) + len(box(b"moov", again(top[b"moov"], 0))) + 8
whole = head + box(b"moov", again(top[b"moov"], first)) + box(b"mdat", top[b"mdat"])
open(out, "wb").write(whole)
print(f"{out}: {len(whole)} bytes, {n} pictures, {rounds} rounds")
