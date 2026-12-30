# Skyshard

A one-level real-time strategy demo: gather, build, study, fight. No turns. Three races, solo or two-player co-op against the computer, on Windows and Linux.

A match lasts roughly 7 to 15 minutes. **You win by destroying every enemy headquarters, and you're out when you lose your last one.** The top-left panel tells you what to do next.

## Build it on Windows

1. Get the code: on the GitHub page choose **Code > Download ZIP** and unzip it, or run `git clone`.
2. Download **Godot 4.8 stable** for Windows, the standard version (not .NET), from [godotengine.org](https://godotengine.org/download/archive/4.8-stable/). Unzip it and start it; there is nothing to install.
3. In Godot, choose **Import**, pick `project.godot` in the Skyshard folder, and open it. The first time takes a minute while it reads the models and textures.
4. **To just play, press F5.** You can stop here.
5. To make a stand-alone `.exe`, open **Editor > Manage Export Templates** and choose **Download and Install** (about 1.35 GB, once only).
6. Open **Project > Export**, select **Windows**, click **Export Project**, turn off **Export With Debug**, and save it as `Skyshard.exe` in any folder outside the project.

The `.exe` is the whole game in one file. Windows may warn about an unknown publisher because it isn't signed: choose **More info**, then **Run anyway**.

## Play or build on Linux

Download Godot 4.8 stable for Linux, then, from this folder:

```bash
GODOT=/path/to/Godot_v4.8-stable_linux.x86_64 ./play.sh
```

`tools/export.sh` builds both the Windows and Linux games into `build/` once the export templates are installed.

## Play co-op

Both players need the **same version of the code**. One chooses **Host co-op game**, the other **Join co-op game**. If your partner leaves, the computer takes over their base.

- **Same home network:** the host's game shows up in the list. If it doesn't, type the address shown in the host's lobby. When Windows asks about the network, allow **private networks**.
- **Over the internet:** the list only finds games on your own network, so the partner types an address. Either both install a private network app such as Tailscale and use the host's address in it, or the host forwards **UDP port 24555** on their router and gives out their public address. This hasn't been tested yet.

The game uses UDP 24555; finding games on the network uses UDP 24556.

## The three races

| | Strong | Weak |
|---|---|---|
| **Meridian Concord** (machines) | Longest range; digs in when standing still; repairs | Slowest; loses its bonus when caught moving |
| **Verdant Brood** (living swarm) | Fastest, most numerous, heals by itself | Thin skin, short reach; splash and light weapons shred it |
| **Auric Choir** (light) | Strongest units one for one; shields recharge | Expensive and slow to field; Concord rounds disrupt it |

Each has a worker, two front-line units, a heavy and a flyer. Flyers also help nearby friends, including your partner's units.

## Resources and studying

- **Crystal**: mined by workers. Pays for everything.
- **Essence**: build an extractor on a green vent, then send 3 workers.
- **Knowledge**: build the academy and right-click it with workers. They become scholars (up to 5) and produce Knowledge, which pays for studies. Holding the Skyshard in the centre adds more.
- **Era II** opens the foundry, heavy units and flyers. **Era III** opens each race's last study, which covers its weakness.

## Controls

| | |
|---|---|
| Select | drag, click, double-click for all of that type |
| Move, attack, gather, help build, study | right-click |
| Queue orders | hold Shift |
| Buttons, bottom right | the letter shown on each (Q W E R T / A S D F G / Z X C V B) |
| Camera | arrows or screen edge, middle-drag, wheel |
| **Board view** | Tab, or zoom all the way out |
| Groups | Ctrl+1 to set, 1 to select, twice to jump |
| Idle worker / whole army | F1 / F2 |
| Jump to last alert / home | Space / Home |
| Ping your partner / chat | Alt+click / Enter |
| Menu | Esc or F10 |

If it's slow, lower **Graphics** in the settings.

## License

[MIT](LICENSE): use, change and share it freely, as long as the license text stays with it.
