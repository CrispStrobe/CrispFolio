"""Reviewed independent NLI-linked and Sefaria-provenance edition families."""
import argparse
from pathlib import Path
from otzar_gap_stage import stage

PD={"PD","Public Domain"}
FAMILIES=(
    ("Lechem Shamayim on Mishnah ","Jerusalem, 1978","jacob-emden","Jacob Emden",("yaakov-emden",),PD,"nli.org.il","he"),
    ("Ben Yehoyada on ","Senlake edition 2019 based on Ben Yehoyada, Jerusalem, 1897","yosef-hayyim","Yosef Hayyim",("yosef-hayyim",),PD|{"CC0"},"nli.org.il","he"),
    ("Benayahu on ","Senlake edition 2019 based on Benayahu, Jerusalem, 1905","yosef-hayyim","Yosef Hayyim",("yosef-hayyim",),PD,"nli.org.il","he"),
    ("Radak on ","Radak on Nach","david-kimhi","David Kimhi",("radak",),PD,"sefaria.org","he"),
    ("Harchev Davar on ","Sefer Torat Elohim, Vilna 1879","naphtali-zevi-yehudah-berlin","Naphtali Zevi Yehudah Berlin",("naphtali-zevi-yehudah-berlin",),PD,"nli.org.il","he"),
    ("Jerusalem Talmud ","Le Talmud de Jérusalem, traduit par Moise Schwab, 1878-1890 [fr]","anonymous","Anonymous; French translation Moïse Schwab",(),PD,"nli.org.il","fr"),
    ("Rashi on ","Pentateuch with Rashi's commentary by M. Rosenbaum and A.M. Silbermann, 1929-1934","rashi","Rashi",("rashi",),PD,"nli.org.il","he"),
    ("Rashi on ","Pentateuch with Rashi's commentary by M. Rosenbaum and A.M. Silbermann, 1929-1934","rashi","Rashi; English translation M. Rosenbaum and A. M. Silbermann",("rashi",),PD,"nli.org.il","en"),
)
if __name__=="__main__":
    p=argparse.ArgumentParser()
    for k in ("gaps","catalog","repo","cache","output","registry","audit"):p.add_argument("--"+k,type=Path,required=True)
    a=p.parse_args();stage(a.gaps,a.catalog,a.repo,a.cache,a.output,a.registry,a.audit,FAMILIES)
