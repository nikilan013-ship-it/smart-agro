"""Draws docs/circuit/Smart-Agro-Circuit.svg (real prototype wiring, docs/HARDWARE.md).
PNG is made from the SVG with:  node docs/circuit/to_png.js  (or open the SVG in a browser).
Stdlib only."""
import pathlib

OUT = pathlib.Path(__file__).with_name("Smart-Agro-Circuit.svg")
W, H = 1600, 1000
C = dict(v33="#C0392B", v5="#D97706", gnd="#1C2620", dht="#2E6B3F", soil="#7A5230",
         rain="#2F6F8F", relay="#B8860B", pumpp="#B42318", pumpn="#1D4ED8",
         box="#FFFFFF", line="#5B6B60", ink="#1C2620", muted="#5B6B60", leaf="#1E4A2B", bg="#F2F5F0")
el = []


def rect(x, y, w, h, fill=C["box"], stroke=C["line"], rx=12, sw=2):
    el.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>')


def text(x, y, s, size=20, weight="normal", fill=C["ink"], anchor="start"):
    s = s.replace("&", "&amp;").replace("<", "&lt;")
    el.append(f'<text x="{x}" y="{y}" font-family="Arial, Helvetica, sans-serif" font-size="{size}" '
              f'font-weight="{weight}" fill="{fill}" text-anchor="{anchor}">{s}</text>')


def wire(points, color, w=4):
    d = " ".join(f"{x},{y}" for x, y in points)
    el.append(f'<polyline points="{d}" fill="none" stroke="{color}" stroke-width="{w}" '
              f'stroke-linejoin="round" stroke-linecap="round"/>')


def dot(x, y, color):
    el.append(f'<circle cx="{x}" cy="{y}" r="7" fill="{color}"/>')


def pin(x, y, label, side, color=C["line"]):
    el.append(f'<circle cx="{x}" cy="{y}" r="6" fill="#fff" stroke="{color}" stroke-width="3"/>')
    if side == "in":   # label inside a box to the right of a left-edge pin
        text(x + 16, y + 7, label, 18, "bold")
    elif side == "out":  # label inside a box to the left of a right-edge pin
        text(x - 16, y + 7, label, 18, "bold", anchor="end")


# ---------- title ----------
el.append(f'<rect width="{W}" height="{H}" fill="{C["bg"]}"/>')
text(60, 70, "Smart Agro: circuit diagram", 38, "bold", C["leaf"])
text(60, 108, "ESP8266 NodeMCU 1.0 prototype (pin names as printed on the board)", 20, fill=C["muted"])

# ---------- NodeMCU ----------
rect(600, 170, 300, 690, fill="#E6EFE8", stroke=C["leaf"], sw=3)
text(750, 520, "ESP8266", 30, "bold", C["leaf"], "middle")
text(750, 555, "NodeMCU", 26, "bold", C["leaf"], "middle")
text(750, 590, "Wi-Fi to Firebase", 18, fill=C["muted"], anchor="middle")
text(750, 840, "USB power from PC / charger", 16, fill=C["muted"], anchor="middle")
L = {"3V3": 215, "D4": 255, "A0": 485, "D5": 715, "G": 820}
for k, y in L.items():
    pin(600, y, k, "in")
R = {"VV (5V)": 300, "G ": 350, "D1": 400}
for k, y in R.items():
    pin(900, y, k.strip(), "out")

# ---------- power rails ----------
wire([(600, 215), (480, 215), (480, 760)], C["v33"])
wire([(600, 820), (530, 820), (530, 290)], C["gnd"])
text(486, 790, "3.3 V", 16, "bold", C["v33"])
text(536, 845, "GND", 16, "bold", C["gnd"])


def sensor(y0, title, sub, sig, color, nodey):
    rect(70, y0, 290, 150)
    text(90, y0 + 36, title, 22, "bold")
    text(90, y0 + 62, sub, 15, fill=C["muted"])
    vy, sy, gy = y0 + 35 + 0, y0 + 75, y0 + 115
    for lab, yy in (("VCC", vy), (sig, sy), ("GND", gy)):
        pin(360, yy, lab, "out")
    wire([(360, vy), (480, vy)], C["v33"]); dot(480, vy, C["v33"])
    wire([(360, gy), (530, gy)], C["gnd"]); dot(530, gy, C["gnd"])
    wire([(360, sy), (420, sy), (420, nodey), (600, nodey)], color)


sensor(180, "DHT11", "air temp + humidity", "DATA", C["dht"], L["D4"])
sensor(410, "Soil sensor", "capacitive v2, moisture", "AOUT", C["soil"], L["A0"])
sensor(640, "Rain sensor", "rain-drop board (DO)", "DO", C["rain"], L["D5"])

# ---------- relay ----------
text(1080, 236, "Relay module", 22, "bold")
text(1240, 236, "5 V, active-LOW", 15, fill=C["muted"])
rect(1080, 250, 290, 220)
for lab, y in (("VCC", 300), ("GND", 350), ("IN", 400)):
    pin(1080, y, lab, "in")
wire([(900, 300), (1080, 300)], C["v5"])
wire([(900, 350), (1080, 350)], C["gnd"])
wire([(900, 400), (1080, 400)], C["relay"])
pin(1160, 470, "", "none"); text(1160, 455, "COM", 16, "bold", anchor="middle")
pin(1300, 470, "", "none"); text(1300, 455, "NO", 16, "bold", anchor="middle")

# ---------- pump circuit (separate supply) ----------
rect(990, 640, 160, 100, fill="#FFF7E6", stroke=C["relay"])
text(1070, 682, "Battery", 20, "bold", anchor="middle")
text(1070, 708, "own low-V DC", 15, fill=C["muted"], anchor="middle")
pin(1120, 640, "", "none"); text(1132, 630, "-", 22, "bold")
pin(1030, 740, "", "none"); text(1000, 772, "+", 22, "bold")
el.append(f'<circle cx="1400" cy="700" r="62" fill="#E8F1F8" stroke="{C["pumpn"]}" stroke-width="3"/>')
text(1400, 698, "Pump", 22, "bold", anchor="middle")
text(1400, 722, "DC motor", 15, fill=C["muted"], anchor="middle")
pin(1420, 638, "", "none"); text(1440, 628, "-", 22, "bold")
pin(1380, 762, "", "none"); text(1392, 795, "+", 22, "bold")
wire([(1120, 640), (1120, 570), (1160, 570), (1160, 470)], C["pumpn"])
wire([(1300, 470), (1300, 570), (1420, 570), (1420, 638)], C["pumpn"])
wire([(1030, 740), (1030, 820), (1380, 820), (1380, 762)], C["pumpp"])

# ---------- notes + legend ----------
text(990, 880, "Pump never on 230 V mains. Board and relay above the water.", 16, "bold", C["pumpp"])
text(990, 905, "Firmware limit: max 20 s per run, then 10 min rest.", 16, fill=C["ink"])
legend = [("3.3 V", C["v33"]), ("5 V (VV)", C["v5"]), ("GND", C["gnd"]), ("D4 temp/humidity", C["dht"]),
          ("A0 soil", C["soil"]), ("D5 rain", C["rain"]), ("D1 relay", C["relay"]), ("pump circuit", C["pumpn"])]
x = 60
for lab, col in legend:
    wire([(x, 955), (x + 34, 955)], col, 6)
    text(x + 42, 961, lab, 16)
    x += 42 + 9.5 * len(lab) + 34
text(60, 925, "DHT11 module has its own pull-up (bare DHT sensor: add 10 kOhm from DATA to 3.3 V).", 15, fill=C["muted"])

OUT.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
               + "".join(el) + "</svg>", encoding="utf-8")
print("wrote", OUT.name)
