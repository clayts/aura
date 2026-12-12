{
  pkgs,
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
          # "c-sharp:format" = special;
          # "c-sharp:preprocessor" = special;
          # "c:printf" = special;
          # "c:signal-name".color = yellow;
          # "c:storage-class" = {
          #   color = orange;
          #   bold = true;
          # };
          # "c:type-keyword" = {
          #   color = orange;
          #   bold = true;
          # };
          # "css:class-selector".color = orange;
          # "css:id-selector" = {
          #   color = orange;
          #   bold = true;
          # };
          # "css:property-name".color = cyan;
          # "css:pseudo-selector" = {
          #   color = cyan;
          #   bold = true;
          # };
          # "css:selector-symbol" = {
          #   color = orange;
          #   bold = true;
          # };
          # "css:type-selector" = {
          #   color = red;
          #   bold = true;
          # };
          # "css:vendor-specific".color = yellow;
          # "diff:added-line".color = green;
          # "diff:changed-line".color = orange;
          # "diff:diff-file".color = blue;
          # "diff:location".color = purple;
          # "diff:removed-line".color = red;
          # "go:external".color = orange;
          # "go:printf" = special;
          # "json:keyname".color = cyan;
          # "nix:path" = {
          #   color = yellow;
          #   underline = true;
          # };
          # "nix:uri" = {
          #   color = yellow;
          #   underline = true;
          # };
          # "python:builtin-function".color = green;
          # "python:class-name" = {
          #   color = blue;
          #   bold = true;
          # };
          # "python:decorator".color = purple;
          # "python:format" = special;
          # "python:module-handler".color = orange;
          # "rust:attribute".color = purple;
          # "rust:lifetime" = {
          #   color = orange;
          #   bold = false;
          #   italic = false;
          # };
          # "rust:macro" = {
          #   color = green;
          #   bold = false;
          # };
          # "rust:scope".color = orange;
          # "sh:variable" = {
          #   color = cyan;
          #   bold = true;
          # };
          # "toml:non-standard-key" = {
          #   color = cyan;
          #   bold = true;
          # };
          # "toml:variable" = {
          #   color = cyan;
          #   bold = true;
          # };
          # "xml:attribute-name".color = purple;
          # "xml:attribute-value" = special;
          # "xml:element-name".color = red;
          # "xml:namespace".color = yellow;
          # "xml:processing-instruction" = special;
          # "yaml:map-key" = {
          #   color = cyan;
          #   bold = true;
          # };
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
      marksman.command = [
        "${pkgs.marksman}/bin/marksman"
        "server"
      ];
    };
  };
}
