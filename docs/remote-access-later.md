# Remote access (when you want it)

The current setup is LAN-only: photos taken away from home queue on the phone
and upload when you're back on your Wi-Fi. If you decide you want instant sync
and browsing from anywhere, add **Tailscale** — a free WireGuard-based mesh VPN.

Why this and not port forwarding:

- **Nothing is exposed to the internet.** Your server stays invisible; only
  devices logged into *your* Tailscale account can reach it.
- No domain, no TLS certificates, no reverse proxy, no router changes.
- Traffic is end-to-end encrypted phone ↔ server.

## Setup (~15 minutes)

1. Create a free account at https://tailscale.com (up to 100 devices free).
2. On the server:

   ```bash
   curl -fsSL https://tailscale.com/install.sh | sh
   sudo tailscale up
   ```

3. Install the Tailscale app on your phone and log into the same account.
4. In the Immich app, change the server endpoint to the server's Tailscale IP
   (a `100.x.y.z` address, shown by `tailscale status`) — or enable MagicDNS
   and use its stable name, e.g. `http://myserver:2283`.
5. Turn on Tailscale's **VPN on demand / always-on** option on the phone so
   backup works without thinking about it.

The Immich app takes a single URL, so use the Tailscale address everywhere —
it works both at home and away (at home, traffic still flows over the LAN
directly; Tailscale routes peer-to-peer when possible).

## Do NOT do this instead

**Don't port-forward 2283 on your router.** That puts an unauthenticated-until-
login web service directly on the public internet, where it will be scanned
within minutes and you become responsible for zero-day response times. If you
someday need truly public sharing links (for people who won't install
anything), that's a separate project: a reverse proxy (Caddy) + your own
domain + HTTPS, and ideally only the share routes exposed. Ask for it when you
need it.
