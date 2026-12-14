"""The two circuits, written once and built from a parts kit:

  controls(): two DB9 joystick ports (7800 two-button drive, paddles into the
              C5G's ADC), console switches, three 74HC165s (docs/HW_CONTROLS.md)
  cart():     the 7800 slot behind 74AHCT541 buffers (5 V), a 74LVC245A data
              transceiver, a 74LV125A for IRQ, cart audio (docs/BOM.md)

A kit (TH or SMD below) gives each part role its symbol, footprint and
order numbers. References come from a Refs counter in call order, so a board
keeps its numbering as long as the calls stay in the same order."""
from parts import mpn

G = 2.54


class Refs:
    def __init__(self):
        self.n = {}

    def __call__(self, prefix):
        self.n[prefix] = self.n.get(prefix, 0) + 1
        return f"{prefix}{self.n[prefix]}"


# ---- kits: role -> (lib_id, footprint, fields) --------------------------
def _r_th(pn, fp="Resistor_THT:R_Axial_DIN0207_L6.3mm_D2.5mm_P10.16mm_Horizontal"):
    return ("Device:R", fp, mpn("Yageo", pn))

def _r_smd(pn, fp="Resistor_SMD:R_0805_2012Metric_Pad1.20x1.40mm_HandSolder"):
    return ("Device:R", fp, mpn("Yageo", pn))

TH = {
    "name": "through-hole",
    "hc165": ("74xx:74HC165", "Package_DIP:DIP-16_W7.62mm", mpn("Texas Instruments", "SN74HC165N")),
    "ahct541": ("74xx:74AHCT541", "Package_DIP:DIP-20_W7.62mm", mpn("Texas Instruments", "SN74AHCT541N")),
    "lvc245": ("74xx:74HC245", "Package_DIP:DIP-20_W7.62mm", mpn("Texas Instruments", "SN74LVC245AN")),
    "lv125": ("74xx:74LVC125", "Package_DIP:DIP-14_W7.62mm", mpn("Texas Instruments", "SN74LV125AN")),
    "pnp": ("Transistor_BJT:2N3906", "Package_TO_SOT_THT:TO-92_Inline", mpn("onsemi", "2N3906BU")),
    "r1k": _r_th("CFR-25JB-1K0"), "r10k": _r_th("CFR-25JB-52-10K"), "r470k": _r_th("CFR-25JB-52-470K"),
    "r100": _r_th("CFR-25JB-52-100R"), "r33": _r_th("CFR-25JB-52-33R"), "r4k7": _r_th("CFR-25JB-52-4K7"),
    "r47w": _r_th("CFR-50JB-52-47R", "Resistor_THT:R_Axial_DIN0309_L9.0mm_D3.2mm_P12.70mm_Horizontal"),
    "pullnet": ("Device:R_Network09", "Resistor_THT:R_Array_SIP10", mpn("Bourns", "4610X-101-103LF")),
    "c100n": ("Device:C", "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm", mpn("KEMET", "C320C104K5R5TA")),
    "c10u": ("Device:C_Polarized", "Capacitor_THT:CP_Radial_D5.0mm_P2.00mm", mpn("Panasonic", "ECA-1EM100")),
    "c47u": ("Device:C_Polarized", "Capacitor_THT:CP_Radial_D5.0mm_P2.00mm", mpn("Panasonic", "ECA-1EM470")),
    "fuse": ("Device:Polyfuse", "Fuse:Fuse_Bourns_MF-RHT050",
             mpn("Littelfuse", "RXEF050") | {"Note": "radial PTC; footprint of the similar Bourns MF-RHT050: check lead spacing"}),
    "de9": ("Connector:DE9_Pins", "Connector_Dsub:DSUB-9_Pins_Horizontal_P2.77x2.84mm_EdgePinOffset9.40mm",
            mpn("Amphenol FCI", "DE09P064TXLF") | {"Note": "DE-9 male, solder bucket: panel-mounted and wired to the board (2.77 mm pitch does not fit perfboard); footprint is a stand-in"}),
    "jack": ("Connector_Audio:AudioJack3", "Connector_Audio:Jack_3.5mm_CUI_SJ1-3533NG_Horizontal", mpn("CUI Devices", "SJ1-3533NG")),
    "push": ("Switch:SW_Push", "Button_Switch_THT:SW_PUSH_6mm", mpn("Omron", "B3F-1000")),
    "slide": ("Switch:SW_SPDT", "Button_Switch_THT:SW_Slide_SPDT_Straight_CK_OS102011MS2Q", mpn("E-Switch", "EG1218")),
}

SMD = {
    "name": "SMD (SOIC, 0805, SOT-23; hand-solder pads)",
    "hc165": ("74xx:74HC165", "Package_SO:SOIC-16_3.9x9.9mm_P1.27mm", mpn("Nexperia", "74HC165D,653")),
    "ahct541": ("74xx:74AHCT541", "Package_SO:SOIC-20W_7.5x12.8mm_P1.27mm", mpn("Texas Instruments", "SN74AHCT541DWR")),
    "lvc245": ("74xx:74HC245", "Package_SO:SOIC-20W_7.5x12.8mm_P1.27mm", mpn("Nexperia", "74LVC245AD,118")),
    "lv125": ("74xx:74LVC125", "Package_SO:SOIC-14_3.9x8.7mm_P1.27mm", mpn("Texas Instruments", "SN74LV125ADR")),
    "pnp": ("Transistor_BJT:MMBT3906", "Package_TO_SOT_SMD:SOT-23", mpn("onsemi", "MMBT3906LT1G")),
    "r1k": _r_smd("RC0805JR-071KL"), "r10k": _r_smd("RC0805JR-0710KL"), "r470k": _r_smd("RC0805JR-07470KL"),
    "r100": _r_smd("RC0805JR-07100RL"), "r100k": _r_smd("RC0805JR-07100KL"), "r33": _r_smd("RC0805JR-0733RL"), "r4k7": _r_smd("RC0805JR-074K7L"),
    "r47w": _r_smd("RC2010JK-0747RL", "Resistor_SMD:R_2010_5025Metric_Pad1.40x2.65mm_HandSolder"),
    "pullnet": None,            # single 0805 pull-ups instead
    "c100n": ("Device:C", "Capacitor_SMD:C_0805_2012Metric_Pad1.18x1.45mm_HandSolder", mpn("Samsung", "CL21B104KBCNNNC")),
    "c10u": ("Device:C", "Capacitor_SMD:C_1206_3216Metric_Pad1.33x1.80mm_HandSolder", mpn("Samsung", "CL31A106KAHNNNE")),
    "c47u": ("Device:C", "Capacitor_SMD:C_1210_3225Metric_Pad1.33x2.70mm_HandSolder", mpn("Samsung", "CL32A476KOJNNNE")),
    "fuse": ("Device:Polyfuse", "Fuse:Fuse_1812_4532Metric_Pad1.30x3.40mm_HandSolder", mpn("Littelfuse", "1812L050PR")),
    "de9": ("Connector:DE9_Pins", "Connector_Dsub:DSUB-9_Pins_Horizontal_P2.77x2.84mm_EdgePinOffset9.90mm_Housed_MountingHolesOffset11.32mm",
            mpn("Amphenol", "L717SDE09P1ACH") | {"Note": "DE-9 male, right angle. Position and footprint to be set against the 2600+ case and the connector's datasheet"}),
    "de9_2600plus": ("Connector:DE9_Pins", "C5G:DE9_Male_RightAngle_2600plus",
                     {"Note": "the 2600+ board's own joystick connector, moved over (it fits the case's openings); footprint pcb/lib/C5G.pretty"}),
    "slot_fp": "C5G:Atari_Cart_Slot_7800",
    "jack": TH["jack"],
    "audio_hdr": ("Connector_Generic:Conn_01x03", "Connector_PinHeader_2.54mm:PinHeader_1x03_P2.54mm_Vertical",
                  mpn("Würth Elektronik", "61300311121") | {"Note": "to the C5G LINE IN by a short lead to a 3.5 mm plug: 1 = tip, 2 = ring, 3 = sleeve. Mount on the back (toward the C5G)"}),
    "push": None, "slide": None,  # console switches come in on a header (the case's own switches)
}


def part(s, k, role, ref, value, x, y, nets, unit=1, extra=None):
    lib, fp, fields = k[role]
    s.part(ref, lib, value, x, y, nets, unit=unit, footprint=fp, fields=dict(fields) | (extra or {}))


def header(s, ref, value, x, y, nets, rows, fields, fp):
    """A pin header / connector given as a full pin -> net map."""
    sym = {40: "Connector_Generic:Conn_02x20_Odd_Even"}.get(rows) or f"Connector_Generic:Conn_01x{rows:02d}"
    s.part(ref, sym, value, x, y, nets, footprint=fp, fields=fields)


# JP9 pins (DECISIONS.md D19)
JP9_CONTROLS = {"2": "SR_CLK", "3": "SR_DATA", "4": "SR_LOAD_N", "5": "TWOBTN_A_N", "6": "TWOBTN_B_N",
                "12": "GND", "30": "GND", "29": "+3V3"}
JP9_CART = {"1": "IRQ", "11": "+5V", "12": "GND", "17": "RW", "18": "HALT", "19": "PHI2",
            "20": "DATA_OE_N", "21": "SLOT_OE_N", "29": "+3V3", "30": "GND"}
# the address/data order of the hand-routed console board (2026-12-13), shared by every board on the ribbon
JP9_CART.update({"7": "A15", "8": "A7", "9": "A6", "10": "A5", "13": "A14", "14": "A13", "15": "A4", "16": "A8",
                 "22": "A9", "23": "A11", "24": "A3", "25": "A10", "26": "A2", "27": "A12", "28": "A1",
                 "31": "D5", "32": "A0", "33": "D7", "34": "D6", "35": "D0", "36": "D4", "37": "D1", "38": "D3", "39": "D2"})

def jp9(*maps):
    nets = {str(n): None for n in range(1, 41)}
    for m in maps: nets.update(m)
    return nets

BOX_HEADER = ("Connector_IDC:IDC-Header_2x20_P2.54mm_Vertical", mpn("Würth Elektronik", "61204021621"))


def controls(s, k, R, ox=0, oy=0, switches_on_board=True, spare3="SPARE3"):
    """spare3: the net on U3 D6 (the console board puts its ASPECT switch there)."""
    X = lambda v: ox + v * G
    Y = lambda v: oy + v * G
    # ---- shift registers, chained -> SR_DATA ----
    ins = [["A_UP_I", "A_DOWN_I", "A_LEFT_I", "A_RIGHT_I", "A_P6_I", "A_P9_I", "A_P5_I", "SPARE1"],
           ["B_UP_I", "B_DOWN_I", "B_LEFT_I", "B_RIGHT_I", "B_P6_I", "B_P9_I", "B_P5_I", "SPARE2"],
           ["RESET_I", "SELECT_I", "PAUSE_I", "MENU_I", "LDIFF_I", "RDIFF_I", spare3, "SPARE4"]]
    chain = [("GND", "CHAIN1"), ("CHAIN1", "CHAIN2"), ("CHAIN2", "SR_DATA")]
    for i in range(3):
        d = ins[i]
        nets = {"1": "SR_LOAD_N", "2": "SR_CLK", "15": "GND", "16": "+3V3", "8": "GND", "7": None,
                "10": chain[i][0], "9": chain[i][1],
                "11": d[0], "12": d[1], "13": d[2], "14": d[3], "3": d[4], "4": d[5], "5": d[6], "6": d[7]}
        part(s, k, "hc165", R("U"), "74HC165", X(30 + 25 * i), Y(20), nets)
        part(s, k, "c100n", R("C"), "100n", X(30 + 25 * i), Y(42), {"1": "+3V3", "2": "GND"})
    part(s, k, "c10u", R("C"), "10u", X(95), Y(42), {"1": "+3V3", "2": "GND"})

    # ---- 1k in series with every input ----
    series = ["A_UP", "A_DOWN", "A_LEFT", "A_RIGHT", "A_P6", "A_P9", "A_P5",
              "B_UP", "B_DOWN", "B_LEFT", "B_RIGHT", "B_P6", "B_P9", "B_P5",
              "RESET", "SELECT", "PAUSE", "MENU", "LDIFF", "RDIFF"]
    for i, n in enumerate(series):
        part(s, k, "r1k", R("R"), "1k", X(-5 + 6.5 * (i % 10)), Y(56 + 12 * (i // 10)), {"1": n, "2": n + "_I"})

    # ---- 10k pull-ups to 3.3 V ----
    pull = ["A_UP", "A_DOWN", "A_LEFT", "A_RIGHT", "A_P6", "B_UP", "B_DOWN", "B_LEFT", "B_RIGHT",
            "B_P6", "RESET", "SELECT", "PAUSE", "MENU", "LDIFF", "RDIFF", "SPARE1", "SPARE2",
            spare3, "SPARE4"]
    if k["pullnet"]:
        for j in range(3):
            nets = {"1": "+3V3"}
            for b in range(9):
                idx = 9 * j + b
                nets[str(b + 2)] = pull[idx] if idx < len(pull) else None
            part(s, k, "pullnet", R("RN"), "10k", X(105 + 18 * j), Y(18), nets)
    else:
        for i, n in enumerate(pull):
            part(s, k, "r10k", R("R"), "10k", X(60 + 6.5 * (i % 10)), Y(56 + 12 * (i // 10)), {"1": "+3V3", "2": n})

    # ---- per port: two-button drive, pins 5/7/9, the connector ----
    for j, port in enumerate(["A", "B"]):
        x0, y0 = X(-5 + 75 * j), Y(84)
        part(s, k, "pnp", R("Q"), k["pnp"][0].split(":")[1], x0 + 20 * G, y0,
             {"1": "+3V3", "2": f"{port}_QB", "3": f"{port}_QC"} if k["pnp"][0].endswith("2N3906")
             else {"2": "+3V3", "1": f"{port}_QB", "3": f"{port}_QC"})
        part(s, k, "r1k", R("R"), "1k", x0, y0, {"1": f"TWOBTN_{port}_N", "2": f"{port}_QB"})
        part(s, k, "r10k", R("R"), "10k", x0 + 7 * G, y0, {"1": f"{port}_QB", "2": "+3V3"})
        part(s, k, "r47w", R("R"), "47 1/2W", x0 + 30 * G, y0, {"1": f"{port}_QC", "2": f"{port}_P6"})
        part(s, k, "r470k", R("R"), "470k", x0 + 37 * G, y0, {"1": f"{port}_P9", "2": "GND"})
        part(s, k, "r470k", R("R"), "470k", x0 + 44 * G, y0, {"1": f"{port}_P5", "2": "GND"})
        part(s, k, "r100", R("R"), "100", x0 + 51 * G, y0, {"1": "+3V3", "2": f"{port}_P7"})
        de9 = {"1": f"{port}_UP", "2": f"{port}_DOWN", "3": f"{port}_LEFT", "4": f"{port}_RIGHT",
               "5": f"{port}_P5", "6": f"{port}_P6", "7": f"{port}_P7", "8": "GND", "9": f"{port}_P9"}
        part(s, k, "de9_2600plus" if "de9_2600plus" in k else "de9", R("J"), f"Joystick {port} (DE-9 male)", x0 + 62 * G, y0, de9)

    # ---- console switches ----
    if switches_on_board:
        for i, n in enumerate(["RESET", "SELECT", "PAUSE", "MENU"]):
            part(s, k, "push", R("SW"), n, X(115 + 10 * i), Y(40), {"1": n, "2": "GND"})
        for i, n in enumerate(["LDIFF", "RDIFF"]):
            part(s, k, "slide", R("SW"), f"{n} (closed = A)", X(160 + 15 * i), Y(40), {"2": n, "1": "GND", "3": None})

    # ---- paddles: pins 9/5 into the C5G's ADC (Arduino Analog_In0-3) ----
    # 470k pull-downs above; 10k + 100n at the ADC end. A0/A1 = port A pin 9/5
    # (INPT0/1), A2/A3 = port B pin 9/5 (INPT2/3).
    adc = [("A_P9", "PADDLE0"), ("A_P5", "PADDLE1"), ("B_P9", "PADDLE2"), ("B_P5", "PADDLE3")]
    for i, (node, net) in enumerate(adc):
        part(s, k, "r10k", R("R"), "10k", X(-5 + 7 * i), Y(108), {"1": node, "2": net})
        part(s, k, "c100n", R("C"), "100n", X(-5 + 7 * i), Y(118), {"1": net, "2": "GND"})


def cart(s, k, R, ox=0, oy=0):
    X = lambda v: ox + v * G
    Y = lambda v: oy + v * G
    # ---- address A0-A15 -> CA0-CA15 at 5 V ----
    for j in range(2):
        nets = {"1": "SLOT_OE_N", "19": "SLOT_OE_N", "10": "GND", "20": "+5V"}
        for b in range(8):
            nets[str(2 + b)] = f"A{8 * j + b}"
            nets[str(18 - b)] = f"CA{8 * j + b}"
        part(s, k, "ahct541", R("U"), "74AHCT541", X(30 + 25 * j), Y(20), nets)
    # ---- R/W, HALT, PHI2, data OE at 5 V ----
    nets = {"1": "SLOT_OE_N", "19": "SLOT_OE_N", "10": "GND", "20": "+5V",
            "2": "RW", "3": "HALT", "4": "PHI2", "5": "DATA_OE_N", "6": "GND", "7": "GND", "8": "GND", "9": "GND",
            "18": "RW5", "17": "HALT5", "16": "CLK5", "15": "DOE5_N", "14": None, "13": None, "12": None, "11": None}
    part(s, k, "ahct541", R("U"), "74AHCT541", X(80), Y(20), nets)
    # ---- data: A = cart (5 V side), B = FPGA; DIR = 5 V R/W (high: read, A to B) ----
    nets = {"1": "RW5", "19": "DOE5_N", "10": "GND", "20": "+3V3"}
    for b in range(8):
        nets[str(2 + b)] = f"CD{b}"
        nets[str(18 - b)] = f"D{b}"
    part(s, k, "lvc245", R("U"), "74LVC245A", X(30), Y(62), nets,
         extra={"Note": "74HC245 symbol, same pinout; the part is a 74LVC245A (5 V-tolerant inputs)"})
    # ---- IRQ in through gate A; B-D disabled ----
    u = R("U")
    note = {"Note": "74LVC125 symbol, same pinout; the part is a 74LV125A"}
    for unit, x, nets in [(1, 60, {"1": "GND", "2": "CIRQ", "3": "IRQ"}), (2, 70, {"4": "+3V3", "5": "GND", "6": None}),
                          (3, 80, {"10": "+3V3", "9": "GND", "8": None}), (4, 90, {"13": "+3V3", "12": "GND", "11": None}),
                          (5, 100, {"7": "GND", "14": "+3V3"})]:
        part(s, k, "lv125", u, "74LV125A", X(x), Y(62), nets, unit=unit, extra=note)

    # ---- series and pull-up resistors ----
    part(s, k, "r33", R("R"), "33", X(100), Y(10), {"1": "RW5", "2": "CRW"})
    part(s, k, "r33", R("R"), "33", X(107), Y(10), {"1": "HALT5", "2": "CHALT"})
    part(s, k, "r33", R("R"), "33", X(114), Y(10), {"1": "CLK5", "2": "CCLK2"})
    part(s, k, "r10k", R("R"), "10k", X(100), Y(30), {"1": "+5V", "2": "DOE5_N"})
    part(s, k, "r10k", R("R"), "10k", X(107), Y(30), {"1": "+3V3", "2": "SLOT_OE_N"})
    part(s, k, "r4k7", R("R"), "4.7k", X(114), Y(30), {"1": "+5V", "2": "CIRQ"})

    # ---- the slot ----
    # Atari cartridge pin numbers 1-32 (like a DIP: pin n faces pin 33-n).
    slot = {"1": "CRW", "2": "CHALT", "3": "CD3", "4": "CD4", "5": "CD5", "6": "CD6", "7": "CD7",
            "8": "CA12", "9": "CA10", "10": "CA11", "11": "CA9", "12": "CA8", "13": "+5V_SLOT", "14": "GND",
            "15": "CA13", "16": "CA14", "17": "CA15", "18": "CAUDIO", "19": "CA7", "20": "CA6", "21": "CA5",
            "22": "CA4", "23": "CA3", "24": "CA2", "25": "CA1", "26": "CA0", "27": "CD0", "28": "CD1",
            "29": "CD2", "30": "GND", "31": "CIRQ", "32": "CCLK2"}
    # TE/AMP 2-5530843-7, 2x18 at 0.100 in: 18 columns = R/W, HALT, gap, the
    # 12 2600 contacts, gap, A13/A14. Odd pins = Atari 1-16, even = 17-32;
    # pins 5/6 and 31/32 are the gaps.
    def col_a(n):
        return n if n <= 2 else (n + 1 if n <= 14 else n + 2)
    conn = {str(p): None for p in range(1, 37)}
    for n, net in slot.items():
        n = int(n)
        c = col_a(n) if n <= 16 else col_a(33 - n)
        conn[str(2 * c - 1 if n <= 16 else 2 * c)] = net
    assert all(conn[p] is None for p in ("5", "6", "31", "32")) and sum(v is not None for v in conn.values()) == 32
    if k.get("slot_fp"):   # the console board: Atari pin numbers on the symbol and footprint (pcb/lib)
        atari = {str(n): net for n, net in slot.items()} | {g: None for g in ("G1", "G2", "G3", "G4")}
        s.part(R("J"), "C5G:Atari_Cart_Slot_7800", "7800 cartridge slot (2600+ connector)", X(135), Y(40), atari,
               footprint=k["slot_fp"], fields={"Note": "the 2600+ board's own slot connector on its spacer (D26). Atari pin numbers: pin n faces 33-n; G1-G4 = unused positions"})
    else:
        s.part(R("J"), "Connector_Generic:Conn_02x18_Odd_Even", "7800 cartridge slot (TE 2-5530843-7)", X(135), Y(40), conn,
               footprint="Connector_PinHeader_2.54mm:PinHeader_2x18_P2.54mm_Vertical",
               fields=mpn("TE Connectivity", "2-5530843-7") | {"OnHand": "yes",
                      "Note": "36-position card edge, 0.100 in; odd row = Atari pins 1-16 (R/W end at pin 1), even row = 17-32; 5/6 and 31/32 are the slot's gaps. Footprint is a stand-in. Mark which side the cartridge label faces"})
    # slot supply
    part(s, k, "fuse", R("F"), "0.5A", X(110), Y(48), {"1": "+5V", "2": "+5V_SLOT"})
    part(s, k, "c47u", R("C"), "47u", X(117), Y(48), {"1": "+5V_SLOT", "2": "GND"})
    # cart audio (pin 18) -> jack -> the C5G's LINE IN
    part(s, k, "c10u", R("C"), "10u", X(100), Y(75), {"1": "CAUDIO", "2": "AUD_AC"})
    part(s, k, "r10k", R("R"), "10k", X(107), Y(75), {"1": "AUD_AC", "2": "AUD_OUT"})
    part(s, k, "r10k", R("R"), "10k", X(114), Y(75), {"1": "AUD_OUT", "2": "GND"})
    if "audio_hdr" in k:   # the console board: a header and a lead, not a jack (the C5G sits right under it)
        part(s, k, "audio_hdr", R("J"), "Cart audio to LINE IN (L, R, GND)", X(125), Y(78), {"1": "AUD_OUT", "2": "AUD_OUT", "3": "GND"})
    else:
        part(s, k, "jack", R("J"), "Cart audio to LINE IN", X(125), Y(78), {"T": "AUD_OUT", "R": "AUD_OUT", "S": "GND"})
    # decoupling
    for i, sup in enumerate(["+5V", "+5V", "+5V", "+3V3", "+3V3"]):
        part(s, k, "c100n", R("C"), "100n", X(30 + 10 * i), Y(85), {"1": sup, "2": "GND"})
