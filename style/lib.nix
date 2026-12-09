{
  generate =
    {
      pkgs,
      fonts,
      colors,
      icons,
      cursors,
      gnome,
    }:
    let
      inherit (pkgs) lib;
      # Applies f to each channel of a "#rrggbb" colour
      mapChannels =
        f: color:
        let
          channel =
            i:
            lib.fixedWidthString 2 "0" (
              lib.toLower (
                lib.toHexString (builtins.floor (f (lib.fromHexString (builtins.substring i 2 color))))
              )
            );
        in
        "#${channel 1}${channel 3}${channel 5}";
      # Moves a colour t of the way towards white
      lighten = t: mapChannels (c: c + t * (255 - c));
      # Keeps t of a colour, darkening it towards black
      darken = t: mapChannels (c: t * c);
      # A font as GNOME names it, e.g. "DeepMind Sans Medium 11"
      fontName =
        font:
        lib.concatStringsSep " " (
          [ font.name ] ++ lib.optional (font ? weight) font.weight ++ [ (toString font.size) ]
        );
    in
    {
      inherit icons cursors darken;
      fonts = lib.mapAttrs (_: font: { features = [ ]; } // font) fonts;
      colors = colors // {
        bright = lib.mapAttrs (_: lighten 0.3) colors;
        inherit (gnome) accent;
      };
      # GNOME's accent, any colour, for libadwaita apps, through GTK 4's user
      # style sheet: they derive from it the lighter one they show text and
      # icons in. The shell and the rest take only GNOME's own accents, so
      # gnome.interface gives them the nearest
      gnome.css = ''
        :root {
          --accent-bg-color: ${gnome.accent};
        }
      '';
      gnome.interface = {
        font-name = fontName fonts.sans;
        document-font-name = fontName fonts.serif;
        monospace-font-name = fontName fonts.mono;
        icon-theme = icons.name;
        cursor-theme = cursors.name;
        color-scheme = gnome.scheme;
        # Of GNOME's own accents, as adw_accent_color_to_rgba gives them, the one
        # whose hue and colourfulness are nearest the accent's, in OKLab
        accent-color =
          let
            power = n: x: lib.foldl' (product: _: product * x) 1.0 (lib.range 1 n);
            # The nth root of y, from 0 to 1, by Newton's method from 1
            root =
              n: y:
              if y <= 0 then
                0.0
              else
                lib.foldl' (z: _: z - (power n z - y) / (n * power (n - 1) z)) 1.0 (lib.range 1 60);
            # A channel of a "#rrggbb" colour, from sRGB to linear light
            linear =
              i: color:
              let
                c = lib.fromHexString (builtins.substring i 2 color) / 255.0;
              in
              if c <= 4.045e-2 then c / 12.92 else root 5 (power 12 ((c + 5.5e-2) / 1.055));
            # OKLab's a and b, which give a colour's hue and colourfulness
            # without its lightness
            ab =
              color:
              let
                r = linear 1 color;
                g = linear 3 color;
                b = linear 5 color;
                l = root 3 (0.4122214708 * r + 0.5363325363 * g + 5.14459929e-2 * b);
                m = root 3 (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
                s = root 3 (8.83024619e-2 * r + 0.2817188376 * g + 0.6299787005 * b);
              in
              {
                a = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s;
                b = 2.59040371e-2 * l + 0.7827717662 * m - 0.808675766 * s;
              };
            accent = ab gnome.accent;
            distance =
              color:
              let
                other = ab color;
              in
              power 2 (other.a - accent.a) + power 2 (other.b - accent.b);
            accents = {
              blue = "#3584e4";
              teal = "#2190a4";
              green = "#3a944a";
              yellow = "#c88800";
              orange = "#ed5b00";
              red = "#e62d42";
              pink = "#d56199";
              purple = "#9141ac";
              slate = "#6f8396";
            };
          in
          builtins.head (
            lib.sort (a: b: distance accents.${a} < distance accents.${b}) (builtins.attrNames accents)
          );
      };
    };
}
