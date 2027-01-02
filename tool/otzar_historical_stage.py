"""Reviewed historical commentary, responsa and translation witnesses."""
import argparse,json
from pathlib import Path
from otzar_gap_stage import stage
from otzar_acquire import dump
PD={"PD","Public Domain"};BY={"CC-BY","CC-BY-3.0","CC-BY-4.0"};CC0={"CC0"}
FAMILIES=(
    ("Chiddushei HaRim on ","Warsaw, 1880","yitzchak-meir-rotenberg-alter","Yitzchak Meir Rothenberg Alter",("yitzchak-meir-rotenberg-alter",),PD,"nli.org.il","he"),
    ("Chiddushei HaRim on ","Warsaw, 1875","yitzchak-meir-rotenberg-alter","Yitzchak Meir Rothenberg Alter",("yitzchak-meir-rotenberg-alter",),PD,"nli.org.il","he"),
    ("Chidushei Halachot on ","Vilna Edition","samuel-edels","Samuel Edels (Maharsha)",("maharsha",),PD,"nli.org.il","he"),
    ("Melammed Lehoil Part I","Frankfurt am Main, 1926-1932","david-zvi-hoffmann","David Zvi Hoffmann",("david-zvi-hoffmann",),PD,"nli.org.il","he"),
    ("Melammed Lehoil Part II","Frankfurt am Main, 1926-1932","david-zvi-hoffmann","David Zvi Hoffmann",("david-zvi-hoffmann",),PD,"nli.org.il","he"),
    ("Melammed Lehoil Part III","Frankfurt am Main, 1926-1932","david-zvi-hoffmann","David Zvi Hoffmann",("david-zvi-hoffmann",),PD,"nli.org.il","he"),
    ("Mordechai on ","Vilna Edition","mordecai-ben-hillel","Mordecai ben Hillel",("mordechai1",),PD,"nli.org.il","he"),
    ("Otzar Midrashim","Otzar Midrashim, New York, 1915","judah-david-eisenstein","Judah David Eisenstein (compiler)",("judah-david-eisenstein",),PD,"nli.org.il","he"),
    ("Tosafot HaRosh on ","Talmud Bavli, Vilna 1883 ed.","asher-ben-jehiel","Asher ben Jehiel",("rosh",),PD,"nli.org.il","he"),
    ("Tosafot Yeshanim on ","Vilna Edition","tosafot","Tosafists",("tosafot",),PD,"nli.org.il","he"),
    ("Hasagot HaRa'avad on ","Mishnah Torah, Yod ha-hazakah, trans. by Simon Glazer, 1927","abraham-ben-david-of-posquieres","Abraham ben David of Posquières; English Simon Glazer",("raavad",),PD,"nli.org.il","en"),
    ("Targum Jonathan on ","The Targum of Jonathan ben Uzziel, trans. J. W. Etheridge, London, 1862","anonymous","Anonymous (Targum Pseudo-Jonathan); English J. W. Etheridge",(),PD,"targum.info","en"),
    ("Ahavat Yehonatan","Warsaw, 1871","jonathan-eybeschutz","Jonathan Eybeschütz",("jonathan-eybeschutz",),PD,"nli.org.il","he"),
    ("Beit HaLevi on Torah","Beit Halevi al HaTorah, Warsaw, 1884","joseph-dov-halevi-soloveitchik","Joseph Dov Halevi Soloveitchik",("joseph-dov-halevi-soloveitchik",),PD,"nli.org.il","he"),
    ("Chanukat HaTorah","Piotrków, 1900","heschel-of-cracow","Heschel of Cracow",("heschel-of-cracow",),PD,"nli.org.il","he"),
    ("Chatam Sofer on Torah","Chatam Sofer on Torah, Bratislava, 1879-1893","moses-sofer","Moses Sofer",("moses-sofer",),PD,"nli.org.il","he"),
    ("Chelkat Mechokek on Job","Chelkat Mechokek, Warsaw 1876","moses-alshikh","Moses Alshikh",("moses-alshikh",),PD,"nli.org.il","he"),
    ("HaElef Lekha Shlomo","HaElef Lekha Shlomo, Biłgoraj, 1933","shlomo-kluger","Shlomo Kluger",("shlomo-kluger",),PD,"nli.org.il","he"),
    ("Kaf HaChayim on Shulchan Arukh, Orach Chayim","Kaf Hachayim, Orach Chayim vol. I-IV, Jerusalem 1910-1933","yaakov-chaim-sofer","Yaakov Chaim Sofer",("yaakov-chaim-sofer",),PD,"nli.org.il","he"),
    ("Kaf HaChayim on Shulchan Arukh, Orach Chayim","Kaf Hachayim, Orach Chayim vol. V-VIII, Jerusalem 1910-1933","yaakov-chaim-sofer","Yaakov Chaim Sofer",("yaakov-chaim-sofer",),PD,"nli.org.il","he"),
    ("Levush HaOrah","Wrocław, 1860","mordechai-jaffe","Mordecai Jaffe",("mordechai-jaffe",),PD,"nli.org.il","he"),
    ("Meiri on Eruvin","Chidushei HaMeiri on Eruvin, Warsaw 1914","menachem-meiri","Menachem Meiri",("menachem-meiri",),PD,"nli.org.il","he"),
    ("Meshekh Chokhmah","Riga, 1927","meir-simha-hakohen-dvinsk","Meir Simha HaKohen of Dvinsk",("meir-simha-hakohen-dvinsk",),PD,"nli.org.il","he"),
    ("Rav Peninim on Proverbs","Rav Peninim, Warsaw 1876","moses-alshikh","Moses Alshikh",("moses-alshikh",),PD,"nli.org.il","he"),
    ("Teshuvot haRashba part I","Teshuvot haRashba I, Wien 1812","solomon-ibn-adret","Solomon ibn Adret",("rashba1",),PD,"sefaria.org","he"),
    ("Chakham Tzvi","Sefaria Responsa Anthology","zvi-ashkenazi","Zvi Ashkenazi",("zvi-ashkenazi",),BY,"sefaria.org","en"),
    ("HaElef Lekha Shlomo","Sefaria Responsa Anthology","shlomo-kluger","Shlomo Kluger",("shlomo-kluger",),CC0,"sefaria.org","en"),
    ("Mahari Weil","Sefaria Responsa Anthology","jacob-weil","Jacob Weil",("yaakov-weil",),BY,"sefaria.org","en"),
    ("Melammed Lehoil Part II","Sefaria Responsa Anthology","david-zvi-hoffmann","David Zvi Hoffmann",("david-zvi-hoffmann",),BY,"sefaria.org","en"),
    ("Teshuvot haRashba part I","Sefaria Responsa Anthology","solomon-ibn-adret","Solomon ibn Adret",("rashba1",),BY,"sefaria.org","en"),
)
def annotate_registry(registry):
    d=json.loads(registry.read_bytes())
    for r in d["works"]:
        n=r["nonempty_segments"];t=r["title"];v=r["version"]
        if v=="Sefaria Responsa Anthology":
            r["scope"]=f"Selected English anthology excerpts ({n} nonempty source segments); not a complete translation of the work."
        elif t.startswith("Hasagot HaRa'avad on "):
            r["scope"]=f"Partial historical English translation witness ({n} nonempty source segments); not the complete commentary."
        elif t.startswith("Targum Jonathan on "):
            r["scope"]="Historical English Targum Pseudo-Jonathan translation as supplied; IOTS identifies the 1862 print, which also includes Jerusalem Targum fragments. Not the Aramaic text or a verified verse alignment."
        elif t=="Teshuvot haRashba part I" and r["language"]=="he":
            r["scope"]=f"Fragment of the 1812 Vienna witness ({n} nonempty source segments); not the complete first part."
        elif t=="Otzar Midrashim":
            r["scope"]="Historical reference anthology by Eisenstein describing and excerpting minor midrashim. Source hierarchy retained; not a claim that every contained midrash is complete."
        elif t.startswith("Kaf HaChayim on "):
            r["scope"]="Separate historical volume group as named by the source; original siman and paragraph structure retained. Completeness not independently established."
    registry.write_bytes(dump(d))

if __name__=="__main__":
    p=argparse.ArgumentParser()
    for k in ("gaps","catalog","repo","cache","output","registry","audit"):p.add_argument("--"+k,type=Path,required=True)
    a=p.parse_args();stage(a.gaps,a.catalog,a.repo,a.cache,a.output,a.registry,a.audit,FAMILIES);annotate_registry(a.registry)
