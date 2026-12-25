# NixOS module: working mute / mic-mute key LEDs on the HP OmniBook 5 Flip (ALC245,
# SSID 103c:8e03), following the default output and input rather than the built-in card.
{ pkgs, ... }:
{
  # Mute / mic-mute key LEDs. The kernel has no quirk for this laptop's ALC245 (SSID
  # 103c:8e03), so borrow one with the same wiring: speaker-mute LED on coef 0x0b bits 3:2
  # (0x8 on, 0x4 off), mic-mute LED on GPIO 0x04 active-low, i.e. ALC245_FIXUP_HP_X360_MUTE_LEDS.
  # 103c:8756 (HP ENVY 13-ba0xxx) is an old entry that maps to it; the sibling OmniBook 5
  # 16-ag1xxx (103c:8df4) uses it too. Drop this once 103c:8e03 lands upstream.
  boot.extraModprobeConfig = ''
    options snd_sof_intel_hda_generic hda_model=103c:8756
  '';

  # The kernel drives those LEDs from this laptop's own sound card only, so with Bluetooth
  # headphones (or HDMI) as the output, the mute key mutes them while the LED shows the
  # speakers. Take the LEDs off the kernel's audio triggers, let the user write them, and
  # have a user service light them from the mute state of the default output and input.
  #
  # The LED state lives in the codec, and the codec loses it when it runtime-suspends while
  # the platform gates the audio link: in practice with Wi-Fi off, the LEDs stay dark even
  # though their brightness reads 1. Keep this codec out of runtime suspend. That also keeps
  # its controller (0000:00:1f.3) awake, since a parent can't suspend under an active child.
  services.udev.extraRules = ''
    ACTION=="add|bind", SUBSYSTEM=="hdaudio", ATTR{vendor_id}=="0x10ec0245", ATTR{subsystem_id}=="0x103c8e03", ATTR{power/control}="on"
    ACTION=="add", SUBSYSTEM=="leds", KERNEL=="hda::mute|hda::micmute", ATTR{trigger}="none", RUN+="${pkgs.coreutils}/bin/chgrp users /sys%p/brightness", RUN+="${pkgs.coreutils}/bin/chmod g+w /sys%p/brightness"
  '';

  systemd.user.services.mute-leds = {
    description = "Mute and mic-mute LEDs follow the default output and input";
    wantedBy = [ "pipewire-pulse.service" ];
    after = [
      "pipewire-pulse.service"
      "wireplumber.service"
    ];
    partOf = [ "pipewire-pulse.service" ];
    serviceConfig = {
      Restart = "always";
      RestartSec = 2;
      ExecStart = pkgs.lib.getExe (
        pkgs.writeShellApplication {
          name = "mute-leds";
          runtimeInputs = [
            pkgs.pulseaudio
            pkgs.wireplumber
            pkgs.gnugrep
          ];
          text = builtins.readFile ./mute-leds.sh;
        }
      );
    };
  };
}
