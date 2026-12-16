{
  pkgs,
  lib,
  inputs,
  osConfig,
  style,
  ...
}:
let
  craft = inputs.craft.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  home.packages = [ craft ];

  xdg.configFile."craft/config.toml".source = (pkgs.formats.toml { }).generate "craft-config.toml" {
    editor.wrap_lines = true;
    theme = with style.colors; {
      style = "dark";
      # Adwaita Dark, but for the colours that pick out what text is, which are
      # aura's, as Zed had them; strings, escapes and preprocessor lines, which
      # are bold in the text's own grey; and comments, which are italic
      syntax =
        let
          special = {
            color = grey5;
            bold = true;
          };
        in
        {
          base-n-integer.color = red;
          boolean.color = orange;
          builtin.color = green;
          comment = {
            color = grey3;
            italic = true;
          };
          constant.color = yellow;
          decimal.color = red;
          emphasis = {
            color = purple;
            italic = true;
          };
          floating-point.color = red;
          function.color = green;
          heading = {
            color = blue;
            bold = true;
          };
          identifier.color = cyan;
          inline-code.color = green;
          link-destination = {
            color = blue;
            italic = true;
          };
          link-text.color = blue;
          list-marker = {
            color = red;
            bold = true;
          };
          net-address.color = blue;
          number.color = red;
          preformatted-section.color = green;
          preprocessor = special;
          special-char = special;
          statement = {
            color = orange;
            bold = true;
          };
          string = special;
          strong-emphasis = {
            color = orange;
            bold = true;
          };
          type = {
            color = blue;
            bold = true;
          };
        };
      tokens = {
        "namespace, toolModule".color = orange;
        "class, enum, interface, struct, type, typeAlias, typeParameter, union, builtinType, selfTypeKeyword" =
          {
            color = blue;
            bold = true;
          };
        "enumMember".color = blue;
        "function, method, macro, procMacro".color = green;
        "decorator, attribute, builtinAttribute, derive, deriveHelper".color = purple;
        "variable, parameter, property, selfKeyword, selfParameter, clsParameter".color = cyan;
        "const, constant, static, constParameter".color = yellow;
        "keyword, modifier, boolean".color = orange;
        "number".color = red;
        "label".color = red;
        "*.mutable".underline = true;
        "*.deprecated".strikethrough = true;
      };
      colors.underlines = {
        information = blue;
        hint = grey4;
      };
    };
    languages.nix.tokens = with style.colors; {
      "keyword.static".color = green;
      "macro.static".color = orange;
      "interface.async" = {
        color = cyan;
        bold = false;
      };
      "regexp".color = cyan;
      "type".bold = false;
    };
    servers = {
      nixd.settings.nixd =
        let
          system-flake = ''(builtins.getFlake "${osConfig.programs.nh.flake}")'';
          nixos-options = "${system-flake}.nixosConfigurations.${osConfig.networking.hostName}.options";
        in
        {
          nixpkgs.expr = "import ${system-flake}.inputs.nixpkgs { }";
          options = {
            nixos.expr = nixos-options;
            home-manager.expr = "${nixos-options}.home-manager.users.type.getSubOptions []";
          };
        };
      rust-analyzer.settings.rust-analyzer.check.command = "clippy";
      marksman.command.executable = lib.getExe pkgs.marksman;
    };
  };
}
