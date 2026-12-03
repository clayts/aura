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
  # Craft's application ID, by which GNOME matches its windows to this .desktop file
  id = "io.github.clayts.Craft";
in
{
  home.packages = [ craft ];
  # Craft has no .desktop file of its own; this one takes the files Zed's did
  xdg.desktopEntries.${id} = {
    name = "Craft";
    genericName = "Text Editor";
    comment = craft.meta.description;
    exec = "craft %U";
    icon = "accessories-text-editor";
    categories = [
      "Utility"
      "TextEditor"
      "Development"
      "IDE"
    ];
    mimeType = [
      "text/plain"
      "application/x-zerosize"
    ];
    startupNotify = true;
  };
  xdg.mimeApps.defaultApplications = lib.genAttrs [
    "application/x-shellscript"
    "text/x-shellscript"
    "application/x-sh"
    "text/x-sh"
  ] (_: "${id}.desktop");

  xdg.configFile."craft/config.json".text = builtins.toJSON {
    dark = true;
    grid = true;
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
    # How what language servers pick out looks, in place of Craft's own theme;
    # only in dark, as Craft always is
    theme = with style.colors; {
      "namespace, toolModule".dark = orange;
      "class, enum, interface, struct, type, typeAlias, typeParameter, union, builtinType, selfTypeKeyword, enumMember".dark =
        blue;
      "function, method, macro, procMacro".dark = green;
      "decorator, attribute, builtinAttribute, derive, deriveHelper".dark = purple;
      "variable, parameter, property, selfKeyword, selfParameter, clsParameter".dark = cyan;
      "const, constant, static, constParameter".dark = yellow;
      "keyword, modifier, boolean".dark = orange;
      "number".dark = red;
      "string, character".dark = grey7;
      "escapeSequence, formatSpecifier".dark = grey4;
      "label".dark = red;
      "comment" = {
        dark = grey3;
        italic = true;
      };
      "comment.documentation".dark = grey4;
      # nixd names its tokens after others: builtins are keywords, true and
      # false macros, variables from `with` interfaces, and lambdas' arguments
      # (and null) regular expressions, which its modifiers or other servers'
      # lack of them single out. Its attribute names are methods, though, and
      # the attributes in a path types, styled as any server's are
      "keyword.static".dark = green;
      "macro.static".dark = orange;
      "interface.async".dark = cyan;
      "regexp".dark = cyan;
      # As in Craft's own theme
      "*.mutable".underline = true;
      "*.deprecated".strikethrough = true;
    };
  };

  # GtkSourceView's colours for text, as Adwaita Dark, which Craft uses for its
  # dark style: a style scheme of the same ID in the user's data directory
  # comes first
  xdg.dataFile."gtksourceview-5/styles/Adwaita-dark.xml".text = with style.colors; ''
    <?xml version="1.0" encoding="UTF-8"?>
    <style-scheme id="Adwaita-dark" name="Aura" version="1.0">
      <description>aura's colours, in place of Adwaita Dark</description>
      <metadata>
        <property name="variant">dark</property>
        <property name="light-variant">Adwaita</property>
      </metadata>

      <style name="text" foreground="${grey5}" background="${grey0}"/>
      <style name="cursor" foreground="${blue}"/>
      <style name="current-line" background="${grey1}80"/>
      <style name="current-line-number" foreground="${grey5}" background="${grey1}80"/>
      <style name="line-numbers" foreground="${grey3}" background="${grey0}"/>
      <!-- The grid's lines, darker than the text's background, as Adwaita Dark's are -->
      <style name="background-pattern" background="${style.darken 0.7 grey0}"/>
      <style name="bracket-match" background="${green}40"/>
      <style name="search-match" background="${orange}66"/>
      <style name="draw-spaces" foreground="${grey3}"/>
      <style name="right-margin" foreground="${grey3}" background="${grey3}"/>
      <style name="map-overlay" background="${grey3}"/>

      <style name="def:comment" foreground="${grey3}" italic="true"/>
      <style name="def:doc-comment" foreground="${grey4}" italic="true"/>
      <style name="def:doc-comment-element" foreground="${grey5}" italic="true"/>
      <style name="def:constant" foreground="${yellow}"/>
      <style name="def:character" foreground="${grey7}"/>
      <style name="def:string" foreground="${grey7}"/>
      <style name="def:special-char" foreground="${grey4}"/>
      <style name="def:number" foreground="${red}"/>
      <style name="def:boolean" foreground="${orange}"/>
      <style name="def:identifier" foreground="${cyan}"/>
      <style name="def:function" foreground="${green}"/>
      <style name="def:builtin" foreground="${green}"/>
      <style name="def:statement" foreground="${orange}"/>
      <style name="def:operator" foreground="${grey5}"/>
      <style name="def:type" foreground="${blue}"/>
      <style name="def:preprocessor" foreground="${grey7}"/>
      <style name="def:emphasis" foreground="${purple}" italic="true"/>
      <style name="def:strong-emphasis" foreground="${orange}" bold="true"/>
      <style name="def:inline-code" foreground="${green}"/>
      <style name="def:preformatted-section" foreground="${green}"/>
      <style name="def:deletion" strikethrough="true"/>
      <style name="def:link-text" foreground="${blue}"/>
      <style name="def:link-destination" foreground="${blue}"/>
      <style name="def:heading" foreground="${blue}" bold="true"/>
      <style name="def:list-marker" foreground="${red}"/>
      <style name="def:error" underline="error" underline-color="${red}"/>
      <style name="def:warning" underline="error" underline-color="${orange}"/>
      <style name="def:note" foreground="${yellow}" bold="true"/>
      <style name="def:net-address" foreground="${blue}"/>
      <style name="def:underlined" underline="single"/>

      <style name="c:storage-class" foreground="${orange}"/>
      <style name="c:type-keyword" foreground="${blue}"/>
      <style name="css:property-name" foreground="${cyan}"/>
      <style name="css:pseudo-selector" foreground="${cyan}"/>
      <style name="css:id-selector" foreground="${orange}"/>
      <style name="css:class-selector" foreground="${orange}"/>
      <style name="css:type-selector" foreground="${red}"/>
      <style name="diff:added-line" foreground="${green}"/>
      <style name="diff:removed-line" foreground="${red}"/>
      <style name="diff:changed-line" foreground="${orange}"/>
      <style name="diff:location" foreground="${purple}"/>
      <style name="diff:diff-file" foreground="${blue}" bold="true"/>
      <style name="diff:special-case" foreground="${grey4}"/>
      <style name="go:external" foreground="${orange}"/>
      <style name="json:keyname" foreground="${cyan}"/>
      <style name="nix:path" foreground="${yellow}"/>
      <style name="nix:uri" foreground="${blue}"/>
      <style name="python:class-name" foreground="${blue}"/>
      <style name="python:decorator" foreground="${purple}"/>
      <style name="python:module-handler" foreground="${orange}"/>
      <style name="rust:attribute" foreground="${purple}"/>
      <style name="rust:macro" foreground="${green}"/>
      <style name="rust:scope" foreground="${orange}"/>
      <style name="sh:variable" foreground="${cyan}"/>
      <style name="toml:variable" foreground="${cyan}"/>
      <style name="toml:non-standard-key" foreground="${cyan}"/>
      <style name="xml:element-name" foreground="${red}"/>
      <style name="xml:attribute-name" foreground="${purple}"/>
      <style name="yaml:map-key" foreground="${cyan}"/>
    </style-scheme>
  '';
}
