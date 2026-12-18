# RUNBOOK — trade-gateway

First five minutes, for any alert:

```bash
bash scripts/status.sh                  # is it running? which release? who owns :8080?
bash scripts/logs.sh 40                 # what did the JVM and systemd say?
systemctl status trade-gateway --no-pager
```

Ask: **what changed?** A release, a config push, a restart, a manual action.

---

## INC-01 — Release built for the wrong Java (v1.1)

**Symptom:** unit restarts until systemd gives up; `/health` connection refused.

**Evidence**
```
java.lang.UnsupportedClassVersionError: com/tradegw/Gateway has been compiled by a more
recent version of the Java Runtime (class file version 65.0), this version of the Java
Runtime only recognizes class file versions up to 61.0
```
```bash
javap -v -cp /opt/trade-gateway/current/lib/trade-gateway.jar com.tradegw.Gateway | grep major
#   major version: 65   -> Java 21   (61 = Java 17)
grep JAVA_HOME /etc/trade-gateway/trade-gateway.env    # production runtime is Java 17
```
Class file versions: 52 = Java 8, 55 = 11, 61 = 17, 65 = 21.

**Measured in the lab:** deploy at 19:03:13; 5 failed starts ~3 s apart; `start-limit-hit` at 19:03:29
(16 s from deploy to systemd giving up). `javap`: v1.1 = 65, v1.0 = 61. Collect this evidence
*before* rolling back: after the rollback the broken state is gone.

**Fix:** `bash scripts/rollback.sh` to v1.0. Do not switch production to Java 21 to "make it
work": that is a runtime change and needs its own change ticket and testing.

**Ask the dev team:** rebuild with `javac --release 17` (Maven: `<maven.compiler.release>17`).
"Works on my laptop" because the laptop runs Java 21.

---

## INC-02 — Release missing a jar (v1.2)

**Symptom:** `/health` 200, `/price` 500. Monitoring says UP.

**Evidence**
```
ERROR GET /price?sym=GS failed: java.lang.NoClassDefFoundError: com/tradegw/pricing/PriceEngine
```
```bash
ls /opt/trade-gateway/releases/v1.0/lib /opt/trade-gateway/releases/v1.2/lib
#   v1.2 has no pricing-lib.jar
unzip -l /opt/trade-gateway/releases/v1.0/lib/pricing-lib.jar | grep PriceEngine
```

**Why the health check missed it:** the JVM loads classes lazily. `/health` never touches
`PriceEngine`, so the JVM starts fine; the class is looked up only on the first `/price` call.

**Fix:** `bash scripts/rollback.sh`. Do not copy the jar into the release by hand: the
fixed package must come from the pipeline.

**Ask:** add the dependency to the package, and make the post-deploy check call a real
business endpoint (`/price?sym=GS`), not only `/health`.

`NoClassDefFoundError` vs `ClassNotFoundException`: the first means the class was there at
compile time and is missing at run time (packaging/classpath). The log shows it as
`NoClassDefFoundError ... Caused by: java.lang.ClassNotFoundException: com.tradegw.pricing.PriceEngine`:
the JVM looked the class up on the classpath and did not find it. `ClassNotFoundException` on its
own is what code gets when it asks for a class by name (`Class.forName`). In practice both usually
mean "a jar is missing".

**Measured in the lab:** v1.2 started at 19:07:26 with no errors; the first error came at 19:07:29,
on the first `/price` call. `lib/` in v1.0: `pricing-lib.jar` + `trade-gateway.jar`; in v1.2 only
`trade-gateway.jar`.

---

## INC-03 — Manual copy holding the port

**Symptom:** unit `failed`, but :8080 answers. `/health` shows `"env":"DEV"` and version
`v1.0-manual-test`; prices are wider (spread 50 bps instead of 10).

**Evidence**
```
ERROR Cannot bind port 8080: java.net.BindException: Address already in use
```
```bash
sudo ss -ltnp 'sport = :8080'       # PID of the process on the port
ps -o pid,user,lstart,cmd -p <PID>  # user ubuntu, not tradegw; -Dconfig=/tmp/gw-dev.properties
```

**Measured in the lab:**

| | Expected | Seen |
|---|---|---|
| systemd | active, real MainPID | `failed`, `MainPID=0`, `NRestarts=5` |
| :8080 owner | systemd's MainPID | java pid not known to systemd, user `ubuntu`, Java 21 |
| `/health` | v1.0, PROD, 17 | `v1.0-manual-test`, `DEV`, 21 |
| GS bid/ask | 742.48 / 743.22 | 740.99 / 744.71 |

`ps` truncates long command lines to the terminal width; use `ps -ww -o pid,user,cmd -p <PID>`
or `tr '\0' ' ' < /proc/<PID>/cmdline` to see the full `-Dconfig=/tmp/gw-dev.properties`.

**Fix:** confirm the PID is the manual copy (user, start time, `-Dapp.version=v1.0-manual-test`),
then `kill <PID>` (SIGTERM first), then `sudo systemctl reset-failed trade-gateway && sudo systemctl start trade-gateway`.
Verify `/health` shows `"env":"PROD"`.

**Ask:** who started it and why. Nobody runs copies on production hosts by hand; use a test
environment. A green health check proves *something* answers, not that it is *our* process.

---

## INC-04 — Config pushed with wrong owner/mode

**Symptom:** service down; `systemctl restart` answers "Start request repeated too quickly".

**Evidence**
```
ERROR Cannot read config /etc/trade-gateway/app.properties: java.nio.file.AccessDeniedException: ...
trade-gateway.service: Start request repeated too quickly.
trade-gateway.service: Failed with result 'start-limit-hit'.
```
```bash
ls -l /etc/trade-gateway/            # -rw------- root root app.properties
sudo -u tradegw cat /etc/trade-gateway/app.properties   # Permission denied: test as the service user
```

**Fix:**
```bash
sudo chown root:tradegw /etc/trade-gateway/app.properties
sudo chmod 640 /etc/trade-gateway/app.properties
sudo systemctl reset-failed trade-gateway    # clears the start-limit counter
sudo systemctl start trade-gateway
```

**Measured in the lab:** systemd logs `status=2/INVALIDARGUMENT`. That is only systemd's label
for exit code 2 (the code the app chose for "cannot read config"); the real cause is the Java
line above it. A manual `systemctl restart` after the 60 s window is accepted, runs once and fails
the same way ("Job ... failed because the control process exited with error code"): restarting
never fixes a permission problem.

**Ask:** fix the ownership in the config-management template, or the next push breaks it again.

`start-limit-hit`: with `StartLimitBurst=5` and `StartLimitIntervalSec=60`, systemd stops
restarting after 5 starts in 60 s. Restarting again does not help until the cause is fixed
and the counter is cleared with `reset-failed`.
