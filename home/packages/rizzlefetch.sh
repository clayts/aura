#!/usr/bin/env bash
# Print the hostname in a random three-colour gradient, beside some system info
export LC_ALL=C.UTF-8

trim() {
  local s=$1
  s=${s#"${s%%[![:space:]]*}"}
  printf '%s' "${s%"${s##*[![:space:]]}"}"
}

hardware() {
  local field value parts=()
  for field in sys_vendor product_name product_version; do
    value=$(cat "/sys/class/dmi/id/$field" 2>/dev/null) || { echo Unknown; return; }
    value=$(trim "$value")
    [[ -n $value ]] && parts+=("$value")
  done
  if ((${#parts[@]})); then echo "${parts[*]}"; else echo Unknown; fi
}

distro() (
  # shellcheck source=/dev/null
  . /etc/os-release 2>/dev/null || . /usr/lib/os-release
  echo "${PRETTY_NAME:-Linux}${BUILD_ID:+ $BUILD_ID}"
)

LOGO=$(toilet -f future -- "$(uname -n)") \
SEPARATOR=$'  󰟀 ❯\n  󰏗 ❯\n  󰻀 ❯' \
INFO="$(hardware)"$'\n'"$(distro)"$'\n'"$(uname -sr)" \
awk -v seed="$RANDOM$$" '
function fdiv(a, b,   q) { q = int(a / b); if (q * b > a) q--; return q }
function clamp(x) { return x < 0 ? 0 : x > 255 ? 255 : x }

# colorsys.hsv_to_rgb, as "r;g;b"
function hsv(h, s, v,   i, f, p, q, t) {
  i = int(h * 6); f = h * 6 - i
  p = v * (1 - s); q = v * (1 - s * f); t = v * (1 - s * (1 - f))
  i %= 6
  if (i == 0) return rgb(v, t, p)
  if (i == 1) return rgb(q, v, p)
  if (i == 2) return rgb(p, v, t)
  if (i == 3) return rgb(p, q, v)
  if (i == 4) return rgb(t, p, v)
  return rgb(v, p, q)
}
function rgb(r, g, b) { return int(r * 255) ";" int(g * 255) ";" int(b * 255) }

# Colours from each stop to the next in equal steps
function spectrum(stops, n, steps, spec,   len, k, i, c, a, b, v) {
  len = 0
  if (n == 1) {
    for (i = 0; i < steps; i++) spec[++len] = stops[1]
    return len
  }
  for (k = 1; k < n; k++) {
    split(stops[k], a, ";"); split(stops[k + 1], b, ";")
    for (i = (len > 0); i < steps; i++) {
      for (c = 1; c <= 3; c++) v[c] = clamp(a[c] + fdiv(b[c] - a[c], steps) * i)
      spec[++len] = v[1] ";" v[2] ";" v[3]
    }
    spec[++len] = stops[k + 1]
  }
  return len
}

# Colour each visible character of text by its position, appending the lines
# (each followed by suffix) to the next column of the output
function column(text, suffix, diagonal, stops, n, steps,   spec, len, line, rows, j, c, ch, row, minr, maxr, minc, maxc, frac, i, out, width) {
  len = spectrum(stops, n, steps, spec)
  rows = split(text, line, "\n")
  minr = minc = 1e9; maxr = maxc = 0
  for (j = 1; j <= rows; j++)
    for (c = 1; c <= length(line[j]); c++)
      if (substr(line[j], c, 1) != " ") {
        row = rows - j + 1
        if (row < minr) minr = row
        if (row > maxr) maxr = row
        if (c < minc) minc = c
        if (c > maxc) maxc = c
      }
  width = 0
  for (j = 1; j <= rows; j++) {
    out = ""
    for (c = 1; c <= length(line[j]); c++) {
      ch = substr(line[j], c, 1)
      if (ch == " ") { out = out ch; continue }
      row = rows - j + 1
      if (diagonal) frac = ((row - minr + 1) * 2 + (c - minc + 1)) / ((maxr - minr + 1) * 2 + (maxc - minc + 1))
      else frac = (c - minc + 1) / (maxc - minc + 1)
      for (i = 1; i < len && frac > i / len; i++);
      out = out "\033[38;2;" spec[i] "m" ch "\033[0m"
    }
    cell[columns, j] = out suffix
    visible[columns, j] = length(line[j] suffix)
    if (visible[columns, j] > width) width = visible[columns, j]
  }
  widths[columns] = width
  if (rows > height) height = rows
  columns++
}

BEGIN {
  srand(seed)
  columns = 0
  hue = rand()
  # Three colours evenly spaced around a random point on the colour wheel
  for (i = 0; i < 3; i++) logo[i + 1] = hsv(hue + i / 3 - int(hue + i / 3), 0.9, 0.95)
  separator[1] = "51;51;51"; separator[2] = "85;85;85"
  info[1] = "204;204;204"
  column(ENVIRON["LOGO"], "", 1, logo, 3, 12)
  column(ENVIRON["SEPARATOR"], " ", 0, separator, 2, 1)
  column(ENVIRON["INFO"], " ", 0, info, 1, 10)
  printf "\033[2J\033[H"
  for (j = 1; j <= height; j++) {
    for (k = 0; k < columns; k++)
      printf "%s%*s", cell[k, j], widths[k] - visible[k, j], ""
    if (j < height) printf "\r\n"
  }
}'
