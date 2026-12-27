# OOS Lab · Preview 2

> **Development preview.** This project is under active development and has only
> been partially tested on one scope. It is an early experiment for future work.
> No production use or upstream adoption is implied.

**Should a scope let an operator temporarily leave acquisition to use local tools?**
This preview explores that question. A scope owner can review the two screenshots
and the [test notes](docs/preview.md) without installing anything.

**OOS Lab is an optional add-on.** It is never part of an OOS image or update. You
install it separately, when you want it, and `./lab remove` takes it off again.
OOS runs the same with or without it.

A touch workspace for the DHO800 series running the OOS revision named in
[`base`](base). Alpine 3.23 ARM64 runs from RAM on the existing kernel. The menu
patch targets that specific OOS build. No firmware, boot partition or
calibration changes are required.

## Open Lab on the scope

1. Tap **Menu** at the bottom left of the scope screen.
2. In the bottom row tap **System**, then **Open Lab** below **Quick key**.
3. Tap **Open Lab** again within five seconds to confirm.
4. Save your work and tap **Return to OOS** to resume measurements.

**Acquisition, web control and the scope's SCPI service pause while Lab runs.**
Save traces before switching. Avoid switching during updates or calibration.
The menu remains available after returning to OOS. A power cycle clears RAM.
Run `./lab enable` from the host after each boot to put the button back.

![OOS Lab launcher](docs/apps.png)

## First setup

Use Bash, GNU tar, Docker, Python 3, patch, Rust with the OOS toolchain
and SSH with an already verified host key. Set `OOS_HOST` and `OOS_KEY`
in the environment or an untracked `local.env`. The client connects as root.
Use an OOS source checkout at the commit in `base`, the one your scope's image was
built from.

```sh
./build
./build-menu /path/to/oos
./test
./lab enable
```

The first two commands create `out/lab.tar.gz`, `out/oos-ui` and
`out/base.sha256`. Keep them for the next boot. For an image you did not build
yourself, set `OOS_UI_SHA256` to the hash of `/bin/oos-ui` on the scope when you
run `./build-menu`, and make sure that image is built from the commit in `base`. The build uses Alpine's signed ARM64 package indexes
and records resolved versions in `out/manifest.txt`. QEMU checks BusyBox and
Python during the build. Cross-installation skips package scripts. Additional
packages may need runtime setup.

The host checks the SHA-256 of the installed OOS UI against `out/base.sha256`,
verifies the transferred binary and restarts the scope UI using the
`OOS_UI` override in `oos-ui-loop`. The patched executable lives under
`/tmp/oos-lab`. To switch back to the original executable during the same
boot, return to OOS and run `./lab disable`. `./lab remove` also deletes the
workspace from RAM.

After an OOS update, put the new commit into `base`, check that `menu.patch` still
applies and run `./build-menu` again. Until then `./lab enable` refuses the scope.

## Controls

**Apps** brings back the launcher. **Switch** cycles through windows.
**Close app** closes the current client. **Return to OOS** ends the session
and closes all remaining clients.

![Alacritty and touch keyboard](docs/keys.png)

Connect a USB keyboard or mouse **before entering Lab**. Re-enter Lab to
detect newly attached devices. Without a USB keyboard, the touch keyboard
opens automatically for Terminal, Python, Calculator and SCPI TCP. Toggle it
with **Keyboard**. The terminal resizes to keep the cursor visible. Shift,
Ctrl, Alt and Fn apply to the next key. Fn selects F1–F12 on the number row.
The layout is US English. USB keyboard input was tested with a virtual
Linux evdev keyboard reporting BUS_USB. Physical USB and finger input still
need manual confirmation. The panel's FocalTech touchscreen uses evdev.

The terminal uses Alacritty on Xorg with Glamor and Panfrost. The smoke
test checks the actual Alacritty renderer and both window heights. SCPI TCP
is a text client for external devices. Enter a host and optional port
(default 5025). Queries read one LF-terminated line. Blank input exits.

## Host commands

| Command | Effect |
|---|---|
| `./lab enable` | Deploy if needed and enable the panel menu for this boot |
| `./lab disable` | Restore the original UI after leaving Lab |
| `./lab start` | Enter Lab over SSH. Refused while remote clients use OOS |
| `./lab start force` | Enter although remote clients are connected |
| `./lab stop` | Request exit, recover a dead session, check that OOS is running |
| `./lab cycle 3` | Switch to Lab and back three times and compare the OOS settings |
| `./lab remove` | Disable Lab and delete it from the scope |
| `./lab deploy` | Stage a new RAM environment from the host |
| `./lab usb` | Stage from /mnt/usb/lab.tar.gz and verify against the local archive |
| `./lab sync` | Update the launcher and scripts while Lab is stopped |
| `./lab check` | Check dependencies without interrupting acquisition |
| `./lab smoke` | Pause OOS, test the terminal and keyboard, then restore OOS |
| `./lab add py3-numpy` | Install signed Alpine packages while Lab is stopped |
| `./lab save` | Export /home/lab to out/home-*.tar.gz on the host |
| `./lab status` | Read session and Xorg logs |

## The way back to OOS

Lab refuses to start during a self-calibration, while an OOS update is on trial and,
over SSH, while a client is connected to SCPI, HiSLIP, VXI-11 or the web page.
An entry from the panel has been confirmed by the operator, so clients do not
block it.

These cases return the panel to OOS without a power cycle:

- Lab does not come up within 30 seconds.
- The launcher or Xorg ends, or the launcher stops responding for about 30 seconds.
- The supervisor is killed. A separate guard process ends the session and restarts OOS.
- The supervisor and the guard are both gone. `./lab stop` does the same from the host.

When memory runs out, the kernel ends Lab programs before the supervisor and the guard.
`./test-recovery` plays the refusals and the two killed cases on the host.

## Runtime boundaries

The supervisor runs Xorg as root and the applications as user `lab`.
The session has private mounts and a PID namespace. It shares networking
with OOS. Run trusted applications only. Save files before power-off.
Runtime package changes are temporary. Edit `packages` and rebuild to change
the next deployment. USB storage deployment has not been tested on this
unit. The tested kernel lacks USB serial and CDC ACM drivers.


## Licence

OOS Lab source is licensed under GPL-2.0-or-later. See [LICENSE](LICENSE).
The menu patch targets [OOS](https://github.com/dekajoule/oos/tree/43b31b24ad96200f8a11deba0f543985be2d39bb)
under the same licence. Alpine and the other packages fetched during the build
retain their respective licences. This source preview contains no firmware
image, root filesystem, bundled third-party executable or device data.
