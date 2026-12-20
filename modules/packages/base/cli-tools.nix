{ lib, pkgs, ... }:
{
  home.packages =
    with pkgs;
    [
      ncdu
      btop
      bmon
      duf
      isd
      s-tui
      vhs
      superfile
      mesa-demos
      vulkan-tools
      clinfo
      radeontop
      amdgpu_top
      nvtopPackages.amd
      glmark2
      vkmark
      stress-ng
      pciutils
      usbutils
      lm_sensors
      tlrc
    ]
    # rocm-smi is x86_64-only: ROCm publishes no aarch64 build, and evaluating
    # the package on an aarch64 host aborts with "Refusing to evaluate package
    # 'rocm-smi' ... because it is not available on the requested hostPlatform".
    # Gate on availability rather than on an architecture name, so the list
    # follows the package set instead of hardcoding a platform.
    ++ lib.optional (lib.meta.availableOn stdenv.hostPlatform rocmPackages.rocm-smi) rocmPackages.rocm-smi;
}
