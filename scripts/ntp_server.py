#!/usr/bin/env python3
"""Minimal lab SNTP server on the femto's hard-coded NTP addresses."""
import select, socket, struct, time
EPOCH = 2208988800
ADDRESSES = (
    "192.168.154.11",
    "12.230.209.5",
    "12.230.209.133",
    "12.230.208.133",
    "12.230.208.48",
)
sockets = []
for address in ADDRESSES:
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    sock.bind((address, 123))
    sockets.append(sock)
print("NTP listening on " + ", ".join(ADDRESSES), flush=True)
while True:
    readable, _, _ = select.select(sockets, [], [])
    sock = readable[0]
    data, peer = sock.recvfrom(1024)
    if len(data) < 48:
        continue
    now = time.time() + EPOCH
    stamp = struct.pack("!II", int(now), int((now % 1) * (1 << 32)))
    reply = bytearray(48)
    reply[0:4] = bytes((0x24, 2, data[2], 0xEC))
    reply[12:16] = b"LOCL"
    reply[16:24] = stamp
    reply[24:32] = data[40:48]
    reply[32:40] = stamp
    reply[40:48] = stamp
    sock.sendto(reply, peer)
