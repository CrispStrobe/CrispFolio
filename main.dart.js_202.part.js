((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,B,A,C={
eFu(d){var x,w=d.toLowerCase()
if(A.a.l(w,"pirkei derabbi eliezer")||A.a.l(w,"pirqei"))return D.iye
if(A.a.l(w,"rashi")||A.a.l(w,"ibn ezra")||A.a.l(w,"ramban")||A.a.l(w,"mishneh torah"))return D.izn
if(A.a.l(w,"zohar"))return D.iup
if(A.a.H(w,"mishnah "))return D.it7
if(A.a.H(w,"tosefta "))return D.isO
if(A.a.l(w,"rabbah")||A.a.l(w,"midrash"))return D.iz7
x=B.r("\\b(shabbat|sanhedrin|berakhot|yoma|pesachim|megillah|sotah|bava|ketubot|gittin)\\b",!0,!1,!1,!1)
if(x.b.test(w))return D.iwM
return D.iuq},
eIR(d){var x,w,v,u,t,s,r=B.a([],y.x),q=new B.aP("")
for(x=d.length,w=!1,v=0;v<x;++v){u=d[v]
if(u==='"'){if(w){t=v+1
t=t<x&&d[t]==='"'}else t=!1
if(t){q.a+='"';++v}else w=!w}else{t=u===","&&!w
s=q.a
if(t){r.push(A.a.n(s.charCodeAt(0)==0?s:s))
q.a=""}else q.a=s+u}}x=q.a
r.push(A.a.n(x.charCodeAt(0)==0?x:x))
return r},
enP(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j="allusion",i=A.a.n(d),h=y.w,g=B.n(h,y.m),f=B.a([],y.C),e=new C.e64(g,f)
if(A.a.H(i,"["))for(x=J.A(y.t.a(A.p.b6(i,null))),w=y.d,v=y.B,u=0;x.k();){t=x.gp()
if(u>=5000)break
if(!v.b(t))continue
s=w.a(t.h(0,"refs"))
if(s==null)r=null
else{s=J.fy(s,new C.e67(),h)
s=B.M(s,s.$ti.j("Y.E"))
r=s}if(r==null)r=A.e
if(r.length<2)continue
s=r[0]
q=r[1]
p=t.h(0,"type");++u
e.$4(s,q,B.l(p==null?j:p),u)}else{o=A.a.bk(i,B.r("\\r?\\n",!0,!1,!1,!1))
u=0
n=0
for(;;){if(!(n<o.length&&u<5000))break
A:{m=A.a.n(o[n])
if(m.length===0)break A
l=C.eIR(m)
if(l.length<2)break A
if(n===0){h=l[0]
h=B.aZ(h.toLowerCase(),"citation",0)}else h=!1
if(h)break A
k=l.length>=3&&l[2].length!==0?l[2]:j;++u
e.$4(l[0],l[1],k,u)}++n}}return B.Vy(f,new B.aK(g,g.$ti.j("aK<2>")))},
enL(a3){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=null,d="urn:cts:",a0=A.a.bk(A.a.n(a3),B.r("\\r?\\n",!0,!1,!1,!1)),a1=B.n(y.w,y.m),a2=B.a([],y.C)
for(x=(a0.length!==0&&A.a.l(A.b.gA(a0),"\t")?"\t":",")==="\t",w=y.x,v=y.e,u=v.j("Y.E"),t=0;t<a0.length;++t){s=A.a.n(a0[t])
if(s.length===0||A.a.H(s,"#"))continue
if(x)r=B.M(new B.W(B.a(s.split("\t"),w),new C.e5y(),v),u)
else r=C.eIR(s)
if(r.length<4)continue
if(t===0){q=r[0]
q=B.aZ(q.toLowerCase(),"id",0)}else q=!1
if(q)continue
p=r[0]
if(p.length===0)p="biblindex-"+t
o=r[1]
n=r[2]
m=C.fcz(r[3])
q=r.length
l=q>4&&r[4].length!==0?r[4]:"grc"
k=q>5&&r[5].length!==0?r[5]:o
j=q>6?B.bc(r[6],e):e
i=r.length>7?B.bc(r[7],e):e
h=r.length>8&&r[8].length!==0?r[8]:n+" in "+k
if(A.a.H(n,"sefaria:")||A.a.H(n,d))g=n
else g="sefaria:"+B.x(n," ","_")
f=A.a.H(o,d)||A.a.H(o,"biblindex:")?o:"biblindex:"+o
a1.ak(g,new C.e5z(g,n))
a1.ak(f,new C.e5A(f,k,l,j,i))
q=m===A.rT?0.92:0.8
a2.push(new B.j_("biblindex-"+p,g,f,m,h,"BIBLINDEX patristic citation ("+n+" \u2192 "+k+").",q,"BIBLINDEX","",""))}return B.Vy(a2,new B.aK(a1,a1.$ti.j("aK<2>")))},
e64:function e64(d,e){this.a=d
this.b=e},
e65:function e65(d,e,f){this.a=d
this.b=e
this.c=f},
e66:function e66(d,e,f){this.a=d
this.b=e
this.c=f},
e67:function e67(){},
e5y:function e5y(){},
e5z:function e5z(d,e){this.a=d
this.b=e},
e5A:function e5A(d,e,f,g,h){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h},
fcz(d){var x,w,v=A.a.n(d),u=B.x(v.toLowerCase(),"-","_")
for(x=0;x<6;++x){w=D.a3b[x]
if(w.c===u||w.b.toLowerCase()===u)return w}if(A.a.l(u,"quot"))return A.rT
if(A.a.l(u,"polem"))return A.H2
if(A.a.l(u,"oral")||A.a.l(u,"motif"))return A.mm
if(A.a.l(u,"exeg")||A.a.l(u,"tafsir")||A.a.l(u,"comment"))return A.kI
if(A.a.l(u,"cognate")||A.a.l(u,"lex"))return D.VD
return A.kJ}},D
J=c[1]
B=c[0]
A=c[2]
C=a.updateHolder(c[171],C)
D=c[191]
var z=a.updateTypes([])
C.e64.prototype={
$4(d,e,f,g){var x,w,v,u,t,s={}
if(d.length===0||e.length===0)return
x="sefaria:"+B.x(d," ","_")
w="sefaria:"+B.x(e," ","_")
s.a=s.b=s.c=s.d=null
v=C.eFu(d).a
s.d=v[0]
s.c=v[1]
s.b=v[2]
s.a=v[3]
s.e=s.f=s.r=s.w=null
v=C.eFu(e).a
s.w=v[0]
s.r=v[1]
s.f=v[2]
s.e=v[3]
v=this.a
v.ak(x,new C.e65(s,x,d))
v.ak(w,new C.e66(s,w,e))
u=f.toLowerCase()
A:{if("quotation"===u||"explicit"===u){v=A.rT
break A}if("commentary"===u||"midrash"===u||"targum"===u){v=A.kI
break A}v=A.kJ
break A}t=v===A.kI?0.85:0.78
this.b.push(new B.j_("sefaria-link-"+g,x,w,v,"Sefaria "+f+" ("+d+" \u2192 "+e+")",'Imported from Sefaria-Export links table (type="'+f+'").',t,"Sefaria Open Data","CC-BY-SA-4.0",""))},
$S:2481}
C.e65.prototype={
$0(){var x=this.a
return new B.hI(this.b,this.c,x.d,x.c,x.b,x.a,"sefaria","Sefaria Open Data","CC-BY-SA-4.0","")},
$S:268}
C.e66.prototype={
$0(){var x=this.a
return new B.hI(this.b,this.c,x.w,x.r,x.f,x.e,"sefaria","Sefaria Open Data","CC-BY-SA-4.0","")},
$S:268}
C.e67.prototype={
$1(d){return B.l(d)},
$S:176}
C.e5y.prototype={
$1(d){return A.a.n(d)},
$S:3}
C.e5z.prototype={
$0(){return new B.hI(this.a,this.b,A.hX,"grc",-300,100,"","BIBLINDEX / Septuagint-NT","","")},
$S:268}
C.e5A.prototype={
$0(){var x=this,w=x.c,v=w==="syr"?A.oJ:A.rV
return new B.hI(x.a,x.b,v,w,x.d,x.e,"","BIBLINDEX","","")},
$S:268};(function inheritance(){var x=a.inheritMany
x(B.iD,[C.e64,C.e67,C.e5y])
x(B.l7,[C.e65,C.e66,C.e5z,C.e5A])})()
var y={m:B.aj("hI"),C:B.aj("z<j_>"),x:B.aj("z<b>"),t:B.aj("v<a0?>"),B:B.aj("K<@,@>"),e:B.aj("W<b,b>"),w:B.aj("b"),d:B.aj("v<@>?")};(function constants(){var x=a.makeConstList
D.VD=new B.CS("lexical_cognate","Semitic lexical cognate / loanword",5,"lexicalCognate")
D.a3b=x([A.rT,A.kJ,A.H2,A.mm,A.kI,D.VD],B.aj("z<CS>"))
D.isO=new B.ah([A.eo,"hbo",220,300])
D.it7=new B.ah([A.eo,"hbo",180,220])
D.iup=new B.ah([A.eo,"arc",1280,1300])
D.iuq=new B.ah([A.hX,"hbo",-600,-200])
D.iwM=new B.ah([A.eo,"arc",350,550])
D.iye=new B.ah([A.eo,"hbo",750,850])
D.iz7=new B.ah([A.eo,"arc",400,550])
D.izn=new B.ah([A.eo,"hbo",1050,1270])})()};
(a=>{a["ygqIlIQw5cKfcQC889sOQwA4648="]=a.current})($__dart_deferred_initializers__);