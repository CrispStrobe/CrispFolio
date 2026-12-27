"""Convert CC BY 4.0 Hypotactic syllable annotations to blind break tests.

David Chamberlain, https://hypotactic.com/latin/about.html. Retain the
attribution and transformation notes from docs/HEXAMETER.md with derived data.
"""
import argparse
import hashlib
import json
import re
import sys
import unicodedata
import xml.etree.ElementTree as ET
from pathlib import Path

from prepare_latin_hexameter import existing, key, plain

BOOKS = {
    "latin_guard": {
        "grattius": "0988ba9c7e94efe98dec5adcbbffcf45d1b4daf9d5e39e5b570d4ceb5cab3d89",
        "lauspisonis": "b0cfa605d38ebdfa2040edafa265be0a3bc82b2d6aa7b2273c4ff7601893ecf4",
        "ilias": "160d2662d4b48c7d62815ec1420d656c5d9bb0827da55378c2c7b2c0f40cd2c6",
        "catodisticha": "6af9efe2619c95611156b0000073e1bc3061e277dc59cb79838c5d0253af8bf5",
        "petroniusbc": "3b77b2304d07aa2537c7320a5b5db14539eeb80853ebd87a4cd446f4f3930e4d",
        "messala": "845e82f5eb4bef18cd19061d8a42381d92b98db7558d251b729ab1b502aa635a",
        "halieutica": "adb87aae28c083c6a9aadbe18817ba3593b4bae67be0864347eb6948dbbb41ab",
        "arspoetica": "538d5c685aa3f79fb9c9efd9f91a347bf606d6604bb97d9087f2ddcf13c7a2d9",
        "achilleid1": "ab31a9e1dade246dd71127621d842e976c0bdc672be253ef52f1476499472550",
        "achilleid2": "a43702d6c12a012323ad8f5c74ece40a13ba3f58bc6f08e32fa55cc963c5fbe0",
        "ennius": "cc3707da832b73bccfc72adc38d3be360394f47edb3b063d731726afa5349879",
    },
    "latin_blind": {
        "manilius1": "76dd0dba3a653a24ffcb0da99c05738de6a32db07e41d0da1aeee312b65bf46b",
        "manilius2": "c3b9e065fc7ed92b2bf7bd5c658eb5854d6a17c24ea82e72d4e4dd3afbb6f268",
        "manilius3": "bda0f9adbc20f67a3cfc02c7196aebb397d7e2fca8933110228a8a48a04d3020",
        "manilius4": "366e9434ffd0589239b2bcbba19a363eccd5eb2844f69a45aae99122fa94a04f",
        "manilius5": "5299e395898060425a6fd97ae28751acc8d1d148117c83587f732ed848bb3aac",
        "sermones1": "afe6885ca00b81f58edae634d690b9a062ce4c64741a8bd6c99ffb4124c54bd9",
        "sermones2": "cf0722d505a1942f000b551ba31594e1f54278a1a595d420d2f7f95113070dd9",
        "epistulae1": "d514a4d2ce80113b91b32c990af3165968e4f83d14f493938a9289a88f32d6f3",
        "epistulae2": "9b85f9f13c2204272bd558f2caafc733a0ba1f5fc27e60eec7c906b511869b1b",
        "persius": "7173e609f0c7c219c113844682e850ddf5daf25f5eb662a9f5ee15d934dcab5a",
        "ciceroaratea": "a70dbfe01aaea9d83da52aab5fbf0d0bd3f77d38b4f41ae619fae016dd03105a",
        "germanicus": "b2588e1655d33d2a38b84e0dbd9bd1a0e07d4016818d6e0c8e123e4f390e83ed",
        "columella10": "323c00a935d7c33f19ce0e7cd2ac192645348f956acfcfc41c29353fad82de47",
    },
    "latin_evidence": {
        "silius3": "a3d0b651caf0c4665770c8cd3d72ce173b2ec1fdf96a4178cb65fdb1877af925",
        "thebaid3": "ae2fd5ceb76f802b6a60c9cde0e7dd9bd591ae6e908152d4eed5615c9d7a17e3",
        "juvenal3": "95534c815f74af44df399405c3be675e1a880e64af3fda33c16fcf01dfd9fd0d",
        "vflaccus3": "e14bbebeba54cba97f7e4df8e8eeccb5e4fc88f213c99f8e0df4d4baaa9f8b31",
    },
    "latin_quantity": {
        "silius2": "9f211700907221a36299994f4ed203aadf40067ae3a7c331abebba273320723f",
        "thebaid2": "1efbef5f0d6d6f5bf80822f4759f967a749682b6717fae8866ff1231038baf20",
        "juvenal2": "ee723b7fafc30d6ebc999ce2494dfaad762d608c4d92d69caf892bf40a59a113",
        "vflaccus2": "23084bc054ed6cd23448d62a9d066adb7aab872c271d94523f8b2df0bde6cfcf",
    },
    "greek_ranking": {
        "nicander": "17435520781a851ddf2474b1f6cf13bd39454cc91392324ab08f26c9fe8827bb",
        "HHDemeter": "5b77490ed705a016c7d238bce36207f5edd5a136dd73c96935302bfbc76686a7",
        "qsmyrnaeus1": "78a86c49dec229365e16bd0fcf04bf48c38a6df1fc1c23db55244d51f7e73f20",
    },
    "latin_ranking": {
        "silius1": "d45f2eef454fccddeb0386ccfcd7ad5fa44228492cb7b04e7b485e7bcd93c809",
        "calpurnius": "55bb4cfc20b789406efbe2fd94ff5341384344c21d8f618fd0f95d734170f44c",
    },
    "greek_authors": {
        "theogony": "03650cbf0895ceae36aa24bf11ab8bfddc454c40e26a5f8482f44eb4249dbfab",
        "aratus": "5a45890f1f0ad6ec2220b8ecd382734daa3dd8daa41c71ad0dae4544ef858eaf",
        "apollonius1": "cdb71a393cc12a7d8a1d3ab81bfb0873f507959e61a446adb2745287bba4d44c",
    },
    "latin_authors": {
        "thebaid1": "651411a94b0af7b08678f2ade1218b3840e4b0c46ac138ad74900d7fac7ebb0a",
        "vflaccus1": "9edb52be9264d08d64331a2ebc4353b800bf8a8d8c12c4332a2be90a72ef9fbd",
        "juvenal1": "3445bb76cab5c5f88839ba9e79ecb39011cb7541d1d9d97155ebdf39a9ef2f29",
    },
    "latin_hiatus": {
        "lucretius1": "659f2da9f427ebdc8cf28f8580811efbbb919b3b29c39f2550e39911e0ebc1ed",
        "lucretius6": "6e4b575d78129c4e93f3d7db6fceda9b7aaee6ecdb071db640490bb407b07a74",
    },
    "greek_offset": {
        "iliad7": "323e92f9830ffcb218e69f1c5982691d0d48f3819f0e2c10e27f45e40c8b5778",
        "odyssey7": "6699426b809893c3ecd0e363d8ef4cd157093d3d4165baeea59b57b6604f1a8c",
    },
    "latin_offset": {
        "aen2": "f9260ad406b0d65d4464c35cf75ccf3fbdae94997d2ce588cdb43bb2678a5fae",
        "geo1": "d64e5e247f15182c7fcb56b7829978cb14b0202c256602b37a62b72801bc66a1",
        "met8": "d727abdd724eab35d74923e3da58d00daf1b247cccebc58236e32d415f57e6df",
        "lucretius5": "08e646a82ba2daa8fc5d23d40e04760f71e40c5a57870170b89bc1e4e60eb546",
    },
    "greek_boundary": {
        "iliad3": "8bcc5bb0e8f0a8945f52b4b6642d5dcc057e0f6d35f2b2d55a0c1dab1c4a42b4",
        "iliad11": "bfeb562dd9095f699aa7139770792108b5cc3e73442e5691607162ca5448e395",
        "iliad19": "933d22f2de72968f977d7ba372e540e857914564639ef75191c71e0de98efbd0",
        "iliad24": "30cb72cad1f0779777db873741639a8b218e61bbfd65a8f0509c6d9312c40dcb",
        "odyssey5": "53fdc54bc1338a67c8fd92163c597ebe096d31ad9d45e92f8ecc8e8a00b8e661",
        "odyssey8": "19e79bea420500f881a4f704b1938cf9f145634d323d39f20cecfb3d038a62bf",
        "odyssey18": "4c3f66e85573072fd8cd3b19a31c85faa10278db03d37e2046dc690d0a27a979",
        "odyssey23": "7dc7b08603f6dcab981f10c11097d2e4f42c615cefc123190defcfbc43f6f9d3",
    },
    "greek_mixed": {
        "iliad17": "c2c0e478d2bebaddbc3e6177ae17494ae62459e6791f3efe67ffbe9d19f45cae",
        "iliad21": "5d95f1cab4db147eb46ee66f869ae8e931a179fcdd150f574d757e95527dafc3",
        "odyssey13": "7f72ff7523375ec998556b69f98970e010684f8adec0594f0a29a24179849ff8",
        "odyssey20": "03418b3fe5785f972950cd06f039ef961adeab1d44b69eeb6c7a386b40e0c5ca",
    },
    "latin_boundary": {
        "lucan10": "b99bba953e8608f1af2c2d5c70c486c12a49477dba1cd280d95ef255481b40fa",
        "lucretius3": "ffcde60a16e87f41686080fad92b0e6483c3b9a69bc390503ed20d7baf5d526e",
        "lucretius4": "9bce06ddc34d7244f38d24a0dfb3a9f7d5785a5436b23a92efd0c55138274ac4",
    },
    "latin_followup": {
        "met4": "7d34466ecf4d59631676f9a5fa56d6831faba73fae8ebf128765ba06e7b2c19c",
        "met6": "82fa121a359970047c3be9ebcfe657fecf34a262ddb72a97bda16a6c076273cc",
        "lucan8": "359215f7c534af049d24eadae1523678c9423e3b12a7a24c2453bf68cd3502e9",
        "lucan9": "38a5f25f6b1a8eff19d5aed6c882ef6697b2ad823a86711de52bfcf4fce3ad74",
    },
    "latin_marks": {
        "aen1": "1017dd54a90c9c202a60199b3d3d51f3aba3e7e156c8ac64968c004790226a0e",
        "aen5": "6a86f6ed7e724a2c02d185411c3573a5ae37420e76b86a985250f437783e1f36",
    },
    "greek_recall": {
        "iliad10": "372e3489e92ced51109e8eb82dcda271065ca1417491726f0456afa0f0042253",
        "iliad15": "7dcf6276b4549ab6e7a4f5cbb51bbcb8c666f60c4d09a52a2a11f37a2bf9111d",
        "odyssey11": "13b14b4efa0ff1a71560e86bd2a0d7fdf38447010ad5dcd63e0863cd29775fb3",
        "odyssey16": "839c182496e6d45f92088d89428d754493425737a69fbe270e471c3af9ef3f7c",
    },
    "latin_recall": {
        "geo3": "9d15fdc918315ca6aa178c27432f321ab34ab2e7be58b7ea99a921636737714a",
        "geo4": "b608846882be2f441c0668a0704a55c53c9eaa3fa65b5c1e2fc06f1d9f7c7b85",
        "met13": "e069ff4ceaa860a1d95c3e06343ada17278f138cb3f9df0c990ecc32623ff6cb",
        "met14": "d7df80b73495258b9c2b4740467f7164869a9cee0e72196438253ae9fd73debe",
        "met15": "452fe5f3e5671b1b62ef9ebbb7c325b9bf4c392ca1d362c90af5eb92f2cd6e7c",
        "lucan6": "6630721de2041c52f618ed77c26378206e2c3220ab6085fa7e73e480fea2a8db",
        "lucan7": "a4a75716d849cea64f3a24a472aa328f5629876a29a57f298b9275450dd09133",
    },
    "latin_check": {
        "aen12": "f6d3efb0d1c7d15a24e8f9f24d04226d4da31e24450dfbcb82e0efffd0166b3c",
        "met11": "267d1baa0790e5e93a11048f22c5b30f8233a2c029fc61939d34636865ef698a",
        "met12": "f4a14e87da1a0af87a0b77160208247e1387aab615822a07673ad3d8286c998c",
        "lucan4": "444fda18fa89581b60dea9eafa14b32938f227aa0c361e6c9bb666daccff9db2",
        "lucan5": "3048d4f5e9e38d1df0fb420d07c3b51eb73df6b5e0c8212a77ed1d5fe4552a2d",
    },
    "latin_final": {
        "aen10": "78bfa38fb99a18bef14e41e280a53fe51d14347a2a179c0b0d02e53006d275bd",
        "aen11": "84d8733da9a2e52139d3d195399c706375e4dff08b6bb63d431fb185334624ef",
        "met10": "157c8240b87354fc656e460ff67bf4bccfbc90e66661d36fba180884552de6ec",
        "lucan3": "96516de89dfffe51e56e915fa751f2bfae5828c9ab4b05d8411e7b46515901cb",
    },
    "latin_mixed": {
        "aen9": "7504c90c146b46894fb2e917f94a4180d7f3c50401f71f9e425fe645a1c5729c",
        "met9": "1c63b12c99551e71d815f6f00e55be81aee9870e81ce4075a09312499e0ce7d3",
        "lucan2": "f25bf996669fd838addedfdc0641d1e9472eb9d71626dba534a91f4760a6be0a",
    },
    "latin_next": {
        "aen8": "4e2c7ba759bda4ac9e17a882f7b92a3458ccc625d316e39c652b2585da1aa32e",
        "met7": "b9f2c90a2475dbe869342ac65f665df08399e47227f2848e32db5817216cd629",
    },
    "greek_next": {
        "iliad8": "5232125ed2822cbbe32993e95a692696cc6985b7fe7615a7bd7338ab190b117e",
    },
    "la": {
        "aen6": "930bdfd0c8060f7e686bd70dd6e019c97ef313c539f5a5dd534d233f5b826e58",
        "met5": "12ddc8b1612e6ab278f5f0e062e98595a20944eac567e7add10b00d1028f35f8",
    },
    "confirm": {
        "aen7": "b486c2eaacff8656d2fb2ca1b51da575d1b6d701f9f8f5653ad839044c9a3ebb",
    },
    "grc": {
        "iliad6": "99b8a20de942a6cd26f2269ad3940c34e9fc09d78b0badc2010a321b63c86b3f",
        "iliad12": "396dd002382daace79be59452713290cfd82b2cac75bbda9920a267161032674",
    },
}


def tokens(text):
    return "".join(c if c.isalpha() or unicodedata.category(c).startswith("M")
                   else " " for c in text.replace("ʼ", "'")).split()


def reference(line, language):
    """Derive possible cuts from the source quantities before stripping markup."""
    try:
        root = ET.fromstring(line)
    except ET.ParseError:
        return None
    words = []
    weights = ""
    boundaries = {}
    marked = []
    elisions = []
    for word in root.iter("span"):
        if "word" not in word.get("class", "").split():
            continue
        surface = "".join(word.itertext()).strip()
        words.extend(tokens(plain(surface) if language == "la" else surface))
        last = None
        for part in word.iter("span"):
            tags = set(part.get("class", "").split())
            if "syll" not in tags:
                continue
            if tags & {"half", "wrong", "fixme", "hypermetric"}:
                return None
            values = {"long": "-", "short": "u", "elided": ""}
            labels = [v for k, v in values.items() if k in tags]
            if len(labels) != 1:
                return None
            last = labels[0]
            weights += last
            if last and "caesura" in tags:
                marked.append(f"{len(weights)}.{len(words) - 1}")
        if last == "":
            elisions.append(len(words) - 1)
        if last:
            boundaries[len(weights)] = (len(words) - 1, any(c in surface for c in ",.;:!?··;"))
    # A final elision depends on the next line (synapheia), outside
    # the single-line task even when the remaining feet look complete.
    if language == "la" and elisions and elisions[-1] == len(words) - 1:
        return None
    if not re.fullmatch(r"(?:-uu|--){5}-[-u]", weights):
        return None
    feet = re.findall("-uu|--", weights[:-2])
    cuts = []
    punctuated = []
    for foot, offset in ((3, 1), (3, 2), (4, 1)):
        pos = sum(map(len, feet[:foot - 1])) + offset
        if offset == len(feet[foot - 1]) or pos not in boundaries:
            continue
        left, punct = boundaries[pos]
        label = f"{foot}.{offset}.{pos}.{left}"
        cuts.append(label)
        if punct:
            punctuated.append(label)
    result = dict(text=" ".join(words), cuts=cuts, punctuated=punctuated, marked=marked,
                scheme="".join("D" if len(f) == 3 else "S" for f in feet))
    if language == "la":
        result["elisions"] = elisions
    return result


GREEK = ("grc", "greek_next", "greek_recall", "greek_mixed", "greek_boundary", "greek_offset", "greek_authors", "greek_ranking")
LATIN = ("la", "confirm", "latin_next", "latin_mixed", "latin_final",
         "latin_check", "latin_recall", "latin_marks", "latin_followup", "latin_boundary",
         "latin_offset", "latin_hiatus", "latin_authors", "latin_ranking", "latin_quantity", "latin_evidence", "latin_blind", "latin_guard")


def prepare(folder, split):
    language = "grc" if split in GREEK else "la"
    previous = ("dev.tsv", "test.tsv") if language == "la" else ("greek.tsv",)
    seen = existing()
    fixtures = Path(__file__).resolve().parents[1] / "packages/folio_tools/tool/benchmark_metre.dart"
    seen.update(key(t) for t in re.findall(r"'([^\n']*·[^\n']*\|[^\n']*)'", fixtures.read_text(encoding="utf-8")))
    for name in previous:
        for line in (folder / name).read_text(encoding="utf-8").splitlines():
            seen.add(key(line.split("\t")[2]))
    # Maintain a single chronological order so new splits cannot accidentally
    # skip one of the earlier overlap checks.
    order = GREEK if language == "grc" else LATIN
    for earlier in order[:order.index(split)]:
        for line in (folder / (earlier + ".jsonl")).read_text(encoding="utf-8").splitlines():
            seen.add(key(json.loads(line)["text"]))
    for book, digest in BOOKS[split].items():
        data = (folder / (book + ".html")).read_bytes()
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Unexpected version of {book}")
        total = invalid = duplicate = 0
        new_poem = False
        for line in data.decode().splitlines():
            if '<div class="poem ' in line and total:
                new_poem = True
            if not line.startswith('<div class="line'):
                continue
            total += 1
            row = reference(line, language)
            # Reject mixed-script transcription errors rather than guessing
            # the intended Greek character (e.g. Latin n in Theogony).
            if row is None or (language == "grc" and re.search("[A-Za-z]", row["text"])):
                invalid += 1
                continue
            normalized = key(row["text"])
            if normalized in seen:
                duplicate += 1
                continue
            seen.add(normalized)
            if new_poem:
                row["newPoem"] = True
                new_poem = False
            print(json.dumps(dict(ref=f"{book}.{total}", **row), ensure_ascii=False))
        print(book, total, "invalid", invalid, "duplicates", duplicate, file=sys.stderr)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("split", choices=BOOKS)
    args = parser.parse_args()
    prepare(args.folder, args.split)
