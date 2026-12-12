"""The cartridge slot board (docs/BOM.md, milestone 5): the 32-contact 7800
slot behind 74AHCT541 address/control buffers (5 V), a 74LVC245A data
transceiver (3.3 V, 5 V-tolerant), a 74LV125A for IRQ, cart audio to a
3.5 mm jack. Writes pcb/cart/cart.kicad_sch."""
import os, sys
from sch import Sheet

FP_DIP20 = "Package_DIP:DIP-20_W7.62mm"
FP_DIP14 = "Package_DIP:DIP-14_W7.62mm"
FP_R = "Resistor_THT:R_Axial_DIN0207_L6.3mm_D2.5mm_P10.16mm_Horizontal"
FP_C = "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm"
FP_CP = "Capacitor_THT:CP_Radial_D5.0mm_P2.00mm"
FP_IDC = "Connector_IDC:IDC-Header_2x20_P2.54mm_Vertical"
FP_JACK = "Connector_Audio:Jack_3.5mm_CUI_SJ1-3533NG_Horizontal"

from parts import mpn

def build(path):
    s = Sheet("cart", "C5G 7800: cartridge slot board")
    G = 2.54
    # ---- connector to the C5G (JP9 via the ribbon), D19 ----
    hdr = {str(n): None for n in range(1, 41)}
    hdr.update({"1": "IRQ", "7": "D0", "8": "D1", "9": "D2", "10": "D3", "11": "+5V", "12": "GND",
                "13": "D4", "14": "D5", "15": "D6", "16": "D7", "17": "RW", "18": "HALT", "19": "PHI2",
                "20": "DATA_OE_N", "21": "SLOT_OE_N", "29": "+3V3", "30": "GND"})
    for i in range(7):  hdr[str(22 + i)] = f"A{i}"
    for i in range(9):  hdr[str(31 + i)] = f"A{7 + i}"
    s.part("J1", "Connector_Generic:Conn_02x20_Odd_Even", "Ribbon: C5G JP9 + controls board", 15 * G, 40 * G, hdr,
           footprint=FP_IDC, fields=mpn("Würth Elektronik", "61204021621") | {"Note": "2x20 box header for the shared ribbon: one 40-wire cable with three IDC sockets (C5G JP9, controls board, this board). Pins per DECISIONS.md D19; 2-6 belong to the controls board"})
    s.flag("+5V", 5 * G, 14 * G)
    s.flag("+3V3", 9 * G, 14 * G)
    s.flag("GND", 13 * G, 14 * G)
    s.flag("+5V_SLOT", 17 * G, 14 * G)

    ahct = mpn("Texas Instruments", "SN74AHCT541N")
    # ---- U1, U2: address A0-A15 -> CA0-CA15 at 5 V ----
    for k in range(2):
        nets = {"1": "SLOT_OE_N", "19": "SLOT_OE_N", "10": "GND", "20": "+5V"}
        for b in range(8):
            nets[str(2 + b)] = f"A{8 * k + b}"
            nets[str(18 - b)] = f"CA{8 * k + b}"
        s.part(f"U{k + 1}", "74xx:74AHCT541", "74AHCT541", (45 + 25 * k) * G, 30 * G, nets,
               footprint=FP_DIP20, fields=ahct)
    # ---- U3: R/W, HALT, PHI2, data OE at 5 V ----
    nets = {"1": "SLOT_OE_N", "19": "SLOT_OE_N", "10": "GND", "20": "+5V",
            "2": "RW", "3": "HALT", "4": "PHI2", "5": "DATA_OE_N", "6": "GND", "7": "GND", "8": "GND", "9": "GND",
            "18": "RW5", "17": "HALT5", "16": "CLK5", "15": "DOE5_N", "14": None, "13": None, "12": None, "11": None}
    s.part("U3", "74xx:74AHCT541", "74AHCT541", 95 * G, 30 * G, nets, footprint=FP_DIP20, fields=ahct)
    # ---- U4: data, A = cart (5 V side), B = FPGA; DIR = 5 V R/W (high: read, A to B) ----
    nets = {"1": "RW5", "19": "DOE5_N", "10": "GND", "20": "+3V3"}
    for b in range(8):
        nets[str(2 + b)] = f"CD{b}"
        nets[str(18 - b)] = f"D{b}"
    s.part("U4", "74xx:74HC245", "74LVC245A", 45 * G, 72 * G, nets, footprint=FP_DIP20,
           fields=mpn("Texas Instruments", "SN74LVC245AN") |
                  {"Note": "74HC245 symbol, same pinout; the part is the 74LVC245A (5 V-tolerant inputs)"})
    # ---- U5: IRQ in through gate A; B-D disabled ----
    lv = mpn("Texas Instruments", "SN74LV125AN") | {"Note": "74LVC125 symbol, same pinout; the part is the 74LV125A"}
    s.part("U5", "74xx:74LVC125", "74LV125A", 75 * G, 72 * G, {"1": "GND", "2": "CIRQ", "3": "IRQ"}, unit=1, footprint=FP_DIP14, fields=lv)
    s.part("U5", "74xx:74LVC125", "74LV125A", 85 * G, 72 * G, {"4": "+3V3", "5": "GND", "6": None}, unit=2, footprint=FP_DIP14, fields=lv)
    s.part("U5", "74xx:74LVC125", "74LV125A", 95 * G, 72 * G, {"10": "+3V3", "9": "GND", "8": None}, unit=3, footprint=FP_DIP14, fields=lv)
    s.part("U5", "74xx:74LVC125", "74LV125A", 105 * G, 72 * G, {"13": "+3V3", "12": "GND", "11": None}, unit=4, footprint=FP_DIP14, fields=lv)
    s.part("U5", "74xx:74LVC125", "74LV125A", 115 * G, 72 * G, {"7": "GND", "14": "+3V3"}, unit=5, footprint=FP_DIP14, fields=lv)

    # ---- resistors ----
    r10k = mpn("Yageo", "CFR-25JB-52-10K")
    r33 = mpn("Yageo", "CFR-25JB-52-33R")
    s.part("R1", "Device:R", "33", 115 * G, 20 * G, {"1": "RW5", "2": "CRW"}, footprint=FP_R, fields=r33)
    s.part("R2", "Device:R", "33", 122 * G, 20 * G, {"1": "HALT5", "2": "CHALT"}, footprint=FP_R, fields=r33)
    s.part("R3", "Device:R", "33", 129 * G, 20 * G, {"1": "CLK5", "2": "CCLK2"}, footprint=FP_R, fields=r33)
    s.part("R4", "Device:R", "10k", 115 * G, 40 * G, {"1": "+5V", "2": "DOE5_N"}, footprint=FP_R, fields=r10k)
    s.part("R5", "Device:R", "10k", 122 * G, 40 * G, {"1": "+3V3", "2": "SLOT_OE_N"}, footprint=FP_R, fields=r10k)
    s.part("R6", "Device:R", "4.7k", 129 * G, 40 * G, {"1": "+5V", "2": "CIRQ"}, footprint=FP_R,
           fields=mpn("Yageo", "CFR-25JB-52-4K7"))

    # ---- the slot: Atari cartridge pin numbers 1-32 ----
    slot = {"1": "CRW", "2": "CHALT", "3": "CD3", "4": "CD4", "5": "CD5", "6": "CD6", "7": "CD7",
            "8": "CA12", "9": "CA10", "10": "CA11", "11": "CA9", "12": "CA8", "13": "+5V_SLOT", "14": "GND",
            "15": "CA13", "16": "CA14", "17": "CA15", "18": "CAUDIO", "19": "CA7", "20": "CA6", "21": "CA5",
            "22": "CA4", "23": "CA3", "24": "CA2", "25": "CA1", "26": "CA0", "27": "CD0", "28": "CD1",
            "29": "CD2", "30": "GND", "31": "CIRQ", "32": "CCLK2"}
    # The slot connector: TE/AMP 2-5530843-7, 2x18 at 0.100 in. Atari numbers
    # the 32 contacts like a DIP (pin n faces pin 33-n): side A = Atari 1-16,
    # side B = 17-32. The 18 columns: R/W, HALT, gap, the 12 2600 contacts,
    # gap, A13/A14. Connector odd pins = side A, even pins = side B; pins
    # 5/6 and 31/32 are the gaps.
    def col_a(n):                       # Atari pin 1-16 -> column 1-18
        return n if n <= 2 else (n + 1 if n <= 14 else n + 2)
    conn = {str(p): None for p in range(1, 37)}
    for n, net in slot.items():
        n = int(n)
        c = col_a(n) if n <= 16 else col_a(33 - n)
        conn[str(2 * c - 1 if n <= 16 else 2 * c)] = net
    assert all(conn[p] is None for p in ("5", "6", "31", "32")) and sum(v is not None for v in conn.values()) == 32
    s.part("J2", "Connector_Generic:Conn_02x18_Odd_Even", "7800 cartridge slot (TE 2-5530843-7)", 150 * G, 50 * G, conn,
           footprint="Connector_PinHeader_2.54mm:PinHeader_2x18_P2.54mm_Vertical",
           fields=mpn("TE Connectivity", "2-5530843-7") | {"OnHand": "yes",
                  "Note": "36-position card edge, 0.100 in; odd row = Atari pins 1-16 (R/W end at pin 1), even row = 17-32; 5/6 and 31/32 are the slot's gaps. Footprint is a stand-in. Mark which side the cartridge label faces"})
    # slot supply
    s.part("F1", "Device:Polyfuse", "0.5A", 125 * G, 58 * G, {"1": "+5V", "2": "+5V_SLOT"},
           footprint="Fuse:Fuse_Bourns_MF-RHT050", fields=mpn("Littelfuse", "RXEF050") | {"Note": "radial PTC; footprint of the similar Bourns MF-RHT050: check lead spacing against the RXEF050 datasheet"})
    s.part("C6", "Device:C_Polarized", "47u", 132 * G, 58 * G, {"1": "+5V_SLOT", "2": "GND"},
           footprint=FP_CP, fields=mpn("Panasonic", "ECA-1EM470"))
    # cart audio (pin 18) -> 3.5 mm jack -> the C5G's LINE IN
    s.part("C7", "Device:C_Polarized", "10u", 115 * G, 85 * G, {"1": "CAUDIO", "2": "AUD_AC"},
           footprint=FP_CP, fields=mpn("Panasonic", "ECA-1EM100"))
    s.part("R7", "Device:R", "10k", 122 * G, 85 * G, {"1": "AUD_AC", "2": "AUD_OUT"}, footprint=FP_R, fields=r10k)
    s.part("R8", "Device:R", "10k", 129 * G, 85 * G, {"1": "AUD_OUT", "2": "GND"}, footprint=FP_R, fields=r10k)
    s.part("J3", "Connector_Audio:AudioJack3", "Cart audio to LINE IN", 140 * G, 88 * G,
           {"T": "AUD_OUT", "R": "AUD_OUT", "S": "GND"}, footprint=FP_JACK, fields=mpn("CUI Devices", "SJ1-3533NG"))
    # decoupling
    c100 = mpn("KEMET", "C320C104K5R5TA")
    for i, sup in enumerate(["+5V", "+5V", "+5V", "+3V3", "+3V3"]):
        s.part(f"C{i + 1}", "Device:C", "100n", (45 + 10 * i) * G, 95 * G, {"1": sup, "2": "GND"}, footprint=FP_C, fields=c100)

    s.text("C5G 7800 cartridge slot board (milestone 5; forward look, not built yet).\n"
           "Buffers: docs/BOM.md; header: DECISIONS.md D19. Slot always powered: change carts with the console off.\n"
           "Generated by pcb/gen/cart.py: every connection is a net label at a pin.", 10 * G, 10 * G, 1.5)
    bad = s.check()
    if bad: sys.exit(f"nets with one connection: {bad}")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    s.write(path, comments=["7800 slot: 74AHCT541 x3 (5 V out), 74LVC245A data, 74LV125A IRQ",
                            "Through-hole parts; slot pins numbered as the Atari cartridge"])
    return s

if __name__ == "__main__":
    s = build(sys.argv[1] if len(sys.argv) > 1 else "../cart/cart.kicad_sch")
    print(f"{len(s.parts)} part units, {len(s.nets)} nets")
