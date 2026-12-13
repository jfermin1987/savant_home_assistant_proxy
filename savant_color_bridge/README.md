# AH Savant Color Bridge

Lets the **native Savant color wheel** (color, tunable white, brightness) control
Home Assistant `light.*` entities through the Savant HA proxy add-on.

- **Bridge version:** 1.1
- **Requires:** add-on **1.1.93+** and profile `hass_savant.xml` **4.17+**
- **Runs on:** the Savant **host** (macOS-based hosts, e.g. Pro Host / Series 3,
  user `RPM`). Linux-based Smart Hosts are not supported.

---

## Why a bridge is needed

When you move the color wheel in the Savant app on a load configured as
**Savant Smart Bulb**, the app sends a `DimmerSet` request whose color is a
**dictionary**:

```
DimmerSet  Address1 = 017;  DimmerLevel = 100;  Curve = "Infinite Color";
           bleColor = { red = 255; green = 25; blue = 0; white = 0; kelvin = 0; }
```

A third-party profile can only build its IP command from plain text arguments,
so Savant cannot put that dictionary into the profile's command. Including
`bleColor` in the command even makes Savant drop the whole request. The level
and curve still reach the proxy through the profile, but the color does not.

The Savant service engine (`svc`) does log every request in the macOS unified
log, though. The bridge is a small `launchd` agent that:

1. follows that log (`log stream`) and keeps only `DimmerSet` events for the
   Home Assistant component;
2. extracts the address, level, R/G/B/W, kelvin and curve;
3. sends them to the add-on as `acb,dimmer_set,<id>,<level>,<r>,<g>,<b>,<w>,<kelvin>,<curve>`
   over a short TCP connection on port 8080.

The add-on turns that into `light.turn_on` with `rgbw_color` / `rgb_color` or
`color_temp_kelvin`, depending on the bulb's `supported_color_modes`. The kelvin
value is clamped to the bulb's range. The level-only copy that the profile sends
for the same change is ignored.

Feedback goes the other way without the bridge: the add-on sends the bulb's
current color to Savant (`CurrentColor_<id>` / `CurrentBleColor_<id>`), so the
color wheel shows the real color.

---

## Installation on the Savant host

### 1. Get the folder and copy it to the host

The bridge is installed from the `savant_color_bridge` **folder**, not from a zip.

1. On your Mac, download the repository: on GitHub, click **Code › Download ZIP**.
   Safari unzips it automatically to `~/Downloads/savant_home_assistant_update-main/`.
   If it doesn't, double-click the zip.
2. From a terminal **on your Mac** (not on the host), copy the folder to the
   host. Replace `<HOST_IP>` with your host's IP:

```bash
scp -r ~/Downloads/savant_home_assistant_update-main/savant_color_bridge RPM@<HOST_IP>:/tmp/
```

> Run `scp` in a Mac terminal, not inside an SSH session on the host.

### 2. Install

Open a terminal on the host (`ssh RPM@<HOST_IP>`) and run:

```bash
bash /tmp/savant_color_bridge/install.sh <HOME_ASSISTANT_IP> <COMPONENT_NAME>
```

- `<HOME_ASSISTANT_IP>`: IP of the Home Assistant instance running the add-on,
  for example `192.168.1.98`.
- `<COMPONENT_NAME>`: name of the HA proxy component in Blueprint. The default
  is `HaaS`. It must match exactly, because the bridge only forwards events for
  that component.

Expected output:

```
OK: AH Savant Color Bridge running -> 192.168.1.98:8080 (component HaaS)
```

The installer:

- copies the scripts to `/Users/RPM/ah_color_bridge/`;
- creates the LaunchAgent `~/Library/LaunchAgents/com.automatichomes.savantcolor.plist`
  with `RunAtLoad` and `KeepAlive`, so the bridge starts with the host and
  restarts itself if it stops.

> Do not unzip the files directly into `/Users/RPM/ah_color_bridge/` and run
> `install.sh` from there. Unzip them to `/tmp` or any other folder.

### 3. Check that it is running

```bash
pgrep -fl ah_savant_color_bridge
cat /Users/RPM/ah_color_bridge/bridge.err   # errors only (e.g. HA unreachable)
```

### Update / change IP

Run `install.sh` again with the new files or the new IP. It replaces the
running agent.

### Uninstall

```bash
bash /Users/RPM/ah_color_bridge/uninstall.sh
```

---

## Blueprint configuration

1. Load profile **`hass_savant.xml` 4.17+** on the Home Assistant component and
   update the component if Blueprint asks.
2. In **Lighting Settings**, for each HA light that supports color:
   - **Controller:** the HA proxy component (e.g. `HaaS`).
   - **Address1:** the numeric HA ID of the light (`HAEntityID_xxx`, see the
     main README), e.g. `017`.
   - **Entity:** **`Savant Smart Bulb`**. This is the entity that makes the
     Savant app show the color wheel and tunable-white controls.
3. Keep plain dimmable lights as **Dimmer Group** and on/off loads as **Switch**.
4. **Upload** the configuration and **restart the host**.

> The profile also includes a **GE Pro** entity. For third-party loads the
> Savant app does not show color controls for it, so use **Savant Smart Bulb**.

### Test

1. In the Savant app, open the light and pick a color, then a warm white.
2. The add-on log should show:
   ```
   [:info, :ha_service_call, "light", "turn_on", "light.xxx", {brightness_pct: 100.0, rgb_color: [255, 17, 0]}]
   [:info, :ha_service_call, "light", "turn_on", "light.xxx", {brightness_pct: 100.0, color_temp_kelvin: 2700}]
   ```
3. On the host, `sclibridge readstate "<Component>.Home Assistant.CurrentBleColor_017"`
   returns the color reported by HA, in the Savant format
   `RRR,GGG,BBB,WWW,LVL,100|KKKK,LVL,100|Curve`.

---

## Troubleshooting

| Symptom | Check |
|---|---|
| Brightness works but the color never changes | The bridge is not running (`pgrep -fl ah_savant_color_bridge`) or the component name passed to `install.sh` does not match Blueprint. |
| `bridge.err` shows "could not reach" | Wrong HA IP, or the add-on is stopped. Run `install.sh` again with the right IP. |
| No color wheel in the Savant app | The load is not set to **Savant Smart Bulb**, or the host was not restarted after the upload. |
| Color changes but the wheel shows the old color | The `CurrentBleColor_<id>` feedback needs add-on 1.1.84+ and profile 4.16+. |
| See what the app actually sends | `log stream --style compact --predicate 'process == "svc" AND eventMessage CONTAINS "DimmerSet"'` on the host. |
