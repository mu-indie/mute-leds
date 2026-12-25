# mute-leds

Working mute and mic-mute key LEDs on the HP OmniBook 5 Flip (Realtek ALC245, SSID `103c:8e03`).

Three problems, three fixes:

1. **The LEDs don't work at all.** The kernel has no quirk for this SSID. `module.nix` borrows
   `hda_model=103c:8756`, which maps to `ALC245_FIXUP_HP_X360_MUTE_LEDS` and has the same wiring.
   Drop it once `103c:8e03` lands upstream.
2. **They only follow the built-in speakers.** With Bluetooth or HDMI output, the mute key mutes
   that output while the LED keeps showing the speakers' state. The udev rule takes the LEDs off
   the kernel's audio triggers and makes them writable by the `users` group. `mute-leds.sh` then
   watches PipeWire (`pactl subscribe`) and sets each LED from the default sink's or source's mute
   state.
3. **They stay dark with Wi-Fi off.** The LED state is kept in the codec, which loses it when it
   runtime-suspends while the platform gates the audio link (which happens with the radio off). A
   udev rule keeps the codec, and with it the audio controller, out of runtime suspend. That costs
   a little idle power.

## Files

- `mute-leds.sh`: the watcher, which can also be run by hand
- `module.nix`: a NixOS module with the modprobe quirk, the udev rules and the user service
- `flake.nix`: exposes the module as `nixosModules.default`

## Use

```nix
# flake.nix
inputs.mute-leds.url = "github:mu-indie/mute-leds";

# a host's modules
imports = [ inputs.mute-leds.nixosModules.default ];
```
