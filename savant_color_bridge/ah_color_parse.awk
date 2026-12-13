# Parses svc log blocks: "Received service event: ...-<comp>-...-DimmerSet with arguments: {...}"
function reset() { inblk=0; addr=""; lvl=""; r=""; g=""; b=""; w=""; k=""; curve="" }
function val(s) { sub(/^[^=]*= */, "", s); sub(/;$/, "", s); gsub(/"/, "", s); return s }
BEGIN { reset() }
/Received service event: / {
  reset()
  if (index($0, "-" comp "-") > 0 && $0 ~ /DimmerSet/) inblk = 1
  next
}
inblk {
  line = $0
  gsub(/^[ \t]+/, "", line)
  if (line ~ /^Address1 = /)        addr = val(line)
  else if (line ~ /^DimmerLevel = /) lvl  = val(line)
  else if (line ~ /^Curve = /)       curve = val(line)
  else if (line ~ /^red = /)         r = val(line)
  else if (line ~ /^green = /)       g = val(line)
  else if (line ~ /^blue = /)        b = val(line)
  else if (line ~ /^white = /)       w = val(line)
  else if (line ~ /^kelvin = /)      k = val(line)
  else if (line ~ /^} <line/ || line ~ /^}$/) {
    # forward only events carrying a color (rgb) or a temperature (kelvin > 0)
    if (addr != "" && (r != "" || (k + 0) > 0)) {
      printf "acb,dimmer_set,%s,%s,%s,%s,%s,%s,%s,%s\n", addr, lvl, r, g, b, w, k, curve
      fflush()
    }
    reset()
  }
}
