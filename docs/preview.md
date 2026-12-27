# Preview 2 review notes

**Development status.** This is an early, partially tested prototype. The purpose
is to decide whether to pursue a separate workspace mode. No merge is requested.

## What to look at

- [Launcher](apps.png) and [touch keyboard](keys.png) on the 1024 × 600 panel.
- [Menu patch](../menu.patch) for the OOS commit in [`base`](../base). It adds a second-tap
  confirmation and refuses entry during calibration, update or shutdown.
- [Supervisor](../supervisor) and [session](../root/usr/local/bin/session)
  handle display ownership, the application user and return to the scope.

A developer can review all of this without a device. For a host check run
`./test`. To compile the preview follow the [build steps](../README.md#first-setup).
The host action that changes the running scope UI is `./lab enable`.
It requires root SSH access. The temporary UI matches one tested OOS build
by SHA-256. A mismatch stops activation. Keep that check in place.

## New in preview 2

- A guard process returns the panel when the supervisor is killed. `./lab stop` recovers when both are gone.
- A session that does not come up, or whose launcher hangs, ends by itself.
- `start` over SSH refuses while remote clients use OOS. All entries refuse during a self-calibration.
- The smoke test passes only with its result line. Before, a hung run counted as passed.
- An interrupted deployment cleans up, so the next one works.
- `./lab remove` takes the add-on off the scope and `./lab cycle` compares the settings across switches.
- `./build-menu` derives the expected hash of the installed UI. The menu patch has context lines.

`./test-recovery` covers the refusals and the recovery on the host with stand-ins for the scope's programs.

## Preview 2 on the unit

The same DHO804 that identifies as a DHO824, 2026-12-27. The first checks ran on an image built from `43b31b24`,
with the patched UI of the commit in `base` in RAM. Those marked (base) ran on the image of the commit in `base`; the
patched UI there also held a fix of the zero line that is not in OOS yet.

| Check | Observation |
| --- | --- |
| Smoke test | Passed. The launcher and Alacritty ran on Mali-T860 (Panfrost). |
| Three switches (`./lab cycle 3`) | 37 channel, time base and trigger settings equal each time. Acquisition ran again within about a second. |
| Supervisor killed | The guard ended the session and OOS came back. |
| Xorg killed | OOS came back. |
| Launcher frozen | OOS came back after about 32 seconds. |
| Supervisor and guard killed | `./lab stop` recovered OOS. |
| SCPI client connected | `./lab start` refused. |
| `./lab enable` (base) | Accepted the installed OOS, copied the workspace and restarted the patched UI in 85 seconds. |
| Smoke test, `./lab cycle 3` (base) | Passed. 37 settings equal each time. Acquisition ran again within about a second. |
| Self-calibration running (base) | `./lab start` refused. |
| Memory used up by a program with the priority of a session (base) | The kernel ended that program at about 3.2 GB. Lab stayed up and returned to OOS. |
| Menu | Two taps through the web remote opened Lab in about 6 seconds. |
| Other OOS build installed | `./lab enable` refused. |
| `./lab remove` | No Lab files left in `/tmp`, the installed UI running. |

Not tested on the unit: a start during an update trial, a measured reference signal across a switch, long sessions, physical touch and USB devices.

## Scope of the preview 1 test

The test unit was a DHO804 identified as DHO824 in OOS. Only one physical
instrument was used. OOS was running a local build of commit
[43b31b24](https://github.com/dekajoule/oos/commit/43b31b24ad96200f8a11deba0f543985be2d39bb).

| Check | Evidence |
| --- | --- |
| Build | ARM64 release build of the patched UI. Alpine 3.23 root filesystem assembled on the host. BusyBox and Python started under QEMU. |
| Entry | Scripted taps through the running OOS interface opened Menu, System and Open Lab. One tap kept OOS running. A second tap within five seconds launched the workspace. |
| Display | Xorg reported 1024 × 600 and Glamor on Mali-T860. Alacritty reported Mali-T860 (Panfrost). |
| Input | XTEST clicks on the touch keyboard entered a command in Alacritty. A virtual BUS_USB keyboard was tested through evdev. The shell returned uid 1000. |
| Apps | All six entries opened their application windows. The SCPI text client also passed a host loopback check. |
| Return | Return to OOS and the SSH stop command were exercised. OOS resumed acquisition and answered an SCPI identification query. |

The tests did not establish measurement accuracy or continuity across a switch.
Physical touch interaction, physical USB devices, other units, memory pressure, long runs and systematic fault recovery are unverified.
The display and acquisition stop together. Save work before either transition.

## Why this remains separate

[OOS issue #206](https://github.com/dekajoule/oos/issues/206) and
[ADR 0056](https://github.com/dekajoule/oos/blob/43b31b24ad96200f8a11deba0f543985be2d39bb/docs/adr/code/0056-add-ons-run-outside-the-core-and-use-a-stable-extension-interface.md)
describe add-ons supervised by a running OOS UI. Lab stops that process during
the session. It does not implement the add-on protocol, permission model or
resource limits, and it cannot take live measurements through local OOS SCPI.

The launcher and terminal run as an unprivileged user. The host installer,
supervisor and X server need elevated privileges. A chroot and private mount
and PID namespaces do not isolate the network or form a security boundary.
Use trusted code only. The preview has no signed distribution channel.
Its SHA-256 checks detect transfer errors, and do not authenticate the publisher.

**Feedback requested.** Should this stay entirely external? If an exclusive
mode is worth pursuing, what must be guaranteed before the display changes
hands, and how should a failed return recover?
