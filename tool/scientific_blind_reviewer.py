"""Generate a local, offline reviewer form from a blinded STUDY-19 packet.

The generated HTML contains the supplied evidence; keep it private and follow
the packet's licences. It has no web requests, analytics, storage, or automatic
judgment generation. Exported JSON is compatible with the existing scorer.
"""
import argparse
import json
from pathlib import Path

from scientific_validation_report import strict_json

PROTOCOL = "study19-blind-review-v1"
LABELS = {"relevant", "not_relevant", "uncertain"}


def prepare(packet, subset=None):
    if packet.get("protocol") != PROTOCOL or not isinstance(packet.get("panel_id"), str):
        raise ValueError("Expected blinded STUDY-19 packet")
    if not isinstance(packet.get("pairs"), list) or not packet["pairs"]:
        raise ValueError("Expected nonempty pairs")
    clean = {}
    for row in packet["pairs"]:
        fields = set(row)
        common = {"pair_id", "query_id", "source_id"}
        if fields not in (common, common | {"query_text", "source_text"}, common | {"query", "source"}):
            raise ValueError("Unexpected pair fields: use the blinded packet, never ranking receipts")
        if any(not isinstance(row[k], str) or not row[k] for k in common):
            raise ValueError("Invalid pair identity")
        if row["pair_id"] in clean:
            raise ValueError("Duplicate pair ID")
        entry = {k: row[k] for k in common}
        for side in ("query", "source"):
            if side in row:
                value = row[side]
                if (set(value) != {"text", "work", "licence", "attribution", "source"} or
                        any(not isinstance(v, str) for v in value.values())):
                    raise ValueError("Unexpected evidence fields")
                entry[side + "_text"] = value["text"]
                entry[side + "_credit"] = " · ".join(value[k] for k in ("work", "licence", "attribution", "source"))
            elif side + "_text" in row:
                if not isinstance(row[side + "_text"], str):
                    raise ValueError("Evidence text must be a string")
                entry[side + "_text"] = row[side + "_text"]
        clean[row["pair_id"]] = entry
    reviewer = ""
    if subset is not None:
        if subset.get("protocol") != PROTOCOL or subset.get("panel_id") != packet["panel_id"]:
            raise ValueError("Template does not belong to this panel")
        if not isinstance(subset.get("judgments"), list):
            raise ValueError("Expected blank adjudication or reviewer template")
        chosen = []
        for row in subset["judgments"]:
            if (set(row) != {"pair_id", "label", "reason"} or row["label"] is not None or
                    row["reason"] != "" or row["pair_id"] not in clean or row["pair_id"] in chosen):
                raise ValueError("Invalid or nonblank template")
            chosen.append(row["pair_id"])
        if not chosen:
            raise ValueError("Template contains no pairs")
        clean = {key: clean[key] for key in chosen}
    return {"protocol": PROTOCOL, "panel_id": packet["panel_id"], "reviewer": reviewer,
            "credit": str(packet.get("evidence_credit", "")), "pairs": list(clean.values())}


PAGE = """<!doctype html>
<html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'">
<title>Independent passage review</title>
<style>
body{font:16px system-ui;max-width:65rem;margin:2rem auto;padding:0 1rem;color:#203038;background:#f8faf9}
header,section,fieldset{padding:1rem;margin:1rem 0;background:white;border:1px solid #c0ceca;border-radius:8px}
.passages{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:1rem}
.passages section{margin:0;min-width:0}p{white-space:pre-wrap;overflow-wrap:anywhere;line-height:1.55}
.credit{font-size:.8rem;color:#425650}label{display:block;margin:.5rem 0}textarea{width:100%;box-sizing:border-box;font:inherit}
input,select,button{padding:.5rem;font:inherit}button{cursor:pointer;margin:.25rem;background:#fff;border:1px solid #738a84;border-radius:5px}
button:disabled{opacity:.5;cursor:default}#status{font-weight:bold}small{overflow-wrap:anywhere}
</style>
<h1>Independent passage review</h1>
<header>
<p>Judge meaningful textual parallels, not authorial intent. A common word or generic formula alone is insufficient. Choose uncertain when the evidence is ambiguous. Supply an evidence-based reason for each judgment.</p>
<label>Reviewer identifier (pseudonym) <input id="reviewer" autocomplete="off"></label>
<p>Keep this packet and exported judgments private. Export frequently: this page does not store progress when closed.</p>
<label>Resume from your own exported JSON <input id="import" type="file" accept=".json,application/json"></label>
<p id="status" role="status"></p><small id="id"></small>
</header>
<nav><button id="prev">Previous</button><button id="next">Next</button><button id="unreviewed">Next unreviewed</button><button id="export">Export judgments</button></nav>
<div class="passages">
<section><h2>Query</h2><small id="qref"></small><p id="query" dir="auto"></p><p id="qcredit" class="credit"></p></section>
<section><h2>Source</h2><small id="sref"></small><p id="source" dir="auto"></p><p id="scredit" class="credit"></p></section>
</div>
<fieldset><legend>Your judgment</legend>
<label>Label <select id="label"><option value="">Not yet reviewed</option><option value="relevant">Relevant</option><option value="not_relevant">Not relevant</option><option value="uncertain">Uncertain</option></select></label>
<label>Evidence-based reason<textarea id="reason" rows="5"></textarea></label>
<button id="save">Record judgment</button><button id="clear">Clear judgment</button>
</fieldset><p id="credit" class="credit"></p>
<script type="application/json" id="packet">__PACKET__</script>
<script>
const packet=JSON.parse(document.getElementById('packet').textContent);
const $=id=>document.getElementById(id);
let index=0, rows=packet.pairs.map(p=>({pair_id:p.pair_id,label:null,reason:''}));
const labels=new Set(['relevant','not_relevant','uncertain']);
let dirty=false;
function show(message=''){
 const p=packet.pairs[index], r=rows[index];
 $('qref').textContent=p.query_id;$('sref').textContent=p.source_id;
 $('query').textContent=p.query_text||'Text not bundled. Consult the cited passage in the frozen corpus.';
 $('source').textContent=p.source_text||'Text not bundled. Consult the cited passage in the frozen corpus.';
 $('qcredit').textContent=p.query_credit||'';$('scredit').textContent=p.source_credit||'';
 $('id').textContent='Panel '+packet.panel_id+' · Pair '+p.pair_id;
 $('credit').textContent=packet.credit;$('label').value=r.label||'';$('reason').value=r.reason;
 $('prev').disabled=index===0;$('next').disabled=index===rows.length-1;
 $('status').textContent=(index+1)+' / '+rows.length+' · '+rows.filter(r=>r.label!==null).length+' recorded. '+message;
 dirty=false;
}
function record(){
 const label=$('label').value, reason=$('reason').value.trim();
 if((label&&!labels.has(label))||(label&&!reason)||(!label&&reason)){
   $('status').textContent='Select a valid label and provide a reason, or leave both blank.';return false;
 }
 rows[index]={pair_id:rows[index].pair_id,label:label||null,reason};dirty=false;return true;
}
function navigate(to){if(record()){index=to;show();}}
$('label').onchange=()=>{dirty=true;};$('reason').oninput=()=>{dirty=true;};
$('save').onclick=()=>{if(record())show('Judgment recorded in this session.');};
$('clear').onclick=()=>{$('label').value='';$('reason').value='';record();show();};
$('prev').onclick=()=>navigate(index-1);$('next').onclick=()=>navigate(index+1);
$('unreviewed').onclick=()=>{if(!record())return;for(let i=1;i<=rows.length;i++){const j=(index+i)%rows.length;if(rows[j].label===null){index=j;show();return;}}show('All pairs recorded.');};
$('export').onclick=()=>{
 if(!record())return;const reviewer=$('reviewer').value.trim();
 if(!reviewer){$('status').textContent='Enter your distinct reviewer identifier.';return;}
 const out={protocol:packet.protocol,panel_id:packet.panel_id,reviewer,judgments:rows};
 const url=URL.createObjectURL(new Blob([JSON.stringify(out,null,2)+'\\n'],{type:'application/json'}));
 const anchor=document.createElement('a');anchor.href=url;anchor.download='review-judgments.json';anchor.click();setTimeout(()=>URL.revokeObjectURL(url),1000);show('Export requested.');
};
$('import').onchange=async e=>{
 try{
   const file=e.target.files[0];if(!file)return;const data=JSON.parse(await file.text());
   if(data.protocol!==packet.protocol||data.panel_id!==packet.panel_id||
      typeof data.reviewer!=='string'||!data.reviewer.trim()||
      !Array.isArray(data.judgments)||data.judgments.length!==rows.length)throw Error('Different panel or invalid reviewer.');
   const imported=new Map();
   for(const r of data.judgments){
     if(Object.keys(r).sort().join(',')!=='label,pair_id,reason'||imported.has(r.pair_id)||
        typeof r.reason!=='string'||(r.label===null?r.reason.trim()!=='':!labels.has(r.label)||!r.reason.trim()))
        throw Error('Invalid or duplicate judgment.');
     imported.set(r.pair_id,r);
   }
   if(!rows.every(r=>imported.has(r.pair_id)))throw Error('Different pair set.');
   if(($('reviewer').value.trim()&&$('reviewer').value.trim()!==data.reviewer)||dirty||rows.some(r=>r.label!==null))
     if(!confirm('Replace your current session with the selected file? Only import your own judgments.'))return;
   rows=rows.map(r=>imported.get(r.pair_id));$('reviewer').value=data.reviewer;
   index=rows.findIndex(r=>r.label===null);if(index<0)index=0;show('Imported your judgments.');
 }catch(error){$('status').textContent='Import refused: '+error.message;}finally{e.target.value='';}
};
show();
</script></html>
"""


def render(packet):
    # Prevent a text-bearing packet from introducing any HTML or executable
    # JavaScript into the inert data element.
    safe = json.dumps(packet, ensure_ascii=True).replace("<", "\\u003c").replace(">", "\\u003e").replace("&", "\\u0026")
    return PAGE.replace("__PACKET__", safe)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("packet", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--template", type=Path, help="Optional blank adjudication subset")
    args = parser.parse_args()
    packet = strict_json(args.packet.read_bytes())
    subset = strict_json(args.template.read_bytes()) if args.template else None
    args.output.write_text(render(prepare(packet, subset)), encoding="utf-8")
    print("Private local reviewer page generated. No judgments were created.")


if __name__ == "__main__":
    main()
