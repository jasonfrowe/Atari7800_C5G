"""Mouser part numbers (Mouser Canada search API, 2026-12-12), by MPN.
mpn() fills a symbol's Mouser field from here."""
MOUSER = {
    "61300311121": "710-61300311121",
    "2005280080": "538-200528-0080",
    "2005280060": "538-200528-0060",
    "DMP3099L-7": "621-DMP3099L-7",
    "B2B-XH-A(LF)(SN)": "306-B2BXHALFSNP",
    "RC0805JR-07100KL": "603-RC0805JR-07100KL",
    "SN74HC165N": "595-SN74HC165N",
    "SN74AHCT541N": "595-SN74AHCT541N",
    "SN74LVC245AN": "595-SN74LVC245AN",
    "SN74LV125AN": "595-SN74LV125AN",
    "2N3906BU": "512-2N3906BU",
    "CFR-25JB-1K0": "603-CFR-25JB-1K0",
    "CFR-25JB-52-10K": "603-CFR-25JB-52-10K",
    "CFR-25JB-52-47K": "603-CFR-25JB-52-47K",
    "CFR-25JB-52-100R": "603-CFR-25JB-52-100R",
    "CFR-25JB-52-33R": "603-CFR-25JB-52-33R",
    "CFR-25JB-52-4K7": "603-CFR-25JB-52-4K7",
    "CFR-50JB-52-47R": "603-CFR-50JB-52-47R",
    "4610X-101-103LF": "652-4610X-1LF-10K",
    "C320C104K5R5TA": "80-C320C104K5R",
    "ECA-1EM100": "667-ECA-1EM100",
    "ECA-1EM470": "667-ECA-1EM470",
    "B3F-1000": "653-B3F-1000",
    "EG1218": "612-EG1218",
    "SJ1-3533NG": "490-SJ1-3533NG",
    "RXEF050": "650-RXEF050",
    "305-032-520-202": "587-305-032-520-202",
    "DE09P064TXLF": "649-DE09P064TXLF",
    "61204021621": "710-61204021621",
    "71600-040LF": "649-71600-040LF",
    "3302/40-CUT-LENGTH": "517-3302/40FT",
    "CFR-25JB-52-470K": "603-CFR-25JB-52-470K",
    "61300511121": "710-61300511121",
    "61300811121": "710-61300811121",
    # SMD console board
    "74HC165D,653": "771-74HC165D-T",
    "SN74AHCT541DWR": "595-SN74AHCT541DWR",
    "74LVC245AD,118": "771-74LVC245AD-T",
    "SN74LV125ADR": "595-SN74LV125ADR",
    "MMBT3906LT1G": "863-MMBT3906LT1G",
    "RC0805JR-071KL": "603-RC0805JR-071KL",
    "RC0805JR-0710KL": "603-RC0805JR-0710KL",
    "RC0805JR-07470KL": "603-RC0805JR-07470KL",
    "RC0805JR-07100RL": "603-RC0805JR-07100RL",
    "RC0805JR-0733RL": "603-RC0805JR-0733RL",
    "RC0805JR-074K7L": "603-RC0805JR-074K7L",
    "RC2010JK-0747RL": "603-RC2010JK-0747RL",
    "CL21B104KBCNNNC": "187-CL21B104KBCNNNC",
    "CL31A106KAHNNNE": "187-CL31A106KAHNNNE",
    "CL32A476KOJNNNE": "187-CL32A476KOJNNNE",
    "1812L050PR": "576-1812L050PR",
    "L717SDE09P1ACH": "523-L717SDE09P1ACH",
    "XHP-2": "306-XHP-2",
    "SXH-001T-P0.6": "306-SXH-001T-P0.6",
    "721A": "502-721A",
    "PP3-002A": "490-PP3-002A",
    "1954": "485-1954",
    "2790": "485-2790",
}

def mpn(man, pn, mouser=""):
    d = {"Manufacturer": man, "MPN": pn}
    m = mouser or MOUSER.get(pn, "")
    if m: d["Mouser"] = m
    return d

# parts that are not on either schematic: the ribbon between the boards
CABLE = [
    (3, "Amphenol FCI", "71600-040LF", "2x20 IDC socket, 2.54 mm: C5G JP9, controls, cartridge (one cable)"),
    (2, "3M", "3302/40-CUT-LENGTH", "40-wire rainbow ribbon, 1.27 mm, per foot"),
]

# the console board's cables: the ribbon to the C5G, the 12 V leads, paddles and cart audio
CONSOLE_CABLE = [
    (2, "Amphenol FCI", "71600-040LF", "2x20 IDC socket: C5G JP9 and the console board"),
    (1, "3M", "3302/40-CUT-LENGTH", "40-wire rainbow ribbon, 1.27 mm, per foot"),
    (2, "JST", "XHP-2", "JST XH 2-way housing: the J6 and J7 12 V leads"),
    (6, "JST", "SXH-001T-P0.6", "JST XH crimp contacts, AWG 22-28 (4 used + 2 spare)"),
    (1, "Switchcraft", "721A", "panel DC jack, 5.5 x 2.1 mm, solder lugs, nut: 12 V in on the case, to J6"),
    (1, "Same Sky", "PP3-002A", "DC plug, 5.5 x 2.1 mm, solder: J7 lead to the C5G's 12 V jack"),
    (1, "Adafruit", "1954", "female/male jumper wires, 20 x 6 in: J8 to the C5G's Arduino Analog_In0-3 + GND, J10 to the audio plug"),
    (1, "Adafruit", "2790", "3.5 mm stereo plug with screw terminals: J10 (tip L, ring R, sleeve GND) to the C5G's LINE IN"),
]
