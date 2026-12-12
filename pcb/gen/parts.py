"""Mouser part numbers (Mouser Canada search API, 2026-12-12), by MPN.
mpn() fills a symbol's Mouser field from here."""
MOUSER = {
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
