{
  description = "Working mute / mic-mute LEDs on the HP OmniBook 5 Flip (ALC245, 103c:8e03)";

  outputs = _: {
    nixosModules.default = ./module.nix;
  };
}
