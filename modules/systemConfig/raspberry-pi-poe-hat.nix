{ ... }:

# Raspberry Pi PoE HAT fan control.
#
# Imported explicitly by a host that has the HAT and imports nixos-hardware's
# raspberry-pi profile. It is not gated on a mySystem option: the option would
# have to be declared in the shared options module, and any host reading it
# would still pull in hardware.raspberry-pi.configtxt, which does not exist
# outside the Pi profile. Importing the file is the gate.

{
  # The stock rpi-poe overlay drives the HAT's fan from the PoE HAT's own
  # temperature sensor. board-type=0x11 selects the PoE HAT variant, which is
  # what the firmware needs to pick the right sensor and fan curve.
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
