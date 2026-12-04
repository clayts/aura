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
  # Craft's application ID, which names its .desktop file
  id = "io.github.clayts.Craft";
  # The GtkSourceView colour scheme that Craft shows text in
  scheme = "aura-dark";
in
{
  home.packages = [ craft ];
  xdg.mimeApps = {
    defaultApplications = lib.genAttrs [
      "application/x-shellscript"
      "text/x-shellscript"
      "application/x-sh"
      "text/x-sh"
    ] (_: "${id}.desktop");
    # Empty files, which Zed's .desktop file took as well as text
    associations.added."application/x-zerosize" = "${id}.desktop";
  };

  xdg.configFile."craft/config.json".text = builtins.toJSON {
    dark = true;
    grid = true;
    inherit scheme;
    servers = {
      nix = [
        "nixd"
        "--semantic-tokens=true"
      ];
      html = [
        "superhtml"
        "lsp"
      ];
    };
    settings = {
      nixd.nixd =
        let
          system-flake = ''(builtins.getFlake "${osConfig.programs.nh.flake}")'';
          nixos-options = "${system-flake}.nixosConfigurations.${osConfig.networking.hostName}.options";
        in
        {
          nixpkgs.expr = "import ${system-flake}.inputs.nixpkgs { }";
          formatting.command = [ "nixfmt" ];
          options = {
            nixos.expr = nixos-options;
            home-manager.expr = "${nixos-options}.home-manager.users.type.getSubOptions []";
          };
        };
      rust-analyzer.rust-analyzer.check.command = "clippy";
    };
    # How what language servers pick out looks: as in Craft's own theme, but
    # in aura's colours, as Zed had them, and only in dark, as Craft always is.
    # What this leaves alone, the scheme colours
    theme = with style.colors; {
      "namespace, toolModule".dark = orange;
      "class, enum, interface, struct, type, typeAlias, typeParameter, union, builtinType, selfTypeKeyword" =
        {
          dark = blue;
          bold = true;
        };
      "enumMember".dark = blue;
      "function, method, macro, procMacro".dark = green;
      "decorator, attribute, builtinAttribute, derive, deriveHelper".dark = purple;
      "variable, parameter, property, selfKeyword, selfParameter, clsParameter".dark = cyan;
      "const, constant, static, constParameter".dark = yellow;
      "keyword, modifier, boolean".dark = orange;
      "number".dark = red;
      "label".dark = red;
      "*.mutable".underline = true;
      "*.deprecated".strikethrough = true;
    };
    # nixd names its tokens after others: builtins are static keywords, true
    # and false static macros, variables from `with` async interfaces, and
    # lambdas' arguments (and null) regular expressions, which here look like
    # what they are. The attributes in a path are types, but not bold ones
    themes.nix = with style.colors; {
      "keyword.static".dark = green;
      "macro.static".dark = orange;
      "interface.async" = {
        dark = cyan;
        bold = false;
      };
      "regexp".dark = cyan;
      "type".bold = false;
    };
    # The colours that underline what servers find wrong: errors' and
    # warnings' are the scheme's
    underlines.information = style.colors.blue;
  };

  # Adwaita Dark, but for the colours that pick out what text is, which are
  # aura's, as Zed had them; strings, escapes and preprocessor lines, which are
  # bold in the text's own grey; and comments, which are italic. What this
  # leaves out is Adwaita Dark's, and a style it sets replaces all of Adwaita
  # Dark's, so each repeats the rest of what Adwaita Dark gives it
  xdg.dataFile."gtksourceview-5/styles/${scheme}.xml".text = with style.colors; ''
    <?xml version="1.0" encoding="UTF-8"?>
    <style-scheme id="${scheme}" name="Aura Dark" parent-scheme="Adwaita-dark" version="1.0">
      <description>Adwaita Dark, in aura's colours</description>
      <metadata>
        <property name="variant">dark</property>
        <property name="light-variant">Adwaita</property>
      </metadata>

      <style name="def:base-n-integer" foreground="${red}"/>
      <style name="def:boolean" foreground="${orange}"/>
      <style name="def:builtin" foreground="${green}"/>
      <!-- In Adwaita Dark's grey for comments -->
      <style name="def:comment" foreground="#777777" italic="true"/>
      <style name="def:constant" foreground="${yellow}"/>
      <style name="def:decimal" foreground="${red}"/>
      <style name="def:emphasis" foreground="${purple}" italic="true"/>
      <style name="def:error" underline="error" underline-color="${red}"/>
      <style name="def:floating-point" foreground="${red}"/>
      <style name="def:function" foreground="${green}"/>
      <style name="def:heading" foreground="${blue}" bold="true"/>
      <style name="def:identifier" foreground="${cyan}"/>
      <style name="def:inline-code" foreground="${green}"/>
      <style name="def:link-destination" foreground="${blue}" italic="true" underline="low"/>
      <style name="def:link-text" foreground="${blue}"/>
      <style name="def:list-marker" foreground="${red}" bold="true"/>
      <style name="def:net-address" foreground="${blue}" underline="low"/>
      <style name="def:number" foreground="${red}"/>
      <style name="def:preformatted-section" foreground="${green}"/>
      <style name="def:preprocessor" bold="true"/>
      <style name="def:special-char" bold="true"/>
      <style name="def:statement" foreground="${orange}" bold="true"/>
      <style name="def:string" bold="true"/>
      <style name="def:strong-emphasis" foreground="${orange}" bold="true"/>
      <style name="def:type" foreground="${blue}" bold="true"/>
      <style name="def:warning" underline="error" underline-color="${orange}"/>

      <style name="c-sharp:format" use-style="def:special-char"/>
      <style name="c-sharp:preprocessor" use-style="def:preprocessor"/>
      <style name="c:printf" use-style="def:special-char"/>
      <style name="c:signal-name" use-style="def:constant"/>
      <style name="c:storage-class" foreground="${orange}" bold="true"/>
      <style name="c:type-keyword" foreground="${orange}" bold="true"/>
      <style name="css:class-selector" foreground="${orange}"/>
      <style name="css:id-selector" foreground="${orange}" bold="true"/>
      <style name="css:property-name" foreground="${cyan}"/>
      <style name="css:pseudo-selector" foreground="${cyan}" bold="true"/>
      <style name="css:selector-symbol" foreground="${orange}" bold="true"/>
      <style name="css:type-selector" foreground="${red}" bold="true"/>
      <style name="css:vendor-specific" foreground="${yellow}"/>
      <style name="diff:added-line" foreground="${green}"/>
      <style name="diff:changed-line" foreground="${orange}"/>
      <style name="diff:diff-file" foreground="${blue}"/>
      <style name="diff:location" foreground="${purple}"/>
      <style name="diff:removed-line" foreground="${red}"/>
      <style name="go:external" foreground="${orange}"/>
      <style name="go:printf" use-style="def:special-char"/>
      <style name="json:keyname" foreground="${cyan}"/>
      <style name="nix:path" foreground="${yellow}" underline="single"/>
      <style name="nix:uri" foreground="${yellow}" underline="single"/>
      <style name="python:builtin-function" foreground="${green}"/>
      <style name="python:class-name" foreground="${blue}" bold="true"/>
      <style name="python:decorator" foreground="${purple}"/>
      <style name="python:format" use-style="def:special-char"/>
      <style name="python:module-handler" foreground="${orange}"/>
      <style name="rust:attribute" foreground="${purple}"/>
      <style name="rust:lifetime" foreground="${orange}" bold="false" italic="false"/>
      <style name="rust:macro" foreground="${green}" bold="false"/>
      <style name="rust:scope" foreground="${orange}"/>
      <style name="sh:variable" foreground="${cyan}" bold="true"/>
      <style name="toml:non-standard-key" foreground="${cyan}" bold="true"/>
      <style name="toml:variable" foreground="${cyan}" bold="true"/>
      <style name="xml:attribute-name" foreground="${purple}"/>
      <style name="xml:attribute-value" use-style="def:string"/>
      <style name="xml:element-name" foreground="${red}"/>
      <style name="xml:namespace" foreground="${yellow}"/>
      <style name="xml:processing-instruction" use-style="def:preprocessor"/>
      <style name="yaml:map-key" foreground="${cyan}" bold="true"/>
    </style-scheme>
  '';
}
