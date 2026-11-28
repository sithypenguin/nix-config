{
  pkgs,
  pkgs-unstable,
  ...
}:
{
  home.packages =
    with pkgs;
    [
      git
      bat
      zellij
      fastfetch
      kitty
      zsh
      ripgrep
      neovim
    ]
    ++ [
      pkgs-unstable.ghostty
    ];
}
