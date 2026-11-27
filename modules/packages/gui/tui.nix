# GUI-adjacent TUI apps
{
  config,
  pkgs,
  pkgs-unstable,
  ...
}:
{
  home.packages = with pkgs; [
    spotatui
    pkgs-unstable.tg
    pkgs-unstable.iamb
  ];
}
