{ ... }:

# Fan control for the OFFICIAL Raspberry Pi PoE HAT / PoE+ HAT.
#
# Not imported by nix-pi-dev: that board carries a Waveshare PoE HAT (C), which
# has no I2C fan controller. The rpi-poe overlay binds raspberrypi,poe-core at
# i2c0 address 0x51 — the official HAT's fan controller — so on the Waveshare
# board the device never probes and the overlay is a no-op. Its fan is driven by
# an EN/DIS jumper instead: EN runs it from power-up, DIS leaves it off.
#
# Import this file from a host that has the official HAT and imports
# nixos-hardware's raspberry-pi profile. It is not gated on a mySystem option:
# the option would have to be declared in the shared options module, and any
# host reading it would still pull in hardware.raspberry-pi.configtxt, which
# does not exist outside the Pi profile. Importing the file is the gate.

{
  # The stock rpi-poe overlay drives the HAT's fan from the PoE HAT's own
  # temperature sensor over I2C. `board-type=0x11` is a board filter, not a HAT
  # selector: bits 4-11 of the new-style revision code are the board type, and
  # 0x11 = 17 = Pi 4 Model B, so the overlay only applies on a Pi 4.
  #
  # These are the overlay's own defaults, written out so the curve is visible
  # and adjustable here rather than implied by the firmware.
  hardware.raspberry-pi.configtxt.deviceTreeOverlays."board-type=0x11" = [
    {
      rpi-poe = {
        poe_fan_temp0 = 40000;
        poe_fan_temp0_hyst = 2000;
        poe_fan_temp1 = 45000;
        poe_fan_temp1_hyst = 2000;
        poe_fan_temp2 = 50000;
        poe_fan_temp2_hyst = 2000;
        poe_fan_temp3 = 55000;
        poe_fan_temp3_hyst = 5000;
      };
    }
  ];
}
