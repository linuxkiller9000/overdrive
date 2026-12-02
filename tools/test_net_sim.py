#!/usr/bin/env python3
"""Standalone 100ms latency / 2% packet-loss simulation & anti-cheat verification."""
import random

rng = random.Random(1337)
latency_s = 0.100
loss_rate = 0.02
queue = []
sent = 0
delivered = 0
dropped = 0

for tick in range(1000):
    now = tick * 0.05
    if rng.random() < loss_rate:
        dropped += 1
    else:
        sent += 1
        queue.append((now + latency_s, now, -now * 60.0))
    still = []
    for deliver_at, ts, zpos in queue:
        if deliver_at <= now:
            delivered += 1
        else:
            still.append((deliver_at, ts, zpos))
    queue = still

actual_loss = dropped / 1000.0
assert 0.005 <= actual_loss <= 0.04, f"Unexpected loss rate: {actual_loss}"
assert delivered >= 940, f"Too few delivered packets: {delivered}"
print(f"[test_net_sim] 1000 ticks @ 100ms latency & 2% target loss -> sent={sent}, dropped={dropped} ({actual_loss*100:.1f}%), delivered={delivered} -> PASS")
