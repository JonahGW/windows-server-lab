# RCA-03 - Fresh Windows 11 evaluation shows "Windows License is expired"

| | |
|---|---|
| **Environment** | `WIN11-C01`, Windows 11 Enterprise Evaluation 26H2 (build 26300.9457), on an internal switch with no internet |
| **Detected** | Watermark on the desktop right after installation |
| **Impact** | Risk that the VM would shut down periodically (not observed); the join was held back until it was fixed |
| **Status** | Fixed; underlying reason partly unexplained |

## Symptom
Watermark: *Windows License is expired*.
![Watermark](img/rca3-licence-watermark.png)

## Investigation
- `Get-Date` was correct (30 December 2026), so a wrong clock was ruled out.
- `slmgr /dlv`: edition `EnterpriseEval`, channel `TIMEBASED_EVAL`, **License Status: Notification, reason `0xC004F009` (grace time expired)**, rearm count 2.
- `slmgr /rearm` and a restart: the rearm count fell to 1, the status did **not** change. (One of the two rearms was spent for nothing.)

## Hypothesis and fix
The evaluation edition has to **activate online once**, and the lab network has no internet. I added a temporary second NIC on the Default Switch and ran `slmgr /ato`: *Product activated successfully*. Then I removed the extra NIC and restarted.
- `slmgr /xpr`: *Timebased activation will expire 30/03/2027*.
- `slmgr /dlv`: **Licensed**, 129,588 minutes (90 days).
![After activation](img/rca3-after-activation.png)

## Root cause
Supported but **not proven**: the licence needed its first online activation. I did not find why the first state already read "grace time expired".

## Prevention
- Give an evaluation client a short internet connection for activation, then remove it before domain work (a second NIC with its own DNS breaks domain joins and was the cause of [RCA-01](RCA-01-dc-advertised-unreachable-address.md)).
- Check `slmgr /dlv` and `/xpr` right after installing; do not spend `/rearm` before the first activation attempt.
- Note the end date: the client expires on 30/03/2027.

## Evidence
Lesson 25 of the learning log; the `slmgr` outputs were pasted as text and are quoted there.
