"""The controls board (docs/HW_CONTROLS.md): two DB9 joystick ports, the
console switches, three 74HC165s, the 7800 two-button drive. Writes
pcb/controls/controls.kicad_sch."""
import os, sys
from sch import Sheet

FP_DIP16 = "Package_DIP:DIP-16_W7.62mm"
FP_R = "Resistor_THT:R_Axial_DIN0207_L6.3mm_D2.5mm_P10.16mm_Horizontal"
FP_R_HALF = "Resistor_THT:R_Axial_DIN0309_L9.0mm_D3.2mm_P12.70mm_Horizontal"
FP_RN = "Resistor_THT:R_Array_SIP10"
FP_C = "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm"
FP_CP = "Capacitor_THT:CP_Radial_D5.0mm_P2.00mm"
FP_TO92 = "Package_TO_SOT_THT:TO-92_Inline"
FP_DE9 = "Connector_Dsub:DSUB-9_Pins_Horizontal_P2.77x2.84mm_EdgePinOffset9.40mm"
FP_IDC = "Connector_IDC:IDC-Header_2x20_P2.54mm_Vertical"
FP_SW = "Button_Switch_THT:SW_PUSH_6mm"
FP_SLIDE = "Button_Switch_THT:SW_Slide_SPDT_Straight_CK_OS102011MS2Q"

from parts import mpn

R_1K = mpn("Yageo", "CFR-25JB-1K0")
R_10K = mpn("Yageo", "CFR-25JB-52-10K")
R_47K = mpn("Yageo", "CFR-25JB-52-47K")
R_100 = mpn("Yageo", "CFR-25JB-52-100R")
R_47 = mpn("Yageo", "CFR-50JB-52-47R")

def build(path):
    s = Sheet("controls", "C5G 7800: controls board (two DB9 joysticks, console switches)")
    G = 2.54
    # ---- connector to the C5G (JP9 via the ribbon), D19 ----
    hdr = {str(n): None for n in range(1, 41)}
    hdr.update({"2": "SR_CLK", "3": "SR_DATA", "4": "SR_LOAD_N", "5": "TWOBTN_A_N", "6": "TWOBTN_B_N",
                "12": "GND", "30": "GND", "29": "+3V3"})
    s.part("J1", "Connector_Generic:Conn_02x20_Odd_Even", "Ribbon: C5G JP9 + cart board", 15 * G, 30 * G, hdr,
           footprint=FP_IDC, fields=mpn("Würth Elektronik", "61204021621") | {"Note": "2x20 box header for the shared ribbon: one 40-wire cable with three IDC sockets (C5G JP9, this board, cartridge board). Pins per DECISIONS.md D19; this board uses 2-6 (+3V3 29, GND 12/30)"})
    s.flag("+3V3", 5 * G, 14 * G)
    s.flag("GND", 9 * G, 14 * G)

    # ---- shift registers, chained U1 -> U2 -> U3 -> SR_DATA ----
    ins = {
        "U1": ["A_UP_I", "A_DOWN_I", "A_LEFT_I", "A_RIGHT_I", "A_P6_I", "A_P9_I", "A_P5_I", "SPARE1"],
        "U2": ["B_UP_I", "B_DOWN_I", "B_LEFT_I", "B_RIGHT_I", "B_P6_I", "B_P9_I", "B_P5_I", "SPARE2"],
        "U3": ["RESET_I", "SELECT_I", "PAUSE_I", "MENU_I", "LDIFF_I", "RDIFF_I", "SPARE3", "SPARE4"],
    }
    chain = {"U1": ("GND", "CHAIN1"), "U2": ("CHAIN1", "CHAIN2"), "U3": ("CHAIN2", "SR_DATA")}
    for i, u in enumerate(["U1", "U2", "U3"]):
        d = ins[u]
        nets = {"1": "SR_LOAD_N", "2": "SR_CLK", "15": "GND", "16": "+3V3", "8": "GND", "7": None,
                "10": chain[u][0], "9": chain[u][1],
                "11": d[0], "12": d[1], "13": d[2], "14": d[3], "3": d[4], "4": d[5], "5": d[6], "6": d[7]}
        s.part(u, "74xx:74HC165", "74HC165", (45 + 25 * i) * G, 30 * G, nets, footprint=FP_DIP16,
               fields=mpn("Texas Instruments", "SN74HC165N"))
        s.part(f"C{i + 1}", "Device:C", "100n", (45 + 25 * i) * G, 52 * G, {"1": "+3V3", "2": "GND"},
               footprint=FP_C, fields=mpn("KEMET", "C320C104K5R5TA"))
    s.part("C4", "Device:C_Polarized", "10u", 110 * G, 52 * G, {"1": "+3V3", "2": "GND"},
           footprint=FP_CP, fields=mpn("Panasonic", "ECA-1EM100"))

    # ---- series resistors into the 74HC165s ----
    series = ["A_UP", "A_DOWN", "A_LEFT", "A_RIGHT", "A_P6", "A_P9", "A_P5",
              "B_UP", "B_DOWN", "B_LEFT", "B_RIGHT", "B_P6", "B_P9", "B_P5",
              "RESET", "SELECT", "PAUSE", "MENU", "LDIFF", "RDIFF"]
    for i, n in enumerate(series):
        s.part(f"R{i + 1}", "Device:R", "1k", (10 + 6.5 * (i % 10)) * G, (66 + 12 * (i // 10)) * G,
               {"1": n, "2": n + "_I"}, footprint=FP_R, fields=R_1K)

    # ---- pull-ups: 10k x 9 bussed networks, common to +3V3 ----
    pull = ["A_UP", "A_DOWN", "A_LEFT", "A_RIGHT", "A_P6", "B_UP", "B_DOWN", "B_LEFT", "B_RIGHT",
            "B_P6", "RESET", "SELECT", "PAUSE", "MENU", "LDIFF", "RDIFF", "SPARE1", "SPARE2",
            "SPARE3", "SPARE4"]
    for k in range(3):
        nets = {"1": "+3V3"}
        for j in range(9):
            idx = 9 * k + j
            nets[str(j + 2)] = pull[idx] if idx < len(pull) else None
        s.part(f"RN{k + 1}", "Device:R_Network09", "10k", (120 + 18 * k) * G, 28 * G, nets,
               footprint=FP_RN, fields=mpn("Bourns", "4610X-101-103LF"))

    # ---- two-button drive and pin 5 / 7 / 9 parts, per port ----
    r = 21
    for k, port in enumerate(["A", "B"]):
        x0 = (10 + 75 * k) * G
        y0 = 92 * G
        s.part(f"Q{k + 1}", "Transistor_BJT:2N3906", "2N3906", x0 + 20 * G, y0, {"1": "+3V3", "2": f"{port}_QB", "3": f"{port}_QC"},
               footprint=FP_TO92, fields=mpn("onsemi", "2N3906BU"))
        s.part(f"R{r}", "Device:R", "1k", x0, y0, {"1": f"TWOBTN_{port}_N", "2": f"{port}_QB"}, footprint=FP_R, fields=R_1K); r += 1
        s.part(f"R{r}", "Device:R", "10k", x0 + 7 * G, y0, {"1": f"{port}_QB", "2": "+3V3"}, footprint=FP_R, fields=R_10K); r += 1
        s.part(f"R{r}", "Device:R", "47 1/2W", x0 + 30 * G, y0, {"1": f"{port}_QC", "2": f"{port}_P6"}, footprint=FP_R_HALF, fields=R_47); r += 1
        s.part(f"R{r}", "Device:R", "47k", x0 + 37 * G, y0, {"1": f"{port}_P9", "2": "GND"}, footprint=FP_R, fields=R_47K); r += 1
        s.part(f"R{r}", "Device:R", "47k", x0 + 44 * G, y0, {"1": f"{port}_P5", "2": "GND"}, footprint=FP_R, fields=R_47K); r += 1
        s.part(f"R{r}", "Device:R", "100", x0 + 51 * G, y0, {"1": "+3V3", "2": f"{port}_P7"}, footprint=FP_R, fields=R_100); r += 1
        de9 = {"1": f"{port}_UP", "2": f"{port}_DOWN", "3": f"{port}_LEFT", "4": f"{port}_RIGHT",
               "5": f"{port}_P5", "6": f"{port}_P6", "7": f"{port}_P7", "8": "GND", "9": f"{port}_P9"}
        s.part(f"J{k + 2}", "Connector:DE9_Pins", f"Joystick {port} (DE-9 male)", x0 + 62 * G, y0, de9,
               footprint=FP_DE9, fields=mpn("Amphenol FCI", "DE09P064TXLF") | {"Note": "DE-9 male, solder bucket: panel-mounted and wired to the board (2.77 mm pitch does not fit perfboard); footprint is a stand-in"})

    # ---- console switches ----
    for i, n in enumerate(["RESET", "SELECT", "PAUSE", "MENU"]):
        s.part(f"SW{i + 1}", "Switch:SW_Push", n, (85 + 10 * i) * G, 68 * G, {"1": n, "2": "GND"},
               footprint=FP_SW, fields=mpn("Omron", "B3F-1000"))
    for i, n in enumerate(["LDIFF", "RDIFF"]):
        s.part(f"SW{5 + i}", "Switch:SW_SPDT", f"{n} (closed = A)", (130 + 15 * i) * G, 68 * G,
               {"2": n, "1": "GND", "3": None}, footprint=FP_SLIDE, fields=mpn("E-Switch", "EG1218"))

    s.text("C5G 7800 controls board. Circuit: docs/HW_CONTROLS.md; parts: docs/BOM.md; header: DECISIONS.md D19.\n"
           "Generated by pcb/gen/controls.py: every connection is a net label at a pin.", 10 * G, 10 * G, 1.5)
    bad = s.check()
    if bad: sys.exit(f"nets with one connection: {bad}")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    s.write(path, comments=["Two DB9 ports (7800 two-button, 2600), console switches, 3 x 74HC165",
                            "All 3.3 V; no 5 V reaches the C5G header"])
    return s

if __name__ == "__main__":
    s = build(sys.argv[1] if len(sys.argv) > 1 else "../controls/controls.kicad_sch")
    print(f"{len(s.parts)} part units, {len(s.nets)} nets")
