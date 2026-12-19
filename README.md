# OrchidTip

## Setup

```bash
make install
```

## Foreground run

```bash
make run
```

Open [http://127.0.0.1:8080](http://127.0.0.1:8080). Stop with `Ctrl+C`.

## Always-on service

```bash
make service-install
```

Open [http://orchid.sanctuary.local](http://orchid.sanctuary.local).

## Service commands

```bash
make status
make start
make stop
make restart
make deploy
make uninstall
```

Logs: `data/logs/web.log`, `data/logs/mdns.log`, `data/logs/lan-proxy.log`.

If the LAN IP changes, run `make restart`.