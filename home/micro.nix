{ pkgs, style, ... }:
{
  xdg.desktopEntries."micro" = {
    name = "Micro";
    noDisplay = true;
  };
  programs.micro = {
    enable = true;
    package = pkgs.micro-with-wl-clipboard;
    settings = {
      colorscheme = "custom";
      mkparents = true;
      wordwrap = true;
      softwrap = true;
      clipboard = "external";
      ruler = false;
    };
  };
  # Craft's colours: Adwaita Dark, with aura's colours for what text is, as
  # home/craft.nix gives them. Micro's groups are coarser than Craft's, so each
  # takes the colour of what it most often marks in micro's own syntax files
  xdg.configFile."micro/colorschemes/custom.micro".text =
    with style.colors;
    let
      inherit (style) mix;
      # Adwaita's own colours, where Craft keeps them
      current-line = "#242428";
      selection = mix 0.25 "#3584e4" grey0;
      search-match = mix 0.5 yellow grey0;
      line-number = mix 0.75 grey3 grey0;
      draw-spaces = mix 0.5 grey3 grey2;
      string = "bold ${grey5}";
    in
    ''
      color-link default "${grey5},${grey0}"
      color-link comment "italic ${grey3}"
      color-link identifier "${cyan}"
      color-link identifier.class "bold ${blue}"
      color-link identifier.macro "${green}"
      color-link identifier.var "${cyan}"
      color-link constant "${yellow}"
      color-link constant.bool "${orange}"
      color-link constant.number "${red}"
      color-link constant.string "${string}"
      color-link constant.string.char "${string}"
      color-link constant.specialChar "${string}"
      color-link constant.string.url "${blue}"
      color-link statement "bold ${orange}"
      color-link special "bold ${orange}"
      color-link symbol "${grey5}"
      color-link symbol.tag "${red}"
      color-link preproc "${string}"
      color-link preproc.shebang "bold ${grey4}"
      color-link type "bold ${blue}"
      color-link type.keyword "bold ${orange}"
      color-link type.extended "default"
      color-link underlined "italic ${blue}"
      color-link error "bold ${red}"
      color-link todo "bold ${grey2},${yellow}"

      color-link special.heading "bold ${blue}"
      color-link identifier.list "bold ${red}"
      color-link type.emphasis "italic ${purple}"
      color-link type.strong "bold ${orange}"
      color-link constant.link "${blue}"
      color-link underlined.url "italic ${blue}"
      color-link special.code "${green}"

      color-link selection "${grey5},${selection}"
      color-link hlsearch "${grey0},${search-match}"
      color-link match-brace "bold ${grey7},${grey2}"
      color-link cursor-line "${current-line}"
      color-link color-column "${current-line}"
      color-link line-number "${line-number},${grey0}"
      color-link current-line-number "${grey3},${current-line}"
      color-link indent-char "${draw-spaces}"
      color-link tab-error "${red}"
      color-link trailingws "${red}"
      color-link statusline "${grey5},${grey2}"
      color-link statusline.inactive "${grey4},${grey1}"
      color-link statusline.suggestions "${grey5},${grey2}"
      color-link tabbar "${grey4},${grey1}"
      color-link tabbar.active "${grey7},${grey2}"
      color-link divider "${grey2},${grey2}"
      color-link scrollbar "${grey3}"
      color-link message "${grey5}"
      color-link error-message "bold ${red}"
      color-link diff-added "${green}"
      color-link diff-modified "${orange}"
      color-link diff-deleted "${red}"
      color-link gutter-info "${blue}"
      color-link gutter-warning "${yellow}"
      color-link gutter-error "${red}"
    '';
  # Micro's Markdown, but marking each part as Craft does, in groups of its own
  xdg.configFile."micro/syntax/markdown.yaml".text = ''
    filetype: markdown

    detect:
        filename: "\\.(livemd|md|mkd|mkdn|markdown)$"

    rules:
        - preproc.shebang: "^[[:space:]]*>"
        - type.emphasis: "(^|[[:space:]])(_[^ ][^_]*_|\\*[^ ][^*]*\\*)"
        - type.strong: "(^|[[:space:]])(__[^ ][^_]*__|\\*\\*[^ ][^*]*\\*\\*)"
        - special.heading: "^#{1,6}.*"
        - identifier.list: "^[[:space:]]*([\\*+-]|[0-9]+\\.) "
        - constant.link: "\\[([^][]|\\[[^]]*\\])*\\]"
        - underlined.url: "\\]\\([^)]+\\)"
        - underlined.url: "https?://[^ )>]+"
        - constant.specialChar: "\\\\[[:punct:]]"
        - special.code:
            start: "^[[:space:]]*```"
            end: "^[[:space:]]*```"
            rules: []
        - special.code:
            start: "`"
            end: "`"
            rules: []
  '';
  xdg.configFile."micro/bindings.json".text = builtins.toJSON { "Alt-/" = "lua:comment.comment"; };
}
