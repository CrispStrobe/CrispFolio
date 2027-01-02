"""Recheck GRETIL hold records against independent TEI headers and record hashes."""
from hashlib import sha256
import json
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

BASE = "https://gretil.sub.uni-goettingen.de/gretil/corpustei/sa_"
NC = "https://creativecommons.org/licenses/by-nc-sa/4.0/"
REVIEW = {
    "azvaghoSa-buddhacarita-alt": "Johnston 1935, part I. Check Buddhist Canon credit and missing verses.",
    "azvaghoSa-buddhacarita": "Edition unidentified. Two representation layers need separation.",
    "azvaghoSa-gurupaJcAzikA": "Unidentified edition. Check Buddhist Canon grant and attribution.",
    "azvaghoSa-saundarAnanda-edmatsunami": "Matsunami 1980. Review print contribution.",
    "azvaghoSa-saundarAnanda": "Input project marks source unknown.",
    "azvaghoSa-vajrasUcI": "Dvivedi 1985. Review print contribution and attribution.",
    "bhartRhari-vAkyapadIya": "No base edition in bibliography. Check divisions and pada markers.",
    "bhatRhari-zatakatraya": "Legacy header lists 1990 and 1988 imprints. Check interpolations, numbering and collation.",
    "kAlidAsa-RtusaMhAra": "1980 edition. Review print contribution.",
    "kAlidAsa-abhijJAnazakuntala": "Kale 1898 and 1961. Unproofread with extensive notes.",
    "kAlidAsa-kumArasaMbhava": "No base edition in bibliography. Check eight-canto scope.",
    "kAlidAsa-meghadUta-acc-vallabhadeva": "Hultzsch 1911. Check 111 verse groups against the Vallabhadeva reading.",
    "kAlidAsa-meghadUta-edkale": "Kale without imprint date. Check verse and paragraph pairing.",
    "kAlidAsa-meghadUta": "De, revised by Raghavan 1970. Review print contribution.",
    "kAlidAsa-raghuvaMza-kashm1-6": "Partial, cantos 1–6. Modern critical edition.",
    "kAlidAsa-raghuvaMza": "Scharpé 1964. Review notes and supplied content.",
    "kAlidAsa-zyAmalAdaNDaka": "Kavyamala 1886 and 1929. Review mixed prose and verse layout.",
}


def audit(cache):
    rows = []
    for key, reason in REVIEW.items():
        raw = (cache / ("sa_" + key + ".xml")).read_bytes()
        if b'<!DOCTYPE' in raw.upper() or b'<!ENTITY' in raw.upper():
            raise ValueError(key)
        root = ET.fromstring(raw)
        body = root.find("{*}text/{*}body")
        licences = root.findall("{*}teiHeader/{*}fileDesc/{*}publicationStmt/{*}availability/{*}licence")
        if (root.get("{http://www.w3.org/XML/1998/namespace}id") != "sa_"+key
                or [x.get("target") for x in licences] != [NC] or body is None):
            raise ValueError("Re-review identity and rights for "+key)
        rows.append(dict(url=BASE+key+".xml", reason=reason, bytes=len(raw),
                         sha256=sha256(raw).hexdigest(), verse_groups=len(body.findall(".//{*}lg"))))
    return dict(status="held", digital_licence=NC,
                condition="Noncommercial, attribution and share-alike. No reader offers or upload. Check distribution scope and edition rights.",
                records=rows)


if __name__ == "__main__":
    print(json.dumps(audit(Path(sys.argv[1])), indent=2, ensure_ascii=False))
