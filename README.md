# java-deploy-l2-lab

**Level: Moderate** · Linux · Java 17/21 · systemd · Bash

Hands-on L2 production-support lab: a small Java quote service (`trade-gateway`) runs under
systemd with a release layout (`releases/` + `current` symlink) and a rollback script.
Four incidents reproduce the failures L2 sees most often right after a deploy or a restart.

| # | Incident | What breaks | Key skill |
|---|----------|-------------|-----------|
| 01 | Release built for the wrong Java | `UnsupportedClassVersionError`, crash loop | class file versions, `javap`, rollback |
| 02 | Release missing a jar | Health check green, `/price` fails with `NoClassDefFoundError` | classpath, comparing releases, why shallow health checks lie |
| 03 | Manual copy holding the port | Unit fails with `BindException`, yet :8080 answers | `ss -ltnp`, process ownership, killing the right PID |
| 04 | Config pushed with wrong owner/mode | `AccessDeniedException`, `start-limit-hit` | `journalctl`, file permissions as the service user, `reset-failed` |

## Layout on the server

```
/opt/trade-gateway/
├── bin/start.sh              launcher used by systemd
├── current -> releases/v1.0  what is running
├── .previous                 target of rollback.sh
└── releases/{v1.0,v1.1,v1.2}/lib/*.jar
/etc/trade-gateway/
├── app.properties            root:tradegw 640
└── trade-gateway.env         JAVA_HOME (Java 17) and JAVA_OPTS
/etc/systemd/system/trade-gateway.service   User=tradegw, Restart=on-failure, StartLimitBurst=5
```

## Run it (Ubuntu 24.04 VM)

```bash
bash scripts/setup.sh          # JDKs, user, releases, unit; deploys v1.0
bash scripts/status.sh         # systemd state, release, runtime, port owner, endpoints
bash incidents/01_java_version.sh
# ...investigate and fix...
bash incidents/reset.sh        # back to a healthy v1.0 before the next incident
```

Tools: `scripts/status.sh`, `scripts/probe.sh`, `scripts/logs.sh [N]`, `scripts/deploy.sh <version>`, `scripts/rollback.sh`.

See [RUNBOOK.md](RUNBOOK.md) for the diagnosis and fix of each incident.
