"""A poor Wi-Fi link for testing LAN friendlies on one computer: passes UDP on between a joining copy and the host.

python tools/lan_wifi.py [delay ms, one way] [jitter ms] [loss, 0 to 1] [seconds] [port to join] [host's port]
Then one copy with --lan-auto=host (and --lan-port=, for several at once) and the other with --lan-auto=join:127.0.0.1:24690.
Now and then the whole link stops for 60 to 120 ms, as Wi-Fi does when it saves power or looks for other networks.
"""
import heapq, random, select, socket, sys, time

delay, jitter, loss, seconds, join_port, host_port = (float(x) for x in (sys.argv[1:] + ["6", "10", "0.02", "600", "24690", "24680"][len(sys.argv) - 1:])[:6])
rnd = random.Random(1)
front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
front.bind(("127.0.0.1", int(join_port)))
back = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
back.bind(("127.0.0.1", 0))
if hasattr(socket, "SIO_UDP_CONNRESET"):
    for s in (front, back):
        s.ioctl(socket.SIO_UDP_CONNRESET, False)
client, queue, n = None, [], 0
end, stopped = time.perf_counter() + seconds, 0.0
next_stop = time.perf_counter() + 3
while time.perf_counter() < end:
    now = time.perf_counter()
    if now > next_stop:
        stopped = now + rnd.uniform(0.06, 0.12)
        next_stop = now + rnd.uniform(3, 8)
    while queue and queue[0][0] <= now:
        _, _, out, data, to = heapq.heappop(queue)
        out.sendto(data, to)
    ready, _, _ = select.select([front, back], [], [], 0.001)
    for s in ready:
        try:
            data, frm = s.recvfrom(65536)
        except OSError:
            continue
        if s is front:
            client = frm
        if rnd.random() < loss or client is None:
            continue
        n += 1
        at = max(now, stopped) + (delay + rnd.expovariate(1.0 / max(jitter / 3, 0.01))) / 1000.0
        heapq.heappush(queue, (at, n, back if s is front else front, data, ("127.0.0.1", int(host_port)) if s is front else client))
